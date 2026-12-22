/// @description Authoritative Host server state machine (v2.5 Classic 2v2 — Counting only, no trade, fair stake cap, 5s/10s timers)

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
	srv.match_stats = {
		rounds_played: 0,
		team_dmg_dealt: [0, 0],
		busts_by_seat: [0, 0, 0, 0],
		max_stake_won: 0,
		max_stake_nick: ""
	};
}

function server_start_fresh_match() {
	srv.start_hp = (srv.start_variant == START_VAR_HP_STAKE) ? TEAM_START_HP_STAKE : TEAM_START_HP;
	srv.team_hp = [srv.start_hp, srv.start_hp];
	srv.round_number = 0;
	srv.winner_team = -1;
	srv.log_history = [];
	for (var _s = 0; _s < 4; _s++) {
		srv.seats[_s].hand = [];
		srv.seats[_s].ready_next = false;
	}
	srv.table_plays = [];
	srv.draw_pile = deck_build_classic_2v2();
	deck_shuffle_array(srv.draw_pile);
	srv.discard_pile = [];
	srv.deck_reshuffle_count = 0;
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
			server_push_log("PRZETASOWANIE TALII!");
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
		bid_passed: [false, false, false, false],
		round_limit: LIMIT_MAX,
		last_reveal: undefined,
		winner_team: -1,
		log_msg: "Oczekiwanie na 4 graczy w lobby...",
		log_history: ["Oczekiwanie na 4 graczy w lobby..."],
		match_stats: {
			rounds_played: 0,
			team_dmg_dealt: [0, 0],
			busts_by_seat: [0, 0, 0, 0],
			max_stake_won: 0,
			max_stake_nick: ""
		}
	};

	for (var _s = 0; _s < 4; _s++) {
		array_push(srv.seats, {
			connected: false,
			sock_id: -1,
			is_host_seat: false,
			is_bot: false,
			bot_style: "",
			nick: "",
			hand: [],
			ready_next: false
		});
	}

	srv.seats[0].connected = true;
	srv.seats[0].sock_id = -1;
	srv.seats[0].is_host_seat = true;
	srv.seats[0].nick = _clean_nick;
}

function server_count_connected() {
	var _cnt = 0;
	for (var _s = 0; _s < 4; _s++) {
		if (srv.seats[_s].connected) _cnt++;
	}
	return _cnt;
}

function server_find_seat_by_socket(_sock_id) {
	for (var _s = 0; _s < 4; _s++) {
		if (srv.seats[_s].connected && !srv.seats[_s].is_host_seat && !srv.seats[_s].is_bot && srv.seats[_s].sock_id == _sock_id) {
			return _s;
		}
	}
	return -1;
}

function server_make_unique_nick(_base_nick) {
	var _clean = string_trim(_base_nick);
	if (_clean == "") _clean = "Gracz";
	var _candidate = _clean;
	var _suffix = 2;
	while (true) {
		var _exists = false;
		for (var _s = 0; _s < 4; _s++) {
			if (srv.seats[_s].nick != "" && string_lower(srv.seats[_s].nick) == string_lower(_candidate)) {
				_exists = true;
				break;
			}
		}
		if (!_exists) return _candidate;
		_candidate = _clean + "_" + string(_suffix);
		_suffix++;
	}
}

function server_handle_network_packet(_sock_id, _pkt) {
	if (!is_struct(_pkt) || !variable_struct_exists(_pkt, "pkt_type")) return;

	if (_pkt.pkt_type == PKT_HELLO) {
		for (var _p = array_length(net_pending_sockets) - 1; _p >= 0; _p--) {
			if (net_pending_sockets[_p] == _sock_id) {
				array_delete(net_pending_sockets, _p, 1);
			}
		}

		if (!variable_struct_exists(_pkt, "protocol_version") || !is_numeric(_pkt.protocol_version) || is_bool(_pkt.protocol_version) || _pkt.protocol_version != PROTOCOL_VERSION) {
			net_send_packet(_sock_id, {
				pkt_type: PKT_REJECT,
				reason: "Niezgodna wersja gry (wymagany protokol v" + string(PROTOCOL_VERSION) + "). Zaktualizuj gre."
			});
			return;
		}

		var _nick_in = variable_struct_exists(_pkt, "nick") ? string_trim(string(_pkt.nick)) : "Gracz";
		if (_nick_in == "") _nick_in = "Gracz";

		if (srv.phase == PHASE_LOBBY) {
			var _free_seat = -1;
			for (var _s = 0; _s < 4; _s++) {
				if (!srv.seats[_s].connected) {
					_free_seat = _s;
					break;
				}
			}
			if (_free_seat < 0) {
				net_send_packet(_sock_id, { pkt_type: PKT_REJECT, reason: "Lobby jest juz pelne (4/4)." });
				return;
			}
			var _uniq = server_make_unique_nick(_nick_in);
			srv.seats[_free_seat].connected = true;
			srv.seats[_free_seat].sock_id = _sock_id;
			srv.seats[_free_seat].is_host_seat = false;
			srv.seats[_free_seat].is_bot = false;
			srv.seats[_free_seat].bot_style = "";
			srv.seats[_free_seat].nick = _uniq;
			srv.log_msg = _uniq + " dolaczyl do lobby.";
			net_send_packet(_sock_id, { pkt_type: PKT_WELCOME, seat: _free_seat, nick: _uniq, reconnected: false });
			server_broadcast_state();
			return;
		} else {
			var _re_seat = -1;
			for (var _s = 0; _s < 4; _s++) {
				if (!srv.seats[_s].connected && !srv.seats[_s].is_bot && string_lower(srv.seats[_s].nick) == string_lower(_nick_in)) {
					_re_seat = _s;
					break;
				}
			}
			if (_re_seat < 0) {
				net_send_packet(_sock_id, { pkt_type: PKT_REJECT, reason: "Mecz w trakcie - brak rozlaczonego slotu dla nicku " + _nick_in });
				return;
			}
			srv.seats[_re_seat].connected = true;
			srv.seats[_re_seat].sock_id = _sock_id;
			srv.seats[_re_seat].is_host_seat = false;
			if (server_count_connected() == 4) {
				srv.match_paused = false;
				srv.pause_reason = "";
				srv.log_msg = srv.seats[_re_seat].nick + " wrocil! Mecz wznowiony.";
			} else {
				srv.pause_reason = "Oczekiwanie na pozostalych rozlaczonych graczy...";
			}
			net_send_packet(_sock_id, { pkt_type: PKT_WELCOME, seat: _re_seat, nick: srv.seats[_re_seat].nick, reconnected: true });
			server_broadcast_state();
			return;
		}
	}

	if (_pkt.pkt_type == PKT_ACTION) {
		var _seat = server_find_seat_by_socket(_sock_id);
		if (_seat >= 0 && variable_struct_exists(_pkt, "action")) {
			server_handle_action(_seat, _pkt.action);
		}
	}
}

function server_on_socket_disconnect(_sock_id) {
	var _seat = server_find_seat_by_socket(_sock_id);
	if (_seat < 0) return;

	if (srv.phase == PHASE_LOBBY) {
		var _old_nick = srv.seats[_seat].nick;
		srv.seats[_seat].connected = false;
		srv.seats[_seat].sock_id = -1;
		srv.seats[_seat].nick = "";
		srv.log_msg = _old_nick + " opuscil lobby.";
	} else {
		srv.seats[_seat].connected = false;
		srv.seats[_seat].sock_id = -2;
		srv.match_paused = true;
		srv.pause_reason = "Gracz " + srv.seats[_seat].nick + " rozlaczyl sie. Mecz wstrzymany - oczekiwanie na Reconnect.";
		srv.log_msg = "PAUZA: rozlaczono " + srv.seats[_seat].nick;
	}
	server_broadcast_state();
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
	srv.round_number++;
	srv.round_starter = (srv.round_number - 1) mod 4;
	srv.play_starter = -1;
	srv.mod_id = modifier_roll_random();
	var _mdef = modifier_get(srv.mod_id);
	var _max_lim = modifier_get_max_limit(srv.mod_id);

	if (srv.round_number > 1) {
		for (var _s = 0; _s < 4; _s++) {
			var _h = srv.seats[_s].hand;
			for (var _hi = 0; _hi < array_length(_h); _hi++) {
				array_push(srv.discard_pile, _h[_hi]);
			}
			srv.seats[_s].hand = [];
		}
		for (var _ti = 0; _ti < array_length(srv.table_plays); _ti++) {
			array_push(srv.discard_pile, srv.table_plays[_ti].card);
		}
		srv.table_plays = [];
	}

	for (var _s = 0; _s < 4; _s++) {
		srv.seats[_s].hand = [];
		srv.seats[_s].ready_next = false;
		for (var _ci = 0; _ci < _mdef.start_hand_size; _ci++) {
			var _dc = server_draw_one_card();
			if (_dc != undefined) {
				array_push(srv.seats[_s].hand, _dc);
			}
		}
	}

	srv.table_plays = [];
	srv.hp_stake = 0;
	srv.forced_plays_left = 1;
	srv.bid_passed = [false, false, false, false];
	srv.round_limit = _max_lim;
	srv.last_reveal = undefined;

	if (srv.start_variant == START_VAR_ROTATING_CAPTAIN) {
		srv.bid_winner = srv.round_starter;
		srv.current_bid = 0;
		srv.hp_stake = 0;
		srv.active_seat = srv.bid_winner;
		srv.phase = PHASE_SET_LIMIT;
		server_push_log("Runda " + string(srv.round_number) + " (" + _mdef.name + ") - Kapitan: " + srv.seats[srv.bid_winner].nick + " (limit i starter).");
	} else {
		srv.bid_winner = -1;
		srv.current_bid = 0;
		srv.active_seat = srv.round_starter;
		srv.phase = PHASE_BIDDING;
		server_push_log("Runda " + string(srv.round_number) + " (" + _mdef.name + ") - Licytacja stawki HP. Zaczyna: " + srv.seats[srv.round_starter].nick + ".");
	}
	server_reset_turn_timer();
}

function server_enter_set_limit() {
	srv.hp_stake = max(0, srv.current_bid);
	srv.active_seat = srv.bid_winner;
	srv.phase = PHASE_SET_LIMIT;
	server_push_log(srv.seats[srv.bid_winner].nick + " wygral stawke +" + string(srv.hp_stake) + " HP. Wybor limitu i startera.");
	server_reset_turn_timer();
}

function server_advance_bidding_turn() {
	var _alive_count = 0;
	var _last_alive = -1;
	for (var _s = 0; _s < 4; _s++) {
		if (!srv.bid_passed[_s]) {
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

	for (var _step = 1; _step <= 4; _step++) {
		var _cand = (srv.active_seat + _step) mod 4;
		if (!srv.bid_passed[_cand]) {
			srv.active_seat = _cand;
			break;
		}
	}
	server_reset_turn_timer();
}

function server_finish_round(_excess, _losing_team, _culprit_seat, _reason_text, _is_empty_deck = false) {
	var _bidding_team = seat_get_team(srv.bid_winner);
	var _dmg = calc_round_damage(_excess, srv.mod_id, srv.hp_stake, _is_empty_deck);
	var _eval = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit);

	srv.team_hp[_losing_team] = max(0, srv.team_hp[_losing_team] - _dmg.total_dmg);

	if (!variable_struct_exists(srv, "match_stats")) server_reset_match_stats();
	srv.match_stats.rounds_played++;
	var _atk_team = 1 - _losing_team;
	if (_atk_team >= 0 && _atk_team <= 1) {
		srv.match_stats.team_dmg_dealt[_atk_team] += _dmg.total_dmg;
	}
	if (_culprit_seat >= 0 && _culprit_seat < 4 && _reason_text == "PRZEKROCZONO LIMIT!") {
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

	for (var _s = 0; _s < 4; _s++) {
		srv.seats[_s].ready_next = srv.seats[_s].is_bot;
	}

	if (srv.team_hp[0] <= 0 || srv.team_hp[1] <= 0) {
		srv.phase = PHASE_GAME_OVER;
		srv.winner_team = (srv.team_hp[0] > 0) ? 0 : 1;
		server_push_log("KONIEC MECZU! Wygrywa " + team_get_name(srv.winner_team) + "!");
	} else {
		srv.phase = PHASE_REVEAL;
		server_push_log(_reason_text + " -" + string(_dmg.total_dmg) + " HP (" + team_get_name(_losing_team) + ")");
	}
	server_reset_turn_timer();
}

function server_play_card_internal(_seat, _card, _is_topdeck) {
	var _prev_eval = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit);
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

	var _eval = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit);
	if (_eval.bank > _eval.effective_limit) {
		var _excess = _eval.bank - _eval.effective_limit;
		var _losing_team = seat_get_team(_seat);
		server_finish_round(_excess, _losing_team, _seat, "PRZEKROCZONO LIMIT!");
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

	if (_card.card_type == CARD_SKIP && !_emp_now) {
		srv.active_seat = (_seat + _eval.turn_dir + 8) mod 4;
		srv.forced_plays_left = 2;
		server_push_log(srv.seats[_seat].nick + ": Przymus x2 -> " + srv.seats[srv.active_seat].nick);
	} else if (srv.forced_plays_left > 1) {
		srv.forced_plays_left--;
		srv.active_seat = _seat;
		server_push_log(srv.seats[_seat].nick + ": " + _clbl + _top_tag + " (1/2)");
	} else {
		srv.active_seat = (_seat + _eval.turn_dir + 8) mod 4;
		srv.forced_plays_left = 1;
		server_push_log(srv.seats[_seat].nick + ": " + _clbl + _top_tag);
	}
	server_reset_turn_timer();
}

function server_handle_action(_seat, _act) {
	if (_seat < 0 || _seat >= 4 || !is_struct(_act) || !variable_struct_exists(_act, "kind")) return;
	var _kind = _act.kind;
	var _is_host_sender = (_seat == srv.host_seat);

	if (_kind == "FORCE_LOBBY" && _is_host_sender) {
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
		for (var _s = 0; _s < 4; _s++) {
			if (!srv.seats[_s].connected) {
				srv.seats[_s].sock_id = -1;
				srv.seats[_s].nick = "";
			}
			srv.seats[_s].hand = [];
			srv.seats[_s].ready_next = false;
		}
		server_push_log("Host wrocil do lobby.");
		server_broadcast_state();
		return;
	}

	if (srv.match_paused) return;

	if (srv.phase == PHASE_LOBBY) {
		if (_kind == "SWAP_SEAT") {
			var _tseat = _act.target_seat;
			if (_tseat >= 0 && _tseat < 4 && !srv.seats[_tseat].connected && _tseat != _seat) {
				var _moving = srv.seats[_seat];
				srv.seats[_seat] = {
					connected: false, sock_id: -1, is_host_seat: false, is_bot: false, bot_style: "", nick: "",
					hand: [], ready_next: false
				};
				srv.seats[_tseat] = _moving;
				if (_moving.is_host_seat) srv.host_seat = _tseat;
				srv.log_msg = _moving.nick + " przesiadl sie na Miejsce " + string(_tseat + 1);
				server_broadcast_state();
			}
			return;
		}
		if (_kind == "SET_CONFIG" && _is_host_sender) {
			if (variable_struct_exists(_act, "mode_id") && is_numeric(_act.mode_id) && !is_bool(_act.mode_id)) {
				srv.mode_id = clamp(floor(_act.mode_id), 0, MODE_COUNT - 1);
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
			if (_tseat_b >= 0 && _tseat_b < 4 && !srv.seats[_tseat_b].connected) {
				var _default_style = (_tseat_b == ((srv.host_seat + 2) mod 4)) ? "tactical" : "safe";
				var _bstyle = (variable_struct_exists(_act, "bot_style") && (_act.bot_style == "tactical" || _act.bot_style == "safe")) ? _act.bot_style : _default_style;
				var _base_bnick = (_bstyle == "tactical") ? "Bot_Tactical" : "Bot_Safe";
				var _bnick = server_make_unique_nick(_base_bnick);
				srv.seats[_tseat_b] = {
					connected: true, sock_id: -1, is_host_seat: false, is_bot: true, bot_style: _bstyle, nick: _bnick,
					hand: [], ready_next: false
				};
				srv.log_msg = "Dodano " + _bnick + " na Miejsce " + string(_tseat_b + 1) + ".";
				server_broadcast_state();
			}
			return;
		}
		if (_kind == "REMOVE_BOT" && _is_host_sender) {
			if (!variable_struct_exists(_act, "target_seat") || !is_numeric(_act.target_seat) || is_bool(_act.target_seat)) return;
			var _tseat_r = floor(_act.target_seat);
			if (_tseat_r >= 0 && _tseat_r < 4 && srv.seats[_tseat_r].connected && srv.seats[_tseat_r].is_bot) {
				var _old_bnick = srv.seats[_tseat_r].nick;
				srv.seats[_tseat_r] = {
					connected: false, sock_id: -1, is_host_seat: false, is_bot: false, bot_style: "", nick: "",
					hand: [], ready_next: false
				};
				srv.log_msg = "Usunieto bota " + _old_bnick + " z Miejsca " + string(_tseat_r + 1) + ".";
				server_broadcast_state();
			}
			return;
		}
		if (_kind == "CYCLE_BOT_STYLE" && _is_host_sender) {
			if (!variable_struct_exists(_act, "target_seat") || !is_numeric(_act.target_seat) || is_bool(_act.target_seat)) return;
			var _tseat_c = floor(_act.target_seat);
			if (_tseat_c >= 0 && _tseat_c < 4 && srv.seats[_tseat_c].connected && srv.seats[_tseat_c].is_bot) {
				var _new_style = (srv.seats[_tseat_c].bot_style == "tactical") ? "safe" : "tactical";
				srv.seats[_tseat_c].bot_style = _new_style;
				srv.seats[_tseat_c].nick = "";
				var _new_bnick = server_make_unique_nick((_new_style == "tactical") ? "Bot_Tactical" : "Bot_Safe");
				srv.seats[_tseat_c].nick = _new_bnick;
				srv.log_msg = "Miejsce " + string(_tseat_c + 1) + ": zmieniono bota na " + _new_bnick + ".";
				server_broadcast_state();
			}
			return;
		}
		if (_kind == "TOGGLE_SOLO_BOTS" && _is_host_sender) {
			var _bot_cnt_s = 0;
			var _conn_cnt_s = 0;
			for (var _s = 0; _s < 4; _s++) {
				if (srv.seats[_s].connected) {
					_conn_cnt_s++;
					if (srv.seats[_s].is_bot) _bot_cnt_s++;
				}
			}
			if (_bot_cnt_s > 0) {
				for (var _s = 0; _s < 4; _s++) {
					if (srv.seats[_s].is_bot) {
						srv.seats[_s] = {
							connected: false, sock_id: -1, is_host_seat: false, is_bot: false, bot_style: "", nick: "",
							hand: [], ready_next: false
						};
					}
				}
				srv.log_msg = "Usunieto boty z lobby.";
				server_broadcast_state();
			} else if (_conn_cnt_s < 4) {
				var _ps_s = (srv.host_seat + 2) mod 4;
				for (var _s = 0; _s < 4; _s++) {
					if (!srv.seats[_s].connected) {
						var _fill_style = (_s == _ps_s) ? "tactical" : "safe";
						var _fill_nick = server_make_unique_nick((_fill_style == "tactical") ? "Bot_Tactical" : "Bot_Safe");
						srv.seats[_s] = {
							connected: true, sock_id: -1, is_host_seat: false, is_bot: true, bot_style: _fill_style, nick: _fill_nick,
							hand: [], ready_next: false
						};
					}
				}
				srv.log_msg = "Uzupelniono wolne miejsca botami.";
				server_broadcast_state();
			}
			return;
		}
		if (_kind == "START_MATCH" && _is_host_sender) {
			if (server_count_connected() == 4) {
				server_start_fresh_match();
				server_broadcast_state();
			}
			return;
		}
		return;
	}

	// Bidding phase (HP Stake upward, strictly capped at min(STAKE_MAX, HP_A, HP_B))
	if (srv.phase == PHASE_BIDDING) {
		if (_seat != srv.active_seat) return;
		if (_kind == "BID_RAISE") {
			if (!variable_struct_exists(_act, "amount") || !is_numeric(_act.amount) || is_bool(_act.amount)) return;
			var _amt = floor(_act.amount);
			var _max_stake = server_get_max_stake();
			if (_amt > srv.current_bid && _amt >= 1 && _amt <= _max_stake) {
				srv.current_bid = _amt;
				srv.bid_winner = _seat;
				server_push_log(srv.seats[_seat].nick + " podbija stawke: +" + string(_amt) + " HP.");
				server_advance_bidding_turn();
				server_broadcast_state();
			}
		} else if (_kind == "BID_PASS") {
			srv.bid_passed[_seat] = true;
			server_push_log(srv.seats[_seat].nick + " pasuje.");
			server_advance_bidding_turn();
			server_broadcast_state();
		}
		return;
	}

	// Set limit + round starter
	if (srv.phase == PHASE_SET_LIMIT) {
		if (_seat != srv.bid_winner) return;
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
			srv.play_starter = (_choice == 1) ? ((srv.bid_winner + 1) mod 4) : srv.bid_winner;
			srv.active_seat = srv.play_starter;
			srv.phase = PHASE_PLAY;
			srv.log_msg = "Limit rundy: " + string(_lim) + " pkt. Startuje: " + srv.seats[srv.play_starter].nick + ".";
			server_reset_turn_timer();
			server_broadcast_state();
		}
		return;
	}

	// Play phase
	if (srv.phase == PHASE_PLAY) {
		if (_seat != srv.active_seat) return;
		if (_kind == "PLAY_CARD") {
			var _hand = srv.seats[_seat].hand;
			if (array_length(_hand) > 0) {
				var _uid = _act.card_uid;
				for (var _i = 0; _i < array_length(_hand); _i++) {
					if (_hand[_i].uid == _uid) {
						var _c = _hand[_i];
						array_delete(_hand, _i, 1);
						server_play_card_internal(_seat, _c, false);
						server_broadcast_state();
						return;
					}
				}
			}
		} else if (_kind == "TOPDECK") {
			if (array_length(srv.seats[_seat].hand) == 0) {
				var _top_c = server_draw_one_card();
				if (_top_c != undefined) {
					server_play_card_internal(_seat, _top_c, true);
					server_broadcast_state();
				} else {
					server_finish_round(0, seat_get_team(_seat), _seat, "PUSTA TALIA!", true);
					server_broadcast_state();
				}
			}
		}
		return;
	}

	// Reveal phase
	if (srv.phase == PHASE_REVEAL) {
		if (_kind == "READY_NEXT_ROUND") {
			srv.seats[_seat].ready_next = true;
			var _all_r = true;
			for (var _s = 0; _s < 4; _s++) {
				if (!srv.seats[_s].ready_next) { _all_r = false; break; }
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

	// Game Over phase (Rematch voting + Host force rematch)
	if (srv.phase == PHASE_GAME_OVER) {
		if (_kind == "REMATCH_READY") {
			srv.seats[_seat].ready_next = true;
			var _all_rm = true;
			for (var _s = 0; _s < 4; _s++) {
				if (!srv.seats[_s].ready_next) { _all_rm = false; break; }
			}
			if (_all_rm) {
				server_start_fresh_match();
				server_push_log("REWANZ! Rozpoczeto nowy mecz.");
			}
			server_broadcast_state();
		} else if (_kind == "FORCE_REMATCH" && _is_host_sender) {
			server_start_fresh_match();
			server_push_log("Host rozpoczal natychmiastowy rewanz!");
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
				for (var _s = 0; _s < 4; _s++) {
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

function server_build_view_for_seat(_viewer_seat) {
	var _players_view = [];
	for (var _s = 0; _s < 4; _s++) {
		var _st = srv.seats[_s];
		array_push(_players_view, {
			seat: _s,
			team: seat_get_team(_s),
			connected: _st.connected,
			is_host_seat: _st.is_host_seat,
			is_bot: _st.is_bot,
			bot_style: _st.bot_style,
			nick: _st.nick,
			hand_count: array_length(_st.hand),
			passed: srv.bid_passed[_s],
			ready_next: _st.ready_next
		});
	}

	var _eval = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit);
	var _table_view = [];
	for (var _i = 0; _i < array_length(srv.table_plays); _i++) {
		var _tp = srv.table_plays[_i];
		array_push(_table_view, {
			seat: _tp.seat,
			hidden: false,
			card: _tp.card,
			rolled_weight: _tp.rolled_weight,
			is_topdeck: _tp.is_topdeck,
			undone: _eval.undone_flags[_i],
			suppressed: _eval.suppressed_flags[_i]
		});
	}

	return {
		your_seat: _viewer_seat,
		host_seat: srv.host_seat,
		phase: srv.phase,
		mode_id: srv.mode_id,
		start_variant: srv.start_variant,
		start_hp: srv.start_hp,
		hp_stake: srv.hp_stake,
		max_stake: server_get_max_stake(),
		turn_timer_sec: srv.turn_timer_sec,
		timer_sec_left: ceil(max(0, srv.timer_sec_rem)),
		match_paused: srv.match_paused,
		pause_reason: srv.pause_reason,
		round_number: srv.round_number,
		round_starter: srv.round_starter,
		play_starter: srv.play_starter,
		forced_plays_left: srv.forced_plays_left,
		mod_id: srv.mod_id,
		team_hp: [srv.team_hp[0], srv.team_hp[1]],
		players: _players_view,
		my_hand: srv.seats[_viewer_seat].hand,
		draw_pile_count: array_length(srv.draw_pile),
		discard_pile_count: array_length(srv.discard_pile),
		deck_reshuffle_count: srv.deck_reshuffle_count,
		discard_pile_cards: srv.discard_pile,
		table_plays: _table_view,
		bank_visible: true,
		bank_value: _eval.bank,
		effective_limit: _eval.effective_limit,
		emp_active: _eval.emp_active,
		next_mult: _eval.next_mult,
		turn_dir: _eval.turn_dir,
		active_seat: srv.active_seat,
		current_bid: srv.current_bid,
		bid_winner: srv.bid_winner,
		round_limit: srv.round_limit,
		last_reveal: srv.last_reveal,
		winner_team: srv.winner_team,
		log_msg: srv.log_msg,
		log_history: variable_struct_exists(srv, "log_history") ? srv.log_history : [srv.log_msg],
		match_stats: variable_struct_exists(srv, "match_stats") ? srv.match_stats : undefined
	};
}

function server_broadcast_state() {
	for (var _s = 0; _s < 4; _s++) {
		var _st = srv.seats[_s];
		if (!_st.connected || _st.is_bot) continue;
		var _view = server_build_view_for_seat(_s);
		if (_st.is_host_seat) {
			client_apply_state(net_deep_clone(_view));
		} else if (_st.sock_id >= 0) {
			net_send_packet(_st.sock_id, {
				pkt_type: PKT_STATE,
				state: _view
			});
		}
	}
}

function server_bot_choose_safest_play(_seat) {
	var _hand = srv.seats[_seat].hand;
	var _hlen = array_length(_hand);
	if (_hlen == 0) return { kind: "TOPDECK" };

	var _pre = (array_length(srv.table_plays) > 0) ? stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit) : { emp_active: false };
	var _emp_now = _pre.emp_active;
	var _best_uid = _hand[0].uid;
	var _best_key = 999999;
	for (var _i = 0; _i < _hlen; _i++) {
		var _c = _hand[_i];
		array_push(srv.table_plays, { seat: _seat, card: _c, is_topdeck: false, rolled_weight: 0 });
		var _sim = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit);
		array_pop(srv.table_plays);

		var _key = 0;
		if (_sim.bank <= _sim.effective_limit) {
			if (srv.forced_plays_left >= 2 && _c.card_type == CARD_SKIP && !_emp_now) {
				_key = -50; // Odbij Przymus x2!
			} else {
				_key = _sim.bank - (_sim.effective_limit - srv.round_limit) * 0.5;
				if (_c.card_type == CARD_MULTIPLIER) _key += 0.6;
				if (_c.card_type == CARD_RESET || _c.card_type == CARD_UNDO) _key += 0.2;
			}
		} else {
			_key = 10000 + (_sim.bank - _sim.effective_limit);
		}
		if (_key < _best_key) {
			_best_key = _key;
			_best_uid = _c.uid;
		}
	}
	return { kind: "PLAY_CARD", card_uid: _best_uid };
}

function server_bot_tactical_bid(_seat) {
	// 2v2 cooperation: never outbid your own partner
	if (srv.bid_winner == ((_seat + 2) mod 4)) {
		return { kind: "BID_PASS" };
	}
	var _hand = srv.seats[_seat].hand;
	var _hs = tactical_eval_hand_strength(_hand, srv.mod_id);
	var _cap = server_get_max_stake();

	var _max_bid = 0;
	if (_hs.rating >= 75) _max_bid = _cap;
	else if (_hs.rating >= 64) _max_bid = min(_cap, 5);
	else if (_hs.rating >= 54) _max_bid = min(_cap, 3);
	else if (_hs.rating >= 46) _max_bid = min(_cap, 1);

	if (srv.current_bid < _max_bid) {
		return { kind: "BID_RAISE", amount: srv.current_bid + 1 };
	}
	return { kind: "BID_PASS" };
}

function server_bot_tactical_set_limit(_seat) {
	var _hand = srv.seats[_seat].hand;
	var _hlen = max(1, array_length(_hand));
	var _mdef = modifier_get(srv.mod_id);
	var _hs = tactical_eval_hand_strength(_hand, srv.mod_id);
	var _min_lim = modifier_get_min_limit(srv.mod_id);
	var _max_lim = modifier_get_max_limit(srv.mod_id);
	var _avg_w = _hs.weight_sum / _hlen;
	var _target = clamp(round(12 + _mdef.start_bank * 0.55 + _avg_w * 0.65 - _hs.ctrl_count * 0.85), _min_lim, _max_lim);
	return { kind: "SET_LIMIT", limit: _target, starter_choice: 1 };
}

function server_bot_tactical_choose_play(_seat) {
	var _hand = srv.seats[_seat].hand;
	var _hlen = array_length(_hand);
	if (_hlen == 0) return { kind: "TOPDECK" };

	var _mdef = modifier_get(srv.mod_id);
	var _view = server_build_view_for_seat(_seat);
	var _pre_ev = (array_length(srv.table_plays) > 0) ? stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit) : { bank: _mdef.start_bank, effective_limit: srv.round_limit, emp_active: false };
	var _emp_now = _pre_ev.emp_active;
	var _best_uid = _hand[0].uid;
	var _best_val = -999999;

	for (var _i = 0; _i < _hlen; _i++) {
		var _c = _hand[_i];
		var _info = tactical_eval_counting_hover(_view, _c);
		var _is_skip_act = (_c.card_type == CARD_SKIP && !_emp_now);
		var _stay_self = (srv.forced_plays_left >= 2 && !_is_skip_act);
		var _val = 0;

		if (_info.self_bust_pct >= 100) {
			array_push(srv.table_plays, { seat: _seat, card: _c, is_topdeck: false, rolled_weight: 0 });
			var _ev_b = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit);
			array_pop(srv.table_plays);
			var _ov = _ev_b.bank - _ev_b.effective_limit;
			_val = -1000.0 - min(4, max(1, _ov)) * 45.0 - _ov * 2.0;
		} else {
			array_push(srv.table_plays, { seat: _seat, card: _c, is_topdeck: false, rolled_weight: 0 });
			var _ev_p = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit);
			array_pop(srv.table_plays);
			var _headroom = _ev_p.effective_limit - _ev_p.bank;

			if (_stay_self) {
				_val = 100.0 + _headroom * 2.8;
			} else {
				var _kill_ev = (_info.bust_pct / 100.0) * 95.0;
				_val = 100.0 + _kill_ev - _headroom * 1.6;
				if (_is_skip_act) {
					_val += (_headroom <= 4) ? 24.0 : 5.0;
				}
				if (_c.card_type == CARD_RESET && _pre_ev.bank < _pre_ev.effective_limit - 5) _val -= 14.0;
				if (_c.card_type == CARD_UNDO && _pre_ev.bank < _pre_ev.effective_limit - 4) _val -= 9.0;
				if (_c.card_type == CARD_REDUCE && _headroom > 4) _val -= 10.0;
				if (_c.card_type == CARD_NULL && _headroom > 3) _val -= 12.0;
				if (_c.card_type == CARD_NORMAL && _c.weight == 0 && _mdef.zero_override < 0 && _headroom > 4) _val -= 10.0;
				if (_c.card_type == CARD_MULTIPLIER && _headroom <= 3) _val += 2.0;
			}
		}

		if (_val > _best_val) {
			_best_val = _val;
			_best_uid = _c.uid;
		}
	}
	return { kind: "PLAY_CARD", card_uid: _best_uid };
}

function server_tick_bots() {
	if (!is_host || srv.match_paused) return;

	var _dt = min(delta_time / 1000000, 0.1);
	var _bot_seat = -1;
	switch (srv.phase) {
		case PHASE_BIDDING:
			if (srv.seats[srv.active_seat].is_bot) _bot_seat = srv.active_seat;
			break;
		case PHASE_SET_LIMIT:
			if (srv.bid_winner >= 0 && srv.seats[srv.bid_winner].is_bot) _bot_seat = srv.bid_winner;
			break;
		case PHASE_PLAY:
			if (srv.seats[srv.active_seat].is_bot) _bot_seat = srv.active_seat;
			break;
	}

	if (_bot_seat < 0) {
		srv.bot_delay_sec = 0.5;
		return;
	}
	if (srv.bot_delay_sec > 0) {
		srv.bot_delay_sec = max(0, srv.bot_delay_sec - _dt);
		if (srv.bot_delay_sec > 0) return;
	}

	srv.bot_delay_sec = 0.5;
	var _is_tac = (srv.seats[_bot_seat].bot_style == "tactical");
	switch (srv.phase) {
		case PHASE_BIDDING:
			server_handle_action(_bot_seat, _is_tac ? server_bot_tactical_bid(_bot_seat) : { kind: "BID_PASS" });
			break;
		case PHASE_SET_LIMIT:
			if (_is_tac) {
				server_handle_action(_bot_seat, server_bot_tactical_set_limit(_bot_seat));
			} else {
				server_handle_action(_bot_seat, {
					kind: "SET_LIMIT",
					limit: modifier_get_max_limit(srv.mod_id),
					starter_choice: 1
				});
			}
			break;
		case PHASE_PLAY:
			server_handle_action(_bot_seat, _is_tac ? server_bot_tactical_choose_play(_bot_seat) : server_bot_choose_safest_play(_bot_seat));
			break;
	}
}
