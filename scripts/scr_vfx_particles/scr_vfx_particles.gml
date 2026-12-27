/// @description Manual GUI particle systems, animation state init/cleanup, screenshake, and special/finale FX triggers (English)

function anim_init() {
	global.gui_shake_x = 0;
	global.gui_shake_y = 0;

	ps_gui_under = part_system_create();
	part_system_automatic_update(ps_gui_under, false);
	part_system_automatic_draw(ps_gui_under, false);

	ps_gui_over = part_system_create();
	part_system_automatic_update(ps_gui_over, false);
	part_system_automatic_draw(ps_gui_over, false);

	pt_ring_land = part_type_create();
	part_type_shape(pt_ring_land, pt_shape_ring);
	part_type_size(pt_ring_land, 0.25, 0.35, 0.08, 0);
	part_type_color2(pt_ring_land, make_color_rgb(160, 210, 255), make_color_rgb(90, 140, 210));
	part_type_alpha2(pt_ring_land, 0.75, 0.0);
	part_type_life(pt_ring_land, 14, 18);

	pt_dust = part_type_create();
	part_type_shape(pt_dust, pt_shape_disk);
	part_type_size(pt_dust, 0.05, 0.11, -0.002, 0);
	part_type_color2(pt_dust, make_color_rgb(185, 195, 210), make_color_rgb(95, 105, 120));
	part_type_alpha2(pt_dust, 0.55, 0.0);
	part_type_speed(pt_dust, 1.4, 3.4, -0.10, 0);
	part_type_direction(pt_dust, 0, 360, 0, 0);
	part_type_life(pt_dust, 14, 22);

	pt_heavy_spark = part_type_create();
	part_type_shape(pt_heavy_spark, pt_shape_spark);
	part_type_size(pt_heavy_spark, 0.14, 0.26, -0.005, 0);
	part_type_color2(pt_heavy_spark, make_color_rgb(255, 200, 60), make_color_rgb(255, 65, 30));
	part_type_alpha2(pt_heavy_spark, 1.0, 0.0);
	part_type_speed(pt_heavy_spark, 3.8, 7.5, -0.15, 0);
	part_type_gravity(pt_heavy_spark, 0.12, 270);
	part_type_life(pt_heavy_spark, 16, 26);

	pt_gold_mote = part_type_create();
	part_type_shape(pt_gold_mote, pt_shape_flare);
	part_type_size(pt_gold_mote, 0.07, 0.14, -0.002, 0);
	part_type_color2(pt_gold_mote, make_color_rgb(255, 240, 120), make_color_rgb(235, 165, 30));
	part_type_alpha3(pt_gold_mote, 0.0, 0.90, 0.0);
	part_type_speed(pt_gold_mote, 0.7, 1.6, 0, 0);
	part_type_direction(pt_gold_mote, 75, 105, 0, 0);
	part_type_life(pt_gold_mote, 24, 38);

	pt_reset_ring = part_type_create();
	part_type_shape(pt_reset_ring, pt_shape_ring);
	part_type_size(pt_reset_ring, 0.35, 0.45, 0.24, 0);
	part_type_color2(pt_reset_ring, make_color_rgb(155, 245, 255), make_color_rgb(65, 175, 255));
	part_type_alpha2(pt_reset_ring, 0.95, 0.0);
	part_type_life(pt_reset_ring, 20, 24);

	pt_reduce_drop = part_type_create();
	part_type_shape(pt_reduce_drop, pt_shape_disk);
	part_type_size(pt_reduce_drop, 0.08, 0.15, -0.002, 0);
	part_type_color2(pt_reduce_drop, make_color_rgb(90, 245, 185), make_color_rgb(50, 195, 225));
	part_type_alpha2(pt_reduce_drop, 0.90, 0.0);
	part_type_speed(pt_reduce_drop, 1.2, 2.8, 0, 0);
	part_type_direction(pt_reduce_drop, 250, 290, 0, 0);
	part_type_gravity(pt_reduce_drop, 0.14, 270);
	part_type_life(pt_reduce_drop, 20, 32);

	pt_bust_spark = part_type_create();
	part_type_shape(pt_bust_spark, pt_shape_spark);
	part_type_size(pt_bust_spark, 0.18, 0.36, -0.006, 0);
	part_type_color3(pt_bust_spark, make_color_rgb(255, 235, 140), make_color_rgb(255, 85, 45), make_color_rgb(180, 25, 25));
	part_type_alpha2(pt_bust_spark, 1.0, 0.0);
	part_type_speed(pt_bust_spark, 4.5, 11.5, -0.18, 0);
	part_type_direction(pt_bust_spark, 0, 360, 0, 0);
	part_type_gravity(pt_bust_spark, 0.15, 270);
	part_type_life(pt_bust_spark, 24, 42);

	pt_emp_spark = part_type_create();
	part_type_shape(pt_emp_spark, pt_shape_flare);
	part_type_size(pt_emp_spark, 0.10, 0.22, -0.006, 0);
	part_type_color2(pt_emp_spark, make_color_rgb(160, 195, 255), make_color_rgb(125, 70, 255));
	part_type_alpha2(pt_emp_spark, 1.0, 0.0);
	part_type_speed(pt_emp_spark, 3.0, 7.2, -0.14, 0);
	part_type_direction(pt_emp_spark, 0, 360, 0, 0);
	part_type_life(pt_emp_spark, 16, 26);

	anim_reset_match();
}

function anim_reset_match() {
	var _hc = ui_get_hand_center();
	var _tc = ui_get_table_center();

	anim_hand_map = {};
	hand_card_in_flight = {};
	anim_part_accum = 0.0;
	anim_dt_scale = 1.0;
	anim_mote_tick = 0;
	hovered_card_uid = -1;
	prev_hovered_card_uid = -1;
	last_click_card_valid = false;
	last_click_card_x = _hc.px;
	last_click_card_y = _hc.py;

	hand_turn_flash = 0;
	prev_my_active_turn = false;
	prev_active_seat = -1;

	flying_cards = [];
	table_card_angles = [];
	table_card_in_flight = [];
	table_card_squash = [];
	table_card_undo_shrink = [];

	shake_mag = 0;
	shake_frames = 0;
	freeze_frames = 0;

	gold_flash_alpha = 0;
	gold_flash_x = _tc.cx;
	gold_flash_y = _tc.cy;
	cool_flash_alpha = 0;
	cool_flash_x = _tc.cx;
	cool_flash_y = _tc.cy;
	fx_flash_alpha = 0;
	fx_flash_col = c_white;
	fx_flash_x = _tc.cx;
	fx_flash_y = _tc.cy;
	clamp_pop_alpha = 0;
	fx_popups = [];

	rev_ring_timer = 0;
	rev_ring_max = 26;
	rev_ring_dir = 1;
	rev_ring_x = _tc.cx;
	rev_ring_y = _tc.cy;

	reset_wave_timer = 0;
	reset_wave_max = 20;
	bank_flash_alpha = 0;
	bank_pop_scale = 1.0;
	bank_risk_lerp = 0.0;

	undo_suction_parts = [];
	bust_vignette_alpha = 0;

	reveal_active = false;
	reveal_shown_bank = 0;
	reveal_bank_pop = 1.0;
	reveal_finale_done = false;
	reveal_pending_state = undefined;

	ui_hp_lerp = [TEAM_START_HP, TEAM_START_HP];
	ui_hp_target = [TEAM_START_HP, TEAM_START_HP];
	ui_hp_white_flash = [0, 0];
	ui_hp_floaters = [];

	if (variable_instance_exists(id, "ps_gui_under") && part_system_exists(ps_gui_under)) {
		part_particles_clear(ps_gui_under);
	}
	if (variable_instance_exists(id, "ps_gui_over") && part_system_exists(ps_gui_over)) {
		part_particles_clear(ps_gui_over);
	}
}

function anim_cleanup() {
	if (variable_instance_exists(id, "pt_ring_land")) part_type_destroy(pt_ring_land);
	if (variable_instance_exists(id, "pt_dust")) part_type_destroy(pt_dust);
	if (variable_instance_exists(id, "pt_heavy_spark")) part_type_destroy(pt_heavy_spark);
	if (variable_instance_exists(id, "pt_gold_mote")) part_type_destroy(pt_gold_mote);
	if (variable_instance_exists(id, "pt_reset_ring")) part_type_destroy(pt_reset_ring);
	if (variable_instance_exists(id, "pt_reduce_drop")) part_type_destroy(pt_reduce_drop);
	if (variable_instance_exists(id, "pt_bust_spark")) part_type_destroy(pt_bust_spark);
	if (variable_instance_exists(id, "pt_emp_spark")) part_type_destroy(pt_emp_spark);
	if (variable_instance_exists(id, "ps_gui_under") && part_system_exists(ps_gui_under)) part_system_destroy(ps_gui_under);
	if (variable_instance_exists(id, "ps_gui_over") && part_system_exists(ps_gui_over)) part_system_destroy(ps_gui_over);
}

function anim_lerp_dt(_a, _b, _k, _dt_scale) {
	return lerp(_a, _b, 1 - power(1 - clamp(_k, 0, 0.999), max(0, _dt_scale)));
}

function anim_get_hand_slot_pose(_idx, _n) {
	var _hl = ui_get_hand_layout(max(1, _n));
	var _norm = (_n > 1) ? ((_idx / (_n - 1)) * 2 - 1) : 0;
	var _rest_y = abs(_norm) * 7.0;
	return {
		cx: _hl.start_x + _idx * (_hl.cw + _hl.gap) + _hl.cw * 0.5,
		cy: _hl.base_y + _hl.ch * 0.5 + _rest_y,
		ang: -_norm * 4.2,
		rest_y: _rest_y
	};
}

function anim_spawn_round_deal(_st) {
	hand_card_in_flight = {};
	var _dpos = ui_get_deck_icon_pos();
	var _sc = ui_get_seat_count(_st);
	var _me = _st.your_seat;
	var _hand = _st.my_hand;
	var _n = array_length(_hand);

	for (var _ci = 0; _ci < _n; _ci++) {
		var _card = _hand[_ci];
		var _pose = anim_get_hand_slot_pose(_ci, _n);
		variable_struct_set(hand_card_in_flight, "u" + string(_card.uid), true);
		array_push(flying_cards, {
			fx_kind: "deal", sx: _dpos.cx, sy: _dpos.cy, tx: _pose.cx, ty: _pose.cy,
			arc_h: -34, prog: 0, dur: 13, delay: 2 + _ci * 3.5,
			start_ang: 16, end_ang: _pose.ang, rest_y: _pose.rest_y, fade_out: false,
			show_back: false, card_data: _card, card_uid: _card.uid, rolled_w: 0,
			sw: 34, sh: 48, ew: 96, eh: 136,
			table_idx: -1, seat: _me, turn_dir: 1, is_topdeck: false,
			seat_pan: 0, suppressed: false, sfx_kind: "deal", sfx_idx: _ci, sfx_fired: false
		});
	}

	for (var _s = 0; _s < _sc; _s++) {
		if (_s == _me || ui_seat_is_eliminated(_st, _s)) continue;
		var _hcnt = min(6, _st.players[_s].hand_count);
		var _spos = anim_get_seat_pos(_s, _me, _sc);
		var _opan = audio_pan_for_seat(_s, _me, _sc);
		var _rel = ((_s - _me) mod _sc + _sc) mod _sc;
		for (var _oi = 0; _oi < _hcnt; _oi++) {
			array_push(flying_cards, {
				fx_kind: "deal", sx: _dpos.cx, sy: _dpos.cy, tx: _spos.px, ty: _spos.py,
				arc_h: -24, prog: 0, dur: 11, delay: 3 + _oi * 3.5 + _rel * 1.1,
				start_ang: random_range(-14, 14), end_ang: random_range(-8, 8), rest_y: 0, fade_out: true,
				show_back: true, card_data: undefined, card_uid: -1, rolled_w: 0,
				sw: 30, sh: 42, ew: 46, eh: 64,
				table_idx: -1, seat: _s, turn_dir: 1, is_topdeck: false,
				seat_pan: _opan, suppressed: false, sfx_kind: ((_n == 0 && (_oi mod 2 == 0)) ? "deal_opp" : ""), sfx_idx: _oi, sfx_fired: false
			});
		}
	}
}

function anim_spawn_draw_flights(_prev, _next, _prev_tlen, _next_tlen) {
	if (_prev == undefined || _next.round_number != _prev.round_number || _next.phase != PHASE_PLAY) return;
	var _dpos = ui_get_deck_icon_pos();
	var _sc = ui_get_seat_count(_next);
	var _me = _next.your_seat;

	var _nhand = _next.my_hand;
	var _phand = _prev.my_hand;
	var _nn = array_length(_nhand);
	var _pn = array_length(_phand);
	var _draw_i = 0;
	for (var _ci = 0; _ci < _nn; _ci++) {
		var _c = _nhand[_ci];
		var _existed = false;
		for (var _pi = 0; _pi < _pn; _pi++) {
			if (_phand[_pi].uid == _c.uid) { _existed = true; break; }
		}
		if (!_existed) {
			var _pose = anim_get_hand_slot_pose(_ci, _nn);
			variable_struct_set(hand_card_in_flight, "u" + string(_c.uid), true);
			array_push(flying_cards, {
				fx_kind: "draw", sx: _dpos.cx, sy: _dpos.cy, tx: _pose.cx, ty: _pose.cy,
				arc_h: -28, prog: 0, dur: 12, delay: 3 + _draw_i * 4,
				start_ang: 14, end_ang: _pose.ang, rest_y: _pose.rest_y, fade_out: false,
				show_back: false, card_data: _c, card_uid: _c.uid, rolled_w: 0,
				sw: 34, sh: 48, ew: 96, eh: 136,
				table_idx: -1, seat: _me, turn_dir: 1, is_topdeck: false,
				seat_pan: 0, suppressed: false, sfx_kind: "draw", sfx_idx: _draw_i, sfx_fired: false
			});
			_draw_i++;
		}
	}

	if (variable_struct_exists(_next, "mode_id") && _next.mode_id == MODE_ROGUELIKE && _next_tlen > _prev_tlen) {
		for (var _idx = _prev_tlen; _idx < _next_tlen; _idx++) {
			var _tp = _next.table_plays[_idx];
			var _os = _tp.seat;
			if (_os != _me && !_tp.is_topdeck && !ui_seat_is_eliminated(_next, _os) && _os < array_length(_next.players) && _os < array_length(_prev.players)) {
				if (_next.players[_os].hand_count > 0 && _next.players[_os].hand_count >= _prev.players[_os].hand_count) {
					var _spos = anim_get_seat_pos(_os, _me, _sc);
					var _opan = audio_pan_for_seat(_os, _me, _sc);
					array_push(flying_cards, {
						fx_kind: "draw", sx: _dpos.cx, sy: _dpos.cy, tx: _spos.px, ty: _spos.py,
						arc_h: -22, prog: 0, dur: 11, delay: 5,
						start_ang: random_range(-12, 12), end_ang: random_range(-6, 6), rest_y: 0, fade_out: true,
						show_back: true, card_data: undefined, card_uid: -1, rolled_w: 0,
						sw: 30, sh: 42, ew: 46, eh: 64,
						table_idx: -1, seat: _os, turn_dir: 1, is_topdeck: false,
						seat_pan: _opan, suppressed: false, sfx_kind: "draw_opp", sfx_idx: _idx, sfx_fired: false
					});
				}
			}
		}
	}
}

function anim_add_shake(_mag, _frames) {
	shake_mag = max(shake_mag, _mag);
	shake_frames = max(shake_frames, _frames);
}

function anim_get_seat_pos(_seat, _viewer_seat, _seat_count = 4) {
	var _sc = clamp(floor(_seat_count), 2, 4);
	var _rel = ((_seat - _viewer_seat) mod _sc + _sc) mod _sc;
	if (_rel == 0) return ui_get_hand_center();
	var _sr = ui_get_seat_panel_rect_n(_rel, _sc);
	if (_sr != undefined) {
		return { px: _sr.x + _sr.w * 0.5, py: _sr.y + _sr.h * 0.5 };
	}
	var _tc = ui_get_table_center();
	return { px: _tc.cx, py: _tc.cy };
}

function anim_spawn_undo_suction(_cx, _cy) {
	for (var _i = 0; _i < 18; _i++) {
		var _ang = (_i / 18) * 360 + random_range(-8, 8);
		var _rad = random_range(75, 115);
		array_push(undo_suction_parts, {
			sx: _cx + lengthdir_x(_rad, _ang),
			sy: _cy + lengthdir_y(_rad, _ang),
			tx: _cx,
			ty: _cy,
			prog: 0,
			dur: irandom_range(13, 18),
			sz: random_range(2.2, 4.2)
		});
	}
}

function anim_trigger_special_fx(_ctype, _cx, _cy, _turn_dir, _play_idx, _is_reveal_modal, _rolled_weight = 0, _pan = 0, _suppressed = false) {
	var _ps = _is_reveal_modal ? ps_gui_over : ps_gui_under;
	if (_suppressed) {
		fx_flash_alpha = 0.65;
		fx_flash_col = make_color_rgb(135, 115, 225);
		fx_flash_x = _cx;
		fx_flash_y = _cy;
		array_push(fx_popups, { px: _cx, py: _cy - 30, txt: "JAMMED (EMP)", col: make_color_rgb(190, 175, 255), life: 42 });
		sfx_special_land(CARD_NULL, 0, _pan, 3);
		return;
	}
	switch (_ctype) {
		case CARD_HEAVY:
			anim_add_shake(3.8, 12);
			part_type_direction(pt_heavy_spark, -25, 25, 0, 0);
			part_particles_create(_ps, _cx, _cy, pt_heavy_spark, 12);
			part_type_direction(pt_heavy_spark, 155, 205, 0, 0);
			part_particles_create(_ps, _cx, _cy, pt_heavy_spark, 12);
			sfx_special_land(CARD_HEAVY, 0, _pan, 3);
			break;
		case CARD_MULTIPLIER:
			gold_flash_alpha = 1.0;
			gold_flash_x = _cx;
			gold_flash_y = _cy;
			sfx_special_land(CARD_MULTIPLIER, 0, _pan, 3);
			break;
		case CARD_REVERSE:
			var _tc_rev = ui_get_table_center();
			rev_ring_timer = rev_ring_max;
			rev_ring_dir = _turn_dir;
			rev_ring_x = _is_reveal_modal ? _cx : _tc_rev.cx;
			rev_ring_y = _is_reveal_modal ? _cy : _tc_rev.cy;
			sfx_special_land(CARD_REVERSE, 0, _pan, 3);
			break;
		case CARD_RESET:
			var _tc_rst = ui_get_table_center();
			var _rx = _is_reveal_modal ? _cx : _tc_rst.cx;
			var _ry = _is_reveal_modal ? _cy : _tc_rst.cy;
			part_particles_create(_ps, _rx, _ry, pt_reset_ring, 2);
			reset_wave_timer = reset_wave_max;
			bank_flash_alpha = 1.0;
			bank_pop_scale = 1.38;
			sfx_special_land(CARD_RESET, 0, _pan, 3);
			break;
		case CARD_UNDO:
			anim_spawn_undo_suction(_cx, _cy);
			if (!_is_reveal_modal && _play_idx > 0 && client_state != undefined) {
				var _tplays = client_state.table_plays;
				for (var _u = min(_play_idx - 1, array_length(_tplays) - 1); _u >= 0; _u--) {
					if (_tplays[_u].undone && _u < array_length(table_card_undo_shrink) && table_card_undo_shrink[_u] == 0) {
						table_card_undo_shrink[_u] = 1.0;
						break;
					}
				}
			}
			sfx_special_land(CARD_UNDO, 0, _pan, 3);
			break;
		case CARD_REDUCE:
			cool_flash_alpha = 1.0;
			cool_flash_x = _cx;
			cool_flash_y = _cy;
			part_particles_create(_ps, _cx, _cy, pt_reduce_drop, 12);
			sfx_special_land(CARD_REDUCE, 0, _pan, 3);
			break;
		case CARD_SKIP:
			fx_flash_alpha = 1.0;
			fx_flash_col = make_color_rgb(255, 160, 50);
			fx_flash_x = _cx;
			fx_flash_y = _cy;
			array_push(fx_popups, { px: _cx, py: _cy - 34, txt: "FORCE x2!", col: make_color_rgb(255, 185, 75), life: 48 });
			sfx_special_land(CARD_SKIP, 0, _pan, 3);
			break;
		case CARD_CLAMP:
			var _lp_cl = ui_get_limit_popup_pos();
			clamp_pop_alpha = 1.0;
			fx_flash_alpha = 1.0;
			fx_flash_col = make_color_rgb(230, 80, 150);
			fx_flash_x = _cx;
			fx_flash_y = _cy;
			anim_add_shake(2.6, 8);
			array_push(fx_popups, { px: _lp_cl.cx, py: _lp_cl.cy, txt: "LIMIT -2", col: make_color_rgb(255, 110, 175), life: 48 });
			sfx_special_land(CARD_CLAMP, 0, _pan, 3);
			break;
		case CARD_EMP:
			fx_flash_alpha = 1.0;
			fx_flash_col = make_color_rgb(130, 120, 255);
			fx_flash_x = _cx;
			fx_flash_y = _cy;
			part_particles_create(_ps, _cx, _cy, pt_emp_spark, 20);
			array_push(fx_popups, { px: _cx, py: _cy - 34, txt: "EMP!", col: make_color_rgb(165, 160, 255), life: 46 });
			sfx_special_land(CARD_EMP, 0, _pan, 3);
			break;
		case CARD_MIRROR:
			fx_flash_alpha = 1.0;
			fx_flash_col = make_color_rgb(210, 230, 250);
			fx_flash_x = _cx;
			fx_flash_y = _cy;
			array_push(fx_popups, { px: _cx, py: _cy - 34, txt: "COPY", col: make_color_rgb(225, 240, 255), life: 38 });
			sfx_special_land(CARD_MIRROR, 0, _pan, 3);
			break;
		case CARD_SURGE:
			var _stxt = (_rolled_weight > 0) ? ("+" + string(_rolled_weight)) : string(_rolled_weight);
			var _scol = (_rolled_weight >= 0) ? make_color_rgb(255, 225, 75) : make_color_rgb(95, 245, 185);
			fx_flash_alpha = 1.0;
			fx_flash_col = _scol;
			fx_flash_x = _cx;
			fx_flash_y = _cy;
			part_particles_create(_ps, _cx, _cy, _rolled_weight >= 0 ? pt_heavy_spark : pt_reduce_drop, 14);
			array_push(fx_popups, { px: _cx, py: _cy - 38, txt: "SURGE " + _stxt, col: _scol, life: 52 });
			sfx_special_land(CARD_SURGE, _rolled_weight, _pan, 3);
			break;
		case CARD_NULL:
			fx_flash_alpha = 0.75;
			fx_flash_col = make_color_rgb(165, 175, 195);
			fx_flash_x = _cx;
			fx_flash_y = _cy;
			array_push(fx_popups, { px: _cx, py: _cy - 34, txt: "NULL (0)", col: make_color_rgb(205, 215, 230), life: 40 });
			sfx_special_land(CARD_NULL, 0, _pan, 3);
			break;
	}
}

function anim_trigger_round_finale(_st) {
	if (reveal_finale_done || _st == undefined || _st.last_reveal == undefined) return;
	reveal_finale_done = true;

	var _rev = _st.last_reveal;
	var _eff_lim = variable_struct_exists(_rev, "effective_limit") ? _rev.effective_limit : _rev.round_limit;
	var _is_bust = (_rev.final_bank > _eff_lim);
	var _is_rg = (variable_struct_exists(_st, "mode_id") && _st.mode_id == MODE_ROGUELIKE);
	var _my_team = seat_get_team(_st.your_seat);
	var _won_round = _is_rg ? (_rev.culprit_seat != _st.your_seat) : (_rev.losing_team != _my_team);
	if (_st.phase == PHASE_GAME_OVER) {
		sfx_match_result(_my_team == _st.winner_team);
	} else if (_st.phase == PHASE_RUN_END) {
		var _rg_won = (variable_struct_exists(_st, "rg_table_winner_seat") && _st.rg_table_winner_seat == _st.your_seat);
		sfx_match_result(_rg_won);
	} else if (_is_bust) {
		var _tc_fin = ui_get_table_center();
		anim_add_shake(9.5, 24);
		bust_vignette_alpha = 1.0;
		part_particles_create(ps_gui_over, _tc_fin.cx, _tc_fin.cy, pt_bust_spark, 45);
		sfx_bust_explosion();
	} else {
		sfx_round_result(_won_round, false);
	}

	var _lt = _rev.losing_team;
	var _dmg = _rev.total_dmg;
	if (_lt >= 0 && _lt <= 1 && _dmg > 0) {
		sfx_hp_damage(_dmg, (_st.phase == PHASE_GAME_OVER) ? 10 : (_is_bust ? 6 : 2));
		ui_hp_target[_lt] = _st.team_hp[_lt];
		ui_hp_white_flash[_lt] = 1.0;
		var _hpos = ui_get_hp_floater_pos(_lt);
		array_push(ui_hp_floaters, {
			px: _hpos.px,
			py: _hpos.py,
			vel_y: -2.2,
			txt: "-" + string(_dmg) + " HP",
			life: 55,
			max_life: 55
		});
	}
}
