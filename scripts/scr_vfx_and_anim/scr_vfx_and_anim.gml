/// @description Procedural flying card animations, state transition hooks, step updates, and VFX overlays (English)

function anim_has_active_table_flights() {
	for (var _i = 0; _i < array_length(flying_cards); _i++) {
		if (flying_cards[_i].fx_kind == "play" || flying_cards[_i].fx_kind == "topdeck") {
			return true;
		}
	}
	return false;
}

function anim_on_timer_tick(_sec) {
	if (client_state != undefined && client_state.turn_timer_sec > 0 && !client_state.match_paused && client_state.phase >= PHASE_BIDDING && client_state.phase <= PHASE_PLAY) {
		var _warn_max = (client_state.turn_timer_sec <= 5) ? 3 : 5;
		if (_sec <= _warn_max && _sec >= 1 && _sec != sfx_last_timer_tick) {
			sfx_last_timer_tick = _sec;
			sfx_timer_tick(_sec);
		} else if (_sec > _warn_max) {
			sfx_last_timer_tick = -1;
		}
	} else {
		sfx_last_timer_tick = -1;
	}
}

function anim_on_state_received(_prev, _next) {
	if (_next == undefined) return;

	if (_next.phase == PHASE_FLOOR_MAP || _next.phase == PHASE_SHOP) {
		flying_cards = [];
		hand_card_in_flight = {};
		table_card_angles = [];
		table_card_in_flight = [];
		table_card_squash = [];
		table_card_undo_shrink = [];
		reveal_active = false;
		reveal_finale_done = false;
		bank_risk_lerp = 0.0;
		sfx_last_timer_tick = -1;
		return;
	}

	if (_next.phase == PHASE_RUN_END && _next.last_reveal == undefined) {
		if (_prev == undefined || _prev.phase != PHASE_RUN_END) {
			sfx_match_result(variable_struct_exists(_next, "run_victory") && _next.run_victory);
		}
		return;
	}

	if (_next.phase == PHASE_LOBBY) {
		if (_prev != undefined && _prev.phase == PHASE_LOBBY) {
			var _c_prev = 0, _c_next = 0;
			var _lj_len = min(array_length(_prev.players), array_length(_next.players));
			for (var _lj = 0; _lj < _lj_len; _lj++) {
				if (_prev.players[_lj].connected) _c_prev++;
				if (_next.players[_lj].connected) _c_next++;
			}
			if (_c_next > _c_prev) sfx_lobby_join();
		}
		anim_reset_match();
		ui_hp_lerp = [_next.team_hp[0], _next.team_hp[1]];
		ui_hp_target = [_next.team_hp[0], _next.team_hp[1]];
		return;
	}

	if (_prev != undefined && _prev.phase != PHASE_LOBBY && _prev.match_paused != _next.match_paused) {
		if (_next.match_paused) sfx_match_pause();
		else sfx_match_resume();
	}

	if (_prev != undefined && _prev.phase == PHASE_SET_LIMIT && _next.phase == PHASE_PLAY) {
		sfx_limit_set();
	}

	if (_prev != undefined && _prev.phase == PHASE_GAME_OVER && _next.phase == PHASE_GAME_OVER) {
		var _rv_prev = 0, _rv_next = 0;
		var _rv_len = min(array_length(_prev.players), array_length(_next.players));
		for (var _rv = 0; _rv < _rv_len; _rv++) {
			if (_prev.players[_rv].ready_next) _rv_prev++;
			if (_next.players[_rv].ready_next) _rv_next++;
		}
		if (_rv_next > _rv_prev) sfx_rematch_vote();
	}

	if (_prev == undefined || _prev.phase == PHASE_LOBBY) {
		ui_hp_lerp = [_next.team_hp[0], _next.team_hp[1]];
		ui_hp_target = [_next.team_hp[0], _next.team_hp[1]];
	}

	var _is_rematch = (_prev != undefined && (_prev.phase == PHASE_GAME_OVER || _prev.phase == PHASE_RUN_END) && _next.phase != PHASE_GAME_OVER && _next.phase != PHASE_RUN_END);
	if (_prev == undefined || _next.round_number != _prev.round_number || _is_rematch) {
		flying_cards = [];
		hand_card_in_flight = {};
		table_card_angles = [];
		table_card_in_flight = [];
		table_card_squash = [];
		table_card_undo_shrink = [];
		reveal_active = false;
		reveal_finale_done = false;
		bank_risk_lerp = 0.0;
		sfx_last_timer_tick = -1;
		ui_hp_lerp = [_next.team_hp[0], _next.team_hp[1]];
		ui_hp_target = [_next.team_hp[0], _next.team_hp[1]];
		if (_next.round_number > 0) {
			sfx_round_deal();
			anim_spawn_round_deal(_next);
		}
	}

	if (_prev != undefined && _prev.phase == PHASE_BLIND_BID && _next.phase != PHASE_BLIND_BID) {
		sfx_bid_confirm();
	}

	if (_prev != undefined && _next.round_number == _prev.round_number && _next.phase == PHASE_PLAY && _prev.phase == PHASE_PLAY) {
		if (_next.round_limit > _prev.round_limit) {
			var _lp_bst = ui_get_limit_popup_pos();
			clamp_pop_alpha = 1.0;
			sfx_zero_boost(0);
			array_push(fx_popups, { px: _lp_bst.cx, py: _lp_bst.cy, txt: "BOOST! +" + string(_next.round_limit - _prev.round_limit) + " LIMIT", col: make_color_rgb(112, 248, 186), life: 54 });
		} else if (_next.round_limit < _prev.round_limit) {
			var _lp_aud = ui_get_limit_popup_pos();
			clamp_pop_alpha = 1.0;
			array_push(fx_popups, { px: _lp_aud.cx, py: _lp_aud.cy, txt: "TIGHT AUDIT! " + string(_next.round_limit - _prev.round_limit) + " LIMIT", col: make_color_rgb(196, 40, 71), life: 56 });
		}
		var _fp_len = min(array_length(_prev.players), array_length(_next.players));
		for (var _fi = 0; _fi < _fp_len; _fi++) {
			if (variable_struct_exists(_next.players[_fi], "folded") && _next.players[_fi].folded && (!variable_struct_exists(_prev.players[_fi], "folded") || !_prev.players[_fi].folded)) {
				sfx_bid_pass();
				break;
			}
		}
	}

	if (_prev != undefined && _prev.phase == PHASE_BIDDING && _next.phase == PHASE_BIDDING) {
		if (_next.current_bid != _prev.current_bid) {
			sfx_bid_confirm();
		} else {
			var _new_pass = false;
			var _bp_len = min(array_length(_prev.players), array_length(_next.players));
			for (var _bp = 0; _bp < _bp_len; _bp++) {
				if (_next.players[_bp].passed && !_prev.players[_bp].passed) {
					_new_pass = true;
					break;
				}
			}
			if (_new_pass) sfx_bid_pass();
		}
	}

	if (_prev != undefined && variable_struct_exists(_next, "deck_reshuffle_count") && variable_struct_exists(_prev, "deck_reshuffle_count")) {
		if (_next.deck_reshuffle_count > _prev.deck_reshuffle_count) {
			var _dpos_r = ui_get_deck_icon_pos();
			array_push(fx_popups, { px: _dpos_r.cx, py: _dpos_r.cy, txt: "DECK RESHUFFLED!", col: make_color_rgb(120, 225, 255), life: 56 });
			if (_next.round_number == _prev.round_number) {
				sfx_deck_reshuffle();
			}
		}
	}

	anim_on_timer_tick(_next.timer_sec_left);

	var _my_turn_now = false;
	if (!_next.match_paused) {
		if (_next.phase == PHASE_BLIND_BID) {
			_my_turn_now = !ui_seat_is_eliminated(_next, _next.your_seat);
		} else if (_next.phase == PHASE_BIDDING || _next.phase == PHASE_SET_LIMIT || _next.phase == PHASE_PLAY) {
			_my_turn_now = (_next.active_seat == _next.your_seat);
		}
	}
	if (_my_turn_now && (!prev_my_active_turn || _next.active_seat != prev_active_seat)) {
		hand_turn_flash = 1.0;
		sfx_turn_begin();
	}
	prev_my_active_turn = _my_turn_now;
	prev_active_seat = _next.active_seat;

	var _prev_tlen = (_prev != undefined && _prev.round_number == _next.round_number) ? array_length(_prev.table_plays) : 0;
	var _next_tlen = array_length(_next.table_plays);
	while (array_length(table_card_angles) < _next_tlen) array_push(table_card_angles, random_range(-6, 6));
	while (array_length(table_card_in_flight) < _next_tlen) array_push(table_card_in_flight, false);
	while (array_length(table_card_squash) < _next_tlen) array_push(table_card_squash, 0);
	while (array_length(table_card_undo_shrink) < _next_tlen) array_push(table_card_undo_shrink, 0);

	if (_next_tlen > _prev_tlen) {
		var _sc_next = variable_struct_exists(_next, "seat_count") ? _next.seat_count : array_length(_next.players);
		for (var _idx = _prev_tlen; _idx < _next_tlen; _idx++) {
			var _tp = _next.table_plays[_idx];
			table_card_angles[_idx] = random_range(-6, 6);
			table_card_in_flight[_idx] = true;
			var _dest = ui_get_table_card_slot_center(_idx, _next_tlen);

			var _tp_pan = _tp.is_topdeck ? 0 : audio_pan_for_seat(_tp.seat, _next.your_seat, _sc_next);
			var _tp_sup = variable_struct_exists(_tp, "suppressed") ? _tp.suppressed : false;
			if (_tp.is_topdeck) {
				var _dpos = ui_get_deck_icon_pos();
				sfx_card_fly(true, _tp_pan);
				array_push(flying_cards, {
					fx_kind: "topdeck", sx: _dpos.cx, sy: _dpos.cy, tx: _dest.cx, ty: _dest.cy,
					arc_h: -24, prog: 0, dur: 11, delay: 0, start_ang: 18, end_ang: table_card_angles[_idx],
					fade_out: false, show_back: true, card_data: _tp.hidden ? undefined : _tp.card,
					rolled_w: variable_struct_exists(_tp, "rolled_weight") ? _tp.rolled_weight : 0,
					table_idx: _idx, seat: _tp.seat, turn_dir: _next.turn_dir, is_topdeck: true, seat_pan: _tp_pan, suppressed: _tp_sup,
					sfx_kind: "", sfx_idx: 0, sfx_fired: true
				});
			} else {
				var _spos = anim_get_seat_pos(_tp.seat, _next.your_seat, _sc_next);
				if (_tp.seat == _next.your_seat && last_click_card_valid) {
					_spos.px = last_click_card_x;
					_spos.py = last_click_card_y;
					last_click_card_valid = false;
				}
				sfx_card_fly(false, _tp_pan);
				array_push(flying_cards, {
					fx_kind: "play", sx: _spos.px, sy: _spos.py, tx: _dest.cx, ty: _dest.cy,
					arc_h: -55, prog: 0, dur: 18, delay: 0, start_ang: random_range(-16, 16), end_ang: table_card_angles[_idx],
					fade_out: false, show_back: _tp.hidden, card_data: _tp.hidden ? undefined : _tp.card,
					rolled_w: variable_struct_exists(_tp, "rolled_weight") ? _tp.rolled_weight : 0,
					table_idx: _idx, seat: _tp.seat, turn_dir: _next.turn_dir, is_topdeck: false, seat_pan: _tp_pan, suppressed: _tp_sup,
					sfx_kind: "", sfx_idx: 0, sfx_fired: true
				});
			}
		}
	}

	anim_spawn_draw_flights(_prev, _next, _prev_tlen, _next_tlen);

	var _is_rev = (_next.phase == PHASE_REVEAL || _next.phase == PHASE_GAME_OVER || _next.phase == PHASE_RUN_END);
	if (_is_rev) {
		hand_card_in_flight = {};
		for (var _di = array_length(flying_cards) - 1; _di >= 0; _di--) {
			if (flying_cards[_di].fx_kind == "deal" || flying_cards[_di].fx_kind == "draw") array_delete(flying_cards, _di, 1);
		}
	}
	if (_is_rev && !reveal_active && _next.last_reveal != undefined) {
		reveal_active = true;
		reveal_finale_done = false;
		reveal_pending_state = _next;

		var _rev = _next.last_reveal;
		reveal_shown_bank = _rev.final_bank;
		reveal_bank_pop = 1.0;
		if (!anim_has_active_table_flights()) {
			anim_trigger_round_finale(_next);
		}
	}
}

function anim_step() {
	var _dt_sec = min(delta_time / 1000000.0, 0.1);
	var _dt_scale = _dt_sec * 60.0;
	anim_dt_scale = _dt_scale;

	if (shake_frames > 0) {
		shake_frames = max(0, shake_frames - _dt_scale);
		global.gui_shake_x = random_range(-shake_mag, shake_mag);
		global.gui_shake_y = random_range(-shake_mag, shake_mag);
		shake_mag *= power(0.88, _dt_scale);
	} else {
		shake_mag = 0;
		global.gui_shake_x = 0;
		global.gui_shake_y = 0;
	}

	var _is_paused_ui = esc_menu_open || (variable_instance_exists(id, "ui_menu_modal") && ui_menu_modal != "");
	var _is_reveal_tense = (reveal_active && !reveal_finale_done);
	var _in_active_play = (is_connected && client_state != undefined && ((client_state.phase >= PHASE_BIDDING && client_state.phase <= PHASE_REVEAL) || client_state.phase == PHASE_BLIND_BID));
	audio_set_music_duck(_is_reveal_tense ? 0.50 : 1.0);
	audio_set_music_lpf(_is_paused_ui ? 850.0 : (_is_reveal_tense ? 1400.0 : 20000.0));
	if (!is_connected || client_state == undefined || client_state.phase == PHASE_LOBBY || client_state.phase == PHASE_FLOOR_MAP || client_state.phase == PHASE_SHOP || client_state.phase == PHASE_GAME_OVER || client_state.phase == PHASE_RUN_END) {
		audio_set_music_state("MENU");
	} else if (_is_reveal_tense) {
		audio_set_music_state("REVEAL");
	} else if (bank_risk_lerp > 0.35) {
		audio_set_music_state("TENSION");
	} else {
		audio_set_music_state("TABLE");
	}
	audio_set_tension(_in_active_play ? (_is_reveal_tense ? 0.85 : bank_risk_lerp) : 0.0);

	if (freeze_frames > 0) {
		freeze_frames = max(0, freeze_frames - _dt_scale);
		return;
	}

	// Fixed 60 Hz accumulator for manual particle systems & periodic gold motes (identical across 60/144/240 FPS)
	anim_part_accum = min(anim_part_accum + _dt_sec, 0.1);
	var _p_step = 1.0 / 60.0;
	var _p_ticks = 0;
	while (anim_part_accum >= _p_step && _p_ticks < 4) {
		anim_part_accum -= _p_step;
		_p_ticks++;
		part_system_update(ps_gui_under);
		part_system_update(ps_gui_over);
		if (client_state != undefined && client_state.phase == PHASE_PLAY && client_state.bank_visible && client_state.next_mult > 1) {
			anim_mote_tick = (anim_mote_tick + 1) mod 3;
			if (anim_mote_tick == 0) {
				var _ar_m = ui_get_table_arena_rect();
				part_particles_create(ps_gui_under, random_range(_ar_m.x + 90, _ar_m.x + _ar_m.w - 110), random_range(_ar_m.y + 102, _ar_m.y + 182), pt_gold_mote, 1);
			}
		}
	}

	if (hand_turn_flash > 0) hand_turn_flash = max(0, hand_turn_flash - 0.04 * _dt_scale);
	if (gold_flash_alpha > 0) gold_flash_alpha = max(0, gold_flash_alpha - 0.06 * _dt_scale);
	if (cool_flash_alpha > 0) cool_flash_alpha = max(0, cool_flash_alpha - 0.055 * _dt_scale);
	if (fx_flash_alpha > 0) fx_flash_alpha = max(0, fx_flash_alpha - 0.06 * _dt_scale);
	if (clamp_pop_alpha > 0) clamp_pop_alpha = max(0, clamp_pop_alpha - 0.05 * _dt_scale);
	for (var _fp = array_length(fx_popups) - 1; _fp >= 0; _fp--) {
		fx_popups[_fp].py -= 0.7 * _dt_scale;
		fx_popups[_fp].life -= _dt_scale;
		if (fx_popups[_fp].life <= 0) array_delete(fx_popups, _fp, 1);
	}
	if (bank_flash_alpha > 0) bank_flash_alpha = max(0, bank_flash_alpha - 0.06 * _dt_scale);
	if (bust_vignette_alpha > 0) bust_vignette_alpha = max(0, bust_vignette_alpha - 0.035 * _dt_scale);
	if (rev_ring_timer > 0) rev_ring_timer = max(0, rev_ring_timer - _dt_scale);
	if (reset_wave_timer > 0) reset_wave_timer = max(0, reset_wave_timer - _dt_scale);
	bank_pop_scale = anim_lerp_dt(bank_pop_scale, 1.0, 0.18, _dt_scale);
	reveal_bank_pop = anim_lerp_dt(reveal_bank_pop, 1.0, 0.22, _dt_scale);

	for (var _t = 0; _t < 2; _t++) {
		ui_hp_lerp[_t] = anim_lerp_dt(ui_hp_lerp[_t], ui_hp_target[_t], 0.10, _dt_scale);
		if (abs(ui_hp_lerp[_t] - ui_hp_target[_t]) < 0.01) ui_hp_lerp[_t] = ui_hp_target[_t];
		if (ui_hp_white_flash[_t] > 0) ui_hp_white_flash[_t] = max(0, ui_hp_white_flash[_t] - 0.07 * _dt_scale);
	}

	for (var _f = array_length(ui_hp_floaters) - 1; _f >= 0; _f--) {
		var _fl = ui_hp_floaters[_f];
		_fl.py += _fl.vel_y * _dt_scale + 0.5 * 0.11 * _dt_scale * _dt_scale;
		_fl.vel_y += 0.11 * _dt_scale;
		_fl.life -= _dt_scale;
		if (_fl.life <= 0) array_delete(ui_hp_floaters, _f, 1);
	}

	for (var _u = array_length(undo_suction_parts) - 1; _u >= 0; _u--) {
		var _up = undo_suction_parts[_u];
		_up.prog += _dt_scale / max(1, _up.dur);
		if (_up.prog >= 1.0) array_delete(undo_suction_parts, _u, 1);
	}

	for (var _s = 0; _s < array_length(table_card_squash); _s++) {
		if (table_card_squash[_s] > 0) table_card_squash[_s] = max(0, table_card_squash[_s] - (_dt_scale / 14.0));
	}
	for (var _k = 0; _k < array_length(table_card_undo_shrink); _k++) {
		if (table_card_undo_shrink[_k] > 0) {
			table_card_undo_shrink[_k] -= (_dt_scale / 14.0);
			if (table_card_undo_shrink[_k] <= 0.02) table_card_undo_shrink[_k] = -1;
		}
	}

	for (var _i = array_length(flying_cards) - 1; _i >= 0; _i--) {
		var _fc = flying_cards[_i];
		if (_fc.delay > 0) {
			_fc.delay -= _dt_scale;
			if (_fc.delay > 0) continue;
		}
		if (!_fc.sfx_fired && _fc.sfx_kind != "") {
			_fc.sfx_fired = true;
			var _is_d = (_fc.sfx_kind == "deal" || _fc.sfx_kind == "deal_opp");
			var _is_o = (_fc.sfx_kind == "deal_opp" || _fc.sfx_kind == "draw_opp");
			sfx_card_draw(_is_d, _fc.sfx_idx, _fc.seat_pan, _is_o);
		}
		_fc.prog += _dt_scale / max(1, _fc.dur);
		if (_fc.prog >= 1.0) {
			if (_fc.fx_kind == "play" || _fc.fx_kind == "topdeck") {
				var _tidx = _fc.table_idx;
				var _tcnt = (client_state != undefined) ? array_length(client_state.table_plays) : (_tidx + 1);
				var _dest = ui_get_table_card_slot_center(_tidx, _tcnt);
				if (_tidx >= 0 && _tidx < array_length(table_card_in_flight)) {
					table_card_in_flight[_tidx] = false;
				}
				if (_fc.is_topdeck && _tidx >= 0 && _tidx < array_length(table_card_squash)) {
					table_card_squash[_tidx] = 1.0;
				}
				var _fc_pan = variable_struct_exists(_fc, "seat_pan") ? _fc.seat_pan : 0;
				var _fc_sup = variable_struct_exists(_fc, "suppressed") ? _fc.suppressed : false;
				var _tension = 0;
				if (client_state != undefined && client_state.bank_visible) {
					var _lim_t = variable_struct_exists(client_state, "effective_limit") ? client_state.effective_limit : client_state.round_limit;
					_tension = clamp(client_state.bank_value / max(1, _lim_t), 0, 1);
				}
				sfx_card_land(_fc.is_topdeck, _tension, _fc_pan);
				part_particles_create(ps_gui_under, _dest.cx, _dest.cy, pt_ring_land, 1);
				part_particles_create(ps_gui_under, _dest.cx, _dest.cy, pt_dust, _fc.is_topdeck ? 12 : 8);

				if (_fc.card_data != undefined) {
					anim_trigger_special_fx(_fc.card_data.card_type, _dest.cx, _dest.cy, _fc.turn_dir, _tidx, false, _fc.rolled_w, _fc_pan, _fc_sup);
					if (!_fc_sup && _fc.card_data.card_type == CARD_NORMAL && _fc.card_data.weight == 0 && client_state != undefined && modifier_get(client_state.mod_id).zero_override < 0) {
						var _lp_z = ui_get_limit_popup_pos();
						clamp_pop_alpha = 1.0;
						sfx_zero_boost(_fc_pan);
						var _z_lim = (variable_struct_exists(client_state, "mode_id") && client_state.mode_id == MODE_ROGUELIKE && variable_struct_exists(_fc, "seat") && _fc.seat == 0 && variable_struct_exists(client_state, "relics") && relic_has(client_state.relics, RELIC_ZERO_DAY_ENGINE)) ? 3 : 2;
						array_push(fx_popups, { px: _lp_z.cx, py: _lp_z.cy, txt: "+" + string(_z_lim) + " LIMIT", col: make_color_rgb(100, 240, 175), life: 48 });
					}
				}
			} else if ((_fc.fx_kind == "deal" || _fc.fx_kind == "draw") && variable_struct_exists(_fc, "card_uid") && _fc.card_uid >= 0) {
				var _hkey = "u" + string(_fc.card_uid);
				variable_struct_set(hand_card_in_flight, _hkey, false);
				variable_struct_set(anim_hand_map, _hkey, { off_y: _fc.rest_y, sc: 1.0, ang: _fc.end_ang });
			}
			array_delete(flying_cards, _i, 1);
		}
	}

	if (client_state != undefined && client_state.bank_visible && client_state.phase == PHASE_PLAY) {
		var _lim_now = variable_struct_exists(client_state, "effective_limit") ? client_state.effective_limit : client_state.round_limit;
		var _diff = _lim_now - client_state.bank_value;
		var _target_risk = 0.0;
		if (_diff <= 0) _target_risk = 1.0;
		else if (_diff == 1) _target_risk = 0.75;
		else if (_diff == 2) _target_risk = 0.45;
		bank_risk_lerp = anim_lerp_dt(bank_risk_lerp, _target_risk, 0.12, _dt_scale);
	} else {
		bank_risk_lerp = anim_lerp_dt(bank_risk_lerp, 0.0, 0.15, _dt_scale);
	}

	if (reveal_active && client_state != undefined && client_state.last_reveal != undefined) {
		if (!reveal_finale_done && !anim_has_active_table_flights()) {
			anim_trigger_round_finale(client_state);
		}
	}
}

function anim_draw_flights_filtered(_st, _deal_layer) {
	var _mod_id = (_st != undefined) ? _st.mod_id : MOD_HOT_START;
	for (var _i = 0; _i < array_length(flying_cards); _i++) {
		var _fc = flying_cards[_i];
		if (_fc.delay > 0) continue;
		var _is_deal = (_fc.fx_kind == "deal" || _fc.fx_kind == "draw");
		if (_is_deal != _deal_layer) continue;

		var _t = clamp(_fc.prog, 0, 1);
		var _e = 1 - power(1 - _t, 2);

		var _tx = _fc.tx;
		var _ty = _fc.ty;
		var _end_ang = _fc.end_ang;
		if (!_is_deal && _st != undefined) {
			var _live_dest = ui_get_table_card_slot_center(_fc.table_idx, array_length(_st.table_plays));
			_tx = _live_dest.cx;
			_ty = _live_dest.cy;
		} else if (_is_deal && _st != undefined && variable_struct_exists(_fc, "card_uid") && _fc.card_uid >= 0) {
			var _lh = _st.my_hand;
			var _ln = array_length(_lh);
			var _found_l = -1;
			for (var _li = 0; _li < _ln; _li++) {
				if (_lh[_li].uid == _fc.card_uid) { _found_l = _li; break; }
			}
			if (_found_l < 0) continue;
			var _lpose = anim_get_hand_slot_pose(_found_l, _ln);
			_tx = _lpose.cx;
			_ty = _lpose.cy;
			_end_ang = _lpose.ang;
		}

		var _mx = (_fc.sx + _tx) * 0.5;
		var _my = (_fc.sy + _ty) * 0.5 + _fc.arc_h;
		var _u = 1 - _e;
		var _px = _u * _u * _fc.sx + 2 * _u * _e * _mx + _e * _e * _tx;
		var _py = _u * _u * _fc.sy + 2 * _u * _e * _my + _e * _e * _ty;

		var _ang = lerp(_fc.start_ang, _end_ang, _e);
		var _alpha = _fc.fade_out ? clamp((1 - _e) * 1.6, 0, 1) : 1.0;
		var _cw = _is_deal ? lerp(_fc.sw, _fc.ew, _e) : 84;
		var _ch = _is_deal ? lerp(_fc.sh, _fc.eh, _e) : 119;

		if (_fc.show_back || _fc.card_data == undefined) {
			draw_card_back_ex(_px, _py, _cw, _ch, "", 1, 1, _ang, _alpha);
		} else {
			var _rw_fc = (_fc.card_data.card_type == CARD_SURGE) ? _fc.rolled_w : undefined;
			draw_card_face_ex(_px, _py, _cw, _ch, _fc.card_data, _mod_id, false, false, false, 1, 1, _ang, _alpha, _rw_fc, false);
		}
	}
}

function anim_draw_flying_cards(_st) {
	anim_draw_flights_filtered(_st, false);
}

function anim_draw_deal_flights(_st) {
	anim_draw_flights_filtered(_st, true);
}

function anim_draw_table_vfx_overlays() {
	if (gold_flash_alpha > 0.01) {
		draw_set_alpha(gold_flash_alpha * 0.55);
		draw_set_color(make_color_rgb(255, 225, 85));
		draw_circle(gold_flash_x, gold_flash_y, 70 * (1.2 - gold_flash_alpha * 0.4), false);
		draw_set_alpha(1.0);
	}
	if (cool_flash_alpha > 0.01) {
		draw_set_alpha(cool_flash_alpha * 0.50);
		draw_set_color(make_color_rgb(90, 240, 210));
		draw_circle(cool_flash_x, cool_flash_y, 64 * (1.2 - cool_flash_alpha * 0.4), false);
		draw_set_alpha(1.0);
	}
	if (fx_flash_alpha > 0.01) {
		draw_set_alpha(fx_flash_alpha * 0.55);
		draw_set_color(fx_flash_col);
		draw_circle(fx_flash_x, fx_flash_y, 68 * (1.2 - fx_flash_alpha * 0.4), false);
		draw_set_alpha(1.0);
	}

	if (reset_wave_timer > 0) {
		var _tc_wave = ui_get_table_center();
		var _rw = 1 - (reset_wave_timer / reset_wave_max);
		var _rad = lerp(24, 380, _rw);
		draw_set_alpha((1 - _rw) * 0.85);
		draw_set_color(make_color_rgb(135, 240, 255));
		draw_circle(_tc_wave.cx, _tc_wave.cy, _rad, true);
		draw_circle(_tc_wave.cx, _tc_wave.cy, _rad - 3, true);
		draw_set_alpha(1.0);
	}

	if (rev_ring_timer > 0) {
		var _rp = 1 - (rev_ring_timer / rev_ring_max);
		var _ra = (1 - _rp) * 0.92;
		var _base_ang = _rp * 220 * rev_ring_dir;
		var _r = 56 + _rp * 18;
		draw_set_alpha(_ra);
		draw_set_color(make_color_rgb(65, 225, 235));
		draw_circle(rev_ring_x, rev_ring_y, _r, true);
		draw_circle(rev_ring_x, rev_ring_y, _r - 2, true);
		for (var _a = 0; _a < 2; _a++) {
			var _ang = _base_ang + _a * 180;
			var _ax = rev_ring_x + lengthdir_x(_r, _ang);
			var _ay = rev_ring_y + lengthdir_y(_r, _ang);
			var _tang = _ang + 90 * rev_ring_dir;
			draw_triangle(
				_ax + lengthdir_x(13, _tang), _ay + lengthdir_y(13, _tang),
				_ax + lengthdir_x(8, _ang + 135), _ay + lengthdir_y(8, _ang + 135),
				_ax + lengthdir_x(8, _ang - 135), _ay + lengthdir_y(8, _ang - 135),
				false
			);
		}
		draw_set_alpha(1.0);
	}

	for (var _u = 0; _u < array_length(undo_suction_parts); _u++) {
		var _up = undo_suction_parts[_u];
		var _e = power(clamp(_up.prog, 0, 1), 2);
		var _ux = lerp(_up.sx, _up.tx, _e);
		var _uy = lerp(_up.sy, _up.ty, _e);
		draw_set_alpha(1 - _e * 0.6);
		draw_set_color(make_color_rgb(245, 145, 65));
		draw_circle(_ux, _uy, _up.sz, false);
	}
	draw_set_alpha(1.0);
}

function anim_draw_screen_overlays() {
	if (bust_vignette_alpha > 0.01) {
		var _va = bust_vignette_alpha;
		draw_set_color(make_color_rgb(196, 40, 71));
		for (var _b = 0; _b < 6; _b++) {
			var _pad = _b * 10;
			draw_set_alpha(_va * (0.36 - _b * 0.05));
			draw_rectangle(_pad, _pad, 1280 - _pad, 720 - _pad, true);
			draw_rectangle(_pad + 4, _pad + 4, 1280 - _pad - 4, 720 - _pad - 4, true);
		}
		draw_set_alpha(1.0);
	}

	for (var _fp = 0; _fp < array_length(fx_popups); _fp++) {
		var _pop = fx_popups[_fp];
		draw_set_alpha(clamp(_pop.life / 18, 0, 1));
		draw_set_font(ui_font_md);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(c_black);
		ui_text(_pop.px + 1, _pop.py + 1, _pop.txt);
		draw_set_color(_pop.col);
		ui_text(_pop.px, _pop.py, _pop.txt);
	}
	draw_set_alpha(1.0);
	for (var _f = 0; _f < array_length(ui_hp_floaters); _f++) {
		var _fl = ui_hp_floaters[_f];
		var _fa = clamp(_fl.life / 20, 0, 1);
		draw_set_alpha(_fa);
		draw_set_font(ui_font_xl);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(c_black);
		ui_text(_fl.px + 2, _fl.py + 2, _fl.txt);
		draw_set_color(make_color_rgb(196, 40, 71));
		ui_text(_fl.px, _fl.py, _fl.txt);
	}
	draw_set_alpha(1.0);
}
