/// @description Generic N-seat (2..4) server table helpers (chips, eliminated, turn rotation)

function server_make_seat(_connected = false, _sock_id = -1, _is_host_seat = false, _is_bot = false, _bot_style = "", _nick = "", _chips = 0, _eliminated = false) {
	return {
		connected: _connected,
		sock_id: _sock_id,
		is_host_seat: _is_host_seat,
		is_bot: _is_bot,
		bot_style: _bot_style,
		nick: _nick,
		hand: [],
		ready_next: false,
		chips: _chips,
		eliminated: _eliminated
	};
}

function server_get_seat_count() {
	var _arr_len = array_length(srv.seats);
	if (_arr_len <= 0) return 0;
	if (srv.mode_id == MODE_COUNTING) return min(4, _arr_len);
	var _sc = variable_struct_exists(srv, "seat_count") ? floor(srv.seat_count) : _arr_len;
	return clamp(_sc, min(2, _arr_len), min(4, _arr_len));
}

function server_count_alive_seats() {
	var _sc = server_get_seat_count();
	var _cnt = 0;
	for (var _s = 0; _s < _sc; _s++) {
		if (!srv.seats[_s].eliminated) _cnt++;
	}
	return _cnt;
}

function server_next_alive_seat(_seat, _dir = 1) {
	var _sc = server_get_seat_count();
	if (_sc <= 0) return -1;
	var _step_dir = (_dir < 0) ? -1 : 1;
	var _base = ((floor(_seat) mod _sc) + _sc) mod _sc;
	for (var _step = 1; _step <= _sc; _step++) {
		var _cand = ((_base + _step * _step_dir) mod _sc + _sc) mod _sc;
		if (!srv.seats[_cand].eliminated) return _cand;
	}
	return -1;
}

function server_init_roguelike_fields() {
	srv.relics = [];
	srv.boss_id = -1;
	srv.run_deck = [];
	srv.player_draw_pile = [];
	srv.player_discard_pile = [];
	srv.house_draw_pile = [];
	srv.house_discard_pile = [];
	srv.player_reshuffle_count = 0;
	srv.house_reshuffle_count = 0;
	srv.rg_base_ante = 1;
	srv.rg_current_stake = 1;
	srv.rg_cards_until_boost = 5;
	srv.rg_lock_in_active = false;
	srv.rg_folded = [];
	srv.rg_blind_bids = [];
	srv.rg_blind_winner = -1;
	srv.rg_blind_winning_bid = 0;
	srv.rg_safety_net_used = false;
	srv.rg_phoenix_used = false;
	srv.rg_echo_boost_applied = false;
	srv.rg_last_force_x2_seat = -1;
	srv.rg_table_winner_seat = -1;
	srv.rg_floor_state = {
		standard_cleared: false,
		high_roller_cleared: false,
		boss_unlocked: false,
		boss_cleared: false,
		boss_id: 0,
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
}

function server_get_active_hooks() {
	if (srv.mode_id != MODE_ROGUELIKE) return undefined;
	if (!variable_struct_exists(srv, "relics")) return undefined;
	return rg_build_stack_hooks(srv.relics, 0);
}

function server_init_roguelike_decks(_boss_id = -1) {
	if (!variable_struct_exists(srv, "run_deck") || !is_array(srv.run_deck) || array_length(srv.run_deck) == 0) {
		srv.run_deck = rg_deck_build_starter();
	}
	srv.player_draw_pile = rg_deck_clone(srv.run_deck);
	deck_shuffle_array(srv.player_draw_pile);
	srv.player_discard_pile = [];

	srv.house_draw_pile = (_boss_id >= 0) ? rg_deck_build_boss_house(_boss_id) : rg_deck_build_house();
	deck_shuffle_array(srv.house_draw_pile);
	srv.house_discard_pile = [];

	srv.player_reshuffle_count = 0;
	srv.house_reshuffle_count = 0;
	srv.draw_pile = [];
	srv.discard_pile = [];
	srv.deck_reshuffle_count = 0;
}

function server_draw_card_for_seat(_seat) {
	if (srv.mode_id != MODE_ROGUELIKE) {
		return server_draw_one_card();
	}
	if (_seat == 0) {
		var _res_p = deck_draw_from_piles(srv.player_draw_pile, srv.player_discard_pile);
		if (_res_p.reshuffled) {
			srv.player_reshuffle_count++;
			server_push_log("YOUR DECK RESHUFFLED!");
		}
		return _res_p.card;
	}
	var _res_h = deck_draw_from_piles(srv.house_draw_pile, srv.house_discard_pile);
	if (_res_h.reshuffled) {
		srv.house_reshuffle_count++;
		server_push_log("HOUSE DECK RESHUFFLED!");
	}
	return _res_h.card;
}

function server_discard_card_for_seat(_seat, _card) {
	if (_card == undefined) return;
	if (srv.mode_id != MODE_ROGUELIKE) {
		array_push(srv.discard_pile, _card);
	} else if (_seat == 0) {
		array_push(srv.player_discard_pile, _card);
	} else {
		array_push(srv.house_discard_pile, _card);
	}
}

function server_refill_hand_draw_to_4(_seat) {
	if (srv.mode_id != MODE_ROGUELIKE) return;
	var _sc = server_get_seat_count();
	if (_seat < 0 || _seat >= _sc || srv.seats[_seat].eliminated) return;
	var _hand = srv.seats[_seat].hand;
	while (array_length(_hand) < RG_HAND_SIZE) {
		var _dc = server_draw_card_for_seat(_seat);
		if (_dc == undefined) break;
		array_push(_hand, _dc);
	}
}
