/// @description Classic 2v2 66-card deck builder, stateless stack evaluator, damage math, and deck tracker core

function deck_make_card(_uid, _card_type, _weight) {
	return {
		uid: _uid,
		card_type: _card_type,
		weight: _weight
	};
}

function deck_build_classic_2v2() {
	var _deck = [];
	var _uid = 1;

	// 45 base cards: [0x6, 1x10, 2x10, 3x10, 4x9]
	var _base_counts = [6, 10, 10, 10, 9];
	for (var _val = 0; _val <= 4; _val++) {
		for (var _copy = 0; _copy < _base_counts[_val]; _copy++) {
			array_push(_deck, deck_make_card(_uid, CARD_NORMAL, _val));
			_uid++;
		}
	}

	// 21 special cards (7 active types; Clamp, Mirror, EMP, Reverse, Surge archived for M2 Roguelike)
	var _spec_defs = [
		{ ctype: CARD_HEAVY,      weights: [1, 2, 2, 3] },
		{ ctype: CARD_MULTIPLIER, weights: [1, 1, 2, 3] },
		{ ctype: CARD_REDUCE,     weights: [-1, -1, -1, -1] },
		{ ctype: CARD_UNDO,       weights: [2, 3, 3] },
		{ ctype: CARD_RESET,      weights: [3, 4] },
		{ ctype: CARD_SKIP,       weights: [2, 3] },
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

function deck_draw_from_piles(_draw_pile, _discard_pile) {
	var _reshuffled = false;
	if (array_length(_draw_pile) == 0) {
		if (array_length(_discard_pile) > 0) {
			for (var _i = 0; _i < array_length(_discard_pile); _i++) {
				array_push(_draw_pile, _discard_pile[_i]);
			}
			array_resize(_discard_pile, 0);
			deck_shuffle_array(_draw_pile);
			_reshuffled = true;
		} else {
			return { card: undefined, reshuffled: false };
		}
	}
	var _card = _draw_pile[0];
	array_delete(_draw_pile, 0, 1);
	return { card: _card, reshuffled: _reshuffled };
}

function stack_evaluate(_raw_plays, _mod_id, _base_limit = LIMIT_MAX, _hooks = undefined) {
	var _mdef = modifier_get(_mod_id);
	var _echo = _mdef.special_echo_bonus;
	var _n = array_length(_raw_plays);
	var _active_nodes = [];
	var _undone_flags = array_create(_n, false);
	var _suppressed_flags = array_create(_n, false);
	var _emp_armed = false;

	var _has_hooks   = is_struct(_hooks);
	var _hook_owner  = (_has_hooks && variable_struct_exists(_hooks, "owner_seat")) ? _hooks.owner_seat : 0;
	var _h_zero_lim  = (_has_hooks && variable_struct_exists(_hooks, "zero_limit_bonus")) ? _hooks.zero_limit_bonus : 0;
	var _h_zero_bank = (_has_hooks && variable_struct_exists(_hooks, "zero_bank_delta")) ? _hooks.zero_bank_delta : 0;
	var _h_heavy_lim = (_has_hooks && variable_struct_exists(_hooks, "heavy_limit_bonus")) ? _hooks.heavy_limit_bonus : 0;
	var _h_mult_val  = (_has_hooks && variable_struct_exists(_hooks, "mult_value")) ? _hooks.mult_value : 2;
	var _h_echo_lim  = (_has_hooks && variable_struct_exists(_hooks, "first_special_limit_bonus")) ? _hooks.first_special_limit_bonus : 0;
	var _h_echo_bst  = (_has_hooks && variable_struct_exists(_hooks, "first_special_boost_reduce")) ? _hooks.first_special_boost_reduce : 0;
	var _h_skip_bank = (_has_hooks && variable_struct_exists(_hooks, "skip_bank_delta")) ? _hooks.skip_bank_delta : 0;
	var _h_reset_div = (_has_hooks && variable_struct_exists(_hooks, "reset_divisor")) ? _hooks.reset_divisor : 2;

	// Step A: Forward pass for one-shot EMP suppression and Undo reduction
	for (var _i = 0; _i < _n; _i++) {
		var _play = _raw_plays[_i];
		var _card = _play.card;
		var _rw = variable_struct_exists(_play, "rolled_weight") ? _play.rolled_weight : 0;
		var _pseat = variable_struct_exists(_play, "seat") ? _play.seat : -1;
		var _pfrozen = (variable_struct_exists(_play, "frozen_to_limit") && _play.frozen_to_limit);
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
			if (_uw != 0 || (_has_hooks && _pseat == _hook_owner && (_h_echo_lim > 0 || _h_echo_bst > 0))) {
				array_push(_active_nodes, {
					seat: _pseat,
					card_type: CARD_VIRTUAL_WEIGHT,
					weight: _card.weight,
					rolled_weight: 0,
					suppressed: true,
					counts_as_special: true,
					frozen_to_limit: _pfrozen,
					source_idx: _i
				});
			}
		} else {
			array_push(_active_nodes, {
				seat: _pseat,
				card_type: _card.card_type,
				weight: _card.weight,
				rolled_weight: _rw,
				suppressed: _sup,
				counts_as_special: false,
				frozen_to_limit: _pfrozen,
				source_idx: _i
			});
		}
	}

	// Step B: Recompute bank, effective_limit, next_mult, and turn_dir bottom-up
	var _bank_val = _mdef.start_bank;
	var _eff_limit = _base_limit;
	var _next_mult = 1;
	var _turn_dir = 1;
	var _has_prev_card = false;
	var _prev_delta = 0;
	var _prev_was_reset = false;
	var _owner_echo_used = false;
	var _hook_boost_reduction = 0;

	var _m = array_length(_active_nodes);
	for (var _k = 0; _k < _m; _k++) {
		var _node = _active_nodes[_k];
		var _in_mult = _next_mult;
		_next_mult = 1;
		var _sup = _node.suppressed;
		var _is_owner = (_has_hooks && _node.seat == _hook_owner);
		var _before = _bank_val;
		var _is_reset_now = false;

		if (_is_owner && !_owner_echo_used) {
			var _is_node_spec = (_node.card_type != CARD_NORMAL) && ((!_sup && _node.card_type != CARD_VIRTUAL_WEIGHT) || _node.counts_as_special);
			if (_is_node_spec) {
				_owner_echo_used = true;
				if (_h_echo_lim > 0) _eff_limit += _h_echo_lim;
				if (_h_echo_bst > 0) _hook_boost_reduction += _h_echo_bst;
			}
		}

		switch (_node.card_type) {
			case CARD_NORMAL:
				if (_node.weight == 0 && _mdef.zero_override < 0) {
					if (!_sup) {
						_eff_limit += 2 + (_is_owner ? _h_zero_lim : 0);
						if (_is_owner && _h_zero_bank != 0) _bank_val += _h_zero_bank;
					}
				} else {
					var _nv = (_node.weight == 0 && _mdef.zero_override >= 0) ? _mdef.zero_override : (_node.weight + _mdef.base_add);
					_bank_val += _nv * _in_mult;
					if (_node.weight == 0 && !_sup && _is_owner && _h_zero_bank != 0) {
						_bank_val += _h_zero_bank;
					}
				}
				break;
			case CARD_HEAVY:
				if (_is_owner && !_sup && _h_heavy_lim > 0) {
					_eff_limit += _h_heavy_lim;
				}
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
				if (!_sup) _next_mult = _is_owner ? _h_mult_val : 2;
				break;
			case CARD_REDUCE:
				var _rw_raw = _sup ? 0 : _node.weight;
				var _rw_base = (_rw_raw < 0 && _mdef.short_circuit) ? abs(_rw_raw) : _rw_raw;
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
					var _rdiv = (_is_owner && _h_reset_div > 2) ? _h_reset_div : 2;
					var _halved = (_rdiv > 2 && _bank_val <= 0) ? floor(_bank_val / 2) : floor(_bank_val / _rdiv);
					_bank_val = _halved + (_res_v * _in_mult);
					_is_reset_now = true;
				}
				break;
			case CARD_SKIP:
				var _sk_v = mod_apply_special_echo(_node.weight, _echo);
				_bank_val += _sk_v * _in_mult;
				if (_is_owner && !_sup && _h_skip_bank != 0) _bank_val += _h_skip_bank;
				break;
			case CARD_NULL:
				var _nl_v = mod_apply_special_echo(_node.weight, _echo);
				_bank_val += _nl_v * _in_mult;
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
				var _mir_base = (_sup || !_has_prev_card || _prev_was_reset) ? 0 : _prev_delta;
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

		if (_node.frozen_to_limit && _bank_val > _eff_limit) {
			_bank_val = _eff_limit;
		}

		if (_node.card_type != CARD_VIRTUAL_WEIGHT) {
			_has_prev_card = true;
			if (_is_reset_now) {
				_prev_was_reset = true;
				_prev_delta = 0;
			} else {
				_prev_was_reset = false;
				_prev_delta = _bank_val - _before;
			}
		}
	}

	return {
		bank: _bank_val,
		effective_limit: _eff_limit,
		next_mult: _next_mult,
		turn_dir: _turn_dir,
		emp_active: _emp_armed,
		undone_flags: _undone_flags,
		suppressed_flags: _suppressed_flags,
		hook_boost_reduction: _hook_boost_reduction
	};
}

function calc_round_damage(_excess, _mod_id, _hp_stake = 0, _is_empty_deck = false) {
	var _mdef = modifier_get(_mod_id);
	var _base_dmg = _is_empty_deck ? 2 : ((_excess <= 0) ? 0 : min(4, _excess));

	var _mod_pen = 0;
	if (_mdef.bonus_damage > 0) {
		if (_mdef.overload_heavy_only) {
			_mod_pen = (_base_dmg >= 2) ? _mdef.bonus_damage : 0;
		} else {
			_mod_pen = _mdef.bonus_damage;
		}
	}
	var _stake_pen = max(0, _hp_stake);
	var _total_dmg = _base_dmg + _mod_pen + _stake_pen;

	return {
		base_dmg: _base_dmg,
		mod_pen: _mod_pen,
		stake_pen: _stake_pen,
		total_dmg: _total_dmg
	};
}

function deck_build_unknown_pool(_known_uids) {
	var _full = deck_build_classic_2v2();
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

function tactical_build_deck_tracker(_st) {
	var _known = [];
	for (var _i = 0; _i < array_length(_st.my_hand); _i++) {
		array_push(_known, _st.my_hand[_i].uid);
	}
	for (var _i = 0; _i < array_length(_st.table_plays); _i++) {
		var _tp = _st.table_plays[_i];
		if (_tp.card != undefined) {
			array_push(_known, _tp.card.uid);
		}
	}
	if (variable_struct_exists(_st, "discard_pile_cards") && is_array(_st.discard_pile_cards)) {
		for (var _d = 0; _d < array_length(_st.discard_pile_cards); _d++) {
			array_push(_known, _st.discard_pile_cards[_d].uid);
		}
	}
	var _pool = deck_build_unknown_pool(_known);
	var _norm_rem = [0, 0, 0, 0, 0];
	var _spec_types = [CARD_HEAVY, CARD_MULTIPLIER, CARD_REDUCE, CARD_UNDO, CARD_RESET, CARD_SKIP, CARD_NULL];
	var _spec_totals = [4, 4, 4, 3, 2, 2, 2];
	var _spec_rem = array_create(7, 0);

	for (var _i = 0; _i < array_length(_pool); _i++) {
		var _c = _pool[_i];
		if (_c.card_type == CARD_NORMAL) {
			_norm_rem[clamp(_c.weight, 0, 4)]++;
		} else {
			for (var _s = 0; _s < 7; _s++) {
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

// Deterministic hover preview ONLY for HUD (Bank -> New Bank / Limit -> New Limit, zero probability solver)
function tactical_eval_hover_preview(_st, _hover_card) {
	var _tplays = _st.table_plays;
	var _tlen = array_length(_tplays);
	var _cand = array_create(_tlen + 1);
	for (var _i = 0; _i < _tlen; _i++) {
		_cand[_i] = {
			seat: _tplays[_i].seat,
			card: _tplays[_i].card,
			rolled_weight: _tplays[_i].rolled_weight,
			frozen_to_limit: (variable_struct_exists(_tplays[_i], "frozen_to_limit") && _tplays[_i].frozen_to_limit)
		};
	}
	_cand[_tlen] = { seat: _st.your_seat, card: _hover_card, rolled_weight: 0 };
	var _hooks = (variable_struct_exists(_st, "mode_id") && _st.mode_id == MODE_ROGUELIKE && variable_struct_exists(_st, "relics"))
		? rg_build_stack_hooks(_st.relics, _st.your_seat)
		: undefined;
	var _ev = stack_evaluate(_cand, _st.mod_id, _st.round_limit, _hooks);
	var _would_bust = (_ev.bank > _ev.effective_limit);
	var _sn_save = (_would_bust && variable_struct_exists(_st, "safety_net_ready") && _st.safety_net_ready);
	return {
		self_bust: (_would_bust && !_sn_save),
		safety_net_save: _sn_save,
		preview_bank: _sn_save ? _ev.effective_limit : _ev.bank,
		preview_eff_limit: _ev.effective_limit
	};
}
