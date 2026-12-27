/// @description Solo Roguelike core round/table state machine: 1-Shot Blind Bid, N+1 Boost, Lock-In Fold, Chips & non-stack Relics (English)

function rg_get_limit_bounds(_mod_id) {
	var _lo = modifier_get_min_limit(_mod_id);
	var _hi = min(14, modifier_get_max_limit(_mod_id));
	if (_lo > _hi) _lo = _hi;
	return { min_lim: _lo, max_lim: _hi };
}

function rg_seat_can_act(_seat) {
	var _sc = server_get_seat_count();
	if (_seat < 0 || _seat >= _sc) return false;
	if (srv.seats[_seat].eliminated) return false;
	if (variable_struct_exists(srv, "rg_folded") && _seat < array_length(srv.rg_folded) && srv.rg_folded[_seat]) return false;
	return true;
}

function rg_count_active_in_round() {
	var _sc = server_get_seat_count();
	var _cnt = 0;
	for (var _s = 0; _s < _sc; _s++) {
		if (rg_seat_can_act(_s)) _cnt++;
	}
	return _cnt;
}

function rg_next_active_seat(_seat, _dir = 1) {
	var _sc = server_get_seat_count();
	if (_sc <= 0) return -1;
	var _step_dir = (_dir < 0) ? -1 : 1;
	var _base = ((floor(_seat) mod _sc) + _sc) mod _sc;
	for (var _step = 1; _step <= _sc; _step++) {
		var _cand = ((_base + _step * _step_dir) mod _sc + _sc) mod _sc;
		if (rg_seat_can_act(_cand)) return _cand;
	}
	return -1;
}

function rg_get_fold_cost() {
	var _stk = variable_struct_exists(srv, "rg_current_stake") ? srv.rg_current_stake : 1;
	return max(1, floor(_stk / 2));
}

function rg_can_fold(_seat) {
	if (srv.mode_id != MODE_ROGUELIKE || srv.phase != PHASE_PLAY) return false;
	if (_seat != srv.active_seat || !rg_seat_can_act(_seat)) return false;
	if (srv.rg_lock_in_active) return false;
	if (rg_count_active_in_round() < 2) return false;
	return true;
}

function rg_update_lock_in() {
	var _eval = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, server_get_active_hooks());
	if (!srv.rg_lock_in_active && _eval.bank >= floor(_eval.effective_limit / 2)) {
		srv.rg_lock_in_active = true;
		if (array_length(srv.table_plays) > 0) {
			server_push_log("LOCK-IN! Folding is locked for this round.");
		}
	}
	return _eval;
}

function rg_start_run() {
	var _host_nick = (array_length(srv.seats) > 0 && srv.seats[0].nick != "") ? srv.seats[0].nick : "Player";
	srv.mode_id = MODE_ROGUELIKE;
	srv.seat_count = 4;
	srv.boss_id = -1;
	srv.host_seat = 0;
	srv.turn_timer_sec = 0;
	srv.bot_delay_sec = RG_BOT_DELAY_SEC;
	srv.match_paused = false;
	srv.pause_reason = "";
	srv.relics = [];
	srv.run_deck = rg_deck_build_starter();
	srv.rg_floor_state = {
		standard_cleared: false,
		high_roller_cleared: false,
		boss_unlocked: false,
		boss_cleared: false,
		boss_id: irandom(BOSS_COUNT - 1),
		active_table: ""
	};
	srv.rg_table_cleared_pending = false;
	srv.rg_run_victory = false;
	srv.rg_run_rounds_total = 0;
	srv.rg_mod_pool = [];
	srv.rg_next_card_uid = 2001;
	srv.rg_shop_state = undefined;
	srv.rg_boss_tell_cards = [];
	srv.rg_auditor_tight_streak = 0;
	srv.rg_auditor_penalty_pending = false;
	srv.rg_boss_deck_merged = false;
	srv.rg_table_winner_seat = -1;
	srv.round_number = 0;
	srv.winner_team = -1;
	srv.table_plays = [];
	srv.last_reveal = undefined;
	srv.log_history = [];

	srv.seats = [server_make_seat(true, -1, true, false, "", _host_nick, RG_START_CHIPS, false)];
	for (var _s = 1; _s < 4; _s++) {
		array_push(srv.seats, server_make_seat(false, -1, false, true, "tactical", "", 0, false));
	}
	srv.bid_passed = array_create(4, false);
	srv.rg_folded = array_create(4, false);
	srv.rg_blind_bids = array_create(4, -1);

	server_init_roguelike_decks(-1);
	server_reset_match_stats();
	srv.phase = PHASE_FLOOR_MAP;
	srv.active_seat = 0;
	server_push_log("Act 1 Casino Floor - choose a table.");
	server_broadcast_state();
}

function rg_enter_floor_table(_table_key) {
	if (srv.phase != PHASE_FLOOR_MAP) return;
	if (_table_key == "standard" && !srv.rg_floor_state.standard_cleared) {
		srv.rg_floor_state.active_table = "standard";
		srv.rg_mod_pool = [MOD_HOT_START, MOD_HIGH_FLOOR, MOD_HEAVY_ZEROS];
		rg_start_table(4, 1, 8, -1, true);
	} else if (_table_key == "high_roller" && !srv.rg_floor_state.high_roller_cleared) {
		srv.rg_floor_state.active_table = "high_roller";
		srv.rg_mod_pool = [MOD_OVERLOAD, MOD_SHORT_CIRCUIT, MOD_SPECIAL_ECHO];
		rg_start_table(4, 2, 10, -1, true);
	} else if (_table_key == "boss" && srv.rg_floor_state.boss_unlocked) {
		rg_boss_enter_table();
	}
}

function rg_start_table(_seat_count = 4, _base_ante = 1, _bot_start_chips = 8, _boss_id = -1, _preserve_player_chips = false) {
	var _sc = clamp(floor(_seat_count), 2, 4);
	var _host_nick = (array_length(srv.seats) > 0 && srv.seats[0].nick != "") ? srv.seats[0].nick : "Player";
	var _p_chips = (_preserve_player_chips && array_length(srv.seats) > 0 && srv.seats[0].chips > 0) ? srv.seats[0].chips : RG_START_CHIPS;
	var _b_chips = (_boss_id >= 0 && _sc == 2) ? boss_get(_boss_id).start_chips : max(1, floor(_bot_start_chips));

	srv.mode_id = MODE_ROGUELIKE;
	srv.seat_count = _sc;
	srv.boss_id = _boss_id;
	srv.host_seat = 0;
	srv.turn_timer_sec = 0;
	srv.bot_delay_sec = RG_BOT_DELAY_SEC;
	srv.match_paused = false;
	srv.pause_reason = "";
	srv.rg_base_ante = max(1, floor(_base_ante));
	srv.rg_current_stake = srv.rg_base_ante;
	srv.rg_safety_net_used = false;
	srv.rg_phoenix_used = false;
	srv.rg_table_winner_seat = -1;
	srv.rg_table_cleared_pending = false;
	srv.round_number = 0;
	srv.winner_team = -1;
	srv.log_history = [];
	srv.table_plays = [];

	srv.seats = [];
	array_push(srv.seats, server_make_seat(true, -1, true, false, "", _host_nick, _p_chips, false));
	var _bot_names = ["Viper", "Rook", "Kestrel"];
	for (var _s = 1; _s < _sc; _s++) {
		var _bn = (_boss_id >= 0 && _sc == 2) ? boss_get(_boss_id).name : _bot_names[(_s - 1) mod array_length(_bot_names)];
		array_push(srv.seats, server_make_seat(true, -1, false, true, "tactical", _bn, _b_chips, false));
	}

	srv.rg_boss_tell_cards = [];
	srv.rg_auditor_tight_streak = 0;
	srv.rg_auditor_penalty_pending = false;
	srv.rg_boss_deck_merged = false;
	if (srv.boss_id >= 0) {
		boss_merge_and_deal_decks(srv.boss_id);
	} else {
		server_init_roguelike_decks(-1);
	}
	server_reset_match_stats();
	rg_start_round();
	server_broadcast_state();
}

function rg_start_round() {
	var _sc = server_get_seat_count();
	srv.round_number++;
	if (srv.round_number == 1) {
		srv.round_starter = (!srv.seats[0].eliminated) ? 0 : server_next_alive_seat(0, 1);
	} else {
		srv.round_starter = server_next_alive_seat(srv.round_starter, 1);
	}
	if (srv.round_starter < 0) srv.round_starter = 0;
	srv.play_starter = srv.round_starter;

	if (variable_struct_exists(srv, "rg_mod_pool") && is_array(srv.rg_mod_pool) && array_length(srv.rg_mod_pool) > 0) {
		srv.mod_id = srv.rg_mod_pool[irandom(array_length(srv.rg_mod_pool) - 1)];
	} else {
		srv.mod_id = modifier_roll_random();
	}
	srv.mod_id = rg_boss_resolve_round_mod(srv.mod_id);
	var _mdef = modifier_get(srv.mod_id);
	var _lb = rg_boss_get_limit_bounds(srv.mod_id, srv.boss_id, srv.round_number);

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

	for (var _s = 0; _s < _sc; _s++) {
		srv.seats[_s].hand = [];
		if (srv.seats[_s].eliminated) {
			srv.seats[_s].ready_next = true;
			continue;
		}
		srv.seats[_s].ready_next = false;
		for (var _ci = 0; _ci < RG_HAND_SIZE; _ci++) {
			var _dc = server_draw_card_for_seat(_s);
			if (_dc != undefined) array_push(srv.seats[_s].hand, _dc);
		}
	}

	srv.table_plays = [];
	srv.hp_stake = 0;
	srv.current_bid = 0;
	srv.bid_winner = -1;
	srv.forced_plays_left = 1;
	srv.rg_last_force_x2_seat = -1;
	srv.rg_current_stake = srv.rg_base_ante;
	srv.rg_cards_until_boost = rg_get_boost_interval(server_count_alive_seats());
	srv.rg_lock_in_active = false;
	srv.rg_echo_boost_applied = false;
	srv.rg_blind_winner = -1;
	srv.rg_blind_winning_bid = 0;
	srv.bid_passed = array_create(_sc, false);
	srv.rg_folded = array_create(_sc, false);
	srv.rg_blind_bids = array_create(_sc, -1);
	for (var _s = 0; _s < _sc; _s++) {
		if (srv.seats[_s].eliminated) {
			srv.bid_passed[_s] = true;
			srv.rg_folded[_s] = true;
		}
	}
	srv.round_limit = _lb.max_lim;
	srv.last_reveal = undefined;
	srv.phase = PHASE_BLIND_BID;
	srv.active_seat = 0;
	srv.bot_delay_sec = RG_BOT_DELAY_SEC;

	server_push_log("Round " + string(srv.round_number) + " (" + _mdef.name + ") - Blind Bid! Starter: " + srv.seats[srv.round_starter].nick + ".");
	rg_boss_on_round_start();
	server_reset_turn_timer();
}

function rg_enter_play_phase(_limit_in) {
	var _lb = rg_boss_get_limit_bounds(srv.mod_id, srv.boss_id, srv.round_number);
	srv.round_limit = clamp(floor(_limit_in), _lb.min_lim, _lb.max_lim);
	srv.play_starter = srv.round_starter;
	srv.active_seat = srv.play_starter;
	srv.phase = PHASE_PLAY;
	srv.bot_delay_sec = RG_BOT_DELAY_SEC;
	rg_update_lock_in();
	rg_boss_refresh_tell();
	server_push_log("Limit: " + string(srv.round_limit) + " | Stake: " + string(srv.rg_current_stake) + " Chips | Starter: " + srv.seats[srv.play_starter].nick + ".");
	server_reset_turn_timer();
}

function rg_handle_blind_bid(_seat, _amount) {
	if (srv.phase != PHASE_BLIND_BID || _seat != 0 || srv.seats[0].eliminated) return;
	var _sc = server_get_seat_count();
	var _p_max = min(3, max(0, srv.seats[0].chips));
	var _p_bid = clamp(floor(_amount), 0, _p_max);
	srv.rg_blind_bids[0] = _p_bid;

	// All alive bots submit secret bid in the same frame (0 ms wait)
	for (var _s = 1; _s < _sc; _s++) {
		srv.rg_blind_bids[_s] = srv.seats[_s].eliminated ? -1 : server_bot_blind_bid(_s);
	}

	// Highest bid wins; tie broken in turn order from rotating round_starter
	var _best_seat = srv.round_starter;
	var _best_bid = -1;
	for (var _step = 0; _step < _sc; _step++) {
		var _cand = (srv.round_starter + _step) mod _sc;
		if (srv.seats[_cand].eliminated) continue;
		var _cb = srv.rg_blind_bids[_cand];
		if (_cb > _best_bid) {
			_best_bid = _cb;
			_best_seat = _cand;
		}
	}
	if (_best_bid < 0) _best_bid = 0;

	srv.rg_blind_winner = _best_seat;
	srv.rg_blind_winning_bid = _best_bid;
	srv.bid_winner = _best_seat;
	srv.current_bid = _best_bid;
	srv.rg_current_stake = srv.rg_base_ante + _best_bid;
	srv.play_starter = srv.round_starter;

	var _bid_txt = srv.seats[_best_seat].nick + " won Blind Bid (+" + string(_best_bid) + " -> Stake " + string(srv.rg_current_stake) + "C).";
	server_push_log(_bid_txt);

	if (_best_seat == 0) {
		srv.phase = PHASE_SET_LIMIT;
		srv.active_seat = 0;
		server_reset_turn_timer();
	} else {
		var _bot_act = server_bot_roguelike_set_limit(_best_seat);
		rg_enter_play_phase(_bot_act.limit);
	}
}

function rg_finalize_round_reveal(_reason_text, _culprit_seat, _summary_line, _eval) {
	if (!variable_struct_exists(srv, "match_stats") || srv.match_stats == undefined) {
		server_reset_match_stats();
	}
	srv.match_stats.rounds_played++;
	srv.rg_run_rounds_total++;
	if (_culprit_seat >= 0 && _culprit_seat < array_length(srv.match_stats.busts_by_seat) && _reason_text == "LIMIT EXCEEDED!") {
		srv.match_stats.busts_by_seat[_culprit_seat]++;
	}
	if (srv.rg_current_stake > srv.match_stats.max_stake_won && srv.bid_winner >= 0) {
		srv.match_stats.max_stake_won = srv.rg_current_stake;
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

	var _culp_nick = (_culprit_seat >= 0 && _culprit_seat < array_length(srv.seats)) ? srv.seats[_culprit_seat].nick : "-";
	var _bid_nick = (srv.bid_winner >= 0 && srv.bid_winner < array_length(srv.seats)) ? srv.seats[srv.bid_winner].nick : "-";
	srv.last_reveal = {
		is_roguelike: true,
		reason: _reason_text,
		rg_summary: _summary_line,
		final_bank: _eval.bank,
		round_limit: srv.round_limit,
		effective_limit: _eval.effective_limit,
		excess: max(0, _eval.bank - _eval.effective_limit),
		losing_team: -1,
		culprit_seat: _culprit_seat,
		culprit_nick: _culp_nick,
		bidding_team: -1,
		bid_winner_nick: _bid_nick,
		base_dmg: 0,
		mod_pen: 0,
		stake_pen: srv.rg_current_stake,
		total_dmg: srv.rg_current_stake,
		plays: _reveal_plays
	};

	var _sc = server_get_seat_count();
	for (var _s = 0; _s < _sc; _s++) {
		srv.seats[_s].ready_next = (srv.seats[_s].is_bot || srv.seats[_s].eliminated);
	}

	srv.rg_boss_tell_cards = [];
	if (srv.seats[0].eliminated) {
		srv.phase = PHASE_RUN_END;
		srv.rg_table_winner_seat = -1;
		srv.rg_run_victory = false;
		srv.rg_table_cleared_pending = false;
		server_push_log("DEFEAT! Out of Chips.");
	} else if (server_count_alive_seats() <= 1) {
		srv.phase = PHASE_REVEAL;
		srv.rg_table_winner_seat = 0;
		srv.rg_table_cleared_pending = true;
		server_push_log((srv.boss_id >= 0) ? ("BOSS DEFEATED! " + boss_get(srv.boss_id).name + " eliminated!") : ("TABLE CLEARED! Remaining: " + string(srv.seats[0].chips) + " Chips."));
	} else {
		srv.phase = PHASE_REVEAL;
		srv.rg_table_cleared_pending = false;
		server_push_log(_summary_line);
	}
	server_reset_turn_timer();
}

function rg_finish_round_bust(_excess, _culprit_seat, _reason_text, _is_empty_deck = false) {
	var _eval = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, server_get_active_hooks());
	var _stake_loss = max(1, srv.rg_current_stake);
	var _dd_extra = 0;
	if (_culprit_seat != 0 && srv.rg_last_force_x2_seat == 0 && relic_has(srv.relics, RELIC_DOUBLE_DOWN)) {
		_dd_extra = 2;
	}
	var _total_loss = _stake_loss + _dd_extra;
	var _culp_before = srv.seats[_culprit_seat].chips;
	var _actual_pot = min(_culp_before, _stake_loss);
	var _actual_lost = min(_culp_before, _total_loss);

	srv.seats[_culprit_seat].chips = max(0, _culp_before - _total_loss);
	var _culp_elim = (srv.seats[_culprit_seat].chips <= 0);
	if (_culp_elim) srv.seats[_culprit_seat].eliminated = true;

	var _sc = server_get_seat_count();
	var _surv_seats = [];
	for (var _s = 0; _s < _sc; _s++) {
		if (_s != _culprit_seat && rg_seat_can_act(_s)) {
			array_push(_surv_seats, _s);
		}
	}
	var _surv_cnt = array_length(_surv_seats);
	var _player_gain = 0;

	for (var _k = 0; _k < _surv_cnt; _k++) {
		var _ws = _surv_seats[_k];
		if (_ws == 0) {
			var _g = (_surv_cnt == 1) ? _actual_pot : ((_actual_pot > 0) ? max(1, ceil(_actual_pot / _surv_cnt)) : 0);
			if (srv.rg_blind_winner == 0 && relic_has(srv.relics, RELIC_HIGH_ROLLER_EDGE)) {
				_g += 2;
				if (srv.rg_blind_winning_bid >= 2) _g += 1;
			}
			srv.seats[0].chips += _g;
			_player_gain = _g;
		} else {
			var _bg = (_surv_cnt == 1) ? _actual_pot : floor(_actual_pot / (_surv_cnt + 1));
			srv.seats[_ws].chips += _bg;
		}
	}

	var _dd_tag = (_dd_extra > 0) ? (" (+" + string(_dd_extra) + " Double Down)") : "";
	var _el_tag = _culp_elim ? " [ELIMINATED]" : "";
	var _sum = srv.seats[_culprit_seat].nick + " loses -" + string(_actual_lost) + " Chips" + _dd_tag + _el_tag;
	if (_player_gain > 0) {
		_sum += "  |  You +" + string(_player_gain) + "C (Total: " + string(srv.seats[0].chips) + "C)";
	} else {
		_sum += "  |  Your Chips: " + string(srv.seats[0].chips);
	}
	rg_finalize_round_reveal(_reason_text, _culprit_seat, _sum, _eval);
}

function rg_finish_round_fold(_winner_seat, _last_folder_seat, _pot_override = -1) {
	var _eval = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, server_get_active_hooks());
	var _pot = (_pot_override >= 0) ? _pot_override : rg_get_fold_cost();
	var _sum = "";

	if (_winner_seat >= 0 && !srv.seats[_winner_seat].eliminated) {
		var _gain = _pot;
		if (_winner_seat == 0 && srv.rg_blind_winner == 0 && relic_has(srv.relics, RELIC_HIGH_ROLLER_EDGE)) {
			_gain += 2;
			if (srv.rg_blind_winning_bid >= 2) _gain += 1;
		}
		srv.seats[_winner_seat].chips += _gain;
		_sum = srv.seats[_winner_seat].nick + " wins uncontested (+" + string(_gain) + " Chips)  |  Your Chips: " + string(srv.seats[0].chips);
	} else {
		_sum = "Round ended by Fold  |  Your Chips: " + string(srv.seats[0].chips);
	}
	rg_finalize_round_reveal("FOLD RESOLUTION", _last_folder_seat, _sum, _eval);
}

function rg_handle_fold(_seat) {
	if (!rg_can_fold(_seat)) return;
	var _cost = rg_get_fold_cost();
	var _actual_fc = min(srv.seats[_seat].chips, _cost);
	srv.seats[_seat].chips = max(0, srv.seats[_seat].chips - _cost);
	srv.rg_folded[_seat] = true;
	var _was_elim = (srv.seats[_seat].chips <= 0);
	if (_was_elim) srv.seats[_seat].eliminated = true;

	srv.forced_plays_left = 1;
	srv.rg_last_force_x2_seat = -1;
	server_push_log(srv.seats[_seat].nick + " FOLDS (-" + string(_actual_fc) + "C)" + (_was_elim ? " [ELIMINATED]" : "."));

	if (srv.seats[0].eliminated || rg_count_active_in_round() <= 1) {
		var _sole = -1;
		var _sc = server_get_seat_count();
		for (var _s = 0; _s < _sc; _s++) {
			if (rg_seat_can_act(_s)) { _sole = _s; break; }
		}
		rg_finish_round_fold(_sole, _seat, _actual_fc);
		return;
	}

	var _eval = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, server_get_active_hooks());
	var _next_s = rg_next_active_seat(_seat, _eval.turn_dir);
	if (_next_s >= 0) srv.active_seat = _next_s;
	rg_boss_refresh_tell();
	srv.bot_delay_sec = RG_BOT_DELAY_SEC;
	server_reset_turn_timer();
}

function rg_play_card_internal(_seat, _card, _is_topdeck) {
	var _hooks = server_get_active_hooks();
	var _prev_eval = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, _hooks);
	var _emp_now = _prev_eval.emp_active;
	var _roll = (_card.card_type == CARD_SURGE) ? (_emp_now ? 0 : choose(SURGE_LO, SURGE_HI)) : 0;

	var _play_idx = array_length(srv.table_plays);
	array_push(srv.table_plays, {
		seat: _seat,
		card: _card,
		is_topdeck: _is_topdeck,
		rolled_weight: _roll,
		frozen_to_limit: false
	});

	var _eval = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, _hooks);
	var _safety_triggered = false;

	// Relic: Safety Net (1x/table) - freeze bank at effective_limit + draw 1 extra card
	if (_eval.bank > _eval.effective_limit && _seat == 0 && !srv.rg_safety_net_used && relic_has(srv.relics, RELIC_SAFETY_NET)) {
		srv.rg_safety_net_used = true;
		srv.table_plays[_play_idx].frozen_to_limit = true;
		_eval = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, _hooks);
		_safety_triggered = true;
		server_push_log("SAFETY NET! Bank frozen at " + string(_eval.effective_limit) + " (+1 extra card).");
	}

	if (_eval.bank > _eval.effective_limit) {
		var _excess = _eval.bank - _eval.effective_limit;
		rg_finish_round_bust(_excess, _seat, "LIMIT EXCEEDED!", false);
		return;
	}

	// Relic: Phoenix Reset (1x/table) - +1 Chip on first Half-Reset
	if (_seat == 0 && _card.card_type == CARD_RESET && !_emp_now && !srv.rg_phoenix_used && relic_has(srv.relics, RELIC_PHOENIX_RESET)) {
		srv.rg_phoenix_used = true;
		srv.seats[0].chips += 1;
		server_push_log("PHOENIX RESET! Restored +1 Chip.");
	}

	// Draw-to-4 refill (+ Safety Net extra card on top)
	if (!_is_topdeck) {
		server_refill_hand_draw_to_4(_seat);
	}
	if (_safety_triggered) {
		var _extra_c = server_draw_card_for_seat(0);
		if (_extra_c != undefined) array_push(srv.seats[0].hand, _extra_c);
	}

	// Rotating Boost every K = N + 1 cards (+ Echo Chamber -1 once per round)
	srv.rg_cards_until_boost -= 1;
	if (!srv.rg_echo_boost_applied && _eval.hook_boost_reduction > 0) {
		srv.rg_echo_boost_applied = true;
		srv.rg_cards_until_boost -= _eval.hook_boost_reduction;
	}
	if (srv.rg_cards_until_boost <= 0) {
		var _al_b = server_count_alive_seats();
		var _dl_b = (_al_b <= 2) ? RG_BOOST_LIMIT_1V1 : RG_BOOST_LIMIT;
		var _lim_add = max(0, min(RG_BOOST_LIMIT_CAP, srv.round_limit + _dl_b) - srv.round_limit);
		srv.round_limit += _lim_add;
		srv.rg_current_stake += RG_BOOST_STAKE;
		srv.rg_cards_until_boost = rg_get_boost_interval(_al_b);
		server_push_log((_lim_add > 0)
			? ("BOOST! Limit +" + string(_lim_add) + " (->" + string(srv.round_limit) + "), Stake +" + string(RG_BOOST_STAKE) + " (" + string(srv.rg_current_stake) + "C).")
			: ("BOOST! Limit capped (" + string(srv.round_limit) + "), Stake +" + string(RG_BOOST_STAKE) + " (" + string(srv.rg_current_stake) + "C)."));
	}

	// Update Lock-In after boost
	_eval = rg_update_lock_in();

	var _eff_w = card_get_effective_weight(_card, srv.mod_id, _roll);
	var _wstr = (_eff_w > 0) ? ("+" + string(_eff_w)) : string(_eff_w);
	var _clbl = (_card.card_type == CARD_NORMAL && _card.weight == 0 && modifier_get(srv.mod_id).zero_override < 0)
		? ((_seat == 0 && relic_has(srv.relics, RELIC_ZERO_DAY_ENGINE)) ? "Zero (+3L/-1B)" : "Zero (+2L)")
		: ((_card.card_type == CARD_NORMAL) ? _wstr : (card_get_title(_card.card_type) + " (" + _wstr + ")"));
	var _top_tag = _is_topdeck ? " [TOP]" : "";

	var _next_s = rg_next_active_seat(_seat, _eval.turn_dir);
	if (_next_s < 0) _next_s = _seat;

	if (_card.card_type == CARD_SKIP && !_emp_now) {
		srv.active_seat = _next_s;
		srv.forced_plays_left = 2;
		srv.rg_last_force_x2_seat = _seat;
		server_push_log(srv.seats[_seat].nick + ": Force x2 -> " + srv.seats[srv.active_seat].nick);
	} else if (srv.forced_plays_left > 1) {
		srv.forced_plays_left--;
		srv.active_seat = _seat;
		server_push_log(srv.seats[_seat].nick + ": " + _clbl + _top_tag + " (1/2)");
	} else {
		srv.active_seat = _next_s;
		srv.forced_plays_left = 1;
		srv.rg_last_force_x2_seat = -1;
		if (!_safety_triggered) {
			server_push_log(srv.seats[_seat].nick + ": " + _clbl + _top_tag);
		}
	}
	rg_boss_after_play(_seat, _card, _eval);
	rg_boss_refresh_tell();
	srv.bot_delay_sec = RG_BOT_DELAY_SEC;
	server_reset_turn_timer();
}

function rg_handle_action(_seat, _act) {
	var _kind = _act.kind;
	var _is_host_sender = (_seat == srv.host_seat);

	if (srv.phase == PHASE_FLOOR_MAP) {
		if (_kind == "ENTER_TABLE" && _seat == 0 && variable_struct_exists(_act, "table_key")) {
			rg_enter_floor_table(string(_act.table_key));
		}
		return;
	}

	if (srv.phase == PHASE_SHOP) {
		rg_shop_handle_action(_seat, _act);
		return;
	}

	if (srv.phase == PHASE_BLIND_BID) {
		if (_kind == "BLIND_BID" && _seat == 0) {
			if (!variable_struct_exists(_act, "amount") || !is_numeric(_act.amount) || is_bool(_act.amount)) return;
			rg_handle_blind_bid(_seat, _act.amount);
			server_broadcast_state();
		}
		return;
	}

	if (srv.phase == PHASE_SET_LIMIT) {
		if (_kind == "SET_LIMIT" && _seat == srv.bid_winner && !srv.seats[_seat].eliminated) {
			if (!variable_struct_exists(_act, "limit") || !is_numeric(_act.limit) || is_bool(_act.limit)) return;
			rg_enter_play_phase(_act.limit);
			server_broadcast_state();
		}
		return;
	}

	if (srv.phase == PHASE_PLAY) {
		if (_seat != srv.active_seat || !rg_seat_can_act(_seat)) return;
		if (_kind == "FOLD") {
			rg_handle_fold(_seat);
			server_broadcast_state();
		} else if (_kind == "PLAY_CARD") {
			var _hand = srv.seats[_seat].hand;
			if (array_length(_hand) > 0 && variable_struct_exists(_act, "card_uid")) {
				var _uid = _act.card_uid;
				for (var _i = 0; _i < array_length(_hand); _i++) {
					if (_hand[_i].uid == _uid) {
						var _c = _hand[_i];
						array_delete(_hand, _i, 1);
						rg_play_card_internal(_seat, _c, false);
						server_broadcast_state();
						return;
					}
				}
			}
		} else if (_kind == "TOPDECK") {
			if (array_length(srv.seats[_seat].hand) == 0) {
				var _top_c = server_draw_card_for_seat(_seat);
				if (_top_c != undefined) {
					rg_play_card_internal(_seat, _top_c, true);
				} else {
					rg_finish_round_bust(0, _seat, "EMPTY DECK!", true);
				}
				server_broadcast_state();
			}
		}
		return;
	}

	if (srv.phase == PHASE_REVEAL) {
		if (srv.rg_table_cleared_pending) {
			if ((_kind == "READY_NEXT_ROUND" || _kind == "FORCE_NEXT_ROUND" || _kind == "OPEN_SHOP" || _kind == "RETURN_FLOOR_MAP") && _is_host_sender) {
				if (srv.boss_id >= 0) rg_boss_claim_victory();
				else rg_shop_enter_from_cleared_table();
			}
			return;
		}
		if (_kind == "READY_NEXT_ROUND") {
			if (!srv.seats[_seat].eliminated) srv.seats[_seat].ready_next = true;
			var _sc = server_get_seat_count();
			var _all_r = true;
			for (var _s = 0; _s < _sc; _s++) {
				if (!srv.seats[_s].eliminated && !srv.seats[_s].ready_next) { _all_r = false; break; }
			}
			if (_all_r) rg_start_round();
			server_broadcast_state();
		} else if (_kind == "FORCE_NEXT_ROUND" && _is_host_sender) {
			rg_start_round();
			server_broadcast_state();
		}
		return;
	}

	if (srv.phase == PHASE_RUN_END || srv.phase == PHASE_GAME_OVER) {
		if ((_kind == "REMATCH_READY" || _kind == "FORCE_REMATCH") && _is_host_sender) {
			rg_start_run();
		}
		return;
	}
}
