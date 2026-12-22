/// @description OLED Cyber-Noir pure-render UI primitives, vector icons, buttons, inputs, tooltips, and sliders

function ui_draw_chamfer_fill(_x1, _y1, _x2, _y2, _c, _col, _alpha) {
	var _cc = min(_c, (_x2 - _x1) * 0.45, (_y2 - _y1) * 0.45);
	draw_set_alpha(_alpha);
	draw_set_color(_col);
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
	draw_set_alpha(1.0);
}

function ui_draw_chamfer_outline(_x1, _y1, _x2, _y2, _c, _col, _alpha) {
	var _cc = min(_c, (_x2 - _x1) * 0.45, (_y2 - _y1) * 0.45);
	draw_set_alpha(_alpha);
	draw_set_color(_col);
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
	draw_set_alpha(1.0);
}

function ui_draw_chamfer_box(_x, _y, _w, _h, _c, _fill_col, _fill_al, _brd_col, _brd_al) {
	ui_draw_chamfer_fill(_x, _y, _x + _w, _y + _h, _c, _fill_col, _fill_al);
	ui_draw_chamfer_outline(_x, _y, _x + _w, _y + _h, _c, _brd_col, _brd_al);
}

function ui_draw_gradient_bar(_x, _y, _w, _h, _col_a, _col_b, _col_c, _alpha) {
	var _mx = _x + _w * 0.5;
	draw_primitive_begin(pr_trianglelist);
	draw_vertex_color(_x,  _y,      _col_a, _alpha);
	draw_vertex_color(_mx, _y,      _col_b, _alpha);
	draw_vertex_color(_mx, _y + _h, _col_b, _alpha);
	draw_vertex_color(_x,  _y,      _col_a, _alpha);
	draw_vertex_color(_mx, _y + _h, _col_b, _alpha);
	draw_vertex_color(_x,  _y + _h, _col_a, _alpha);

	draw_vertex_color(_mx,     _y,      _col_b, _alpha);
	draw_vertex_color(_x + _w, _y,      _col_c, _alpha);
	draw_vertex_color(_x + _w, _y + _h, _col_c, _alpha);
	draw_vertex_color(_mx,     _y,      _col_b, _alpha);
	draw_vertex_color(_x + _w, _y + _h, _col_c, _alpha);
	draw_vertex_color(_mx,     _y + _h, _col_b, _alpha);
	draw_primitive_end();
}

function ui_draw_ambient_glow(_cx, _cy, _rad, _col, _center_alpha) {
	var _segs = 28;
	draw_primitive_begin(pr_trianglefan);
	draw_vertex_color(_cx, _cy, _col, _center_alpha);
	for (var _i = 0; _i <= _segs; _i++) {
		var _ang = (_i / _segs) * 360;
		draw_vertex_color(_cx + lengthdir_x(_rad, _ang), _cy + lengthdir_y(_rad, _ang), _col, 0.0);
	}
	draw_primitive_end();
}

function ui_draw_corner_brackets(_x, _y, _w, _h, _len, _col_a, _col_b, _alpha) {
	draw_set_alpha(_alpha);
	draw_set_color(_col_a);
	draw_line_width(_x, _y, _x + _len, _y, 1.5);
	draw_line_width(_x, _y, _x, _y + _len, 1.5);
	draw_line_width(_x + _w - _len, _y + _h, _x + _w, _y + _h, 1.5);
	draw_line_width(_x + _w, _y + _h - _len, _x + _w, _y + _h, 1.5);

	draw_set_color(_col_b);
	draw_line_width(_x + _w - _len, _y, _x + _w, _y, 1.5);
	draw_line_width(_x + _w, _y, _x + _w, _y + _len, 1.5);
	draw_line_width(_x, _y + _h - _len, _x, _y + _h, 1.5);
	draw_line_width(_x, _y + _h, _x + _len, _y + _h, 1.5);
	draw_set_alpha(1.0);
}

function ui_draw_vector_icon(_kind, _cx, _cy, _col_a, _col_b) {
	switch (_kind) {
		case "audio":
			draw_set_color(_col_a);
			draw_primitive_begin(pr_linestrip);
			draw_vertex(_cx - 6, _cy - 2);
			draw_vertex(_cx - 3, _cy - 2);
			draw_vertex(_cx + 1, _cy - 5);
			draw_vertex(_cx + 1, _cy + 5);
			draw_vertex(_cx - 3, _cy + 2);
			draw_vertex(_cx - 6, _cy + 2);
			draw_vertex(_cx - 6, _cy - 2);
			draw_primitive_end();
			draw_set_color(_col_b);
			draw_line_width(_cx + 4, _cy - 3, _cx + 4, _cy + 3, 1.4);
			draw_line_width(_cx + 6.5, _cy - 4.5, _cx + 6.5, _cy + 4.5, 1.2);
			break;
		case "audio_muted":
			draw_set_color(_col_a);
			draw_primitive_begin(pr_linestrip);
			draw_vertex(_cx - 6, _cy - 2);
			draw_vertex(_cx - 3, _cy - 2);
			draw_vertex(_cx + 1, _cy - 5);
			draw_vertex(_cx + 1, _cy + 5);
			draw_vertex(_cx - 3, _cy + 2);
			draw_vertex(_cx - 6, _cy + 2);
			draw_vertex(_cx - 6, _cy - 2);
			draw_primitive_end();
			draw_set_color(_col_b);
			draw_line_width(_cx + 3, _cy - 3, _cx + 7, _cy + 3, 1.5);
			draw_line_width(_cx + 7, _cy - 3, _cx + 3, _cy + 3, 1.5);
			break;
		case "help":
			draw_set_color(_col_a);
			draw_circle(_cx, _cy, 6, true);
			draw_set_font(ui_font_xs);
			draw_set_halign(fa_center);
			draw_set_valign(fa_middle);
			draw_set_color(_col_b);
			ui_text(_cx, _cy + 0.5, "?");
			break;
		case "history":
			draw_set_color(_col_a);
			draw_circle(_cx, _cy, 6, true);
			draw_set_color(_col_b);
			draw_line_width(_cx, _cy - 3.5, _cx, _cy, 1.4);
			draw_line_width(_cx, _cy, _cx + 2.8, _cy + 1.8, 1.4);
			break;
		case "deck":
			draw_set_color(_col_b);
			draw_line_width(_cx - 2.5, _cy - 6, _cx + 5.5, _cy - 6, 1.2);
			draw_line_width(_cx + 5.5, _cy - 6, _cx + 5.5, _cy + 3, 1.2);
			draw_set_color(_col_a);
			draw_roundrect_ext(_cx - 5.5, _cy - 4, _cx + 3, _cy + 6, 1.5, 1.5, true);
			break;
		case "menu":
			draw_set_color(_col_a);
			draw_line_width(_cx - 6, _cy - 4, _cx + 6, _cy - 4, 1.2);
			draw_line_width(_cx - 6, _cy,     _cx + 6, _cy,     1.2);
			draw_line_width(_cx - 6, _cy + 4, _cx + 6, _cy + 4, 1.2);
			draw_set_color(ui_col_elev());
			draw_circle(_cx - 2.5, _cy - 4, 1.8, false);
			draw_circle(_cx + 2.5, _cy,     1.8, false);
			draw_circle(_cx - 1.5, _cy + 4, 1.8, false);
			draw_set_color(_col_b);
			draw_circle(_cx - 2.5, _cy - 4, 1.8, true);
			draw_set_color(ui_col_cyan());
			draw_circle(_cx + 2.5, _cy, 1.8, true);
			draw_set_color(_col_b);
			draw_circle(_cx - 1.5, _cy + 4, 1.8, true);
			break;
		case "card_mini":
			draw_set_color(_col_a);
			draw_roundrect_ext(_cx - 5, _cy - 6.5, _cx + 5, _cy + 6.5, 1.5, 1.5, true);
			draw_line(_cx - 2.5, _cy - 2.5, _cx + 2.5, _cy - 2.5);
			break;
		case "chevron":
			draw_set_color(_col_a);
			draw_line_width(_cx - 2.5, _cy - 4.5, _cx + 2.5, _cy, 1.6);
			draw_line_width(_cx + 2.5, _cy, _cx - 2.5, _cy + 4.5, 1.6);
			break;
	}
}

function ui_draw_button(_id, _x, _y, _w, _h, _label, _enabled, _bg_col, _border_col) {
	ui_register_btn(_id, _x, _y, _w, _h, _enabled);
	var _hov = (!ui_input_blocked && _enabled && ui_hovered_btn_id == _id);

	var _fill = _enabled ? (_hov ? merge_color(_bg_col, _border_col, 0.20) : _bg_col) : make_color_rgb(12, 15, 22);
	var _brd  = _enabled ? (_hov ? ui_col_txt() : _border_col) : ui_col_brd();
	var _txt  = _enabled ? ui_col_txt() : make_color_rgb(102, 116, 138);

	ui_draw_chamfer_box(_x, _y, _w, _h, 6, _fill, _enabled ? 0.94 : 0.72, _brd, _enabled ? (_hov ? 1.0 : 0.85) : 0.65);

	draw_set_font(ui_font_md);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(_txt);
	var _sc = min(1.0, max(0.5, (_w - 14) / max(1, ui_str_w(_label))));
	ui_text_sc(_x + _w * 0.5, _y + _h * 0.5, _label, _sc, _sc, 0);
}

function ui_draw_button_fit(_id, _x, _y, _w, _h, _label, _enabled, _bg_col, _border_col, _font = ui_font_sm) {
	ui_register_btn(_id, _x, _y, _w, _h, _enabled);
	var _hov = (!ui_input_blocked && _enabled && ui_hovered_btn_id == _id);

	var _fill = _enabled ? (_hov ? merge_color(_bg_col, _border_col, 0.20) : _bg_col) : make_color_rgb(12, 15, 22);
	var _brd  = _enabled ? (_hov ? ui_col_txt() : _border_col) : ui_col_brd();
	var _txt  = _enabled ? ui_col_txt() : make_color_rgb(102, 116, 138);

	ui_draw_chamfer_box(_x, _y, _w, _h, 5, _fill, _enabled ? 0.94 : 0.72, _brd, _enabled ? (_hov ? 1.0 : 0.85) : 0.65);

	draw_set_font(_font);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(_txt);
	var _sc = min(1.0, max(0.3, (_w - 12) / max(1, ui_str_w(_label))));
	ui_text_sc(_x + _w * 0.5, _y + _h * 0.5, _label, _sc, _sc, 0);
}

function ui_draw_menu_btn(_id, _x, _y, _w, _h, _label, _bg_col, _brd_col, _accent_col, _txt_col) {
	ui_register_btn(_id, _x, _y, _w, _h, true);
	var _hov = (!ui_input_blocked && ui_hovered_btn_id == _id);

	var _fill = _hov ? merge_color(_bg_col, _accent_col, 0.18) : _bg_col;
	var _brd  = _hov ? _accent_col : _brd_col;
	var _off  = _hov ? 4 : 0;

	if (_hov) {
		ui_draw_chamfer_fill(_x - 3, _y - 3, _x + _w + 3, _y + _h + 3, 9, _accent_col, 0.12);
	}
	ui_draw_chamfer_box(_x, _y, _w, _h, 8, _fill, 0.94, _brd, _hov ? 1.0 : 0.90);

	draw_set_color(_accent_col);
	draw_rectangle(_x + 12, _y + 12, _x + 15, _y + _h - 12, false);

	draw_set_font(ui_font_lg);
	draw_set_halign(fa_left);
	draw_set_valign(fa_middle);
	draw_set_color(_hov ? ui_col_txt() : _txt_col);
	ui_text(_x + 28 + _off, _y + _h * 0.5, _label);

	ui_draw_vector_icon("chevron", _x + _w - 26 + (_hov ? 3 : 0), _y + _h * 0.5, _accent_col, _accent_col);
}

function ui_draw_hud_icon_btn(_id, _x, _y, _sz, _icon_kind, _active, _accent_col, _icon_b_col, _tooltip_txt) {
	ui_register_btn(_id, _x, _y, _sz, _sz, true);
	var _hov = (!ui_input_blocked && ui_hovered_btn_id == _id);

	var _fill = _active ? merge_color(ui_col_elev(), _accent_col, 0.22) : (_hov ? ui_col_elev2() : ui_col_elev());
	var _brd  = _active ? _accent_col : (_hov ? ui_col_cyan() : ui_col_brd_hi());
	ui_draw_chamfer_box(_x, _y, _sz, _sz, 5, _fill, 0.95, _brd, _active ? 1.0 : 0.90);

	var _ia = (_active || _hov) ? ui_col_txt() : ui_col_txt_sec();
	ui_draw_vector_icon(_icon_kind, _x + _sz * 0.5, _y + _sz * 0.5, _ia, _icon_b_col);

	if (_hov && _tooltip_txt != "") {
		ui_tooltip_anchor_mode = 0;
		ui_tooltip_text = _tooltip_txt;
		ui_tooltip_x = ui_mx;
		ui_tooltip_y = ui_my + 36;
	}
}

function ui_draw_text_input(_field_id, _x, _y, _w, _h, _value, _label) {
	ui_register_input(_field_id, _x, _y, _w, _h);
	var _active = (ui_focus_field == _field_id);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_bottom);
	draw_set_color(_active ? ui_col_cyan() : ui_col_txt_sec());
	ui_text(_x, _y - 5, string_upper(_label));

	ui_draw_chamfer_box(_x, _y, _w, _h, 5,
		_active ? make_color_rgb(10, 20, 32) : ui_col_surf(), 0.98,
		_active ? ui_col_cyan() : ui_col_brd_hi(), _active ? 1.0 : 0.9);

	var _shown = _value;
	if (_active && ((current_time div 450) mod 2 == 0)) _shown += "|";
	draw_set_font(ui_font_md);
	var _max_tw = max(16, _w - 22);
	while (string_length(_shown) > 1 && ui_str_w(_shown) > _max_tw) {
		_shown = string_delete(_shown, 1, 1);
	}
	draw_set_halign(fa_left);
	draw_set_valign(fa_middle);
	draw_set_color(ui_col_txt());
	ui_text(_x + 12, _y + _h * 0.5, _shown);
}

function ui_draw_tooltip() {
	if (ui_tooltip_text == "") return;

	var _tw, _th, _tx, _ty;
	if (ui_tooltip_anchor_mode == 1) {
		draw_set_font(ui_font_sm);
		_tw = 286;
		var _desc_h = ui_str_h_ext(ui_tooltip_text, 15, _tw - 24);
		_th = max(52, 26 + _desc_h + 9);
		_tx = ui_tooltip_fixed_x;
		_ty = ui_tooltip_fixed_y;
		ui_draw_chamfer_fill(_tx + 2, _ty + 4, _tx + _tw + 2, _ty + _th + 4, 6, c_black, 0.70);
		ui_draw_chamfer_box(_tx, _ty, _tw, _th, 6, make_color_rgb(8, 12, 20), 0.98, ui_col_cyan(), 0.95);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_left);
		draw_set_valign(fa_top);
		draw_set_color(ui_col_cyan());
		ui_text(_tx + 12, _ty + 8, string_upper(ui_tooltip_fixed_title));
		draw_set_font(ui_font_sm);
		draw_set_color(ui_col_txt());
		ui_text_ext(_tx + 12, _ty + 25, ui_tooltip_text, 15, _tw - 24);
	} else {
		draw_set_font(ui_font_sm);
		_tw = min(340, ui_str_w_ext(ui_tooltip_text, 16, 316) + 24);
		_th = ui_str_h_ext(ui_tooltip_text, 16, 316) + 16;
		_tx = clamp(ui_tooltip_x + 12, 10, 1280 - _tw - 10);
		_ty = clamp(ui_tooltip_y - _th - 10, 10, 720 - _th - 10);
		ui_draw_chamfer_fill(_tx + 2, _ty + 4, _tx + _tw + 2, _ty + _th + 4, 6, c_black, 0.65);
		ui_draw_chamfer_box(_tx, _ty, _tw, _th, 6, make_color_rgb(8, 12, 20), 0.98, ui_col_cyan(), 0.90);
		draw_set_halign(fa_left);
		draw_set_valign(fa_top);
		draw_set_color(ui_col_txt());
		ui_text_ext(_tx + 12, _ty + 8, ui_tooltip_text, 16, 316);
	}
}

function ui_draw_audio_sliders(_sx, _sy, _sw, _gap_y) {
	var _sh = 6;

	// 1. Music Volume
	ui_register_slider("music", _sx, _sy, _sw, _sh);
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_bottom);
	draw_set_color(ui_col_txt_sec());
	ui_text(_sx, _sy - 7, "MUSIC");
	draw_set_halign(fa_right);
	draw_set_color(ui_col_txt());
	ui_text(_sx + _sw, _sy - 7, string(round(music_volume * 100)) + "%");

	draw_set_color(make_color_rgb(20, 26, 38));
	draw_rectangle(_sx, _sy, _sx + _sw, _sy + _sh, false);
	draw_set_color(ui_col_magenta());
	draw_rectangle(_sx, _sy, _sx + _sw * music_volume, _sy + _sh, false);
	var _mkx = _sx + _sw * music_volume;
	ui_draw_chamfer_box(_mkx - 5, _sy + _sh * 0.5 - 8, 10, 16, 2, ui_music_dragging ? ui_col_txt() : make_color_rgb(240, 200, 235), 1.0, ui_col_magenta(), 1.0);

	// 2. SFX Volume
	var _sfy = _sy + _gap_y;
	ui_register_slider("sfx", _sx, _sfy, _sw, _sh);
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_bottom);
	draw_set_color(ui_col_txt_sec());
	ui_text(_sx, _sfy - 7, "SFX");
	draw_set_halign(fa_right);
	draw_set_color(ui_col_txt());
	ui_text(_sx + _sw, _sfy - 7, string(round(sfx_volume * 100)) + "%");

	draw_set_color(make_color_rgb(20, 26, 38));
	draw_rectangle(_sx, _sfy, _sx + _sw, _sfy + _sh, false);
	draw_set_color(ui_col_cyan());
	draw_rectangle(_sx, _sfy, _sx + _sw * sfx_volume, _sfy + _sh, false);
	var _kx = _sx + _sw * sfx_volume;
	ui_draw_chamfer_box(_kx - 5, _sfy + _sh * 0.5 - 8, 10, 16, 2, ui_volume_dragging ? ui_col_txt() : make_color_rgb(210, 240, 250), 1.0, ui_col_cyan(), 1.0);
}
