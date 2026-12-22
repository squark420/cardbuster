/// @description Centralized UI layout helpers, procedural animations, manual GUI particle systems, screenshake, and VFX triggers

function ui_get_table_arena_rect() {
	return { x: 240, y: 146, w: 800, h: 274 };
}

function ui_get_table_center() {
	var _a = ui_get_table_arena_rect();
	return { cx: _a.x + _a.w * 0.5, cy: _a.y + _a.h * 0.5 };
}

function ui_get_deck_icon_pos() {
	var _a = ui_get_table_arena_rect();
	return { cx: _a.x + 761, cy: _a.y + 37 };
}

function ui_get_limit_popup_pos() {
	var _a = ui_get_table_arena_rect();
	return { cx: _a.x + _a.w * 0.5, cy: _a.y + 44 };
}

function ui_get_seat_panel_rect(_rel) {
	switch (_rel) {
		case 0: return { x: 540,  y: 616, w: 200, h: 46 };
		case 1: return { x: 28,   y: 260, w: 186, h: 46 };
		case 2: return { x: 547,  y: 78,  w: 186, h: 46 };
		case 3: return { x: 1066, y: 260, w: 186, h: 46 };
	}
	return undefined;
}

function ui_get_hand_center() {
	return { px: 640, py: 616 };
}

function ui_get_reveal_modal_rect() {
	return { x: 130, y: 72, w: 1020, h: 576 };
}

function ui_get_hp_floater_pos(_team) {
	return { px: (_team == 0) ? 130 : 1150, py: 56 };
}

function anim_init() {
	global.gui_shake_x = 0;
	global.gui_shake_y = 0;

	// Particle systems (drawn manually inside Draw_64!)
	ps_gui_under = part_system_create();
	part_system_automatic_update(ps_gui_under, false);
	part_system_automatic_draw(ps_gui_under, false);

	ps_gui_over = part_system_create();
	part_system_automatic_update(ps_gui_over, false);
	part_system_automatic_draw(ps_gui_over, false);

	// 1. Landing ring (pt_shape_ring)
	pt_ring_land = part_type_create();
	part_type_shape(pt_ring_land, pt_shape_ring);
	part_type_size(pt_ring_land, 0.25, 0.35, 0.08, 0);
	part_type_color2(pt_ring_land, make_color_rgb(160, 210, 255), make_color_rgb(90, 140, 210));
	part_type_alpha2(pt_ring_land, 0.75, 0.0);
	part_type_life(pt_ring_land, 14, 18);

	// 2. Landing dust
	pt_dust = part_type_create();
	part_type_shape(pt_dust, pt_shape_disk);
	part_type_size(pt_dust, 0.05, 0.11, -0.002, 0);
	part_type_color2(pt_dust, make_color_rgb(185, 195, 210), make_color_rgb(95, 105, 120));
	part_type_alpha2(pt_dust, 0.55, 0.0);
	part_type_speed(pt_dust, 1.4, 3.4, -0.10, 0);
	part_type_direction(pt_dust, 0, 360, 0, 0);
	part_type_life(pt_dust, 14, 22);

	// 3. Heavy (+5) red-orange sparks (pt_shape_spark)
	pt_heavy_spark = part_type_create();
	part_type_shape(pt_heavy_spark, pt_shape_spark);
	part_type_size(pt_heavy_spark, 0.14, 0.26, -0.005, 0);
	part_type_color2(pt_heavy_spark, make_color_rgb(255, 200, 60), make_color_rgb(255, 65, 30));
	part_type_alpha2(pt_heavy_spark, 1.0, 0.0);
	part_type_speed(pt_heavy_spark, 3.8, 7.5, -0.15, 0);
	part_type_gravity(pt_heavy_spark, 0.12, 270);
	part_type_life(pt_heavy_spark, 16, 26);

	// 4. Multiplier (x2) continuous gold motes
	pt_gold_mote = part_type_create();
	part_type_shape(pt_gold_mote, pt_shape_flare);
	part_type_size(pt_gold_mote, 0.07, 0.14, -0.002, 0);
	part_type_color2(pt_gold_mote, make_color_rgb(255, 240, 120), make_color_rgb(235, 165, 30));
	part_type_alpha3(pt_gold_mote, 0.0, 0.90, 0.0);
	part_type_speed(pt_gold_mote, 0.7, 1.6, 0, 0);
	part_type_direction(pt_gold_mote, 75, 105, 0, 0);
	part_type_life(pt_gold_mote, 24, 38);

	// 5. Reset bank light-blue shockwave ring (pt_shape_ring)
	pt_reset_ring = part_type_create();
	part_type_shape(pt_reset_ring, pt_shape_ring);
	part_type_size(pt_reset_ring, 0.35, 0.45, 0.24, 0);
	part_type_color2(pt_reset_ring, make_color_rgb(155, 245, 255), make_color_rgb(65, 175, 255));
	part_type_alpha2(pt_reset_ring, 0.95, 0.0);
	part_type_life(pt_reset_ring, 20, 24);

	// 6. Reduce (-1) cool green/cyan downward drops
	pt_reduce_drop = part_type_create();
	part_type_shape(pt_reduce_drop, pt_shape_disk);
	part_type_size(pt_reduce_drop, 0.08, 0.15, -0.002, 0);
	part_type_color2(pt_reduce_drop, make_color_rgb(90, 245, 185), make_color_rgb(50, 195, 225));
	part_type_alpha2(pt_reduce_drop, 0.90, 0.0);
	part_type_speed(pt_reduce_drop, 1.2, 2.8, 0, 0);
	part_type_direction(pt_reduce_drop, 250, 290, 0, 0);
	part_type_gravity(pt_reduce_drop, 0.14, 270);
	part_type_life(pt_reduce_drop, 20, 32);

	// 7. Bust explosion sparks & embers
	pt_bust_spark = part_type_create();
	part_type_shape(pt_bust_spark, pt_shape_spark);
	part_type_size(pt_bust_spark, 0.18, 0.36, -0.006, 0);
	part_type_color3(pt_bust_spark, make_color_rgb(255, 235, 140), make_color_rgb(255, 85, 45), make_color_rgb(180, 25, 25));
	part_type_alpha2(pt_bust_spark, 1.0, 0.0);
	part_type_speed(pt_bust_spark, 4.5, 11.5, -0.18, 0);
	part_type_direction(pt_bust_spark, 0, 360, 0, 0);
	part_type_gravity(pt_bust_spark, 0.15, 270);
	part_type_life(pt_bust_spark, 24, 42);

	// 8. EMP indigo-blue electric sparks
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

	sprawdzam_intro_timer = 0;
	sprawdzam_intro_max = 34;

	bust_vignette_alpha = 0;

	reveal_active = false;
	reveal_is_sequential = false;
	reveal_step_banks = [0];
	reveal_shown_bank = 0;
	reveal_bank_pop = 1.0;
	reveal_card_prog = [];
	reveal_card_mid_done = [];
	reveal_card_undo_shrink = [];
	reveal_next_idx = 0;
	reveal_delay_frames = 0;
	reveal_mult_active = false;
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

function anim_add_shake(_mag, _frames) {
	shake_mag = max(shake_mag, _mag);
	shake_frames = max(shake_frames, _frames);
}

function anim_get_seat_pos(_seat, _viewer_seat) {
	var _rel = (_seat - _viewer_seat + 4) mod 4;
	if (_rel == 0) return ui_get_hand_center();
	var _sr = ui_get_seat_panel_rect(_rel);
	if (_sr != undefined) {
		return { px: _sr.x + _sr.w * 0.5, py: _sr.y + _sr.h * 0.5 };
	}
	var _tc = ui_get_table_center();
	return { px: _tc.cx, py: _tc.cy };
}

function ui_get_table_card_slot_center(_idx, _total_cnt) {
	var _ar = ui_get_table_arena_rect();
	var _ax = _ar.x, _ay = _ar.y, _aw = _ar.w;
	var _cw = 84, _ch = 119;
	var _max_show = min(_total_cnt, 10);
	var _start_i = _total_cnt - _max_show;
	var _vis_k = clamp(_idx - _start_i, 0, max(0, _max_show - 1));
	var _step_x = (_max_show <= 1) ? 0 : min(114, (_aw - 64 - _cw) / (_max_show - 1));
	var _row_w = _cw + (_max_show - 1) * _step_x;
	var _base_x = _ax + (_aw - _row_w) * 0.5;
	return {
		cx: _base_x + _vis_k * _step_x + _cw * 0.5,
		cy: _ay + 182
	};
}

function anim_get_reveal_card_center(_idx, _total_cnt = 18) {
	var _mr = ui_get_reveal_modal_rect();
	var _mx = _mr.x, _my = _mr.y;
	if (_total_cnt > 18) {
		var _cw = 68, _ch = 96;
		var _per_row = 12;
		var _row = _idx div _per_row;
		var _col = _idx mod _per_row;
		return {
			cx: _mx + 24 + _col * 79 + _cw * 0.5,
			cy: _my + 132 + _row * 114 + _ch * 0.5
		};
	}
	var _cw = 84, _ch = 118;
	var _per_row = 9;
	var _row = _idx div _per_row;
	var _col = _idx mod _per_row;
	return {
		cx: _mx + 44 + _col * 106 + _cw * 0.5,
		cy: _my + 148 + _row * 150 + _ch * 0.5
	};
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
		array_push(fx_popups, { px: _cx, py: _cy - 30, txt: "ZGASZONE (EMP)", col: make_color_rgb(190, 175, 255), life: 42 });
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
			if (_is_reveal_modal) {
				if (_play_idx > 0 && client_state != undefined && client_state.last_reveal != undefined) {
					var _rplays = client_state.last_reveal.plays;
					for (var _u = _play_idx - 1; _u >= 0; _u--) {
						if (_rplays[_u].undone && _u < array_length(reveal_card_undo_shrink) && reveal_card_undo_shrink[_u] == 0) {
							reveal_card_undo_shrink[_u] = 1.0;
							break;
						}
					}
				}
			} else if (_play_idx > 0 && client_state != undefined) {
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
			array_push(fx_popups, { px: _cx, py: _cy - 34, txt: "PRZYMUS x2!", col: make_color_rgb(255, 185, 75), life: 48 });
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
			array_push(fx_popups, { px: _cx, py: _cy - 34, txt: "KOPIA", col: make_color_rgb(225, 240, 255), life: 38 });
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
	var _is_bust = (!_rev.is_false_check && _rev.final_bank > _eff_lim);
	var _my_team = seat_get_team(_st.your_seat);
	var _won_round = (_rev.losing_team != _my_team);
	if (_st.phase == PHASE_GAME_OVER) {
		sfx_match_result(_my_team == _st.winner_team);
	} else if (_is_bust) {
		var _tc_fin = ui_get_table_center();
		anim_add_shake(9.5, 24);
		bust_vignette_alpha = 1.0;
		part_particles_create(ps_gui_over, _tc_fin.cx, _tc_fin.cy, pt_bust_spark, 45);
		sfx_bust_explosion();
	} else {
		sfx_round_result(_won_round, _rev.is_false_check);
	}

	// Team HP damage flash + lerp + floater
	var _lt = _rev.losing_team;
	var _dmg = _rev.total_dmg;
	if (_lt >= 0 && _lt <= 1 && _dmg > 0) {
		sfx_hp_damage(_dmg, (_st.phase == PHASE_GAME_OVER) ? 10 : ((_is_bust || _rev.is_false_check) ? 6 : 2));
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
		if (_sec <= 5 && _sec >= 1 && _sec != sfx_last_timer_tick) {
			sfx_last_timer_tick = _sec;
			sfx_timer_tick(_sec);
		} else if (_sec > 5) {
			sfx_last_timer_tick = -1;
		}
	} else {
		sfx_last_timer_tick = -1;
	}
}

function anim_on_state_received(_prev, _next) {
	if (_next == undefined) return;

	// Sync HP bars when entering Lobby or a fresh match
	if (_next.phase == PHASE_LOBBY) {
		if (_prev != undefined && _prev.phase == PHASE_LOBBY) {
			var _c_prev = 0, _c_next = 0;
			for (var _lj = 0; _lj < 4; _lj++) {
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

	// Pause / Resume multiplayer SFX triggers
	if (_prev != undefined && _prev.phase != PHASE_LOBBY && _prev.match_paused != _next.match_paused) {
		if (_next.match_paused) sfx_match_pause();
		else sfx_match_resume();
	}

	// Limit lock-in SFX (PHASE_SET_LIMIT -> PHASE_PLAY)
	if (_prev != undefined && _prev.phase == PHASE_SET_LIMIT && _next.phase == PHASE_PLAY) {
		sfx_limit_set();
	}

	// Rematch vote confirmation SFX (PHASE_GAME_OVER)
	if (_prev != undefined && _prev.phase == PHASE_GAME_OVER && _next.phase == PHASE_GAME_OVER) {
		var _rv_prev = 0, _rv_next = 0;
		for (var _rv = 0; _rv < 4; _rv++) {
			if (_prev.players[_rv].ready_next) _rv_prev++;
			if (_next.players[_rv].ready_next) _rv_next++;
		}
		if (_rv_next > _rv_prev) sfx_rematch_vote();
	}

	if (_prev == undefined || _prev.phase == PHASE_LOBBY) {
		ui_hp_lerp = [_next.team_hp[0], _next.team_hp[1]];
		ui_hp_target = [_next.team_hp[0], _next.team_hp[1]];
	}

	// New round or Rematch started -> reset per-round table/reveal arrays & play shuffle SFX
	var _is_rematch = (_prev != undefined && _prev.phase == PHASE_GAME_OVER && _next.phase != PHASE_GAME_OVER);
	if (_prev == undefined || _next.round_number != _prev.round_number || _is_rematch) {
		flying_cards = [];
		table_card_angles = [];
		table_card_in_flight = [];
		table_card_squash = [];
		table_card_undo_shrink = [];
		reveal_active = false;
		reveal_is_sequential = false;
		reveal_mult_active = false;
		reveal_finale_done = false;
		sprawdzam_intro_timer = 0;
		bank_risk_lerp = 0.0;
		sfx_last_timer_tick = -1;
		ui_hp_lerp = [_next.team_hp[0], _next.team_hp[1]];
		ui_hp_target = [_next.team_hp[0], _next.team_hp[1]];
		if (_next.round_number > 0) {
			sfx_round_deal();
		}
	}

	// Bidding & Trade SFX triggers
	if (_prev != undefined && _prev.phase == PHASE_BIDDING && _next.phase == PHASE_BIDDING) {
		if (_next.current_bid != _prev.current_bid) {
			sfx_bid_confirm();
		} else {
			var _new_pass = false;
			for (var _bp = 0; _bp < 4; _bp++) {
				if (_next.players[_bp].passed && !_prev.players[_bp].passed) {
					_new_pass = true;
					break;
				}
			}
			if (_new_pass) sfx_bid_pass();
		}
	}

	// Reshuffle VFX/SFX when continuous shoe reshuffles discard pile
	if (_prev != undefined && variable_struct_exists(_next, "deck_reshuffle_count") && variable_struct_exists(_prev, "deck_reshuffle_count")) {
		if (_next.deck_reshuffle_count > _prev.deck_reshuffle_count) {
			var _dpos_r = ui_get_deck_icon_pos();
			array_push(fx_popups, { px: _dpos_r.cx, py: _dpos_r.cy, txt: "PRZETASOWANIE!", col: make_color_rgb(120, 225, 255), life: 56 });
			if (_next.round_number == _prev.round_number) {
				sfx_deck_reshuffle();
			}
		}
	}

	// Turn timer warning tick (last 5 seconds, once per second)
	anim_on_timer_tick(_next.timer_sec_left);

	// Check local player's turn start (Trigger 1.3)
	var _my_turn_now = false;
	if (!_next.match_paused) {
		if (_next.phase == PHASE_BIDDING || _next.phase == PHASE_SEMI_TRADE || _next.phase == PHASE_SET_LIMIT || _next.phase == PHASE_PLAY) {
			_my_turn_now = (_next.active_seat == _next.your_seat);
		}
	}
	if (_my_turn_now && (!prev_my_active_turn || _next.active_seat != prev_active_seat)) {
		hand_turn_flash = 1.0;
		sfx_turn_begin();
	}
	prev_my_active_turn = _my_turn_now;
	prev_active_seat = _next.active_seat;

	// Trigger 2.4: Semi-open trade flight between partners (two opposite arcs crossing in center)
	if (_prev != undefined && _prev.phase == PHASE_SEMI_TRADE && _prev.trade_stage == 2 && _next.phase == PHASE_SET_LIMIT) {
		var _win_seat = _prev.bid_winner;
		var _part_seat = (_win_seat + 2) mod 4;
		var _p_win = anim_get_seat_pos(_win_seat, _next.your_seat);
		var _p_par = anim_get_seat_pos(_part_seat, _next.your_seat);
		sfx_trade_whoosh();
		array_push(flying_cards, {
			fx_kind: "trade", sx: _p_win.px, sy: _p_win.py, tx: _p_par.px, ty: _p_par.py,
			arc_h: 95, prog: 0, dur: 26, delay: 0, start_ang: -14, end_ang: 14,
			fade_out: false, show_back: true, card_data: undefined, rolled_w: 0, table_idx: -1, turn_dir: 1, is_topdeck: false, seat_pan: 0, suppressed: false
		});
		array_push(flying_cards, {
			fx_kind: "trade", sx: _p_par.px, sy: _p_par.py, tx: _p_win.px, ty: _p_win.py,
			arc_h: -95, prog: 0, dur: 26, delay: 0, start_ang: 14, end_ang: -14,
			fade_out: false, show_back: true, card_data: undefined, rolled_w: 0, table_idx: -1, turn_dir: 1, is_topdeck: false, seat_pan: 0, suppressed: false
		});
	}

	// Trigger 2.1 & 2.2: New played card(s) on the table
	var _prev_tlen = (_prev != undefined && _prev.round_number == _next.round_number) ? array_length(_prev.table_plays) : 0;
	var _next_tlen = array_length(_next.table_plays);
	while (array_length(table_card_angles) < _next_tlen) array_push(table_card_angles, random_range(-6, 6));
	while (array_length(table_card_in_flight) < _next_tlen) array_push(table_card_in_flight, false);
	while (array_length(table_card_squash) < _next_tlen) array_push(table_card_squash, 0);
	while (array_length(table_card_undo_shrink) < _next_tlen) array_push(table_card_undo_shrink, 0);

	if (_next_tlen > _prev_tlen) {
		for (var _idx = _prev_tlen; _idx < _next_tlen; _idx++) {
			var _tp = _next.table_plays[_idx];
			table_card_angles[_idx] = random_range(-6, 6);
			table_card_in_flight[_idx] = true;
			var _dest = ui_get_table_card_slot_center(_idx, _next_tlen);

			var _tp_pan = _tp.is_topdeck ? 0 : audio_pan_for_seat(_tp.seat, _next.your_seat);
			var _tp_sup = variable_struct_exists(_tp, "suppressed") ? _tp.suppressed : false;
			if (_tp.is_topdeck) {
				var _dpos = ui_get_deck_icon_pos();
				sfx_card_fly(true, _tp_pan);
				array_push(flying_cards, {
					fx_kind: "topdeck",
					sx: _dpos.cx,
					sy: _dpos.cy,
					tx: _dest.cx,
					ty: _dest.cy,
					arc_h: -24,
					prog: 0,
					dur: 11,
					delay: 0,
					start_ang: 18,
					end_ang: table_card_angles[_idx],
					fade_out: false,
					show_back: true,
					card_data: _tp.hidden ? undefined : _tp.card,
					rolled_w: variable_struct_exists(_tp, "rolled_weight") ? _tp.rolled_weight : 0,
					table_idx: _idx,
					turn_dir: _next.turn_dir,
					is_topdeck: true,
					seat_pan: _tp_pan,
					suppressed: _tp_sup
				});
			} else {
				var _spos = anim_get_seat_pos(_tp.seat, _next.your_seat);
				if (_tp.seat == _next.your_seat && last_click_card_valid) {
					_spos.px = last_click_card_x;
					_spos.py = last_click_card_y;
					last_click_card_valid = false;
				}
				sfx_card_fly(false, _tp_pan);
				array_push(flying_cards, {
					fx_kind: "play",
					sx: _spos.px,
					sy: _spos.py,
					tx: _dest.cx,
					ty: _dest.cy,
					arc_h: -55,
					prog: 0,
					dur: 18,
					delay: 0,
					start_ang: random_range(-16, 16),
					end_ang: table_card_angles[_idx],
					fade_out: false,
					show_back: _tp.hidden,
					card_data: _tp.hidden ? undefined : _tp.card,
					rolled_w: variable_struct_exists(_tp, "rolled_weight") ? _tp.rolled_weight : 0,
					table_idx: _idx,
					turn_dir: _next.turn_dir,
					is_topdeck: false,
					seat_pan: _tp_pan,
					suppressed: _tp_sup
				});
			}
		}
	}

	// Trigger 4.2 & 4.3: Entering Reveal or Game Over
	var _was_play = (_prev != undefined && _prev.phase == PHASE_PLAY);
	var _is_rev = (_next.phase == PHASE_REVEAL || _next.phase == PHASE_GAME_OVER);
	if (_is_rev && !reveal_active && _next.last_reveal != undefined) {
		reveal_active = true;
		reveal_finale_done = false;
		reveal_pending_state = _next;

		var _rev = _next.last_reveal;
		var _rplays = _rev.plays;
		var _pn = array_length(_rplays);
		var _mdef = modifier_get(_next.mod_id);
		reveal_step_banks = [_mdef.start_bank];
		var _prefix = [];
		for (var _i = 0; _i < _pn; _i++) {
			array_push(_prefix, _rplays[_i]);
			var _peval = stack_evaluate(_prefix, _next.mod_id, _rev.round_limit);
			array_push(reveal_step_banks, _peval.bank);
		}

		reveal_is_sequential = (_next.mode_id != MODE_COUNTING && _pn > 0);
		if (reveal_is_sequential) {
			reveal_shown_bank = reveal_step_banks[0];
			reveal_bank_pop = 1.0;
			reveal_card_prog = array_create(_pn, 0);
			reveal_card_mid_done = array_create(_pn, false);
			reveal_card_undo_shrink = array_create(_pn, 0);
			reveal_next_idx = 0;
			reveal_delay_frames = 10;
			reveal_mult_active = false;

			// Trigger 4.2: SPRAWDZAM! freeze-frame + intro banner in Mode 3
			if (_was_play && _next.mode_id == MODE_BLUFF && _rev.reason != "PRZEKROCZONO LIMIT!") {
				freeze_frames = 9; // 0.15 s at 60 FPS
				sprawdzam_intro_timer = sprawdzam_intro_max;
				sfx_sprawdzam();
			}
		} else {
			// Mode 1: cards were already face-up
			reveal_shown_bank = _rev.final_bank;
			reveal_bank_pop = 1.0;
			reveal_card_prog = array_create(_pn, 1);
			reveal_card_mid_done = array_create(_pn, true);
			reveal_card_undo_shrink = array_create(_pn, 0);
			reveal_next_idx = _pn;
			reveal_delay_frames = 0;
			reveal_mult_active = false;
			if (!anim_has_active_table_flights()) {
				anim_trigger_round_finale(_next);
			}
		}
	}
}

function anim_step() {
	// Update screenshake
	if (shake_frames > 0) {
		shake_frames--;
		global.gui_shake_x = random_range(-shake_mag, shake_mag);
		global.gui_shake_y = random_range(-shake_mag, shake_mag);
		shake_mag *= 0.88;
	} else {
		shake_mag = 0;
		global.gui_shake_x = 0;
		global.gui_shake_y = 0;
	}

	// Dynamic music ducking, LPF2 cutoff, state & tension layer
	var _is_paused_ui = esc_menu_open || (variable_instance_exists(id, "ui_menu_modal") && ui_menu_modal != "");
	var _is_reveal_tense = (sprawdzam_intro_timer > 0) || (reveal_active && !reveal_finale_done);
	var _in_active_play = (is_connected && client_state != undefined && client_state.phase >= PHASE_BIDDING && client_state.phase <= PHASE_REVEAL);
	audio_set_music_duck(_is_reveal_tense ? 0.50 : 1.0);
	audio_set_music_lpf(_is_paused_ui ? 850.0 : (_is_reveal_tense ? 1400.0 : 20000.0));
	if (!is_connected || client_state == undefined || client_state.phase == PHASE_LOBBY || client_state.phase == PHASE_GAME_OVER) {
		audio_set_music_state("MENU");
	} else if (_is_reveal_tense) {
		audio_set_music_state("REVEAL");
	} else if (bank_risk_lerp > 0.35) {
		audio_set_music_state("TENSION");
	} else {
		audio_set_music_state("TABLE");
	}
	var _t_amb = _in_active_play ? (_is_reveal_tense ? 0.85 : bank_risk_lerp) : 0.0;
	audio_set_tension(_t_amb);

	// Freeze-frame pause (Trigger 4.2)
	if (freeze_frames > 0) {
		freeze_frames--;
		return;
	}

	// Advance manual particle systems
	part_system_update(ps_gui_under);
	part_system_update(ps_gui_over);

	// Decay flashes & pops
	if (hand_turn_flash > 0) hand_turn_flash = max(0, hand_turn_flash - 0.04);
	if (gold_flash_alpha > 0) gold_flash_alpha = max(0, gold_flash_alpha - 0.06);
	if (cool_flash_alpha > 0) cool_flash_alpha = max(0, cool_flash_alpha - 0.055);
	if (fx_flash_alpha > 0) fx_flash_alpha = max(0, fx_flash_alpha - 0.06);
	if (clamp_pop_alpha > 0) clamp_pop_alpha = max(0, clamp_pop_alpha - 0.05);
	for (var _fp = array_length(fx_popups) - 1; _fp >= 0; _fp--) {
		fx_popups[_fp].py -= 0.7;
		fx_popups[_fp].life--;
		if (fx_popups[_fp].life <= 0) array_delete(fx_popups, _fp, 1);
	}
	if (bank_flash_alpha > 0) bank_flash_alpha = max(0, bank_flash_alpha - 0.06);
	if (bust_vignette_alpha > 0) bust_vignette_alpha = max(0, bust_vignette_alpha - 0.035);
	if (rev_ring_timer > 0) rev_ring_timer--;
	if (reset_wave_timer > 0) reset_wave_timer--;
	bank_pop_scale = lerp(bank_pop_scale, 1.0, 0.18);
	reveal_bank_pop = lerp(reveal_bank_pop, 1.0, 0.22);

	for (var _t = 0; _t < 2; _t++) {
		ui_hp_lerp[_t] = lerp(ui_hp_lerp[_t], ui_hp_target[_t], 0.10);
		if (abs(ui_hp_lerp[_t] - ui_hp_target[_t]) < 0.01) ui_hp_lerp[_t] = ui_hp_target[_t];
		if (ui_hp_white_flash[_t] > 0) ui_hp_white_flash[_t] = max(0, ui_hp_white_flash[_t] - 0.07);
	}

	// Update HP floaters (Trigger 4.5)
	for (var _f = array_length(ui_hp_floaters) - 1; _f >= 0; _f--) {
		var _fl = ui_hp_floaters[_f];
		_fl.py += _fl.vel_y;
		_fl.vel_y += 0.11;
		_fl.life--;
		if (_fl.life <= 0) array_delete(ui_hp_floaters, _f, 1);
	}

	// Update Undo suction particles (Trigger 3.5)
	for (var _u = array_length(undo_suction_parts) - 1; _u >= 0; _u--) {
		var _up = undo_suction_parts[_u];
		_up.prog += 1 / _up.dur;
		if (_up.prog >= 1.0) array_delete(undo_suction_parts, _u, 1);
	}

	// Update squash & undo shrink arrays
	for (var _s = 0; _s < array_length(table_card_squash); _s++) {
		if (table_card_squash[_s] > 0) table_card_squash[_s] = max(0, table_card_squash[_s] - (1 / 14));
	}
	for (var _k = 0; _k < array_length(table_card_undo_shrink); _k++) {
		if (table_card_undo_shrink[_k] > 0) {
			table_card_undo_shrink[_k] -= (1 / 14);
			if (table_card_undo_shrink[_k] <= 0.02) table_card_undo_shrink[_k] = -1;
		}
	}
	for (var _rk = 0; _rk < array_length(reveal_card_undo_shrink); _rk++) {
		if (reveal_card_undo_shrink[_rk] > 0) {
			reveal_card_undo_shrink[_rk] -= (1 / 14);
			if (reveal_card_undo_shrink[_rk] <= 0.02) reveal_card_undo_shrink[_rk] = -1;
		}
	}

	// Update flying cards
	for (var _i = array_length(flying_cards) - 1; _i >= 0; _i--) {
		var _fc = flying_cards[_i];
		if (_fc.delay > 0) {
			_fc.delay--;
			continue;
		}
		_fc.prog += 1 / max(1, _fc.dur);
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
				if (client_state != undefined) {
					if (client_state.mode_id == MODE_COUNTING && client_state.bank_visible) {
						var _lim_t = variable_struct_exists(client_state, "effective_limit") ? client_state.effective_limit : client_state.round_limit;
						_tension = clamp(client_state.bank_value / max(1, _lim_t), 0, 1);
					} else {
						_tension = clamp(array_length(client_state.table_plays) / 12.0, 0, 1);
					}
				}
				sfx_card_land(_fc.is_topdeck, _tension, _fc_pan);
				part_particles_create(ps_gui_under, _dest.cx, _dest.cy, pt_ring_land, 1);
				part_particles_create(ps_gui_under, _dest.cx, _dest.cy, pt_dust, _fc.is_topdeck ? 12 : 8);

				if (_fc.card_data != undefined) {
					anim_trigger_special_fx(_fc.card_data.card_type, _dest.cx, _dest.cy, _fc.turn_dir, _tidx, false, _fc.rolled_w, _fc_pan, _fc_sup);
					if (!_fc_sup && _fc.card_data.card_type == CARD_NORMAL && _fc.card_data.weight == 0 && client_state != undefined && client_state.mode_id == MODE_COUNTING && modifier_get(client_state.mod_id).zero_override < 0) {
						var _lp_z = ui_get_limit_popup_pos();
						clamp_pop_alpha = 1.0;
						sfx_zero_boost(_fc_pan);
						array_push(fx_popups, { px: _lp_z.cx, py: _lp_z.cy, txt: "+2 LIMIT", col: make_color_rgb(100, 240, 175), life: 48 });
					}
				}
			}
			array_delete(flying_cards, _i, 1);
		}
	}

	// Trigger 4.1: Near-limit tension in Mode 1
	if (client_state != undefined && client_state.bank_visible && client_state.phase == PHASE_PLAY) {
		var _lim_now = variable_struct_exists(client_state, "effective_limit") ? client_state.effective_limit : client_state.round_limit;
		var _diff = _lim_now - client_state.bank_value;
		var _target_risk = 0.0;
		if (_diff <= 0) _target_risk = 1.0;
		else if (_diff == 1) _target_risk = 0.75;
		else if (_diff == 2) _target_risk = 0.45;
		bank_risk_lerp = lerp(bank_risk_lerp, _target_risk, 0.12);
	} else {
		bank_risk_lerp = lerp(bank_risk_lerp, 0.0, 0.15);
	}

	// Trigger 3.2: Continuous gold motes while Multiplier (x2) is active
	if (client_state != undefined) {
		var _mult_on_table = (client_state.phase == PHASE_PLAY && client_state.bank_visible && client_state.next_mult > 1);
		var _mult_in_reveal = (reveal_active && reveal_is_sequential && reveal_mult_active && !reveal_finale_done);
		if (_mult_on_table && (current_time mod 3 == 0)) {
			var _ar_m = ui_get_table_arena_rect();
			part_particles_create(ps_gui_under, random_range(_ar_m.x + 90, _ar_m.x + _ar_m.w - 110), random_range(_ar_m.y + 102, _ar_m.y + 182), pt_gold_mote, 1);
		} else if (_mult_in_reveal && (current_time mod 3 == 0)) {
			var _mr_m = ui_get_reveal_modal_rect();
			part_particles_create(ps_gui_over, random_range(_mr_m.x + 190, _mr_m.x + _mr_m.w - 210), random_range(_mr_m.y + 144, _mr_m.y + 264), pt_gold_mote, 1);
		}
	}

	// Trigger 4.2 & 4.3: SPRAWDZAM intro and sequential Reveal flips
	if (sprawdzam_intro_timer > 0) {
		sprawdzam_intro_timer--;
		return;
	}

	if (reveal_active && client_state != undefined && client_state.last_reveal != undefined) {
		var _rev = client_state.last_reveal;
		var _pn = array_length(_rev.plays);

		if (!reveal_is_sequential) {
			if (!reveal_finale_done && !anim_has_active_table_flights()) {
				anim_trigger_round_finale(client_state);
			}
		} else {
			// Advance active card flips
			var _all_flipped = true;
			for (var _r = 0; _r < _pn; _r++) {
				if (reveal_card_prog[_r] > 0 && reveal_card_prog[_r] < 1) {
					reveal_card_prog[_r] = min(1.0, reveal_card_prog[_r] + (1 / 12));
					if (reveal_card_prog[_r] >= 0.5 && !reveal_card_mid_done[_r]) {
						reveal_card_mid_done[_r] = true;
						var _rev_lim_t = variable_struct_exists(_rev, "effective_limit") ? _rev.effective_limit : _rev.round_limit;
						var _rev_tension = clamp(reveal_step_banks[_r + 1] / max(1, _rev_lim_t), 0, 1);
						sfx_card_land(false, _rev_tension, 0);
						reveal_shown_bank = reveal_step_banks[_r + 1];
						reveal_bank_pop = 1.40;
						var _rc = _rev.plays[_r].card;
						var _rrw = variable_struct_exists(_rev.plays[_r], "rolled_weight") ? _rev.plays[_r].rolled_weight : 0;
						var _rsup = variable_struct_exists(_rev.plays[_r], "suppressed") ? _rev.plays[_r].suppressed : false;
						reveal_mult_active = (!_rsup && _rc.card_type == CARD_MULTIPLIER);
						var _vis_pn_r = min(_pn, 36);
						var _start_r = max(0, _pn - 36);
						var _rpos = anim_get_reveal_card_center(max(0, _r - _start_r), _vis_pn_r);
						anim_trigger_special_fx(_rc.card_type, _rpos.cx, _rpos.cy, 1, _r, true, _rrw, 0, _rsup);
					}
				}
				if (reveal_card_prog[_r] < 1.0) _all_flipped = false;
			}

			// Start next card flip every 15 frames (~0.25 s)
			if (reveal_next_idx < _pn) {
				if (reveal_delay_frames > 0) {
					reveal_delay_frames--;
				} else {
					reveal_card_prog[reveal_next_idx] = 0.01;
					reveal_next_idx++;
					reveal_delay_frames = 15;
				}
			} else if (_all_flipped && !reveal_finale_done) {
				reveal_mult_active = false;
				anim_trigger_round_finale(client_state);
			}
		}
	}
}

function anim_draw_flying_cards(_st) {
	var _mod_id = (_st != undefined) ? _st.mod_id : MOD_HOT_START;
	for (var _i = 0; _i < array_length(flying_cards); _i++) {
		var _fc = flying_cards[_i];
		if (_fc.delay > 0) continue;

		var _t = clamp(_fc.prog, 0, 1);
		var _e = 1 - power(1 - _t, 2); // smooth ease-out

		var _tx = _fc.tx;
		var _ty = _fc.ty;
		if ((_fc.fx_kind == "play" || _fc.fx_kind == "topdeck") && _st != undefined) {
			var _live_dest = ui_get_table_card_slot_center(_fc.table_idx, array_length(_st.table_plays));
			_tx = _live_dest.cx;
			_ty = _live_dest.cy;
		}

		// Quadratic Bezier arc perpendicular/vertical
		var _dx = _tx - _fc.sx;
		var _dy = _ty - _fc.sy;
		var _len = max(1, point_distance(0, 0, _dx, _dy));
		var _nx = -_dy / _len;
		var _ny = _dx / _len;
		var _mx = (_fc.sx + _tx) * 0.5;
		var _my = (_fc.sy + _ty) * 0.5;
		if (_fc.fx_kind == "trade") {
			_mx += _nx * _fc.arc_h;
			_my += _ny * _fc.arc_h;
		} else {
			_my += _fc.arc_h;
		}

		var _u = 1 - _e;
		var _px = _u * _u * _fc.sx + 2 * _u * _e * _mx + _e * _e * _tx;
		var _py = _u * _u * _fc.sy + 2 * _u * _e * _my + _e * _e * _ty;

		var _ang = lerp(_fc.start_ang, _fc.end_ang, _e);
		var _alpha = _fc.fade_out ? (1 - _e) : 1.0;
		var _cw = 84;
		var _ch = 119;

		if (_fc.show_back || _fc.card_data == undefined) {
			draw_card_back_ex(_px, _py, _cw, _ch, "", 1, 1, _ang, _alpha);
		} else {
			var _rw_fc = (_fc.card_data.card_type == CARD_SURGE) ? _fc.rolled_w : undefined;
			draw_card_face_ex(_px, _py, _cw, _ch, _fc.card_data, _mod_id, false, false, false, 1, 1, _ang, _alpha, _rw_fc, false);
		}
	}
}

function anim_draw_table_vfx_overlays() {
	// Gold & Cool landing flashes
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

	// Trigger 3.4: Reset shockwave ring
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

	// Trigger 3.3: Reverse direction rotating ring + arrowheads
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

	// Trigger 3.5: Undo suction particles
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
	// Trigger 4.2: SPRAWDZAM! dramatic dim + center banner
	if (sprawdzam_intro_timer > 0 || freeze_frames > 0) {
		var _sp = (freeze_frames > 0) ? 0.0 : (1 - (sprawdzam_intro_timer / sprawdzam_intro_max));
		var _al = (freeze_frames > 0) ? 0.65 : sin(_sp * pi) * 0.72;
		draw_set_alpha(_al);
		draw_set_color(c_black);
		draw_rectangle(0, 0, 1280, 720, false);

		var _sc = (freeze_frames > 0) ? 1.35 : lerp(1.30, 1.0, min(1, _sp * 2.2));
		var _tal = (freeze_frames > 0) ? 1.0 : sin(_sp * pi);
		matrix_set(matrix_world, matrix_build(640 + global.gui_shake_x, 340 + global.gui_shake_y, 0, 0, 0, 0, _sc, _sc, 1));
		draw_set_alpha(_tal);
		draw_set_font(ui_font_xl);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(c_black);
		ui_text(3, 3, "SPRAWDZAM!");
		draw_set_color(make_color_rgb(196, 40, 71));
		ui_text(0, 0, "SPRAWDZAM!");
		draw_set_alpha(1.0);
		gui_apply_base_matrix();
	}

	// Trigger 4.4: Red bust vignette on screen edges (OLED crimson)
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

	// Trigger 4.5: Floating -HP damage labels & special card popups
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
