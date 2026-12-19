/// @description 77-card deck builder (12 special types), Pity deal, stack evaluator v2.3, damage math, and tactical estimators

function deck_make_card(_uid, _card_type, _weight) {
	return {
		uid: _uid,
		card_type: _card_type,
		weight: _weight
	};
}

function deck_build_75() {
	var _deck = [];
	var _uid = 1;

	// 45 base cards (60%): v2.2 distribution [0x6, 1x10, 2x10, 3x10, 4x9]
	var _base_counts = [6, 10, 10, 10, 9];
	for (var _val = 0; _val <= 4; _val++) {
		for (var _copy = 0; _copy < _base_counts[_val]; _copy++) {
			array_push(_deck, deck_make_card(_uid, CARD_NORMAL, _val));
			_uid++;
		}
	}

	// 32 special cards (12 types, v2.2 balanced weights)
	var _spec_defs = [
		{ ctype: CARD_HEAVY,      weights: [1, 2, 2, 3] },
		{ ctype: CARD_MULTIPLIER, weights: [1, 1, 2, 3] },
		{ ctype: CARD_REDUCE,     weights: [-1, -1, -1, -1] },
		{ ctype: CARD_UNDO,       weights: [2, 3, 3] },
		{ ctype: CARD_REVERSE,    weights: [1, 1, 1] },
		{ ctype: CARD_RESET,      weights: [3, 4] },
		{ ctype: CARD_SKIP,       weights: [2, 3] },
		{ ctype: CARD_CLAMP,      weights: [0, 0] },
		{ ctype: CARD_EMP,        weights: [1, 1] },
		{ ctype: CARD_MIRROR,     weights: [0, 0] },
		{ ctype: CARD_SURGE,      weights: [0, 0] },
		{ ctype: CARD_NULL,       weights: [0, 0] }
	];
	for (var _t = 0; _t < array_length(_spec_defs); _t++) {
		var _sd = _spec_defs[_t];
		for (var _wi = 0; _wi < array_length(_sd.weights); _wi++) {
			array_push(_deck, deck_make_card(_uid, _sd.ctype, _sd.weights[_wi]));
			_uid++;
		}
	}

	return _deck;
}

function deck_shuffle_array(_arr) {
	var _n = array_length(_arr);
	for (var _i = _n - 1; _i > 0; _i--) {
		var _j = irandom(_i);
		var _tmp = _arr[_i];
		_arr[_i] = _arr[_j];
		_arr[_j] = _tmp;
	}
	return _arr;
}

function card_is_safe_control(_card) {
	if (_card.card_type == CARD_NORMAL && _card.weight <= 1) return true;
	if (_card.card_type == CARD_REDUCE) return true;
	if (_card.card_type == CARD_RESET) return true;
	if (_card.card_type == CARD_UNDO) return true;
	if (_card.card_type == CARD_NULL) return true;
	return false;
}

function hand_passes_pity(_hand, _hand_size) {
	var _spec_count = 0;
	var _safe_count = 0;
	var _maxes_count = 0;
	var _n = array_length(_hand);
	for (var _i = 0; _i < _n; _i++) {
		var _c = _hand[_i];
		if (card_is_special(_c.card_type)) _spec_count++;
		if (card_is_safe_control(_c)) _safe_count++;
		if (_c.card_type == CARD_NORMAL && _c.weight == 4) _maxes_count++;
	}

	var _min_spec = 1;
	var _max_spec = (_hand_size <= 4) ? 2 : 3;
	if (_spec_count < _min_spec || _spec_count > _max_spec) return false;
	if (_safe_count < 1) return false;
	if (_maxes_count >= _hand_size) return false;
	return true;
}

function deck_deal_with_pity(_hand_size) {
	var _hands = [[], [], [], []];
	var _remaining = [];
	var _found = false;

	for (var _attempt = 0; _attempt < 80; _attempt++) {
		var _deck = deck_build_75();
		deck_shuffle_array(_deck);

		_hands = [[], [], [], []];
		var _idx = 0;
		for (var _s = 0; _s < 4; _s++) {
			for (var _c = 0; _c < _hand_size; _c++) {
				array_push(_hands[_s], _deck[_idx]);
				_idx++;
			}
		}

		var _all_ok = true;
		for (var _s = 0; _s < 4; _s++) {
			if (!hand_passes_pity(_hands[_s], _hand_size)) {
				_all_ok = false;
				break;
			}
		}

		if (_all_ok) {
			_remaining = [];
			for (var _r = _idx; _r < array_length(_deck); _r++) {
				array_push(_remaining, _deck[_r]);
			}
			_found = true;
			break;
		}
	}

	// Deterministic swap repair fallback
	if (!_found) {
		var _deck = deck_build_75();
		deck_shuffle_array(_deck);
		_hands = [[], [], [], []];
		var _idx = 0;
		for (var _s = 0; _s < 4; _s++) {
			for (var _c = 0; _c < _hand_size; _c++) {
				array_push(_hands[_s], _deck[_idx]);
				_idx++;
			}
		}
		_remaining = [];
		for (var _r = _idx; _r < array_length(_deck); _r++) {
			array_push(_remaining, _deck[_r]);
		}

		var _max_spec = (_hand_size <= 4) ? 2 : 3;
		for (var _s = 0; _s < 4; _s++) {
			var _guard = 0;
			while (!hand_passes_pity(_hands[_s], _hand_size) && _guard < 24) {
				_guard++;
				var _spec_c = 0;
				var _safe_c = 0;
				for (var _i = 0; _i < _hand_size; _i++) {
					if (card_is_special(_hands[_s][_i].card_type)) _spec_c++;
					if (card_is_safe_control(_hands[_s][_i])) _safe_c++;
				}

				var _swap_hand_idx = -1;
				var _want_special = -1;
				var _want_safe = false;

				if (_spec_c > _max_spec) {
					for (var _i = 0; _i < _hand_size; _i++) {
						if (card_is_special(_hands[_s][_i].card_type)) { _swap_hand_idx = _i; break; }
					}
					_want_special = 0;
				} else if (_spec_c < 1) {
					for (var _i = 0; _i < _hand_size; _i++) {
						if (!card_is_special(_hands[_s][_i].card_type) && !card_is_safe_control(_hands[_s][_i])) {
							_swap_hand_idx = _i; break;
						}
					}
					if (_swap_hand_idx < 0) _swap_hand_idx = 0;
					_want_special = 1;
				} else if (_safe_c < 1) {
					for (var _i = 0; _i < _hand_size; _i++) {
						if (!card_is_safe_control(_hands[_s][_i])) { _swap_hand_idx = _i; break; }
					}
					_want_safe = true;
				}

				if (_swap_hand_idx < 0) break;

				var _rem_idx = -1;
				for (var _j = 0; _j < array_length(_remaining); _j++) {
					var _rc = _remaining[_j];
					if (_want_safe && !card_is_safe_control(_rc)) continue;
					if (_want_special == 0 && card_is_special(_rc.card_type)) continue;
					if (_want_special == 1 && !card_is_special(_rc.card_type)) continue;
					_rem_idx = _j;
					break;
				}
				if (_rem_idx < 0) break;

				var _tmp = _hands[_s][_swap_hand_idx];
				_hands[_s][_swap_hand_idx] = _remaining[_rem_idx];
				_remaining[_rem_idx] = _tmp;
			}
		}
	}

	return {
		hands: _hands,
		draw_pile: _remaining
	};
}

function stack_evaluate(_raw_plays, _mod_id, _base_limit = LIMIT_MAX) {
	var _mdef = modifier_get(_mod_id);
	var _echo = _mdef.special_echo_bonus;
	var _n = array_length(_raw_plays);
	var _active_nodes = [];
	var _undone_flags = array_create(_n, false);
	var _suppressed_flags = array_create(_n, false);
	var _emp_armed = false;

	// Step A: Forward pass for one-shot EMP suppression and Undo reduction
	for (var _i = 0; _i < _n; _i++) {
		var _play = _raw_plays[_i];
		var _card = _play.card;
		var _rw = variable_struct_exists(_play, "rolled_weight") ? _play.rolled_weight : 0;
		var _sup = _emp_armed;
		_emp_armed = false;
		if (_sup) {
			_suppressed_flags[_i] = true;
		}

		if (_card.card_type == CARD_EMP && !_sup) {
			_emp_armed = true;
		}

		if (_card.card_type == CARD_UNDO && !_sup) {
			var _alen = array_length(_active_nodes);
			if (_alen > 0) {
				var _removed = _active_nodes[_alen - 1];
				array_pop(_active_nodes);
				if (_removed.source_idx >= 0 && _removed.source_idx < _n) {
					_undone_flags[_removed.source_idx] = true;
				}
			}
			var _uw = mod_apply_special_echo(_card.weight, _echo);
			if (_uw != 0) {
				array_push(_active_nodes, {
					card_type: CARD_VIRTUAL_WEIGHT,
					weight: _card.weight,
					rolled_weight: 0,
					suppressed: true,
					source_idx: _i
				});
			}
		} else {
			array_push(_active_nodes, {
				card_type: _card.card_type,
				weight: _card.weight,
				rolled_weight: _rw,
				suppressed: _sup,
				source_idx: _i
			});
		}
	}

	// Step B: Recompute bank, effective_limit, next_mult, and turn_dir bottom-up
	var _bank_val = _mdef.start_bank;
	var _eff_limit = _base_limit;
	var _next_mult = 1;
	var _turn_dir = 1;
	var _prev_delta = 0;
	var _prev_was_reset = false;

	var _m = array_length(_active_nodes);
	for (var _k = 0; _k < _m; _k++) {
		var _node = _active_nodes[_k];
		var _in_mult = _next_mult;
		_next_mult = 1;
		var _sup = _node.suppressed;
		var _before = _bank_val;
		var _is_reset_now = false;

		switch (_node.card_type) {
			case CARD_NORMAL:
				if (_node.weight == 0 && _mdef.zero_override < 0) {
					_eff_limit += 2;
				} else {
					var _nv = (_node.weight == 0 && _mdef.zero_override >= 0) ? _mdef.zero_override : (_node.weight + _mdef.base_add);
					_bank_val += _nv * _in_mult;
				}
				break;
			case CARD_HEAVY:
				var _hw = mod_apply_special_echo(_node.weight, _echo);
				var _eff_base = _hw * _in_mult;
				var _bank_after = _bank_val + _eff_base;
				if (!_sup && _bank_after <= _eff_limit) {
					_bank_val = min(_bank_after + 5, _eff_limit);
				} else {
					_bank_val = _bank_after;
				}
				break;
			case CARD_MULTIPLIER:
				var _mw_v = mod_apply_special_echo(_node.weight, _echo);
				_bank_val += _mw_v * _in_mult;
				if (!_sup) _next_mult = 2;
				break;
			case CARD_REDUCE:
				var _rw_base = (_node.weight < 0 && _mdef.short_circuit) ? abs(_node.weight) : _node.weight;
				var _rw_v = mod_apply_special_echo(_rw_base, _echo);
				_bank_val += _rw_v * _in_mult;
				break;
			case CARD_REVERSE:
				var _rev_v = mod_apply_special_echo(_node.weight, _echo);
				_bank_val += _rev_v * _in_mult;
				if (!_sup) _turn_dir = -_turn_dir;
				break;
			case CARD_RESET:
				var _res_v = mod_apply_special_echo(_node.weight, _echo);
				if (_sup) {
					_bank_val += _res_v * _in_mult;
				} else {
					_bank_val = floor(_bank_val / 2) + (_res_v * _in_mult);
					_is_reset_now = true;
				}
				break;
			case CARD_SKIP:
			case CARD_NULL:
				var _sk_v = mod_apply_special_echo(_node.weight, _echo);
				_bank_val += _sk_v * _in_mult;
				break;
			case CARD_CLAMP:
				var _cl_v = mod_apply_special_echo(_node.weight, _echo);
				_bank_val += _cl_v * _in_mult;
				if (!_sup) _eff_limit = max(1, _eff_limit - 2);
				break;
			case CARD_EMP:
				var _em_v = mod_apply_special_echo(_node.weight, _echo);
				_bank_val += _em_v * _in_mult;
				break;
			case CARD_MIRROR:
				var _mir_base = (_sup || _k == 0 || _prev_was_reset) ? 0 : _prev_delta;
				var _mir_v = mod_apply_special_echo(_mir_base, _echo);
				_bank_val += _mir_v * _in_mult;
				break;
			case CARD_SURGE:
				var _sur_base = 0;
				if (!_sup) {
					_sur_base = (_node.rolled_weight < 0 && _mdef.short_circuit) ? abs(_node.rolled_weight) : _node.rolled_weight;
				}
				var _sur_v = mod_apply_special_echo(_sur_base, _echo);
				_bank_val += _sur_v * _in_mult;
				break;
			case CARD_UNDO:
			case CARD_VIRTUAL_WEIGHT:
				var _vw_v = mod_apply_special_echo(_node.weight, _echo);
				_bank_val += _vw_v * _in_mult;
				break;
		}

		if (_is_reset_now) {
			_prev_was_reset = true;
			_prev_delta = 0;
		} else {
			_prev_was_reset = false;
			_prev_delta = _bank_val - _before;
		}
	}

	return {
		bank: _bank_val,
		effective_limit: _eff_limit,
		next_mult: _next_mult,
		turn_dir: _turn_dir,
		emp_active: _emp_armed,
		undone_flags: _undone_flags,
		suppressed_flags: _suppressed_flags
	};
}

function calc_round_damage(_excess, _is_false_check, _losing_team, _bidding_team, _mod_id, _mode_id = MODE_COUNTING, _hp_stake = 0) {
	var _mdef = modifier_get(_mod_id);
	var _base_dmg = 0;

	if (_is_false_check) {
		_base_dmg = 1;
	} else if (_excess <= 0) {
		_base_dmg = 0;
	} else if (_mode_id == MODE_BLUFF) {
		_base_dmg = min(4, (_excess + 1) div 2);
	} else {
		_base_dmg = min(4, _excess);
	}

	var _bid_pen = 0;
	var _mod_pen = 0;
	if (_mdef.bonus_damage > 0) {
		if (_mdef.overload_heavy_only) {
			_mod_pen = (!_is_false_check && _base_dmg >= 2) ? _mdef.bonus_damage : 0;
		} else {
			_mod_pen = _mdef.bonus_damage;
		}
	}
	var _stake_pen = max(0, _hp_stake);
	var _total_dmg = _base_dmg + _bid_pen + _mod_pen + _stake_pen;

	return {
		base_dmg: _base_dmg,
		bid_pen: _bid_pen,
		mod_pen: _mod_pen,
		stake_pen: _stake_pen,
		total_dmg: _total_dmg
	};
}

function deck_build_unknown_pool(_known_uids) {
	var _full = deck_build_75();
	var _pool = [];
	var _klen = array_length(_known_uids);
	for (var _i = 0; _i < array_length(_full); _i++) {
		var _c = _full[_i];
		var _seen = false;
		for (var _k = 0; _k < _klen; _k++) {
			if (_known_uids[_k] == _c.uid) {
				_seen = true;
				break;
			}
		}
		if (!_seen) {
			array_push(_pool, _c);
		}
	}
	return _pool;
}

function tactical_eval_hand_strength(_hand, _mod_id) {
	var _mdef = modifier_get(_mod_id);
	var _n = array_length(_hand);
	var _delta = 0;
	var _ctrl = 0;
	var _wsum = 0;

	for (var _i = 0; _i < _n; _i++) {
		var _c = _hand[_i];
		var _ct = _c.card_type;
		var _w = _c.weight;
		_wsum += card_get_effective_weight(_c, _mod_id, 0);

		switch (_ct) {
			case CARD_RESET:
				_delta += 10;
				_ctrl++;
				break;
			case CARD_UNDO:
				_delta += 8;
				_ctrl++;
				break;
			case CARD_NORMAL:
				if (_w == 0) {
					if (_mdef.zero_override < 0) { _delta += 9; _ctrl++; }
					else { _delta -= 2; }
				} else if (_w == 1) {
					_delta += 1;
					_ctrl++;
				} else if (_w == 2) {
					_delta += 2;
				} else if (_w == 3) {
					_delta -= 2;
				} else if (_w == 4) {
					_delta -= 4;
				}
				break;
			case CARD_REDUCE:
				if (_mdef.short_circuit) {
					_delta -= 2;
				} else {
					_delta += (_mdef.special_echo_bonus > 0) ? 9 : 7;
					_ctrl++;
				}
				break;
			case CARD_HEAVY:
				_delta += 6;
				break;
			case CARD_SKIP:
				_delta += 5;
				break;
			case CARD_MULTIPLIER:
				_delta += 4;
				break;
			case CARD_SURGE:
				_delta += _mdef.short_circuit ? -2 : 3;
				break;
			case CARD_REVERSE:
				_delta += 2;
				break;
			case CARD_CLAMP:
				_delta += 1;
				break;
			case CARD_EMP:
				_delta += 1;
				break;
			case CARD_MIRROR:
				_delta += 0;
				break;
			case CARD_NULL:
				_delta += 14;
				_ctrl++;
				break;
		}
	}

	var _scale = (_n <= 4) ? 1.35 : 1.0;
	var _rating = clamp(round(50 + _delta * _scale), 0, 100);
	var _tier = "SREDNIA";
	if (_rating < 38) _tier = "SLABA";
	else if (_rating >= 75) _tier = "B. MOCNA";
	else if (_rating >= 57) _tier = "MOCNA";

	return {
		rating: _rating,
		tier: _tier,
		ctrl_count: _ctrl,
		weight_sum: _wsum
	};
}

function tactical_eval_bluff_monte_carlo(_st, _iters = 250) {
	var _tplays = _st.table_plays;
	var _tlen = array_length(_tplays);
	var _known = [];
	var _my_sum = 0;
	var _hidden_slots = [];

	for (var _i = 0; _i < array_length(_st.my_hand); _i++) {
		array_push(_known, _st.my_hand[_i].uid);
	}
	if (variable_struct_exists(_st, "my_known_partner_cards") && is_array(_st.my_known_partner_cards)) {
		for (var _k = 0; _k < array_length(_st.my_known_partner_cards); _k++) {
			array_push(_known, _st.my_known_partner_cards[_k].uid);
		}
	}

	var _base_plays = array_create(_tlen);
	for (var _i = 0; _i < _tlen; _i++) {
		var _tp = _tplays[_i];
		if (!_tp.hidden && _tp.card != undefined) {
			array_push(_known, _tp.card.uid);
			_my_sum += card_get_effective_weight(_tp.card, _st.mod_id, _tp.rolled_weight);
			_base_plays[_i] = {
				card: _tp.card,
				rolled_weight: _tp.rolled_weight
			};
		} else {
			array_push(_hidden_slots, _i);
			_base_plays[_i] = {
				card: undefined,
				rolled_weight: 0
			};
		}
	}

	var _pool = deck_build_unknown_pool(_known);
	var _plen = array_length(_pool);
	var _hlen = array_length(_hidden_slots);
	if (_tlen == 0 || _hlen > _plen) {
		var _mdef = modifier_get(_st.mod_id);
		return {
			my_sum: _my_sum,
			est_bank: _mdef.start_bank,
			p25: _mdef.start_bank,
			p75: _mdef.start_bank,
			risk_pct: 0
		};
	}

	var _banks = array_create(_iters, 0);
	var _bust_cnt = 0;
	var _sum_bank = 0;

	for (var _it = 0; _it < _iters; _it++) {
		// Partial Fisher-Yates in-place (zero allocations inside loop)
		for (var _h = 0; _h < _hlen; _h++) {
			var _j = _h + irandom(_plen - 1 - _h);
			var _tmp = _pool[_h];
			_pool[_h] = _pool[_j];
			_pool[_j] = _tmp;

			var _slot_idx = _hidden_slots[_h];
			var _pc = _pool[_h];
			_base_plays[_slot_idx].card = _pc;
			_base_plays[_slot_idx].rolled_weight = (_pc.card_type == CARD_SURGE) ? ((irandom(1) == 0) ? SURGE_LO : SURGE_HI) : 0;
		}
		var _ev = stack_evaluate(_base_plays, _st.mod_id, _st.round_limit);
		_banks[_it] = _ev.bank;
		_sum_bank += _ev.bank;
		if (_ev.bank > _ev.effective_limit) {
			_bust_cnt++;
		}
	}

	array_sort(_banks, true);
	var _p25 = _banks[clamp(floor(_iters * 0.25), 0, _iters - 1)];
	var _p75 = _banks[clamp(floor(_iters * 0.75), 0, _iters - 1)];
	return {
		my_sum: _my_sum,
		est_bank: round(_sum_bank / _iters),
		p25: _p25,
		p75: _p75,
		risk_pct: round((_bust_cnt * 100) / _iters)
	};
}

function tactical_build_deck_tracker(_st) {
	var _known = [];
	for (var _i = 0; _i < array_length(_st.my_hand); _i++) {
		array_push(_known, _st.my_hand[_i].uid);
	}
	for (var _i = 0; _i < array_length(_st.table_plays); _i++) {
		var _tp = _st.table_plays[_i];
		if (!_tp.hidden && _tp.card != undefined) {
			array_push(_known, _tp.card.uid);
		}
	}
	if (variable_struct_exists(_st, "my_known_partner_cards") && is_array(_st.my_known_partner_cards)) {
		for (var _k = 0; _k < array_length(_st.my_known_partner_cards); _k++) {
			array_push(_known, _st.my_known_partner_cards[_k].uid);
		}
	}
	var _pool = deck_build_unknown_pool(_known);
	var _norm_rem = [0, 0, 0, 0, 0];
	var _spec_types = [CARD_HEAVY, CARD_MULTIPLIER, CARD_REDUCE, CARD_UNDO, CARD_REVERSE, CARD_RESET, CARD_SKIP, CARD_CLAMP, CARD_EMP, CARD_MIRROR, CARD_SURGE, CARD_NULL];
	var _spec_totals = [4, 4, 4, 3, 3, 2, 2, 2, 2, 2, 2, 2];
	var _spec_rem = array_create(12, 0);

	for (var _i = 0; _i < array_length(_pool); _i++) {
		var _c = _pool[_i];
		if (_c.card_type == CARD_NORMAL) {
			_norm_rem[clamp(_c.weight, 0, 4)]++;
		} else {
			for (var _s = 0; _s < 12; _s++) {
				if (_spec_types[_s] == _c.card_type) {
					_spec_rem[_s]++;
					break;
				}
			}
		}
	}

	return {
		pool: _pool,
		total_unknown: array_length(_pool),
		norm_rem: _norm_rem,
		spec_types: _spec_types,
		spec_totals: _spec_totals,
		spec_rem: _spec_rem
	};
}

function tactical_eval_counting_hover(_st, _hover_card) {
	var _tplays = _st.table_plays;
	var _tlen = array_length(_tplays);
	var _base_plays = array_create(_tlen + 1);
	var _known = [];

	for (var _i = 0; _i < array_length(_st.my_hand); _i++) {
		array_push(_known, _st.my_hand[_i].uid);
	}
	for (var _i = 0; _i < _tlen; _i++) {
		var _tp = _tplays[_i];
		if (!_tp.hidden && _tp.card != undefined) {
			array_push(_known, _tp.card.uid);
			_base_plays[_i] = { card: _tp.card, rolled_weight: _tp.rolled_weight };
		}
	}

	var _pre_ev = (_tlen > 0) ? stack_evaluate(_tplays, _st.mod_id, _st.round_limit) : { emp_active: false };
	var _emp_now = _pre_ev.emp_active;

	// Handle hover card (Surge 50/50 split: -2 / +3)
	var _rolls = (_hover_card.card_type == CARD_SURGE && !_emp_now) ? [SURGE_LO, SURGE_HI] : [0];
	var _self_bust_sum = 0;
	var _worst_eval = undefined;
	var _prev_bank_lo = 999999;
	var _prev_bank_hi = -999999;

	for (var _ri = 0; _ri < array_length(_rolls); _ri++) {
		_base_plays[_tlen] = { card: _hover_card, rolled_weight: _rolls[_ri] };
		var _ev = stack_evaluate(_base_plays, _st.mod_id, _st.round_limit);
		if (_ev.bank > _ev.effective_limit) {
			_self_bust_sum += 1;
		}
		if (_ev.bank < _prev_bank_lo) _prev_bank_lo = _ev.bank;
		if (_ev.bank > _prev_bank_hi) _prev_bank_hi = _ev.bank;
		_worst_eval = _ev;
	}
	var _self_bust_pct = round((_self_bust_sum * 100) / array_length(_rolls));
	var _is_surge_split = (array_length(_rolls) > 1);
	var _prev_eff_lim = (_worst_eval != undefined) ? _worst_eval.effective_limit : _st.round_limit;

	var _is_skip_act = (_hover_card.card_type == CARD_SKIP && !_emp_now);
	var _fl = variable_struct_exists(_st, "forced_plays_left") ? _st.forced_plays_left : 1;
	var _stay_self = (_fl >= 2 && !_is_skip_act);
	var _next_seat = _stay_self ? _st.active_seat : ((_st.active_seat + _worst_eval.turn_dir + 8) mod 4);
	var _next_is_self = (_next_seat == _st.your_seat);
	var _next_is_partner = (!_next_is_self && seat_get_team(_next_seat) == seat_get_team(_st.your_seat));
	var _h = _st.players[_next_seat].hand_count;

	if (_self_bust_pct >= 100) {
		return {
			self_bust_pct: 100,
			next_seat: _next_seat,
			next_is_self: _next_is_self,
			next_is_partner: _next_is_partner,
			bust_pct: 100,
			deadly_num: 0,
			pool_total: 0,
			preview_bank_lo: _prev_bank_lo,
			preview_bank_hi: _prev_bank_hi,
			preview_eff_limit: _prev_eff_lim,
			is_surge_split: _is_surge_split
		};
	}

	// Build unknown pool (subtract all known partner cards from K-za-K trade)
	var _kp_in_hand = [];
	if (variable_struct_exists(_st, "my_known_partner_cards") && is_array(_st.my_known_partner_cards)) {
		for (var _ki = 0; _ki < array_length(_st.my_known_partner_cards); _ki++) {
			var _kc = _st.my_known_partner_cards[_ki];
			var _already = false;
			for (var _ku = 0; _ku < array_length(_known); _ku++) {
				if (_known[_ku] == _kc.uid) { _already = true; break; }
			}
			if (!_already) {
				array_push(_known, _kc.uid);
				array_push(_kp_in_hand, _kc);
			}
		}
	}
	var _pool = deck_build_unknown_pool(_known);
	var _n_pool = array_length(_pool);

	// Group unique (card_type, weight) variants for fast exact evaluation
	var _v_cards = [];
	var _v_counts = [];
	for (var _i = 0; _i < _n_pool; _i++) {
		var _pc = _pool[_i];
		var _found_v = -1;
		for (var _v = 0; _v < array_length(_v_cards); _v++) {
			if (_v_cards[_v].card_type == _pc.card_type && _v_cards[_v].weight == _pc.weight) {
				_found_v = _v;
				break;
			}
		}
		if (_found_v >= 0) {
			_v_counts[_found_v]++;
		} else {
			array_push(_v_cards, _pc);
			array_push(_v_counts, 1);
		}
	}

	var _cand_plays = array_create(_tlen + 2);
	for (var _i = 0; _i < _tlen; _i++) _cand_plays[_i] = _base_plays[_i];

	var _deadly_total = 0;
	var _prob_total = 0;
	var _surv_rolls = 0;
	for (var _ri = 0; _ri < array_length(_rolls); _ri++) {
		_base_plays[_tlen] = { card: _hover_card, rolled_weight: _rolls[_ri] };
		_cand_plays[_tlen] = { card: _hover_card, rolled_weight: _rolls[_ri] };
		var _ev1 = stack_evaluate(_base_plays, _st.mod_id, _st.round_limit);
		if (_ev1.bank > _ev1.effective_limit) continue;
		_surv_rolls++;

		// Exact known partner cards handling (Surge 50/50 split + H - known_count)
		var _p_known_kill = 1.0;
		var _h_rem = _h;
		if (_next_is_partner && array_length(_kp_in_hand) > 0 && _h > 0) {
			for (var _kp = 0; _kp < array_length(_kp_in_hand); _kp++) {
				var _kcard = _kp_in_hand[_kp];
				_h_rem = max(0, _h_rem - 1);
				if (_kcard.card_type == CARD_SURGE && !_ev1.emp_active) {
					_cand_plays[_tlen + 1] = { card: _kcard, rolled_weight: SURGE_LO };
					var _ke_lo = stack_evaluate(_cand_plays, _st.mod_id, _st.round_limit);
					_cand_plays[_tlen + 1] = { card: _kcard, rolled_weight: SURGE_HI };
					var _ke_hi = stack_evaluate(_cand_plays, _st.mod_id, _st.round_limit);
					var _kfrac = ((_ke_lo.bank > _ke_lo.effective_limit) ? 0.5 : 0) + ((_ke_hi.bank > _ke_hi.effective_limit) ? 0.5 : 0);
					_p_known_kill *= _kfrac;
				} else {
					_cand_plays[_tlen + 1] = { card: _kcard, rolled_weight: 0 };
					var _ke = stack_evaluate(_cand_plays, _st.mod_id, _st.round_limit);
					_p_known_kill *= (_ke.bank > _ke.effective_limit) ? 1.0 : 0.0;
				}
			}
			if (_p_known_kill <= 0) {
				continue;
			}
		}

		var _deadly_r = 0;
		for (var _v = 0; _v < array_length(_v_cards); _v++) {
			var _vc = _v_cards[_v];
			var _cnt = _v_counts[_v];
			if (_vc.card_type == CARD_SURGE && !_ev1.emp_active) {
				_cand_plays[_tlen + 1] = { card: _vc, rolled_weight: SURGE_LO };
				var _e_lo = stack_evaluate(_cand_plays, _st.mod_id, _st.round_limit);
				_cand_plays[_tlen + 1] = { card: _vc, rolled_weight: SURGE_HI };
				var _e_hi = stack_evaluate(_cand_plays, _st.mod_id, _st.round_limit);
				var _kill_frac = ((_e_lo.bank > _e_lo.effective_limit) ? 0.5 : 0) + ((_e_hi.bank > _e_hi.effective_limit) ? 0.5 : 0);
				_deadly_r += _cnt * _kill_frac;
			} else {
				_cand_plays[_tlen + 1] = { card: _vc, rolled_weight: 0 };
				var _ec = stack_evaluate(_cand_plays, _st.mod_id, _st.round_limit);
				if (_ec.bank > _ec.effective_limit) {
					_deadly_r += _cnt;
				}
			}
		}
		_deadly_total += _deadly_r;

		var _p_r = 0;
		if (_next_is_partner && array_length(_kp_in_hand) > 0 && _h > 0) {
			if (_h_rem <= 0) {
				_p_r = _p_known_kill;
			} else if (_n_pool > 0 && _deadly_r >= _h_rem) {
				_p_r = _p_known_kill;
				for (var _i = 0; _i < _h_rem; _i++) {
					_p_r *= max(0, (_deadly_r - _i)) / max(1, (_n_pool - _i));
				}
				_p_r = clamp(_p_r, 0, 1);
			}
		} else if (_n_pool > 0) {
			if (_h <= 0) {
				_p_r = clamp(_deadly_r / _n_pool, 0, 1);
			} else if (_deadly_r >= _h) {
				_p_r = 1.0;
				for (var _i = 0; _i < _h; _i++) {
					_p_r *= max(0, (_deadly_r - _i)) / max(1, (_n_pool - _i));
				}
				_p_r = clamp(_p_r, 0, 1);
			}
		}
		_prob_total += _p_r;
	}

	var _b = (_surv_rolls > 0) ? (_deadly_total / _surv_rolls) : _n_pool;
	var _p_bust = (_surv_rolls > 0) ? (_prob_total / _surv_rolls) : 1.0;

	return {
		self_bust_pct: _self_bust_pct,
		next_seat: _next_seat,
		next_is_self: _next_is_self,
		next_is_partner: _next_is_partner,
		bust_pct: round(_p_bust * 100),
		deadly_num: round(_b * 10) / 10,
		pool_total: _n_pool,
		preview_bank_lo: _prev_bank_lo,
		preview_bank_hi: _prev_bank_hi,
		preview_eff_limit: _prev_eff_lim,
		is_surge_split: _is_surge_split
	};
}
