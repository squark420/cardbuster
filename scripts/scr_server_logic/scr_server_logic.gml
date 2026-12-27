/// @description Authoritative Host server match/round state machine, action dispatcher, and turn timer (English logs)

function server_push_log(_msg) {
	srv.log_msg = _msg;
	if (!variable_struct_exists(srv, "log_history") || !is_array(srv.log_history)) {
		srv.log_history = [];
	}
	array_push(srv.log_history, _msg);
	while (array_length(srv.log_history) > 5) {
		array_delete(srv.log_history, 0, 1);
	}
}

function server_get_max_stake() {
	return max(1, min(STAKE_MAX, srv.team_hp[0], srv.team_hp[1]));
}

function server_reset_match_stats() {
	var _sc = max(1, server_get_seat_count());
	srv.match_stats = {
		rounds_played: 0,
		team_dmg_dealt: [0, 0],
		busts_by_seat: array_create(_sc, 0),
		max_stake_won: 0,
		max_stake_nick: ""
	};
}

function server_start_fresh_match() {
	if (srv.mode_id == MODE_ROGUELIKE) { rg_start_table(srv.seat_count, srv.rg_base_ante, 8, srv.boss_id, false); return; }
	if (srv.mode_id == MODE_COUNTING) srv.seat_count = 4;
	var _sc = server_get_seat_count();
	srv.start_hp = (srv.start_variant == START_VAR_HP_STAKE) ? TEAM_START_HP_STAKE : TEAM_START_HP;
	srv.team_hp = [srv.start_hp, srv.start_hp];
	srv.round_number = 0;
	srv.winner_team = -1;
	srv.log_history = [];
	for (var _s = 0; _s < _sc; _s++) {
		srv.seats[_s].hand = [];
		srv.seats[_s].ready_next = false;
		srv.seats[_s].eliminated = false;
	}
	srv.table_plays = [];
	if (srv.mode_id == MODE_ROGUELIKE) {
		server_init_roguelike_decks(srv.boss_id);
	} else {
		srv.draw_pile = deck_build_classic_2v2();
		deck_shuffle_array(srv.draw_pile);
		srv.discard_pile = [];
		srv.deck_reshuffle_count = 0;
	}
	server_reset_match_stats();
	server_start_round();
}

function server_draw_one_card() {
	if (array_length(srv.draw_pile) == 0) {
		if (array_length(srv.discard_pile) > 0) {
			for (var _i = 0; _i < array_length(srv.discard_pile); _i++) {
				array_push(srv.draw_pile, srv.discard_pile[_i]);
			}
			srv.discard_pile = [];
			deck_shuffle_array(srv.draw_pile);
			srv.deck_reshuffle_count++;
			server_push_log("DECK RESHUFFLED!");
		} else {
			return undefined;
		}
	}
	var _card = srv.draw_pile[0];
	array_delete(srv.draw_pile, 0, 1);
	return _card;
}

function server_init_match(_host_nick) {
	var _clean_nick = string_trim(_host_nick);
	if (_clean_nick == "") _clean_nick = "Host";

	srv = {
		phase: PHASE_LOBBY,
		mode_id: MODE_COUNTING,
		seat_count: 4,
		start_variant: START_VAR_HP_STAKE,
		start_hp: TEAM_START_HP_STAKE,
		hp_stake: 0,
		turn_timer_sec: 0,
		timer_sec_rem: 0,
		timer_last_sent_sec: -1,
		match_paused: false,
		pause_reason: "",
		host_seat: 0,
		round_number: 0,
		round_starter: 0,
		play_starter: -1,
		forced_plays_left: 1,
		bot_delay_sec: 0.5,
		mod_id: MOD_HOT_START,
		team_hp: [TEAM_START_HP_STAKE, TEAM_START_HP_STAKE],
		seats: [],
		draw_pile: [],
		discard_pile: [],
		deck_reshuffle_count: 0,
		table_plays: [],
		active_seat: 0,
		current_bid: -1,
		bid_winner: -1,
		bid_passed: array_create(4, false),
		round_limit: LIMIT_MAX,
		last_reveal: undefined,
		winner_team: -1,
		log_msg: "Waiting for 4 players in lobby...",
		log_history: ["Waiting for 4 players in lobby..."],
		match_stats: undefined
	};

	for (var _s = 0; _s < srv.seat_count; _s++) {
		array_push(srv.seats, server_make_seat());
	}

	srv.seats[0].connected = true;
	srv.seats[0].sock_id = -1;
	srv.seats[0].is_host_seat = true;
	srv.seats[0].nick = _clean_nick;
	server_reset_match_stats();
	server_init_roguelike_fields();
}

function server_reset_turn_timer() {
	if (srv.turn_timer_sec > 0) {
		srv.timer_sec_rem = srv.turn_timer_sec;
		srv.timer_last_sent_sec = ceil(srv.timer_sec_rem);
	} else {
		srv.timer_sec_rem = 0;
		srv.timer_last_sent_sec = -1;
	}
}

function server_start_round() {
	if (srv.mode_id == MODE_ROGUELIKE) { rg_start_round(); return; }
	var _sc = server_get_seat_count();
	srv.round_number++;
	if (srv.round_number == 1) {
		srv.round_starter = (!srv.seats[0].eliminated) ? 0 : server_next_alive_seat(0, 1);
	} else {
		srv.round_starter = server_next_alive_seat(srv.round_starter, 1);
	}
	if (srv.round_starter < 0) srv.round_starter = 0;
	srv.play_starter = -1;
	srv.mod_id = modifier_roll_random();
	var _mdef = modifier_get(srv.mod_id);
	var _max_lim = modifier_get_max_limit(srv.mod_id);

	if (srv.round_number > 1) {
		for (var _s = 0; _s < _sc; _s++) {
			var _h = srv.seats[_s].hand;
			for (var _hi = 0; _hi < array_length(_h); _hi++) {
				server_discard_card_for_seat(_s, _h[_hi]);
			}
			srv.seats[_s].hand = [];
		}
		for (var _ti = 0; _ti < array_length(srv.table_plays); _ti++) {
			server_discard_card_for_seat(srv.table_plays[_ti].seat, srv.table_plays[_ti].card);
		}
		srv.table_plays = [];
	}

	var _deal_cnt = (srv.mode_id == MODE_ROGUELIKE) ? RG_HAND_SIZE : _mdef.start_hand_size;
	for (var _s = 0; _s < _sc; _s++) {
		srv.seats[_s].hand = [];
		if (srv.seats[_s].eliminated) {
			srv.seats[_s].ready_next = true;
			continue;
		}
		srv.seats[_s].ready_next = false;
		for (var _ci = 0; _ci < _deal_cnt; _ci++) {
			var _dc = server_draw_card_for_seat(_s);
			if (_dc != undefined) {
				array_push(srv.seats[_s].hand, _dc);
			}
		}
	}

	srv.table_plays = [];
	srv.hp_stake = 0;
	srv.forced_plays_left = 1;
	srv.bid_passed = array_create(_sc, false);
	for (var _s = 0; _s < _sc; _s++) {
		if (srv.seats[_s].eliminated) srv.bid_passed[_s] = true;
	}
	srv.round_limit = _max_lim;
	srv.last_reveal = undefined;

	if (srv.start_variant == START_VAR_ROTATING_CAPTAIN) {
		srv.bid_winner = srv.round_starter;
		srv.current_bid = 0;
		srv.hp_stake = 0;
		srv.active_seat = srv.bid_winner;
		srv.phase = PHASE_SET_LIMIT;
		server_push_log("Round " + string(srv.round_number) + " (" + _mdef.name + ") - Captain: " + srv.seats[srv.bid_winner].nick + " (limit & starter).");
	} else {
		srv.bid_winner = -1;
		srv.current_bid = 0;
		srv.active_seat = srv.round_starter;
		srv.phase = PHASE_BIDDING;
		server_push_log("Round " + string(srv.round_number) + " (" + _mdef.name + ") - HP Stake bidding. Starts: " + srv.seats[srv.round_starter].nick + ".");
	}
	server_reset_turn_timer();
}

function server_enter_set_limit() {
	srv.hp_stake = max(0, srv.current_bid);
	srv.active_seat = srv.bid_winner;
	srv.phase = PHASE_SET_LIMIT;
	server_push_log(srv.seats[srv.bid_winner].nick + " won stake +" + string(srv.hp_stake) + " HP. Setting limit & starter.");
	server_reset_turn_timer();
}

function server_advance_bidding_turn() {
	var _sc = server_get_seat_count();
	var _alive_count = 0;
	var _last_alive = -1;
	for (var _s = 0; _s < _sc; _s++) {
		if (!srv.seats[_s].eliminated && !srv.bid_passed[_s]) {
			_alive_count++;
			_last_alive = _s;
		}
	}

	if (_alive_count == 0) {
		if (srv.bid_winner < 0) {
			srv.bid_winner = srv.round_starter;
			srv.current_bid = 0;
		}
		server_enter_set_limit();
		return;
	}
	var _max_stake = server_get_max_stake();
	if ((_alive_count == 1 && srv.bid_winner == _last_alive) || (srv.bid_winner >= 0 && srv.current_bid >= _max_stake)) {
		server_enter_set_limit();
		return;
	}

	for (var _step = 1; _step <= _sc; _step++) {
		var _cand = (srv.active_seat + _step) mod _sc;
		if (!srv.seats[_cand].eliminated && !srv.bid_passed[_cand]) {
			srv.active_seat = _cand;
			break;
		}
	}
	server_reset_turn_timer();
}

function server_finish_round(_excess, _losing_team, _culprit_seat, _reason_text, _is_empty_deck = false) {
	var _bidding_team = seat_get_team(srv.bid_winner);
	var _dmg = calc_round_damage(_excess, srv.mod_id, srv.hp_stake, _is_empty_deck);
	var _eval = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, server_get_active_hooks());

	srv.team_hp[_losing_team] = max(0, srv.team_hp[_losing_team] - _dmg.total_dmg);

	if (!variable_struct_exists(srv, "match_stats")) server_reset_match_stats();
	srv.match_stats.rounds_played++;
	var _atk_team = 1 - _losing_team;
	if (_atk_team >= 0 && _atk_team <= 1) {
		srv.match_stats.team_dmg_dealt[_atk_team] += _dmg.total_dmg;
	}
	if (_culprit_seat >= 0 && _culprit_seat < array_length(srv.match_stats.busts_by_seat) && _reason_text == "LIMIT EXCEEDED!") {
		srv.match_stats.busts_by_seat[_culprit_seat]++;
	}
	if (srv.hp_stake > srv.match_stats.max_stake_won && srv.bid_winner >= 0) {
		srv.match_stats.max_stake_won = srv.hp_stake;
		srv.match_stats.max_stake_nick = srv.seats[srv.bid_winner].nick;
	}

	var _reveal_plays = [];
	for (var _i = 0; _i < array_length(srv.table_plays); _i++) {
		var _tp = srv.table_plays[_i];
		array_push(_reveal_plays, {
			seat: _tp.seat,
			nick: srv.seats[_tp.seat].nick,
			card: _tp.card,
			rolled_weight: _tp.rolled_weight,
			is_topdeck: _tp.is_topdeck,
			undone: _eval.undone_flags[_i],
			suppressed: _eval.suppressed_flags[_i]
		});
	}

	srv.last_reveal = {
		reason: _reason_text,
		final_bank: _eval.bank,
		round_limit: srv.round_limit,
		effective_limit: _eval.effective_limit,
		excess: _excess,
		losing_team: _losing_team,
		culprit_seat: _culprit_seat,
		culprit_nick: srv.seats[_culprit_seat].nick,
		bidding_team: _bidding_team,
		bid_winner_nick: srv.seats[srv.bid_winner].nick,
		base_dmg: _dmg.base_dmg,
		mod_pen: _dmg.mod_pen,
		stake_pen: _dmg.stake_pen,
		total_dmg: _dmg.total_dmg,
		plays: _reveal_plays
	};

	var _sc = server_get_seat_count();
	for (var _s = 0; _s < _sc; _s++) {
		srv.seats[_s].ready_next = (srv.seats[_s].is_bot || srv.seats[_s].eliminated);
	}

	if (srv.team_hp[0] <= 0 || srv.team_hp[1] <= 0) {
		srv.phase = PHASE_GAME_OVER;
		srv.winner_team = (srv.team_hp[0] > 0) ? 0 : 1;
		server_push_log("MATCH OVER! " + team_get_name(srv.winner_team) + " wins!");
	} else {
		srv.phase = PHASE_REVEAL;
		server_push_log(_reason_text + " -" + string(_dmg.total_dmg) + " HP (" + team_get_name(_losing_team) + ")");
	}
	server_reset_turn_timer();
}

function server_play_card_internal(_seat, _card, _is_topdeck) {
	if (srv.mode_id == MODE_ROGUELIKE) { rg_play_card_internal(_seat, _card, _is_topdeck); return; }
	var _hooks = server_get_active_hooks();
	var _prev_eval = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, _hooks);
	var _emp_now = _prev_eval.emp_active;
	var _roll = 0;
	if (_card.card_type == CARD_SURGE) {
		_roll = _emp_now ? 0 : choose(SURGE_LO, SURGE_HI);
	}

	array_push(srv.table_plays, {
		seat: _seat,
		card: _card,
		is_topdeck: _is_topdeck,
		rolled_weight: _roll
	});

	var _eval = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, _hooks);
	if (_eval.bank > _eval.effective_limit) {
		var _excess = _eval.bank - _eval.effective_limit;
		var _losing_team = seat_get_team(_seat);
		server_finish_round(_excess, _losing_team, _seat, "LIMIT EXCEEDED!");
		return;
	}

	var _eff_w = card_get_effective_weight(_card, srv.mod_id, _roll);
	var _wstr = (_eff_w > 0) ? ("+" + string(_eff_w)) : string(_eff_w);
	var _clbl = "";
	if (_card.card_type == CARD_NORMAL && _card.weight == 0 && modifier_get(srv.mod_id).zero_override < 0) {
		_clbl = "Zero (+2L)";
	} else if (_card.card_type == CARD_NORMAL) {
		_clbl = _wstr;
	} else {
		_clbl = card_get_title(_card.card_type) + " (" + _wstr + ")";
	}
	var _top_tag = _is_topdeck ? " [TOP]" : "";

	var _next_s = server_next_alive_seat(_seat, _eval.turn_dir);
	if (_next_s < 0) _next_s = _seat;

	if (_card.card_type == CARD_SKIP && !_emp_now) {
		srv.active_seat = _next_s;
		srv.forced_plays_left = 2;
		server_push_log(srv.seats[_seat].nick + ": Force x2 -> " + srv.seats[srv.active_seat].nick);
	} else if (srv.forced_plays_left > 1) {
		srv.forced_plays_left--;
		srv.active_seat = _seat;
		server_push_log(srv.seats[_seat].nick + ": " + _clbl + _top_tag + " (1/2)");
	} else {
		srv.active_seat = _next_s;
		srv.forced_plays_left = 1;
		server_push_log(srv.seats[_seat].nick + ": " + _clbl + _top_tag);
	}
	server_reset_turn_timer();
}

function server_handle_action(_seat, _act) {
	var _sc = server_get_seat_count();
	if (_seat < 0 || _seat >= _sc || !is_struct(_act) || !variable_struct_exists(_act, "kind")) return;
	var _kind = _act.kind;
	var _is_host_sender = (_seat == srv.host_seat);

	if (_kind == "FORCE_LOBBY" && _is_host_sender) {
		if (srv.mode_id == MODE_COUNTING) srv.seat_count = 4;
		srv.phase = PHASE_LOBBY;
		srv.match_paused = false;
		srv.pause_reason = "";
		srv.start_hp = (srv.start_variant == START_VAR_HP_STAKE) ? TEAM_START_HP_STAKE : TEAM_START_HP;
		srv.team_hp = [srv.start_hp, srv.start_hp];
		srv.round_number = 0;
		srv.hp_stake = 0;
		srv.draw_pile = [];
		srv.discard_pile = [];
		srv.table_plays = [];
		srv.deck_reshuffle_count = 0;
		srv.last_reveal = undefined;
		srv.log_history = [];
		server_reset_turn_timer();
		server_reset_match_stats();
		server_init_roguelike_fields();
		for (var _s = 0; _s < array_length(srv.seats); _s++) {
			if (!srv.seats[_s].connected) {
				srv.seats[_s].sock_id = -1;
				srv.seats[_s].nick = "";
			}
			srv.seats[_s].hand = [];
			srv.seats[_s].ready_next = false;
			srv.seats[_s].eliminated = false;
		}
		server_push_log("Host returned to lobby.");
		server_broadcast_state();
		return;
	}

	if (srv.match_paused) return;
	if (srv.mode_id == MODE_ROGUELIKE) { rg_handle_action(_seat, _act); return; }

	if (srv.phase == PHASE_LOBBY) {
		if (_kind == "SWAP_SEAT") {
			var _tseat = _act.target_seat;
			if (_tseat >= 0 && _tseat < _sc && !srv.seats[_tseat].connected && _tseat != _seat) {
				var _moving = srv.seats[_seat];
				srv.seats[_seat] = server_make_seat();
				srv.seats[_tseat] = _moving;
				if (_moving.is_host_seat) srv.host_seat = _tseat;
				srv.log_msg = _moving.nick + " moved to Seat " + string(_tseat + 1);
				server_broadcast_state();
			}
			return;
		}
		if (_kind == "SET_CONFIG" && _is_host_sender) {
			if (variable_struct_exists(_act, "mode_id") && is_numeric(_act.mode_id) && !is_bool(_act.mode_id)) {
				srv.mode_id = clamp(floor(_act.mode_id), 0, MODE_COUNT - 1);
				if (srv.mode_id == MODE_COUNTING) srv.seat_count = 4;
			}
			if (variable_struct_exists(_act, "start_variant") && is_numeric(_act.start_variant) && !is_bool(_act.start_variant)) {
				srv.start_variant = clamp(floor(_act.start_variant), 0, START_VAR_COUNT - 1);
				srv.start_hp = (srv.start_variant == START_VAR_HP_STAKE) ? TEAM_START_HP_STAKE : TEAM_START_HP;
				srv.team_hp = [srv.start_hp, srv.start_hp];
			}
			if (variable_struct_exists(_act, "turn_timer_sec") && is_numeric(_act.turn_timer_sec) && !is_bool(_act.turn_timer_sec)) {
				var _t = floor(_act.turn_timer_sec);
				if (_t == 0 || _t == 5 || _t == 10) srv.turn_timer_sec = _t;
			}
			server_broadcast_state();
			return;
		}
		if (_kind == "ADD_BOT" && _is_host_sender) {
			if (!variable_struct_exists(_act, "target_seat") || !is_numeric(_act.target_seat) || is_bool(_act.target_seat)) return;
			var _tseat_b = floor(_act.target_seat);
			if (_tseat_b >= 0 && _tseat_b < _sc && !srv.seats[_tseat_b].connected) {
				var _default_style = (_sc == 4 && _tseat_b == ((srv.host_seat + 2) mod 4)) ? "tactical" : "safe";
				var _bstyle = (variable_struct_exists(_act, "bot_style") && (_act.bot_style == "tactical" || _act.bot_style == "safe")) ? _act.bot_style : _default_style;
				var _base_bnick = (_bstyle == "tactical") ? "Bot_Tactical" : "Bot_Safe";
				var _bnick = server_make_unique_nick(_base_bnick);
				srv.seats[_tseat_b] = server_make_seat(true, -1, false, true, _bstyle, _bnick);
				srv.log_msg = "Added " + _bnick + " to Seat " + string(_tseat_b + 1) + ".";
				server_broadcast_state();
			}
			return;
		}
		if (_kind == "REMOVE_BOT" && _is_host_sender) {
			if (!variable_struct_exists(_act, "target_seat") || !is_numeric(_act.target_seat) || is_bool(_act.target_seat)) return;
			var _tseat_r = floor(_act.target_seat);
			if (_tseat_r >= 0 && _tseat_r < _sc && srv.seats[_tseat_r].connected && srv.seats[_tseat_r].is_bot) {
				var _old_bnick = srv.seats[_tseat_r].nick;
				srv.seats[_tseat_r] = server_make_seat();
				srv.log_msg = "Removed bot " + _old_bnick + " from Seat " + string(_tseat_r + 1) + ".";
				server_broadcast_state();
			}
			return;
		}
		if (_kind == "CYCLE_BOT_STYLE" && _is_host_sender) {
			if (!variable_struct_exists(_act, "target_seat") || !is_numeric(_act.target_seat) || is_bool(_act.target_seat)) return;
			var _tseat_c = floor(_act.target_seat);
			if (_tseat_c >= 0 && _tseat_c < _sc && srv.seats[_tseat_c].connected && srv.seats[_tseat_c].is_bot) {
				var _new_style = (srv.seats[_tseat_c].bot_style == "tactical") ? "safe" : "tactical";
				srv.seats[_tseat_c].bot_style = _new_style;
				srv.seats[_tseat_c].nick = "";
				var _new_bnick = server_make_unique_nick((_new_style == "tactical") ? "Bot_Tactical" : "Bot_Safe");
				srv.seats[_tseat_c].nick = _new_bnick;
				srv.log_msg = "Seat " + string(_tseat_c + 1) + ": switched bot to " + _new_bnick + ".";
				server_broadcast_state();
			}
			return;
		}
		if (_kind == "TOGGLE_SOLO_BOTS" && _is_host_sender) {
			var _bot_cnt_s = 0;
			var _conn_cnt_s = 0;
			for (var _s = 0; _s < _sc; _s++) {
				if (srv.seats[_s].connected) {
					_conn_cnt_s++;
					if (srv.seats[_s].is_bot) _bot_cnt_s++;
				}
			}
			if (_bot_cnt_s > 0) {
				for (var _s = 0; _s < _sc; _s++) {
					if (srv.seats[_s].is_bot) {
						srv.seats[_s] = server_make_seat();
					}
				}
				srv.log_msg = "Removed all bots from lobby.";
				server_broadcast_state();
			} else if (_conn_cnt_s < _sc) {
				var _ps_s = (_sc == 4) ? ((srv.host_seat + 2) mod 4) : -1;
				for (var _s = 0; _s < _sc; _s++) {
					if (!srv.seats[_s].connected) {
						var _fill_style = (_s == _ps_s) ? "tactical" : "safe";
						var _fill_nick = server_make_unique_nick((_fill_style == "tactical") ? "Bot_Tactical" : "Bot_Safe");
						srv.seats[_s] = server_make_seat(true, -1, false, true, _fill_style, _fill_nick);
					}
				}
				srv.log_msg = "Filled open seats with bots.";
				server_broadcast_state();
			}
			return;
		}
		if (_kind == "START_MATCH" && _is_host_sender) {
			if (server_count_connected() == _sc) {
				server_start_fresh_match();
				server_broadcast_state();
			}
			return;
		}
		return;
	}

	if (srv.phase == PHASE_BIDDING) {
		if (_seat != srv.active_seat || srv.seats[_seat].eliminated) return;
		if (_kind == "BID_RAISE") {
			if (!variable_struct_exists(_act, "amount") || !is_numeric(_act.amount) || is_bool(_act.amount)) return;
			var _amt = floor(_act.amount);
			var _max_stake = server_get_max_stake();
			if (_amt > srv.current_bid && _amt >= 1 && _amt <= _max_stake) {
				srv.current_bid = _amt;
				srv.bid_winner = _seat;
				server_push_log(srv.seats[_seat].nick + " raises stake to +" + string(_amt) + " HP.");
				server_advance_bidding_turn();
				server_broadcast_state();
			}
		} else if (_kind == "BID_PASS") {
			srv.bid_passed[_seat] = true;
			server_push_log(srv.seats[_seat].nick + " passes.");
			server_advance_bidding_turn();
			server_broadcast_state();
		}
		return;
	}

	if (srv.phase == PHASE_SET_LIMIT) {
		if (_seat != srv.bid_winner || srv.seats[_seat].eliminated) return;
		if (_kind == "SET_LIMIT") {
			var _min_lim = modifier_get_min_limit(srv.mod_id);
			var _max_lim = modifier_get_max_limit(srv.mod_id);
			if (!variable_struct_exists(_act, "limit") || !is_numeric(_act.limit) || is_bool(_act.limit)) return;
			var _lim = clamp(floor(_act.limit), _min_lim, _max_lim);
			var _choice = 0;
			if (variable_struct_exists(_act, "starter_choice") && is_numeric(_act.starter_choice) && !is_bool(_act.starter_choice)) {
				_choice = (floor(_act.starter_choice) == 1) ? 1 : 0;
			}
			srv.round_limit = _lim;
			var _next_after_bidder = server_next_alive_seat(srv.bid_winner, 1);
			if (_next_after_bidder < 0) _next_after_bidder = srv.bid_winner;
			srv.play_starter = (_choice == 1) ? _next_after_bidder : srv.bid_winner;
			srv.active_seat = srv.play_starter;
			srv.phase = PHASE_PLAY;
			srv.log_msg = "Round limit: " + string(_lim) + " pts. Starter: " + srv.seats[srv.play_starter].nick + ".";
			server_reset_turn_timer();
			server_broadcast_state();
		}
		return;
	}

	if (srv.phase == PHASE_PLAY) {
		if (_seat != srv.active_seat || srv.seats[_seat].eliminated) return;
		if (_kind == "PLAY_CARD") {
			var _hand = srv.seats[_seat].hand;
			if (array_length(_hand) > 0) {
				var _uid = _act.card_uid;
				for (var _i = 0; _i < array_length(_hand); _i++) {
					if (_hand[_i].uid == _uid) {
						var _c = _hand[_i];
						array_delete(_hand, _i, 1);
						server_play_card_internal(_seat, _c, false);
						if (srv.mode_id == MODE_ROGUELIKE && srv.phase == PHASE_PLAY) server_refill_hand_draw_to_4(_seat);
						server_broadcast_state();
						return;
					}
				}
			}
		} else if (_kind == "TOPDECK") {
			if (array_length(srv.seats[_seat].hand) == 0) {
				var _top_c = server_draw_card_for_seat(_seat);
				if (_top_c != undefined) {
					server_play_card_internal(_seat, _top_c, true);
					server_broadcast_state();
				} else {
					server_finish_round(0, seat_get_team(_seat), _seat, "EMPTY DECK!", true);
					server_broadcast_state();
				}
			}
		}
		return;
	}

	if (srv.phase == PHASE_REVEAL) {
		if (_kind == "READY_NEXT_ROUND") {
			if (!srv.seats[_seat].eliminated) srv.seats[_seat].ready_next = true;
			var _all_r = true;
			for (var _s = 0; _s < _sc; _s++) {
				if (!srv.seats[_s].eliminated && !srv.seats[_s].ready_next) { _all_r = false; break; }
			}
			if (_all_r) {
				server_start_round();
			}
			server_broadcast_state();
		} else if (_kind == "FORCE_NEXT_ROUND" && _is_host_sender) {
			server_start_round();
			server_broadcast_state();
		}
		return;
	}

	if (srv.phase == PHASE_GAME_OVER) {
		if (_kind == "REMATCH_READY") {
			if (!srv.seats[_seat].eliminated) srv.seats[_seat].ready_next = true;
			var _all_rm = true;
			for (var _s = 0; _s < _sc; _s++) {
				if (!srv.seats[_s].eliminated && !srv.seats[_s].ready_next) { _all_rm = false; break; }
			}
			if (_all_rm) {
				server_start_fresh_match();
				server_push_log("REMATCH! New match started.");
			}
			server_broadcast_state();
		} else if (_kind == "FORCE_REMATCH" && _is_host_sender) {
			server_start_fresh_match();
			server_push_log("Host started an immediate rematch!");
			server_broadcast_state();
		}
		return;
	}
}

function server_tick_timer() {
	if (!is_host || srv.match_paused || srv.turn_timer_sec <= 0) return;
	if (srv.phase != PHASE_BIDDING && srv.phase != PHASE_SET_LIMIT && srv.phase != PHASE_PLAY) return;

	var _dt = min(delta_time / 1000000, 0.1);
	if (srv.timer_sec_rem > 0) {
		srv.timer_sec_rem = max(0, srv.timer_sec_rem - _dt);
		if (srv.timer_sec_rem > 0) {
			var _sec = ceil(srv.timer_sec_rem);
			if (_sec != srv.timer_last_sent_sec) {
				srv.timer_last_sent_sec = _sec;
				if (srv.host_seat >= 0 && srv.seats[srv.host_seat].connected) {
					client_apply_timer(_sec);
				}
				var _sc = server_get_seat_count();
				for (var _s = 0; _s < _sc; _s++) {
					var _st = srv.seats[_s];
					if (!_st.is_host_seat && !_st.is_bot && _st.connected && _st.sock_id >= 0) {
						net_send_packet(_st.sock_id, { pkt_type: PKT_TIMER, timer_sec_left: _sec });
					}
				}
			}
			return;
		}
	}

	switch (srv.phase) {
		case PHASE_BIDDING:
			server_handle_action(srv.active_seat, { kind: "BID_PASS" });
			break;
		case PHASE_SET_LIMIT:
			var _def_lim = clamp(14, modifier_get_min_limit(srv.mod_id), modifier_get_max_limit(srv.mod_id));
			server_handle_action(srv.bid_winner, { kind: "SET_LIMIT", limit: _def_lim, starter_choice: 0 });
			break;
		case PHASE_PLAY:
			var _ahand = srv.seats[srv.active_seat].hand;
			if (array_length(_ahand) > 0) {
				server_handle_action(srv.active_seat, { kind: "PLAY_CARD", card_uid: _ahand[0].uid });
			} else {
				server_handle_action(srv.active_seat, { kind: "TOPDECK" });
			}
			break;
	}
}
