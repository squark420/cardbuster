/// @description Card visual renderer v2 with 11 special types, Surge rolled badge, and own-peek frame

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
		case CARD_NORMAL:     return make_color_rgb(70, 145, 210);
		case CARD_REVERSE:    return make_color_rgb(52, 210, 215);
		case CARD_MULTIPLIER: return make_color_rgb(235, 195, 65);
		case CARD_RESET:      return make_color_rgb(190, 85, 220);
		case CARD_HEAVY:      return make_color_rgb(215, 65, 65);
		case CARD_REDUCE:     return make_color_rgb(80, 200, 110);
		case CARD_UNDO:       return make_color_rgb(240, 130, 55);
		case CARD_SKIP:       return make_color_rgb(255, 155, 45);
		case CARD_CLAMP:      return make_color_rgb(225, 75, 145);
		case CARD_EMP:        return make_color_rgb(115, 110, 255);
		case CARD_MIRROR:     return make_color_rgb(195, 215, 235);
		case CARD_SURGE:      return make_color_rgb(245, 235, 75);
		case CARD_NULL:       return make_color_rgb(155, 165, 185);
	}
	return c_ltgray;
}

function draw_card_back_ex(_cx, _cy, _w, _h, _label, _xscale, _yscale, _angle, _alpha) {
	if (!variable_global_exists("card_sprites")) card_visuals_init();
	if (_alpha <= 0.01) return;

	matrix_set(matrix_world, matrix_build(_cx + global.gui_shake_x, _cy + global.gui_shake_y, 0, 0, 0, _angle, max(0.02, _xscale), max(0.02, _yscale), 1));

	var _x1 = -_w * 0.5;
	var _y1 = -_h * 0.5;
	var _x2 = _w * 0.5;
	var _y2 = _h * 0.5;

	draw_set_alpha(_alpha * 0.35);
	draw_set_color(c_black);
	draw_rectangle(_x1 + 3, _y1 + 5, _x2 + 3, _y2 + 5, false);

	draw_set_alpha(_alpha);
	var _spr = global.card_sprites.back;
	if (_spr != -1) {
		draw_sprite_stretched(_spr, 0, _x1, _y1, _w, _h);
	} else {
		draw_set_color(make_color_rgb(24, 30, 42));
		draw_rectangle(_x1, _y1, _x2, _y2, false);
		draw_set_color(make_color_rgb(65, 82, 110));
		draw_rectangle(_x1, _y1, _x2, _y2, true);
		draw_rectangle(_x1 + 5, _y1 + 5, _x2 - 5, _y2 - 5, true);
		draw_set_color(make_color_rgb(90, 115, 150));
		draw_line(_x1 + 8, _y1 + 8, _x2 - 8, _y2 - 8);
		draw_line(_x2 - 8, _y1 + 8, _x1 + 8, _y2 - 8);
	}
	if (_label != "") {
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(c_white);
		draw_text(0, 0, _label);
	}

	draw_set_alpha(1.0);
	gui_apply_base_matrix();
}

function draw_card_back(_x, _y, _w, _h, _label) {
	draw_card_back_ex(_x + _w * 0.5, _y + _h * 0.5, _w, _h, _label, 1, 1, 0, 1);
}

function draw_card_face_ex(_cx, _cy, _w, _h, _card, _mod_id, _selected, _hovered, _undone, _xscale, _yscale, _angle, _alpha, _rolled_weight = undefined, _own_peek = false, _suppressed = false) {
	if (!variable_global_exists("card_sprites")) card_visuals_init();
	if (_alpha <= 0.01) return;

	var _ct = _card.card_type;
	var _spr = card_get_sprite(_ct);
	var _is_zero_vent = (_ct == CARD_NORMAL && _card.weight == 0 && modifier_get(_mod_id).zero_override < 0);
	var _acc = _is_zero_vent ? make_color_rgb(45, 220, 175) : card_get_accent_color(_ct);

	matrix_set(matrix_world, matrix_build(_cx + global.gui_shake_x, _cy + global.gui_shake_y, 0, 0, 0, _angle, max(0.02, _xscale), max(0.02, _yscale), 1));

	var _x1 = -_w * 0.5;
	var _y1 = -_h * 0.5;
	var _x2 = _w * 0.5;
	var _y2 = _h * 0.5;

	draw_set_alpha(_alpha * 0.35);
	draw_set_color(c_black);
	draw_rectangle(_x1 + 3, _y1 + 5, _x2 + 3, _y2 + 5, false);

	draw_set_alpha(_alpha);
	if (_spr != -1) {
		draw_sprite_stretched(_spr, 0, _x1, _y1, _w, _h);
	} else {
		draw_set_color(make_color_rgb(22, 26, 34));
		draw_rectangle(_x1, _y1, _x2, _y2, false);

		draw_set_color(_acc);
		draw_set_alpha(0.22 * _alpha);
		draw_rectangle(_x1 + 4, _y1 + 4, _x2 - 4, _y2 - 4, false);
		draw_set_alpha(_alpha);

		var _ey = _y1 + _h * 0.52;
		draw_set_color(make_color_rgb(14, 17, 24));
		draw_rectangle(_x1 + 6, _ey - 20, _x2 - 6, _ey + 20, false);
		draw_set_color(_acc);
		draw_rectangle(_x1 + 6, _ey - 20, _x2 - 6, _ey + 20, true);

		draw_set_font((_w < 84) ? ui_font_md : ui_font_lg);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(_acc);
		var _center_txt = _is_zero_vent ? "LIM+2" : ((_ct == CARD_NORMAL) ? string(_card.weight) : card_get_short_code(_ct));
		if (_ct == CARD_SURGE && _rolled_weight != undefined) {
			var _seff = card_get_effective_weight(_card, _mod_id, _rolled_weight);
			_center_txt = (_seff > 0) ? ("+" + string(_seff)) : string(_seff);
		}
		draw_text(0, _ey, _center_txt);

		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_bottom);
		draw_set_color(c_ltgray);
		var _lbl = _is_zero_vent ? "Zero (+2L)" : card_get_title(_ct);
		var _lw = max(1, string_width(_lbl));
		var _lsc = min(1.0, (_w - 14) / _lw);
		draw_text_transformed(0, _y2 - 6, _lbl, _lsc, _lsc, 0);
	}

	if (_selected) {
		var _pulse = 0.5 + 0.5 * sin(current_time * 0.010);
		var _pcol = merge_color(_acc, make_color_rgb(255, 235, 85), _pulse);
		var _pad = 2 + _pulse * 2.5;
		draw_set_alpha(_alpha * (0.65 + 0.35 * _pulse));
		draw_set_color(_pcol);
		draw_rectangle(_x1 - _pad, _y1 - _pad, _x2 + _pad, _y2 + _pad, true);
		draw_rectangle(_x1 - 1, _y1 - 1, _x2 + 1, _y2 + 1, true);
		draw_set_alpha(_alpha);
	} else if (_hovered) {
		draw_set_color(c_white);
		draw_rectangle(_x1 - 1, _y1 - 1, _x2 + 1, _y2 + 1, true);
	} else if (_own_peek) {
		draw_set_color(make_color_rgb(100, 235, 255));
		draw_rectangle(_x1 - 1, _y1 - 1, _x2 + 1, _y2 + 1, true);
		draw_rectangle(_x1 + 1, _y1 + 1, _x2 - 1, _y2 - 1, true);
	} else {
		draw_set_color(_acc);
		draw_rectangle(_x1, _y1, _x2, _y2, true);
	}

	// Top-left weight badge (uses rolled_weight for Surge when known)
	var _eff = card_get_effective_weight(_card, _mod_id, _rolled_weight);
	var _raw_w = (_ct == CARD_SURGE && _rolled_weight != undefined) ? _rolled_weight : _card.weight;
	var _modified = (_eff != _raw_w);
	var _badge_bg = _modified ? make_color_rgb(25, 95, 120) : make_color_rgb(12, 15, 22);
	var _badge_fg = _modified ? make_color_rgb(110, 240, 255) : c_white;

	draw_set_color(_badge_bg);
	draw_rectangle(_x1 + 4, _y1 + 4, _x1 + 36, _y1 + 28, false);
	draw_set_color(_acc);
	draw_rectangle(_x1 + 4, _y1 + 4, _x1 + 36, _y1 + 28, true);

	draw_set_font(ui_font_md);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(_badge_fg);
	var _wtxt = (_eff > 0) ? ("+" + string(_eff)) : string(_eff);
	draw_text(_x1 + 20, _y1 + 16, _wtxt);

	if (_own_peek) {
		draw_set_color(make_color_rgb(18, 60, 82));
		draw_rectangle(_x2 - 28, _y1 + 4, _x2 - 4, _y1 + 22, false);
		draw_set_color(make_color_rgb(100, 235, 255));
		draw_rectangle(_x2 - 28, _y1 + 4, _x2 - 4, _y1 + 22, true);
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_text(_x2 - 16, _y1 + 13, "TY");
	}

	if (_undone) {
		draw_set_alpha(0.65 * _alpha);
		draw_set_color(c_black);
		draw_rectangle(_x1, _y1, _x2, _y2, false);
		draw_set_alpha(_alpha);
		draw_set_color(make_color_rgb(235, 80, 80));
		draw_line_width(_x1 + 6, _y1 + 6, _x2 - 6, _y2 - 6, 3);
		draw_line_width(_x2 - 6, _y1 + 6, _x1 + 6, _y2 - 6, 3);
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_top);
		draw_text(0, _y1 + 32, "COFNIETA");
	} else if (_suppressed) {
		draw_set_alpha(0.88 * _alpha);
		draw_set_color(make_color_rgb(42, 28, 72));
		draw_rectangle(_x1 + 4, _y2 - 22, _x2 - 4, _y2 - 4, false);
		draw_set_color(make_color_rgb(170, 150, 255));
		draw_rectangle(_x1 + 4, _y2 - 22, _x2 - 4, _y2 - 4, true);
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(make_color_rgb(220, 210, 255));
		draw_text(0, _y2 - 13, "EMP");
		draw_set_alpha(_alpha);
	}

	draw_set_alpha(1.0);
	gui_apply_base_matrix();
}

function draw_card_face(_x, _y, _w, _h, _card, _mod_id, _selected, _hovered, _undone) {
	draw_card_face_ex(_x + _w * 0.5, _y + _h * 0.5, _w, _h, _card, _mod_id, _selected, _hovered, _undone, 1, 1, 0, 1, undefined, false, false);
}
