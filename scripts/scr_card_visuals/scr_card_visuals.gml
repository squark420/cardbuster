/// @description Card visual renderer — OLED Cyber-Noir (top-left weight badge, center numeral on card_normal, bottom nameplate text on specials & Zero)

function card_visuals_cleanup() {
	if (variable_global_exists("card_dynamic_sprites") && is_array(global.card_dynamic_sprites)) {
		for (var _i = 0; _i < array_length(global.card_dynamic_sprites); _i++) {
			var _sp = global.card_dynamic_sprites[_i];
			if (_sp >= 0 && sprite_exists(_sp)) {
				sprite_delete(_sp);
			}
		}
	}
	global.card_dynamic_sprites = [];
}

function card_load_slot_sprite(_base_name) {
	var _paths = [
		working_directory + "cards/" + _base_name + ".png",
		program_directory + "cards/" + _base_name + ".png"
	];
	for (var _i = 0; _i < array_length(_paths); _i++) {
		var _p = _paths[_i];
		if (file_exists(_p)) {
			var _loaded = sprite_add(_p, 1, false, true, 0, 0);
			if (_loaded >= 0) {
				array_push(global.card_dynamic_sprites, _loaded);
				return _loaded;
			}
		}
	}
	return asset_get_index("spr_" + _base_name);
}

function card_visuals_init() {
	global.gui_shake_x = 0;
	global.gui_shake_y = 0;
	card_visuals_cleanup();
	global.card_sprites = {
		back:       card_load_slot_sprite("card_back"),
		normal:     card_load_slot_sprite("card_normal"),
		rev:        card_load_slot_sprite("card_reverse"),
		multiplier: card_load_slot_sprite("card_multiplier"),
		reset:      card_load_slot_sprite("card_reset"),
		heavy:      card_load_slot_sprite("card_heavy"),
		reduce:     card_load_slot_sprite("card_reduce"),
		undo:       card_load_slot_sprite("card_undo"),
		skip:       card_load_slot_sprite("card_skip"),
		clamp_c:    card_load_slot_sprite("card_clamp"),
		emp:        card_load_slot_sprite("card_emp"),
		mirror:     card_load_slot_sprite("card_mirror"),
		surge:      card_load_slot_sprite("card_surge"),
		null_c:     card_load_slot_sprite("card_null")
	};
	global.card_num_sprites = {
		n0: card_load_slot_sprite("num_0"),
		n1: card_load_slot_sprite("num_1"),
		n2: card_load_slot_sprite("num_2"),
		n3: card_load_slot_sprite("num_3"),
		n4: card_load_slot_sprite("num_4"),
		p2: card_load_slot_sprite("num_p2")
	};
}

function card_get_numeral_sprite(_eff_w, _is_zero_vent, _is_modified) {
	if (!variable_global_exists("card_num_sprites")) return -1;
	if (_is_zero_vent) return global.card_num_sprites.n0;
	if (_is_modified && _eff_w == 2) return global.card_num_sprites.p2;
	switch (_eff_w) {
		case 0: return global.card_num_sprites.n0;
		case 1: return global.card_num_sprites.n1;
		case 2: return global.card_num_sprites.n2;
		case 3: return global.card_num_sprites.n3;
		case 4: return global.card_num_sprites.n4;
	}
	return -1;
}

function gui_apply_base_matrix() {
	matrix_set(matrix_world, matrix_build(global.gui_shake_x, global.gui_shake_y, 0, 0, 0, 0, 1, 1, 1));
}

function card_get_sprite(_ctype) {
	if (!variable_global_exists("card_sprites")) card_visuals_init();
	switch (_ctype) {
		case CARD_NORMAL:     return global.card_sprites.normal;
		case CARD_REVERSE:    return global.card_sprites.rev;
		case CARD_MULTIPLIER: return global.card_sprites.multiplier;
		case CARD_RESET:      return global.card_sprites.reset;
		case CARD_HEAVY:      return global.card_sprites.heavy;
		case CARD_REDUCE:     return global.card_sprites.reduce;
		case CARD_UNDO:       return global.card_sprites.undo;
		case CARD_SKIP:       return global.card_sprites.skip;
		case CARD_CLAMP:      return global.card_sprites.clamp_c;
		case CARD_EMP:        return global.card_sprites.emp;
		case CARD_MIRROR:     return global.card_sprites.mirror;
		case CARD_SURGE:      return global.card_sprites.surge;
		case CARD_NULL:       return global.card_sprites.null_c;
	}
	return -1;
}

function card_get_accent_color(_ctype) {
	switch (_ctype) {
		case CARD_NORMAL:     return make_color_rgb(26, 200, 237);  // cyan
		case CARD_HEAVY:      return make_color_rgb(240, 134, 52);  // fiery orange-amber (anvil PNG)
		case CARD_MULTIPLIER: return make_color_rgb(218, 72, 188);  // hot magenta (prism PNG)
		case CARD_REDUCE:     return make_color_rgb(82, 206, 245);  // ice-cyan (valve PNG)
		case CARD_UNDO:       return make_color_rgb(78, 238, 196);  // turquoise-mint (hourglass PNG)
		case CARD_RESET:      return make_color_rgb(88, 232, 128);  // emerald-green (split-orb PNG)
		case CARD_SKIP:       return make_color_rgb(214, 48, 72);   // crimson-red (forced-play PNG)
		case CARD_NULL:       return make_color_rgb(148, 162, 184); // silver-slate (void PNG)
		// Archived specials (M2 Roguelike reserve)
		case CARD_REVERSE:    return make_color_rgb(238, 184, 64);  // gold
		case CARD_CLAMP:      return make_color_rgb(224, 116, 56);  // amber
		case CARD_EMP:        return make_color_rgb(168, 88, 240);  // violet
		case CARD_MIRROR:     return make_color_rgb(175, 195, 218); // silver
		case CARD_SURGE:      return make_color_rgb(235, 145, 65);  // cyan-orange
	}
	return make_color_rgb(140, 152, 173);
}

function card_draw_chamfer_poly(_x1, _y1, _x2, _y2, _c, _outline) {
	var _cc = min(_c, (_x2 - _x1) * 0.45, (_y2 - _y1) * 0.45);
	if (_outline) {
		draw_primitive_begin(pr_linestrip);
		draw_vertex(_x1 + _cc, _y1);
		draw_vertex(_x2 - _cc, _y1);
		draw_vertex(_x2, _y1 + _cc);
		draw_vertex(_x2, _y2 - _cc);
		draw_vertex(_x2 - _cc, _y2);
		draw_vertex(_x1 + _cc, _y2);
		draw_vertex(_x1, _y2 - _cc);
		draw_vertex(_x1, _y1 + _cc);
		draw_vertex(_x1 + _cc, _y1);
		draw_primitive_end();
	} else {
		draw_primitive_begin(pr_trianglefan);
		draw_vertex((_x1 + _x2) * 0.5, (_y1 + _y2) * 0.5);
		draw_vertex(_x1 + _cc, _y1);
		draw_vertex(_x2 - _cc, _y1);
		draw_vertex(_x2, _y1 + _cc);
		draw_vertex(_x2, _y2 - _cc);
		draw_vertex(_x2 - _cc, _y2);
		draw_vertex(_x1 + _cc, _y2);
		draw_vertex(_x1, _y2 - _cc);
		draw_vertex(_x1, _y1 + _cc);
		draw_vertex(_x1 + _cc, _y1);
		draw_primitive_end();
	}
}

function card_draw_soft_glow(_cx, _cy, _rx, _ry, _col, _center_alpha) {
	var _segs = 28;
	draw_primitive_begin(pr_trianglefan);
	draw_vertex_color(_cx, _cy, _col, _center_alpha);
	for (var _i = 0; _i <= _segs; _i++) {
		var _ang = (_i / _segs) * 360;
		draw_vertex_color(_cx + lengthdir_x(_rx, _ang), _cy + lengthdir_y(_ry, _ang), _col, 0.0);
	}
	draw_primitive_end();
}

function card_draw_soft_shadow(_x1, _y1, _x2, _y2, _r, _col, _alpha_base, _oy, _layers) {
	var _cx = (_x1 + _x2) * 0.5;
	var _cy = (_y1 + _y2) * 0.5 + _oy;
	var _rx = (_x2 - _x1) * 0.62 + _layers * 5.0;
	var _ry = (_y2 - _y1) * 0.58 + _layers * 6.0;
	card_draw_soft_glow(_cx, _cy, _rx, _ry, _col, _alpha_base);
	draw_set_alpha(1.0);
}

function draw_card_art_only(_cx, _cy, _w, _h, _spr, _angle, _glow_col, _alpha) {
	if (_alpha <= 0.01) return;
	matrix_set(matrix_world, matrix_build(_cx + global.gui_shake_x, _cy + global.gui_shake_y, 0, 0, 0, _angle, 1, 1, 1));

	var _x1 = -_w * 0.5;
	var _y1 = -_h * 0.5;
	var _x2 = _w * 0.5;
	var _y2 = _h * 0.5;
	var _rr = max(6, round(_w * 0.065));

	// Smooth feathered OLED radial glow behind floating menu cards (zero hard box edges)
	card_draw_soft_glow(0, 14, _w * 0.72, _h * 0.64, _glow_col, 0.30 * _alpha);
	card_draw_soft_glow(0, 10, _w * 0.58, _h * 0.54, c_black, 0.55 * _alpha);

	draw_set_alpha(_alpha);
	if (_spr != -1) {
		var _prev_tf = gpu_get_texfilter();
		gpu_set_texfilter(true);
		draw_sprite_stretched(_spr, 0, _x1, _y1, _w, _h);
		gpu_set_texfilter(_prev_tf);
	} else {
		draw_set_color(make_color_rgb(11, 15, 23));
		draw_roundrect_ext(_x1, _y1, _x2, _y2, _rr, _rr, false);
		draw_set_color(_glow_col);
		draw_roundrect_ext(_x1, _y1, _x2, _y2, _rr, _rr, true);
	}

	draw_set_alpha(1.0);
	gui_apply_base_matrix();
}

function draw_card_back_ex(_cx, _cy, _w, _h, _label, _xscale, _yscale, _angle, _alpha) {
	if (!variable_global_exists("card_sprites")) card_visuals_init();
	if (_alpha <= 0.01) return;

	matrix_set(matrix_world, matrix_build(_cx + global.gui_shake_x, _cy + global.gui_shake_y, 0, 0, 0, _angle, max(0.02, _xscale), max(0.02, _yscale), 1));

	var _x1 = -_w * 0.5;
	var _y1 = -_h * 0.5;
	var _x2 = _w * 0.5;
	var _y2 = _h * 0.5;
	var _rr = max(3, round(_w * 0.08));

	card_draw_soft_shadow(_x1, _y1, _x2, _y2, _rr, c_black, 0.50 * _alpha, 5, 3);

	draw_set_alpha(_alpha);
	var _spr = global.card_sprites.back;
	if (_spr != -1) {
		var _prev_tf = gpu_get_texfilter();
		gpu_set_texfilter(true);
		draw_sprite_stretched(_spr, 0, _x1, _y1, _w, _h);
		gpu_set_texfilter(_prev_tf);
	} else {
		draw_set_color(make_color_rgb(9, 12, 18));
		draw_roundrect_ext(_x1, _y1, _x2, _y2, _rr, _rr, false);
		draw_set_color(make_color_rgb(27, 35, 51));
		draw_roundrect_ext(_x1, _y1, _x2, _y2, _rr, _rr, true);
		draw_set_color(make_color_rgb(26, 200, 237));
		draw_set_alpha(0.35 * _alpha);
		draw_line(_x1 + 8, _y1 + 8, _x2 - 8, _y2 - 8);
		draw_line(_x2 - 8, _y1 + 8, _x1 + 8, _y2 - 8);
		draw_set_alpha(_alpha);
	}
	if (_label != "") {
		draw_set_color(make_color_rgb(6, 8, 14));
		draw_set_alpha(0.76 * _alpha);
		card_draw_chamfer_poly(-_w * 0.42, -10, _w * 0.42, 10, 4, false);
		draw_set_alpha(_alpha);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(make_color_rgb(238, 243, 250));
		ui_text(0, 0, _label);
	}

	draw_set_alpha(1.0);
	gui_apply_base_matrix();
}

function draw_card_back(_x, _y, _w, _h, _label) {
	draw_card_back_ex(_x + _w * 0.5, _y + _h * 0.5, _w, _h, _label, 1, 1, 0, 1);
}

function draw_card_face_ex(_cx, _cy, _w, _h, _card, _mod_id, _selected, _hovered, _undone, _xscale, _yscale, _angle, _alpha, _rolled_weight = undefined, _own_peek = false, _suppressed = false, _hide_badges = false) {
	if (!variable_global_exists("card_sprites")) card_visuals_init();
	if (_alpha <= 0.01) return;

	var _ct = _card.card_type;
	var _spr = card_get_sprite(_ct);
	var _is_zero_vent = (_ct == CARD_NORMAL && _card.weight == 0 && modifier_get(_mod_id).zero_override < 0);
	var _acc = _is_zero_vent ? make_color_rgb(112, 248, 186) : card_get_accent_color(_ct);

	matrix_set(matrix_world, matrix_build(_cx + global.gui_shake_x, _cy + global.gui_shake_y, 0, 0, 0, _angle, max(0.02, _xscale), max(0.02, _yscale), 1));

	var _x1 = -_w * 0.5;
	var _y1 = -_h * 0.5;
	var _x2 = _w * 0.5;
	var _y2 = _h * 0.5;
	var _rr = max(4, round(_w * 0.08));

	// Soft drop shadow / OLED hover & selection glow
	if (_selected) {
		var _pulse_s = 0.5 + 0.5 * sin(current_time * 0.009);
		var _scol_g = merge_color(make_color_rgb(26, 200, 237), make_color_rgb(112, 248, 186), _pulse_s);
		card_draw_soft_shadow(_x1, _y1, _x2, _y2, _rr, _scol_g, (0.38 + 0.14 * _pulse_s) * _alpha, 6, 4);
	} else if (_hovered) {
		card_draw_soft_shadow(_x1, _y1, _x2, _y2, _rr, make_color_rgb(26, 200, 237), 0.42 * _alpha, 6, 4);
	} else {
		card_draw_soft_shadow(_x1, _y1, _x2, _y2, _rr, c_black, 0.52 * _alpha, 5, 3);
	}

	draw_set_alpha(_alpha);
	if (_spr != -1) {
		var _prev_tf = gpu_get_texfilter();
		gpu_set_texfilter(true);
		draw_sprite_stretched(_spr, 0, _x1, _y1, _w, _h);
		gpu_set_texfilter(_prev_tf);

		// Art-matched beveled Cyber-Noir numeral inside center medallion for card_normal ONLY
		if (_ct == CARD_NORMAL && !_hide_badges) {
			var _eff_n = card_get_effective_weight(_card, _mod_id, _rolled_weight);
			var _mod_n = (_eff_n != _card.weight);
			var _ny = round(_h * 0.01);
			var _num_spr = card_get_numeral_sprite(_eff_n, _is_zero_vent, _mod_n);
			if (_num_spr >= 0) {
				var _nsz = _w * 0.56;
				var _prev_ntf = gpu_get_texfilter();
				gpu_set_texfilter(true);
				draw_sprite_stretched_ext(_num_spr, 0, -_nsz * 0.5, _ny - _nsz * 0.5, _nsz, _nsz, c_white, _alpha);
				gpu_set_texfilter(_prev_ntf);
			} else {
				var _num_txt = _is_zero_vent ? "0" : (_mod_n && _eff_n > 0 ? ("+" + string(_eff_n)) : string(_eff_n));
				var _num_col = _is_zero_vent ? make_color_rgb(112, 248, 186) : (_mod_n ? make_color_rgb(26, 200, 237) : make_color_rgb(175, 190, 215));
				var _nsc = (_w / 96.0) * ((_mod_n && _eff_n > 0) ? 0.80 : 1.0);
				draw_set_font(ui_font_card_num);
				draw_set_halign(fa_center);
				draw_set_valign(fa_middle);
				draw_set_alpha(0.75 * _alpha);
				draw_set_color(c_black);
				ui_text_sc(1, _ny + 2, _num_txt, _nsc, _nsc, 0);
				draw_set_alpha(_alpha);
				draw_set_color(_num_col);
				ui_text_sc(0, _ny, _num_txt, _nsc, _nsc, 0);
			}
		}
	} else {
		// Clean OLED procedural fallback (only if PNG missing)
		draw_set_color(make_color_rgb(11, 15, 23));
		draw_roundrect_ext(_x1, _y1, _x2, _y2, _rr, _rr, false);
		draw_set_color(_acc);
		draw_set_alpha(0.16 * _alpha);
		draw_roundrect_ext(_x1 + 3, _y1 + 3, _x2 - 3, _y2 - 3, max(2, _rr - 2), max(2, _rr - 2), false);
		draw_set_alpha(_alpha);
		var _ey = round(_h * 0.01);
		draw_set_font((_ct == CARD_NORMAL) ? ui_font_card_num : ui_font_lg);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(_acc);
		var _center_txt = _is_zero_vent ? "0" : ((_ct == CARD_NORMAL) ? string(_card.weight) : card_get_short_code(_ct));
		if (_ct == CARD_SURGE && _rolled_weight != undefined) {
			var _seff = card_get_effective_weight(_card, _mod_id, _rolled_weight);
			_center_txt = (_seff > 0) ? ("+" + string(_seff)) : string(_seff);
		}
		ui_text(0, _ey, _center_txt);
		draw_set_color(make_color_rgb(27, 35, 51));
		draw_roundrect_ext(_x1, _y1, _x2, _y2, _rr, _rr, true);
	}

	// Highlight borders ONLY for selected / hovered (NO 1px ugly frame on normal cards!)
	if (_selected) {
		var _pulse = 0.5 + 0.5 * sin(current_time * 0.009);
		var _pcol = merge_color(make_color_rgb(26, 200, 237), make_color_rgb(112, 248, 186), _pulse);
		draw_set_alpha(_alpha * (0.8 + 0.2 * _pulse));
		draw_set_color(_pcol);
		draw_roundrect_ext(_x1 - 1, _y1 - 1, _x2 + 1, _y2 + 1, _rr + 1, _rr + 1, true);
		draw_roundrect_ext(_x1, _y1, _x2, _y2, _rr, _rr, true);
		draw_set_alpha(_alpha);
	} else if (_hovered) {
		draw_set_color(make_color_rgb(26, 200, 237));
		draw_roundrect_ext(_x1, _y1, _x2, _y2, _rr, _rr, true);
		draw_roundrect_ext(_x1 - 1, _y1 - 1, _x2 + 1, _y2 + 1, _rr + 1, _rr + 1, true);
	}

	if (!_hide_badges) {
		// Uniform small chamfered top-left weight badge on ALL cards (base + special)
		var _eff = card_get_effective_weight(_card, _mod_id, _rolled_weight);
		var _raw_w = (_ct == CARD_SURGE && _rolled_weight != undefined) ? _rolled_weight : _card.weight;
		var _modified = (_eff != _raw_w);
		var _is_unrolled_surge = (_ct == CARD_SURGE && _rolled_weight == undefined);
		var _badge_brd = _modified ? make_color_rgb(26, 200, 237) : _acc;
		var _badge_fg = (_is_zero_vent || (_eff < 0 && !_modified) || _modified) ? _badge_brd : make_color_rgb(238, 243, 250);
		if (_modified) _badge_fg = make_color_rgb(112, 248, 186);

		var _bw = round(clamp(_w * 0.29, 22, 30));
		var _bh = round(clamp(_h * 0.16, 17, 22));
		var _bx1 = _x1 + 5;
		var _by1 = _y1 + 5;
		var _bx2 = _bx1 + _bw;
		var _by2 = _by1 + _bh;

		draw_set_alpha(0.94 * _alpha);
		draw_set_color(make_color_rgb(5, 7, 12));
		card_draw_chamfer_poly(_bx1, _by1, _bx2, _by2, 4, false);
		draw_set_alpha(0.90 * _alpha);
		draw_set_color(_badge_brd);
		card_draw_chamfer_poly(_bx1, _by1, _bx2, _by2, 4, true);
		draw_set_alpha(_alpha);

		var _wtxt = _is_unrolled_surge ? chr(177) : ((_eff > 0) ? ("+" + string(_eff)) : string(_eff));
		if (_is_zero_vent && _eff == 0) _wtxt = "0";
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(_badge_fg);
		ui_text((_bx1 + _bx2) * 0.5, (_by1 + _by2) * 0.5, _wtxt);

		// Bottom nameplate text inside dark framed plate of PNG (0.844..0.926 height band)
		if (!_undone && !_suppressed) {
			var _plate = card_get_plate_label(_card, _mod_id);
			if (_plate != "") {
				var _py = _h * 0.373;
				if (_spr == -1) {
					draw_set_alpha(0.88 * _alpha);
					draw_set_color(make_color_rgb(6, 9, 15));
					card_draw_chamfer_poly(-_w * 0.38, _py - 7, _w * 0.38, _py + 7, 3, false);
					draw_set_alpha(_alpha);
				}
				draw_set_font(ui_font_xs);
				draw_set_halign(fa_center);
				draw_set_valign(fa_middle);
				var _max_pw = _w * 0.52;
				var _psc = min(1.0, max(0.45, _max_pw / max(1, ui_str_w(_plate))));
				draw_set_alpha(0.85 * _alpha);
				draw_set_color(c_black);
				ui_text_sc(0, _py + 1, _plate, _psc, _psc, 0);
				draw_set_alpha(_alpha);
				draw_set_color(merge_color(_acc, make_color_rgb(242, 246, 252), 0.55));
				ui_text_sc(0, _py, _plate, _psc, _psc, 0);
			}
		}
	}

	// Undone / EMP overlay tags (OLED Cyber-Noir palette)
	if (_undone) {
		draw_set_alpha(0.70 * _alpha);
		draw_set_color(c_black);
		draw_roundrect_ext(_x1, _y1, _x2, _y2, _rr, _rr, false);
		draw_set_alpha(_alpha);
		draw_set_color(make_color_rgb(196, 40, 71));
		draw_line_width(_x1 + 8, _y1 + 8, _x2 - 8, _y2 - 8, 2.5);
		draw_line_width(_x2 - 8, _y1 + 8, _x1 + 8, _y2 - 8, 2.5);
		draw_set_color(make_color_rgb(24, 9, 14));
		card_draw_chamfer_poly(-_w * 0.42, -10, _w * 0.42, 10, 4, false);
		draw_set_color(make_color_rgb(196, 40, 71));
		card_draw_chamfer_poly(-_w * 0.42, -10, _w * 0.42, 10, 4, true);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(make_color_rgb(244, 180, 194));
		ui_text(0, 0, "COFNIETA");
	} else if (_suppressed) {
		draw_set_alpha(0.92 * _alpha);
		draw_set_color(make_color_rgb(28, 15, 34));
		card_draw_chamfer_poly(_x1 + 6, _y2 - 22, _x2 - 6, _y2 - 5, 4, false);
		draw_set_color(make_color_rgb(203, 72, 183));
		card_draw_chamfer_poly(_x1 + 6, _y2 - 22, _x2 - 6, _y2 - 5, 4, true);
		draw_set_alpha(_alpha);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(make_color_rgb(243, 211, 238));
		ui_text(0, _y2 - 13.5, "EMP");
	}

	draw_set_alpha(1.0);
	gui_apply_base_matrix();
}

function draw_card_face(_x, _y, _w, _h, _card, _mod_id, _selected, _hovered, _undone) {
	draw_card_face_ex(_x + _w * 0.5, _y + _h * 0.5, _w, _h, _card, _mod_id, _selected, _hovered, _undone, 1, 1, 0, 1, undefined, false, false, false);
}
