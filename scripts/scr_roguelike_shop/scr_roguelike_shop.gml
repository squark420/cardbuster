/// @description Solo Roguelike Reward Shop (PHASE_SHOP) single-currency Chips economy and action handler (English)

function rg_shop_has_card_type(_offers, _ctype) {
	for (var _i = 0; _i < array_length(_offers); _i++) {
		if (_offers[_i].card.card_type == _ctype) return true;
	}
	return false;
}

function rg_shop_alloc_card_uid() {
	if (!variable_struct_exists(srv, "rg_next_card_uid") || srv.rg_next_card_uid < 2001) {
		srv.rg_next_card_uid = 2001;
	}
	var _uid = srv.rg_next_card_uid;
	srv.rg_next_card_uid++;
	return _uid;
}

function rg_shop_card_label(_card) {
	if (_card.card_type == CARD_NORMAL) {
		if (_card.weight == 0) return "Zero (+2 Limit)";
		return "Value " + string(_card.weight);
	}
	return card_get_title(_card.card_type);
}

function rg_shop_open(_from_high_roller = false) {
	var _pool = rg_shop_get_card_pool();
	var _card_offers = [];

	if (_from_high_roller) {
		// High-Roller prefers tier == 2 cards (2 guaranteed tier-2 + 3rd weighted toward tier-2, unique card_types)
		var _tier2 = [];
		var _tier1 = [];
		for (var _i = 0; _i < array_length(_pool); _i++) {
			if (_pool[_i].tier >= 2) array_push(_tier2, _pool[_i]);
			else array_push(_tier1, _pool[_i]);
		}
		deck_shuffle_array(_tier2);
		deck_shuffle_array(_tier1);

		for (var _k = 0; _k < array_length(_tier2) && array_length(_card_offers) < 2; _k++) {
			var _t2 = _tier2[_k];
			if (!rg_shop_has_card_type(_card_offers, _t2.card_type)) {
				array_push(_card_offers, {
					card: rg_make_card_from_template(_t2, rg_shop_alloc_card_uid()),
					tier: _t2.tier,
					claimed: false
				});
			}
		}

		var _rem = [];
		for (var _k = 0; _k < array_length(_tier2); _k++) {
			if (!rg_shop_has_card_type(_card_offers, _tier2[_k].card_type)) {
				array_push(_rem, _tier2[_k]);
				array_push(_rem, _tier2[_k]); // 2x weight for tier-2 in 3rd slot
			}
		}
		for (var _k = 0; _k < array_length(_tier1); _k++) {
			if (!rg_shop_has_card_type(_card_offers, _tier1[_k].card_type)) {
				array_push(_rem, _tier1[_k]);
			}
		}
		deck_shuffle_array(_rem);
		for (var _k = 0; _k < array_length(_rem) && array_length(_card_offers) < 3; _k++) {
			var _tr = _rem[_k];
			if (!rg_shop_has_card_type(_card_offers, _tr.card_type)) {
				array_push(_card_offers, {
					card: rg_make_card_from_template(_tr, rg_shop_alloc_card_uid()),
					tier: _tr.tier,
					claimed: false
				});
			}
		}
	} else {
		deck_shuffle_array(_pool);
		for (var _i = 0; _i < array_length(_pool) && array_length(_card_offers) < 3; _i++) {
			var _tp = _pool[_i];
			if (!rg_shop_has_card_type(_card_offers, _tp.card_type)) {
				array_push(_card_offers, {
					card: rg_make_card_from_template(_tp, rg_shop_alloc_card_uid()),
					tier: _tp.tier,
					claimed: false
				});
			}
		}
	}

	// Bottom row: 2 random unowned Relics from the 8-relic pool (0..RELIC_COUNT-1)
	var _avail_relics = [];
	for (var _rid = 0; _rid < RELIC_COUNT; _rid++) {
		if (!relic_has(srv.relics, _rid)) {
			array_push(_avail_relics, _rid);
		}
	}
	deck_shuffle_array(_avail_relics);

	var _relic_offers = [];
	var _rcnt = min(2, array_length(_avail_relics));
	for (var _r = 0; _r < _rcnt; _r++) {
		array_push(_relic_offers, {
			relic_id: _avail_relics[_r],
			claimed: false
		});
	}

	srv.rg_shop_state = {
		free_picks_left: 1,
		paid_picks_left: 1,
		card_offers: _card_offers,
		relic_offers: _relic_offers,
		remove_used: false,
		from_high_roller: _from_high_roller
	};
}

function rg_shop_enter_from_cleared_table() {
	var _act_tbl = srv.rg_floor_state.active_table;
	if (_act_tbl == "standard") srv.rg_floor_state.standard_cleared = true;
	else if (_act_tbl == "high_roller") srv.rg_floor_state.high_roller_cleared = true;
	srv.rg_floor_state.boss_unlocked = (srv.rg_floor_state.standard_cleared || srv.rg_floor_state.high_roller_cleared);
	srv.rg_floor_state.active_table = "";

	srv.rg_table_cleared_pending = false;
	srv.rg_mod_pool = [];
	srv.table_plays = [];
	srv.last_reveal = undefined;
	srv.round_number = 0;

	var _from_hr = (_act_tbl == "high_roller");
	rg_shop_open(_from_hr);
	srv.phase = PHASE_SHOP;
	srv.active_seat = 0;
	server_push_log(_from_hr ? "High-Roller Reward Shop: claim 1 free pick (+1 optional for Chips)." : "Reward Shop: claim 1 free pick (+1 optional for Chips).");
	server_broadcast_state();
}

function rg_shop_exit_to_floor_map() {
	srv.rg_shop_state = undefined;
	srv.table_plays = [];
	srv.last_reveal = undefined;
	srv.round_number = 0;
	srv.phase = PHASE_FLOOR_MAP;
	srv.active_seat = 0;
	server_push_log("Returned to Act 1 Casino Floor. Boss Table unlocked!");
	server_broadcast_state();
}

function rg_shop_can_afford_pick(_cost) {
	if (!variable_struct_exists(srv, "rg_shop_state") || !is_struct(srv.rg_shop_state)) return false;
	var _shop = srv.rg_shop_state;
	if (_shop.free_picks_left > 0) return true;
	if (_shop.paid_picks_left > 0) {
		// Anti-suicide guard: player MUST keep at least 1 Chip after any shop purchase (chips > cost)
		return (array_length(srv.seats) > 0 && srv.seats[0].chips > _cost);
	}
	return false;
}

function rg_shop_consume_pick(_cost) {
	if (!rg_shop_can_afford_pick(_cost)) return -1;
	var _shop = srv.rg_shop_state;
	if (_shop.free_picks_left > 0) {
		_shop.free_picks_left -= 1;
		return 0;
	}
	_shop.paid_picks_left -= 1;
	srv.seats[0].chips -= _cost;
	return _cost;
}

function rg_shop_has_any_available_offer() {
	if (!variable_struct_exists(srv, "rg_shop_state") || !is_struct(srv.rg_shop_state)) return false;
	var _shop = srv.rg_shop_state;
	for (var _i = 0; _i < array_length(_shop.card_offers); _i++) {
		if (!_shop.card_offers[_i].claimed) return true;
	}
	for (var _r = 0; _r < array_length(_shop.relic_offers); _r++) {
		if (!_shop.relic_offers[_r].claimed && !relic_has(srv.relics, _shop.relic_offers[_r].relic_id)) return true;
	}
	if (!_shop.remove_used && array_length(srv.run_deck) > RG_SHOP_MIN_DECK_SIZE) return true;
	return false;
}

function rg_shop_handle_action(_seat, _act) {
	if (srv.phase != PHASE_SHOP || _seat != 0) return;
	if (!variable_struct_exists(srv, "rg_shop_state") || !is_struct(srv.rg_shop_state)) return;

	var _shop = srv.rg_shop_state;
	var _kind = _act.kind;

	if (_kind == "SHOP_PICK_CARD") {
		if (!variable_struct_exists(_act, "slot_idx") || !is_numeric(_act.slot_idx) || is_bool(_act.slot_idx)) return;
		var _idx = floor(_act.slot_idx);
		if (_idx < 0 || _idx >= array_length(_shop.card_offers)) return;
		var _offer = _shop.card_offers[_idx];
		if (_offer.claimed) return;

		var _paid = rg_shop_consume_pick(RG_SHOP_COST_CARD);
		if (_paid < 0) return;

		var _new_card = deck_make_card(_offer.card.uid, _offer.card.card_type, _offer.card.weight);
		array_push(srv.run_deck, _new_card);
		_offer.claimed = true;

		var _ptag = (_paid > 0) ? (" (-" + string(_paid) + " Chips)") : " (FREE)";
		server_push_log("Shop: Added " + rg_shop_card_label(_new_card) + _ptag + ".");
		server_broadcast_state();
		return;
	}

	if (_kind == "SHOP_PICK_RELIC") {
		if (!variable_struct_exists(_act, "slot_idx") || !is_numeric(_act.slot_idx) || is_bool(_act.slot_idx)) return;
		var _ridx = floor(_act.slot_idx);
		if (_ridx < 0 || _ridx >= array_length(_shop.relic_offers)) return;
		var _ro = _shop.relic_offers[_ridx];
		if (_ro.claimed || relic_has(srv.relics, _ro.relic_id)) return;

		var _paid_r = rg_shop_consume_pick(RG_SHOP_COST_RELIC);
		if (_paid_r < 0) return;

		array_push(srv.relics, _ro.relic_id);
		_ro.claimed = true;

		var _rd = relic_get(_ro.relic_id);
		var _rtag = (_paid_r > 0) ? (" (-" + string(_paid_r) + " Chips)") : " (FREE)";
		server_push_log("Shop: Claimed Relic " + _rd.name + _rtag + ".");
		server_broadcast_state();
		return;
	}

	if (_kind == "SHOP_REMOVE_CARD") {
		if (_shop.remove_used || array_length(srv.run_deck) <= RG_SHOP_MIN_DECK_SIZE) return;
		if (!variable_struct_exists(_act, "card_uid") || !is_numeric(_act.card_uid) || is_bool(_act.card_uid)) return;
		if (!rg_shop_can_afford_pick(RG_SHOP_COST_REMOVE)) return;

		var _uid = floor(_act.card_uid);
		var _rm_idx = -1;
		for (var _i = 0; _i < array_length(srv.run_deck); _i++) {
			if (srv.run_deck[_i].uid == _uid) {
				_rm_idx = _i;
				break;
			}
		}
		if (_rm_idx < 0) return;

		var _paid_rm = rg_shop_consume_pick(RG_SHOP_COST_REMOVE);
		if (_paid_rm < 0) return;

		var _rm_card = srv.run_deck[_rm_idx];
		array_delete(srv.run_deck, _rm_idx, 1);
		_shop.remove_used = true;

		var _rmtag = (_paid_rm > 0) ? (" (-" + string(_paid_rm) + " Chips)") : " (FREE)";
		server_push_log("Shop: Removed " + rg_shop_card_label(_rm_card) + _rmtag + ".");
		server_broadcast_state();
		return;
	}

	if (_kind == "SHOP_EXIT") {
		if (_shop.free_picks_left > 0 && rg_shop_has_any_available_offer()) return;
		rg_shop_exit_to_floor_map();
		return;
	}
}
