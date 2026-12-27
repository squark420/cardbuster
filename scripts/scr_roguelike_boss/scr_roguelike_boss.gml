/// @description Solo Roguelike Act 1 Bosses (1v1): House Cut Deck Merge & Deal, 3 Boss Passives, Boss Tell refresh, and victory transition (English)

function rg_boss_get_limit_bounds(_mod_id, _boss_id = -1, _round_num = 0) {
	var _lo = modifier_get_min_limit(_mod_id);
	var _cap = (_boss_id == BOSS_THE_BROKER && _round_num > 0 && (_round_num mod 2 == 0)) ? 12 : 14;
	var _hi = min(_cap, modifier_get_max_limit(_mod_id));
	if (_hi < _lo) _hi = _lo;
	return { min_lim: _lo, max_lim: _hi };
}

function rg_boss_resolve_round_mod(_rolled_mod_id) {
	if (srv.boss_id >= 0) {
		var _fmod = boss_get(srv.boss_id).forced_mod_id;
		if (_fmod >= 0) return _fmod;
		if (srv.boss_id == BOSS_THE_BROKER && srv.round_number > 0 && (srv.round_number mod 2 == 0) && _rolled_mod_id == MOD_HIGH_FLOOR) {
			return choose(MOD_HOT_START, MOD_HEAVY_ZEROS, MOD_OVERLOAD, MOD_SHORT_CIRCUIT, MOD_SPECIAL_ECHO);
		}
	}
	return _rolled_mod_id;
}

// House Cut / Deck Merge & Deal: merges working copy of run_deck + Boss upgraded deck, shuffles, splits without mutating base run_deck
function boss_merge_and_deal_decks(_boss_id) {
	if (!variable_struct_exists(srv, "run_deck") || !is_array(srv.run_deck) || array_length(srv.run_deck) == 0) {
		srv.run_deck = rg_deck_build_starter();
	}

	var _p_copy = rg_deck_clone(srv.run_deck);
	var _b_copy = rg_deck_build_boss_house(_boss_id, 7001);
	var _p_cnt = array_length(_p_copy);
	var _b_cnt = array_length(_b_copy);

	var _combined = [];
	for (var _i = 0; _i < _p_cnt; _i++) array_push(_combined, _p_copy[_i]);
	for (var _j = 0; _j < _b_cnt; _j++) array_push(_combined, _b_copy[_j]);
	deck_shuffle_array(_combined);

	srv.player_draw_pile = [];
	srv.house_draw_pile = [];
	for (var _k = 0; _k < array_length(_combined); _k++) {
		if (_k < _p_cnt) array_push(srv.player_draw_pile, _combined[_k]);
		else array_push(srv.house_draw_pile, _combined[_k]);
	}

	srv.player_discard_pile = [];
	srv.house_discard_pile = [];
	srv.player_reshuffle_count = 0;
	srv.house_reshuffle_count = 0;
	srv.draw_pile = [];
	srv.discard_pile = [];
	srv.deck_reshuffle_count = 0;
	srv.rg_boss_deck_merged = true;

	server_push_log("HOUSE CUT! Merged " + string(_p_cnt) + " + " + string(_b_cnt) + " cards and dealt split decks.");
}

function rg_boss_enter_table() {
	var _bid = (variable_struct_exists(srv.rg_floor_state, "boss_id") && srv.rg_floor_state.boss_id >= 0 && srv.rg_floor_state.boss_id < BOSS_COUNT)
		? srv.rg_floor_state.boss_id
		: irandom(BOSS_COUNT - 1);
	srv.rg_floor_state.boss_id = _bid;
	srv.rg_floor_state.active_table = "boss";
	srv.rg_mod_pool = [];
	var _bdef = boss_get(_bid);
	rg_start_table(2, 2, _bdef.start_chips, _bid, true);
}

function rg_boss_on_round_start() {
	srv.rg_auditor_tight_streak = 0;
	srv.rg_auditor_penalty_pending = false;
	srv.rg_boss_tell_cards = [];
	if (srv.boss_id == BOSS_THE_BROKER && srv.round_number > 0 && (srv.round_number mod 2 == 0)) {
		server_push_log("IRON CEILING! Max starting limit lowered by 2 this round.");
	}
}

function rg_boss_after_play(_seat, _card, _eval) {
	if (srv.boss_id != BOSS_THE_AUDITOR) return;
	if (_seat == 0) {
		var _headroom = _eval.effective_limit - _eval.bank;
		if (_card.card_type == CARD_NORMAL && _headroom <= 2) {
			srv.rg_auditor_tight_streak += 1;
			if (srv.rg_auditor_tight_streak >= 2) {
				srv.rg_auditor_tight_streak = 0;
				srv.rg_auditor_penalty_pending = true;
				server_push_log("TIGHT AUDIT ARMED! Limit -1 after The Auditor's turn.");
			}
		} else {
			srv.rg_auditor_tight_streak = 0;
		}
	} else if (_seat == 1 && srv.active_seat == 0 && variable_struct_exists(srv, "rg_auditor_penalty_pending") && srv.rg_auditor_penalty_pending) {
		srv.rg_auditor_penalty_pending = false;
		srv.round_limit = max(1, srv.round_limit - 1);
		rg_update_lock_in();
		server_push_log("TIGHT AUDIT! Limit lowered by -1.");
	}
}

function rg_boss_refresh_tell() {
	if (srv.mode_id == MODE_ROGUELIKE && srv.boss_id >= 0 && srv.phase == PHASE_PLAY && server_get_seat_count() >= 2 && !srv.seats[1].eliminated) {
		srv.rg_boss_tell_cards = server_bot_get_boss_tell_cards(1);
	} else {
		srv.rg_boss_tell_cards = [];
	}
}

function rg_boss_claim_victory() {
	srv.rg_floor_state.boss_cleared = true;
	srv.rg_floor_state.active_table = "";
	srv.rg_run_victory = true;
	srv.rg_table_winner_seat = 0;
	srv.rg_table_cleared_pending = false;
	srv.rg_boss_tell_cards = [];
	srv.rg_auditor_tight_streak = 0;
	srv.rg_auditor_penalty_pending = false;
	srv.table_plays = [];
	srv.last_reveal = undefined;
	srv.phase = PHASE_RUN_END;
	var _bname = (srv.boss_id >= 0) ? boss_get(srv.boss_id).name : "Boss";
	server_push_log("ACT 1 VICTORY! Defeated " + _bname + ".");
	server_broadcast_state();
}
