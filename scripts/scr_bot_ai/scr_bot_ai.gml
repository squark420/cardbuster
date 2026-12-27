/// @description Server-side Bot AI policies (Safe / Tactical) and internal tactical evaluators

// Internal helper used exclusively by Bot_Tactical bidding & limit selection (not exposed in HUD)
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
	var _tier = "AVERAGE";
	if (_rating < 38) _tier = "WEAK";
	else if (_rating >= 75) _tier = "VERY STRONG";
	else if (_rating >= 57) _tier = "STRONG";

	return {
		rating: _rating,
		tier: _tier,
		ctrl_count: _ctrl,
		weight_sum: _wsum
	};
}

// Internal hypergeometric evaluator used exclusively by Bot_Tactical on the server (never shown in HUD)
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
		if (_tp.card != undefined) {
			array_push(_known, _tp.card.uid);
			_base_plays[_i] = {
				seat: _tp.seat,
				card: _tp.card,
				rolled_weight: _tp.rolled_weight,
				frozen_to_limit: (variable_struct_exists(_tp, "frozen_to_limit") && _tp.frozen_to_limit)
			};
		}
	}

	var _hooks = (variable_struct_exists(_st, "mode_id") && _st.mode_id == MODE_ROGUELIKE && variable_struct_exists(_st, "relics"))
		? rg_build_stack_hooks(_st.relics, 0)
		: undefined;
	var _pre_ev = (_tlen > 0) ? stack_evaluate(_tplays, _st.mod_id, _st.round_limit, _hooks) : { emp_active: false };
	var _emp_now = _pre_ev.emp_active;

	_base_plays[_tlen] = { seat: _st.active_seat, card: _hover_card, rolled_weight: 0 };
	var _ev1 = stack_evaluate(_base_plays, _st.mod_id, _st.round_limit, _hooks);
	var _self_bust_pct = (_ev1.bank > _ev1.effective_limit) ? 100 : 0;

	var _is_skip_act = (_hover_card.card_type == CARD_SKIP && !_emp_now);
	var _fl = variable_struct_exists(_st, "forced_plays_left") ? _st.forced_plays_left : 1;
	var _stay_self = (_fl >= 2 && !_is_skip_act);
	var _sc_h = max(1, array_length(_st.players));
	var _next_seat = _stay_self ? _st.active_seat : ((_st.active_seat + _ev1.turn_dir + _sc_h * 2) mod _sc_h);
	var _h = _st.players[_next_seat].hand_count;

	if (_self_bust_pct >= 100) {
		return {
			self_bust_pct: 100,
			next_seat: _next_seat,
			bust_pct: 100
		};
	}

	if (variable_struct_exists(_st, "discard_pile_cards") && is_array(_st.discard_pile_cards)) {
		for (var _d = 0; _d < array_length(_st.discard_pile_cards); _d++) {
			array_push(_known, _st.discard_pile_cards[_d].uid);
		}
	}
	var _pool = deck_build_unknown_pool(_known);
	var _n_pool = array_length(_pool);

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
	for (var _i = 0; _i <= _tlen; _i++) _cand_plays[_i] = _base_plays[_i];

	var _deadly_r = 0;
	for (var _v = 0; _v < array_length(_v_cards); _v++) {
		_cand_plays[_tlen + 1] = { seat: _next_seat, card: _v_cards[_v], rolled_weight: 0 };
		var _ec = stack_evaluate(_cand_plays, _st.mod_id, _st.round_limit, _hooks);
		if (_ec.bank > _ec.effective_limit) {
			_deadly_r += _v_counts[_v];
		}
	}

	var _p_bust = 0;
	if (_n_pool > 0) {
		if (_h <= 0) {
			_p_bust = clamp(_deadly_r / _n_pool, 0, 1);
		} else if (_deadly_r >= _h) {
			_p_bust = 1.0;
			for (var _i = 0; _i < _h; _i++) {
				_p_bust *= max(0, (_deadly_r - _i)) / max(1, (_n_pool - _i));
			}
			_p_bust = clamp(_p_bust, 0, 1);
		}
	}

	return {
		self_bust_pct: 0,
		next_seat: _next_seat,
		bust_pct: round(_p_bust * 100)
	};
}

function server_bot_choose_safest_play(_seat) {
	var _hand = srv.seats[_seat].hand;
	var _hlen = array_length(_hand);
	if (_hlen == 0) return { kind: "TOPDECK" };

	var _hooks = server_get_active_hooks();
	var _pre = (array_length(srv.table_plays) > 0) ? stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, _hooks) : { emp_active: false };
	var _emp_now = _pre.emp_active;
	var _best_uid = _hand[0].uid;
	var _best_key = 999999;
	for (var _i = 0; _i < _hlen; _i++) {
		var _c = _hand[_i];
		array_push(srv.table_plays, { seat: _seat, card: _c, is_topdeck: false, rolled_weight: 0 });
		var _sim = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, _hooks);
		array_pop(srv.table_plays);

		var _key = 0;
		if (_sim.bank <= _sim.effective_limit) {
			if (srv.forced_plays_left >= 2 && _c.card_type == CARD_SKIP && !_emp_now) {
				_key = -50; // Reflect Force x2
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
	var _hooks = server_get_active_hooks();
	var _view = server_build_view_for_seat(_seat);
	var _pre_ev = (array_length(srv.table_plays) > 0) ? stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, _hooks) : { bank: _mdef.start_bank, effective_limit: srv.round_limit, emp_active: false };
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
			var _ev_b = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, _hooks);
			array_pop(srv.table_plays);
			var _ov = _ev_b.bank - _ev_b.effective_limit;
			_val = -1000.0 - min(4, max(1, _ov)) * 45.0 - _ov * 2.0;
		} else {
			array_push(srv.table_plays, { seat: _seat, card: _c, is_topdeck: false, rolled_weight: 0 });
			var _ev_p = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, _hooks);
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

function server_bot_blind_bid(_seat) {
	var _chips = max(0, srv.seats[_seat].chips);
	var _max_b = min(3, _chips);
	if (_max_b <= 0) return 0;

	var _hand = srv.seats[_seat].hand;
	var _hs = tactical_eval_hand_strength(_hand, srv.mod_id);
	var _score = _hs.rating + irandom_range(-4, 4);
	var _bid = 0;
	if (_score >= 74) _bid = 3;
	else if (_score >= 60) _bid = 2;
	else if (_score >= 48) _bid = 1;

	if (_chips <= 2 && _score < 78) _bid = min(_bid, 1);
	return clamp(_bid, 0, _max_b);
}

function server_bot_roguelike_set_limit(_seat) {
	var _hand = srv.seats[_seat].hand;
	var _hlen = max(1, array_length(_hand));
	var _mdef = modifier_get(srv.mod_id);
	var _hs = tactical_eval_hand_strength(_hand, srv.mod_id);
	var _lb = rg_boss_get_limit_bounds(srv.mod_id, srv.boss_id, srv.round_number);
	var _avg_w = _hs.weight_sum / _hlen;
	var _target = clamp(round(10.5 + _mdef.start_bank * 0.45 + _avg_w * 0.55 - _hs.ctrl_count * 0.75), _lb.min_lim, _lb.max_lim);
	return { kind: "SET_LIMIT", limit: _target, starter_choice: 0 };
}

function server_bot_roguelike_score_card(_seat, _card, _pre_ev, _hooks, _boost_in) {
	var _mdef = modifier_get(srv.mod_id);
	var _emp_now = _pre_ev.emp_active;
	var _is_skip_act = (_card.card_type == CARD_SKIP && !_emp_now);
	var _forced_now = (srv.active_seat == _seat && srv.forced_plays_left >= 2);
	var _stay_self = (_forced_now && !_is_skip_act);

	array_push(srv.table_plays, { seat: _seat, card: _card, is_topdeck: false, rolled_weight: 0, frozen_to_limit: false });
	var _ev = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, _hooks);
	array_pop(srv.table_plays);

	var _safe = (_ev.bank <= _ev.effective_limit);
	var _val = 0;
	if (!_safe) {
		var _ov = _ev.bank - _ev.effective_limit;
		_val = -1000.0 - _ov * 20.0;
	} else {
		var _headroom = _ev.effective_limit - _ev.bank;
		if (_stay_self) {
			_val = 100.0 + _headroom * 3.0;
		} else {
			// FFA & 1v1 pressure: leave tight headroom for next opponent, preserve escape cards early
			_val = 100.0 - _headroom * 2.2;
			if (_headroom <= 2) _val += 18.0;
			else if (_headroom <= 4) _val += 8.0;

			// Boost counter awareness: Force x2 shifts boost parity when BOOST IN == 2
			if (_is_skip_act) {
				_val += (_headroom <= 4) ? 24.0 : 6.0;
				if (_forced_now) _val += 30.0; // Reflect Force x2
				if (_boost_in == 2) _val += 14.0;
			}
			if (_boost_in == 1) {
				// Next card triggers +3 Limit and +1 Stake; avoid wasting hard control right before boost
				if (_card.card_type == CARD_RESET || _card.card_type == CARD_UNDO) _val -= 10.0;
			}

			if (_card.card_type == CARD_RESET && _pre_ev.bank < _pre_ev.effective_limit - 4) _val -= 15.0;
			if (_card.card_type == CARD_UNDO && _pre_ev.bank < _pre_ev.effective_limit - 4) _val -= 10.0;
			if (_card.card_type == CARD_REDUCE && _headroom > 4) _val -= 10.0;
			if (_card.card_type == CARD_NULL && _headroom > 3) _val -= 12.0;
			if (_card.card_type == CARD_NORMAL && _card.weight == 0 && _mdef.zero_override < 0 && _headroom > 4) _val -= 10.0;
			if (_card.card_type == CARD_MULTIPLIER && _headroom <= 3) _val += 6.0;
		}
	}
	return { val: _val, safe: _safe };
}

function server_bot_get_boss_tell_cards(_seat) {
	var _sc = server_get_seat_count();
	if (_seat < 0 || _seat >= _sc || srv.seats[_seat].eliminated) return [];
	var _hand = srv.seats[_seat].hand;
	var _hlen = array_length(_hand);
	if (_hlen <= 0) return [];

	var _mdef = modifier_get(srv.mod_id);
	var _hooks = server_get_active_hooks();
	var _pre_ev = (array_length(srv.table_plays) > 0)
		? stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, _hooks)
		: { bank: _mdef.start_bank, effective_limit: srv.round_limit, emp_active: false };
	var _boost_in = variable_struct_exists(srv, "rg_cards_until_boost") ? srv.rg_cards_until_boost : 3;

	var _scored = [];
	for (var _i = 0; _i < _hlen; _i++) {
		var _c = _hand[_i];
		var _sc_res = server_bot_roguelike_score_card(_seat, _c, _pre_ev, _hooks, _boost_in);
		array_push(_scored, { card: _c, val: _sc_res.val });
	}
	array_sort(_scored, function(_a, _b) { return _b.val - _a.val; });

	var _out = [];
	var _take = min(2, array_length(_scored));
	for (var _k = 0; _k < _take; _k++) {
		var _tc = _scored[_k].card;
		array_push(_out, deck_make_card(_tc.uid, _tc.card_type, _tc.weight));
	}
	if (array_length(_out) == 2 && irandom(1) == 1) {
		var _tmp = _out[0];
		_out[0] = _out[1];
		_out[1] = _tmp;
	}
	return _out;
}

function server_bot_roguelike_choose_play(_seat) {
	var _hand = srv.seats[_seat].hand;
	var _hlen = array_length(_hand);
	if (_hlen == 0) return { kind: "TOPDECK" };

	var _mdef = modifier_get(srv.mod_id);
	var _hooks = server_get_active_hooks();
	var _pre_ev = (array_length(srv.table_plays) > 0)
		? stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit, _hooks)
		: { bank: _mdef.start_bank, effective_limit: srv.round_limit, emp_active: false };
	var _boost_in = variable_struct_exists(srv, "rg_cards_until_boost") ? srv.rg_cards_until_boost : 5;
	var _can_fold_now = rg_can_fold(_seat);

	var _best_uid = _hand[0].uid;
	var _best_val = -999999;
	var _any_safe = false;

	for (var _i = 0; _i < _hlen; _i++) {
		var _c = _hand[_i];
		var _res = server_bot_roguelike_score_card(_seat, _c, _pre_ev, _hooks, _boost_in);
		if (_res.safe) _any_safe = true;
		if (_res.val > _best_val) {
			_best_val = _res.val;
			_best_uid = _c.uid;
		}
	}

	// LOCK-IN FOLD awareness: fold before door closes if forced to bust or hand is awful under high stake
	if (_can_fold_now) {
		var _fcost = rg_get_fold_cost();
		if (!_any_safe && _fcost < srv.rg_current_stake) {
			return { kind: "FOLD" };
		}
		var _hs_now = tactical_eval_hand_strength(_hand, srv.mod_id);
		var _lock_thresh = floor(_pre_ev.effective_limit / 2);
		if (_hs_now.rating < 30 && _pre_ev.bank >= _lock_thresh - 2 && srv.rg_current_stake >= 3 && srv.seats[_seat].chips > _fcost + 1) {
			return { kind: "FOLD" };
		}
	}

	return { kind: "PLAY_CARD", card_uid: _best_uid };
}

function server_tick_bots() {
	if (!is_host || srv.match_paused) return;

	var _is_rg = (srv.mode_id == MODE_ROGUELIKE);
	var _delay = _is_rg ? RG_BOT_DELAY_SEC : 0.5;
	var _dt = min(delta_time / 1000000, 0.1);
	var _bot_seat = -1;
	switch (srv.phase) {
		case PHASE_BIDDING:
			if (srv.seats[srv.active_seat].is_bot && !srv.seats[srv.active_seat].eliminated) _bot_seat = srv.active_seat;
			break;
		case PHASE_SET_LIMIT:
			if (srv.bid_winner >= 0 && srv.seats[srv.bid_winner].is_bot && !srv.seats[srv.bid_winner].eliminated) _bot_seat = srv.bid_winner;
			break;
		case PHASE_PLAY:
			if (srv.seats[srv.active_seat].is_bot && (!_is_rg || rg_seat_can_act(srv.active_seat))) _bot_seat = srv.active_seat;
			break;
	}

	if (_bot_seat < 0) {
		srv.bot_delay_sec = _delay;
		return;
	}
	if (srv.bot_delay_sec > 0) {
		srv.bot_delay_sec = max(0, srv.bot_delay_sec - _dt);
		if (srv.bot_delay_sec > 0) return;
	}

	srv.bot_delay_sec = _delay;
	var _is_tac = (srv.seats[_bot_seat].bot_style == "tactical");
	switch (srv.phase) {
		case PHASE_BIDDING:
			server_handle_action(_bot_seat, _is_tac ? server_bot_tactical_bid(_bot_seat) : { kind: "BID_PASS" });
			break;
		case PHASE_SET_LIMIT:
			if (_is_rg) {
				server_handle_action(_bot_seat, server_bot_roguelike_set_limit(_bot_seat));
			} else if (_is_tac) {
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
			if (_is_rg) {
				server_handle_action(_bot_seat, server_bot_roguelike_choose_play(_bot_seat));
			} else {
				server_handle_action(_bot_seat, _is_tac ? server_bot_tactical_choose_play(_bot_seat) : server_bot_choose_safest_play(_bot_seat));
			}
			break;
	}
}
