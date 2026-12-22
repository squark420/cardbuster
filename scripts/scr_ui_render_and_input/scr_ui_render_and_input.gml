/// @description Pure-render OLED Cyber-Noir UI (1280x720 -> native res surface). All input & actions live in scr_ui_input.gml (Step_0).

// ============================================================
// PALETTE (OLED Cyber-Noir)
// ============================================================
function ui_col_oled()      { return make_color_rgb(0, 0, 0); }         // #000000
function ui_col_bar()       { return make_color_rgb(6, 8, 14); }        // #06080E
function ui_col_surf()      { return make_color_rgb(8, 11, 18); }       // #080B12
function ui_col_surf2()     { return make_color_rgb(9, 12, 18); }       // #090C12
function ui_col_elev()      { return make_color_rgb(11, 15, 24); }      // #0B0F18
function ui_col_elev2()     { return make_color_rgb(16, 21, 32); }      // #101520
function ui_col_brd()       { return make_color_rgb(27, 35, 51); }      // #1B2333
function ui_col_brd_hi()    { return make_color_rgb(36, 48, 70); }      // #243046
function ui_col_cyan()      { return make_color_rgb(26, 200, 237); }    // #1AC8ED
function ui_col_magenta()   { return make_color_rgb(203, 72, 183); }    // #CB48B7
function ui_col_mint()      { return make_color_rgb(112, 248, 186); }   // #70F8BA
function ui_col_crimson()   { return make_color_rgb(196, 40, 71); }     // #C42847
function ui_col_txt()       { return make_color_rgb(238, 243, 250); }   // #EEF3FA
function ui_col_txt_sec()   { return make_color_rgb(140, 152, 173); }   // #8C98AD
function ui_col_txt_muted() { return make_color_rgb(78, 90, 110); }     // #4E5A6E

// ============================================================
// FONT LOADING (Chakra Petch + Inter TTFs from datafiles/fonts/)
// ============================================================
function ui_load_font_file(_filename, _size, _fallback_family, _fallback_bold, _first, _last) {
	var _paths = [
		working_directory + "fonts/" + _filename,
		program_directory + "fonts/" + _filename
	];
	var _f = -1;
	for (var _i = 0; _i < array_length(_paths); _i++) {
		if (file_exists(_paths[_i])) {
			_f = font_add(_paths[_i], _size, false, false, _first, _last);
			if (_f >= 0) break;
		}
	}
	if (_f < 0) {
		_f = font_add(_fallback_family, _size, _fallback_bold, false, _first, _last);
	}
	return _f;
}

function ui_delete_fonts() {
	var _names = ["ui_font_xs", "ui_font_sm", "ui_font_md", "ui_font_lg", "ui_font_xl", "ui_font_hero", "ui_font_card_num"];
	for (var _i = 0; _i < array_length(_names); _i++) {
		if (variable_instance_exists(id, _names[_i])) {
			var _fh = variable_instance_get(id, _names[_i]);
			if (_fh >= 0 && font_exists(_fh)) font_delete(_fh);
		}
	}
}

function ui_load_fonts(_scale = 1.0) {
	var _sc = clamp(_scale, 0.75, 2.5);
	ui_delete_fonts();
	font_add_enable_aa(true);
	ui_font_scale    = _sc;
	ui_font_xs       = ui_load_font_file("ChakraPetch-SemiBold.ttf", max(6, round(8 * _sc)),  "Bahnschrift", true,  32, 255);
	ui_font_sm       = ui_load_font_file("Inter-Medium.ttf",         max(6, round(9 * _sc)),  "Segoe UI",    false, 32, 383);
	ui_font_md       = ui_load_font_file("Inter-SemiBold.ttf",       max(7, round(10 * _sc)), "Segoe UI",    true,  32, 383);
	ui_font_lg       = ui_load_font_file("ChakraPetch-SemiBold.ttf", max(8, round(12 * _sc)), "Bahnschrift", true,  32, 383);
	ui_font_xl       = ui_load_font_file("ChakraPetch-Bold.ttf",     max(12, round(18 * _sc)), "Bahnschrift", true,  32, 383);
	ui_font_hero     = ui_load_font_file("ChakraPetch-Bold.ttf",     max(24, round(40 * _sc)), "Bahnschrift", true,  32, 255);
	ui_font_card_num = ui_load_font_file("ChakraPetch-Bold.ttf",     max(14, round(23 * _sc)), "Bahnschrift", true,  32, 255);
}

function ui_text(_x, _y, _str) {
	var _inv = 1.0 / max(0.25, ui_font_scale);
	draw_text_transformed(_x, _y, _str, _inv, _inv, 0);
}

function ui_text_ext(_x, _y, _str, _sep, _w) {
	var _sc = max(0.25, ui_font_scale);
	var _inv = 1.0 / _sc;
	draw_text_ext_transformed(_x, _y, _str, _sep * _sc, _w * _sc, _inv, _inv, 0);
}

function ui_text_sc(_x, _y, _str, _xs, _ys, _ang) {
	var _inv = 1.0 / max(0.25, ui_font_scale);
	draw_text_transformed(_x, _y, _str, _xs * _inv, _ys * _inv, _ang);
}

function ui_str_w(_str) {
	return string_width(_str) / max(0.25, ui_font_scale);
}

function ui_str_w_ext(_str, _sep, _w) {
	var _sc = max(0.25, ui_font_scale);
	return string_width_ext(_str, _sep * _sc, _w * _sc) / _sc;
}

function ui_str_h_ext(_str, _sep, _w) {
	var _sc = max(0.25, ui_font_scale);
	return string_height_ext(_str, _sep * _sc, _w * _sc) / _sc;
}

// ============================================================
// UI INIT & DISPLAY SCALING
// ============================================================
function ui_init() {
	ui_mx = 0;
	ui_my = 0;
	ui_btn_rects = [];
	ui_slider_rects = [];
	ui_input_rects = [];
	ui_hovered_btn_id = "";
	ui_hovered_btn_prev = "";
	ui_last_window_caption = "";

	ui_focus_field = ""; // "nick", "ip", "port"
	ui_bid_input = 1;
	ui_limit_input = 10;
	ui_starter_choice = 0;
	local_prev_phase = -1;
	local_prev_seat = -1;
	ui_tooltip_text = "";
	ui_tooltip_x = 0;
	ui_tooltip_y = 0;
	ui_tooltip_anchor_mode = 0; // 0 = cursor, 1 = centered fixed rect
	ui_tooltip_fixed_title = "";
	ui_tooltip_fixed_x = 0;
	ui_tooltip_fixed_y = 0;
	esc_menu_open = false;
	ui_help_open = false;
	ui_help_tab = 0; // 0 = Karty, 1 = Zasady i Skroty
	ui_menu_modal = ""; // "", "multiplayer", "settings"
	ui_history_open = false; // collapsed by default
	ui_music_dragging = false;
	ui_volume_dragging = false;
	ui_input_blocked = false;
	ui_deck_tracker_open = false;
	ui_tracker_cache = undefined;
	ui_hover_preview_cache = undefined;
	ui_hover_preview_uid = -1;
	ui_bs_hold_frames = 0;
	ui_render_surf = -1;
	ui_render_surf_w = 0;
	ui_render_surf_h = 0;
}

function ui_get_target_render_dims() {
	if (is_borderless_fs) {
		return ui_get_res_preset_dims(display_res_preset);
	}
	return { w: max(1, window_get_width()), h: max(1, window_get_height()) };
}

function ui_get_res_preset_dims(_preset) {
	if (_preset == 1) return { w: 2560, h: 1440 };
	return { w: 1920, h: 1080 };
}

function ui_load_display_settings() {
	display_res_preset = 0;
	is_borderless_fs = true;
	if (file_exists("settings.ini")) {
		ini_open("settings.ini");
		display_res_preset = clamp(round(ini_read_real("display", "res_preset", 0)), 0, 1);
		is_borderless_fs = (ini_read_real("display", "borderless", 1) >= 0.5);
		ini_close();
	}
}

function ui_save_display_settings() {
	ini_open("settings.ini");
	ini_write_real("display", "res_preset", display_res_preset);
	ini_write_real("display", "borderless", is_borderless_fs ? 1 : 0);
	ini_close();
}

function ui_apply_display_settings() {
	var _dw = display_get_width();
	var _dh = display_get_height();
	var _dim = ui_get_res_preset_dims(display_res_preset);

	if (is_borderless_fs) {
		window_set_showborder(false);
		window_set_rectangle(0, 0, _dw, _dh);
	} else {
		var _tw = _dim.w;
		var _th = _dim.h;
		if (_dw < _tw + 40 || _dh < _th + 80) {
			var _fit = min((_dw - 60) / 16, (_dh - 90) / 9);
			_tw = max(960, floor(_fit) * 16);
			_th = round(_tw * 9 / 16);
		}
		window_set_showborder(true);
		window_set_size(_tw, _th);
		window_center();
		saved_win_w = _tw;
		saved_win_h = _th;
		saved_win_x = window_get_x();
		saved_win_y = window_get_y();
	}
	prev_win_w = -1;
	prev_win_h = -1;
	prev_res_preset = -1;
}

function ui_set_resolution_preset(_preset) {
	var _p = clamp(round(_preset), 0, 1);
	if (display_res_preset == _p) return;
	display_res_preset = _p;
	ui_save_display_settings();
	ui_apply_display_settings();
}

function ui_set_borderless_mode(_borderless) {
	var _b = (_borderless == true);
	if (is_borderless_fs == _b) return;
	if (_b) {
		saved_win_x = window_get_x();
		saved_win_y = window_get_y();
		saved_win_w = window_get_width();
		saved_win_h = window_get_height();
	}
	is_borderless_fs = _b;
	ui_save_display_settings();
	ui_apply_display_settings();
}

function ui_toggle_fullscreen() {
	ui_set_borderless_mode(!is_borderless_fs);
}

function ui_sync_display_scaling() {
	var _ww = window_get_width();
	var _wh = window_get_height();
	if (_ww <= 0 || _wh <= 0) return;
	if (_ww == prev_win_w && _wh == prev_win_h && display_res_preset == prev_res_preset) return;

	prev_win_w = _ww;
	prev_win_h = _wh;
	prev_res_preset = display_res_preset;

	var _dim = ui_get_res_preset_dims(display_res_preset);
	var _surf_w = is_borderless_fs ? _dim.w : _ww;
	var _surf_h = is_borderless_fs ? _dim.h : _wh;
	surface_resize(application_surface, max(1, _surf_w), max(1, _surf_h));

	var _sc = min(_ww / 1280, _wh / 720);
	var _ox = floor((_ww - 1280 * _sc) * 0.5);
	var _oy = floor((_wh - 720 * _sc) * 0.5);
	display_set_gui_maximize(_sc, _sc, _ox, _oy);
}

function ui_point_in_rect(_px, _py, _x1, _y1, _x2, _y2) {
	return (_px >= _x1 && _px <= _x2 && _py >= _y1 && _py <= _y2);
}

function ui_clip_text(_txt, _max_w) {
	var _s = string(_txt);
	if (ui_str_w(_s) <= _max_w) return _s;
	while (string_length(_s) > 2 && ui_str_w(_s + ".") > _max_w) {
		_s = string_delete(_s, string_length(_s), 1);
	}
	return _s + ".";
}

// ============================================================
// OLED CYBER-NOIR DRAWING PRIMITIVES
// ============================================================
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

// ============================================================
// PURE-RENDER WIDGETS (register rects for Step_0 hit-testing)
// ============================================================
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
	ui_text(_sx, _sy - 7, "MUZYKA");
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

// ============================================================
// SHARED SETTINGS MODAL (Main Menu USTAWIENIA & ESC)
// ============================================================
function ui_draw_settings_modal(_in_match) {
	draw_set_alpha(0.80);
	draw_set_color(c_black);
	draw_rectangle(0, 0, 1280, 720, false);
	draw_set_alpha(1.0);

	var _pw = 460;
	var _ph = _in_match ? 512 : 426;
	var _px = (1280 - _pw) * 0.5;
	var _py = (720 - _ph) * 0.5;

	ui_draw_chamfer_box(_px, _py, _pw, _ph, 10, ui_col_surf(), 0.98, ui_col_brd_hi(), 1.0);
	ui_draw_gradient_bar(_px + 10, _py, _pw - 20, 2, ui_col_cyan(), ui_col_magenta(), ui_col_cyan(), 0.9);

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt());
	ui_text(_px + 28, _py + 20, _in_match ? "PAUZA / USTAWIENIA" : "USTAWIENIA");

	ui_draw_audio_sliders(_px + 28, _py + 88, _pw - 56, 52);

	var _mute_lbl = audio_muted ? "ODCISZ DZWIEK" : "WYCISZ WSZYSTKO";
	ui_draw_button("cfg_mute", _px + 28, _py + 172, _pw - 56, 38, _mute_lbl, true,
		audio_muted ? make_color_rgb(36, 11, 19) : ui_col_elev(),
		audio_muted ? ui_col_crimson() : ui_col_brd_hi());

	var _trk_lbl = "NASTEPNY UTWOR  |  " + audio_get_track_label();
	ui_draw_button_fit("cfg_next_track", _px + 28, _py + 218, _pw - 56, 38, _trk_lbl, true, make_color_rgb(26, 15, 34), ui_col_magenta(), ui_font_sm);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(_px + 28, _py + 268, "EKRAN I ROZDZIELCZOSC");

	var _er0 = (display_res_preset == 0);
	var _er1 = (display_res_preset == 1);
	ui_draw_button_fit("cfg_res_0", _px + 28, _py + 288, 196, 36, "1920x1080", true,
		_er0 ? make_color_rgb(12, 34, 42) : ui_col_elev(), _er0 ? ui_col_mint() : ui_col_brd_hi(), ui_font_md);
	ui_draw_button_fit("cfg_res_1", _px + 236, _py + 288, 196, 36, "2560x1440", true,
		_er1 ? make_color_rgb(12, 34, 42) : ui_col_elev(), _er1 ? ui_col_mint() : ui_col_brd_hi(), ui_font_md);

	ui_draw_button_fit("cfg_fs_1", _px + 28, _py + 332, 196, 36, "BORDERLESS", true,
		is_borderless_fs ? make_color_rgb(12, 32, 46) : ui_col_elev(), is_borderless_fs ? ui_col_cyan() : ui_col_brd_hi(), ui_font_sm);
	ui_draw_button_fit("cfg_fs_0", _px + 236, _py + 332, 196, 36, "OKNO", true,
		!is_borderless_fs ? make_color_rgb(12, 32, 46) : ui_col_elev(), !is_borderless_fs ? ui_col_cyan() : ui_col_brd_hi(), ui_font_sm);

	if (_in_match) {
		ui_draw_button("cfg_resume", _px + 28, _py + 392, _pw - 56, 42, "WROC DO GRY", true, make_color_rgb(12, 36, 30), ui_col_mint());
		ui_draw_button("cfg_to_menu", _px + 28, _py + 444, _pw - 56, 42, "WYJDZ DO MENU GLOWNEGO", true, make_color_rgb(30, 10, 17), ui_col_crimson());
	} else {
		ui_draw_button("cfg_close", _px + 28, _py + 378, _pw - 56, 36, "ZAMKNIJ", true, make_color_rgb(12, 32, 46), ui_col_cyan());
	}
}

// ============================================================
// MULTIPLAYER MODAL (from Main Menu)
// ============================================================
function ui_draw_multiplayer_modal() {
	draw_set_alpha(0.80);
	draw_set_color(c_black);
	draw_rectangle(0, 0, 1280, 720, false);
	draw_set_alpha(1.0);

	var _pw = 580, _ph = 398;
	var _px = (1280 - _pw) * 0.5;
	var _py = (720 - _ph) * 0.5;

	ui_draw_chamfer_box(_px, _py, _pw, _ph, 10, ui_col_surf(), 0.98, ui_col_brd_hi(), 1.0);
	ui_draw_gradient_bar(_px + 10, _py, _pw - 20, 2, ui_col_cyan(), ui_col_magenta(), ui_col_cyan(), 0.9);

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt());
	ui_text(_px + 28, _py + 22, "MULTIPLAYER 2v2");

	draw_set_font(ui_font_xs);
	draw_set_color(ui_col_txt_sec());
	ui_text(_px + 28, _py + 52, "LAN  /  HAMACHI  /  TCP");

	ui_draw_text_input("nick", _px + 28, _py + 96,  _pw - 56, 38, local_nick,       "Twoj Nick:");
	ui_draw_text_input("ip",   _px + 28, _py + 168, 372,      38, connect_ip,       "IP Hosta (Ctrl+V z Hamachi / 127.0.0.1):");
	ui_draw_text_input("port", _px + 414,_py + 168, 138,      38, connect_port_str, "Port TCP:");

	ui_draw_button("mp_host", _px + 28, _py + 232, 254, 48, "HOSTUJ MECZ", true, make_color_rgb(12, 36, 30), ui_col_mint());
	ui_draw_button("mp_join", _px + 300, _py + 232, 252, 48, "DOLACZ DO HOSTA", true, make_color_rgb(12, 32, 46), ui_col_cyan());

	if (status_banner != "") {
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_cyan());
		ui_text_ext(_px + _pw * 0.5, _py + 308, status_banner, 16, _pw - 64);
	}

	ui_draw_button("mp_back", _px + 28, _py + _ph - 56, _pw - 56, 38, "WROC", true, ui_col_elev(), ui_col_brd_hi());
}

// ============================================================
// 01 / MENU GLOWNE
// ============================================================
function ui_draw_menu() {
	if (!variable_global_exists("card_sprites")) card_visuals_init();
	var _modal_open = (ui_menu_modal != "");
	ui_input_blocked = _modal_open;

	draw_set_color(ui_col_oled());
	draw_rectangle(0, 0, 1280, 720, false);

	ui_draw_ambient_glow(960, 260, 340, ui_col_cyan(), 0.14);
	ui_draw_ambient_glow(840, 480, 320, ui_col_magenta(), 0.12);
	ui_draw_ambient_glow(80,  260, 260, ui_col_cyan(), 0.05);

	draw_set_alpha(0.06);
	draw_set_color(ui_col_cyan());
	draw_line(96, 0, 96, 720);
	draw_line(1180, 646, 1180, 720);
	draw_line(1280, 560, 1180, 646);
	draw_set_color(ui_col_magenta());
	draw_line(540, 0, 620, 80);
	draw_line(620, 80, 1280, 80);
	draw_set_color(ui_col_txt());
	draw_set_alpha(0.05);
	draw_line(0, 646, 1280, 646);
	draw_set_alpha(1.0);

	ui_draw_gradient_bar(120, 148, 64, 3, ui_col_cyan(), ui_col_magenta(), ui_col_magenta(), 1.0);

	draw_set_font(ui_font_hero);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt());
	ui_text(120, 160, "CARDBUSTER");

	draw_set_font(ui_font_lg);
	draw_set_color(ui_col_cyan());
	ui_text(122, 232, "CLASSIC 2v2");
	draw_set_color(ui_col_magenta());
	ui_text(254, 232, "//");
	draw_set_color(ui_col_txt_sec());
	ui_text(282, 232, "TAKTYCZNY STOS");

	var _bx = 120, _by = 304, _bw = 300, _bh = 52, _bgap = 14;
	ui_draw_menu_btn("menu_solo",     _bx, _by + (_bh + _bgap) * 0, _bw, _bh, "GRAJ SOLO",   make_color_rgb(13, 36, 48), ui_col_cyan(),    ui_col_cyan(),    ui_col_txt());
	ui_draw_menu_btn("menu_mp",       _bx, _by + (_bh + _bgap) * 1, _bw, _bh, "MULTIPLAYER", ui_col_elev(),              ui_col_brd_hi(),  ui_col_txt_sec(), ui_col_txt());
	ui_draw_menu_btn("menu_settings", _bx, _by + (_bh + _bgap) * 2, _bw, _bh, "USTAWIENIA",  ui_col_elev(),              ui_col_brd_hi(),  ui_col_txt_sec(), ui_col_txt());
	ui_draw_menu_btn("menu_quit",     _bx, _by + (_bh + _bgap) * 3, _bw, _bh, "WYJSCIE",     make_color_rgb(24, 10, 16), ui_col_crimson(), ui_col_crimson(), make_color_rgb(242, 186, 198));

	if (!_modal_open && status_banner != "") {
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_left);
		draw_set_valign(fa_top);
		draw_set_color(ui_col_cyan());
		ui_text_ext(120, 580, status_banner, 16, 360);
	}

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_muted());
	ui_text(120, 672, "v2.5  //  M1 CLASSIC 2v2");

	ui_draw_corner_brackets(624, 104, 560, 500, 24, ui_col_cyan(), ui_col_magenta(), 0.35);

	var _bob = sin(current_time * 0.0014) * 5;
	var _sw1 = sin(current_time * 0.0011 + 1.0) * 3.5;
	var _sw2 = sin(current_time * 0.0012 + 2.2) * 3.5;
	draw_card_art_only(760, 352 + _sw1, 214, 304, global.card_sprites.back,  12,  ui_col_magenta(), 1.0);
	draw_card_art_only(1048, 344 + _sw2, 214, 304, global.card_sprites.heavy, -12, card_get_accent_color(CARD_HEAVY), 1.0);
	draw_card_art_only(904, 336 + _bob, 232, 329, global.card_sprites.skip,   0,   card_get_accent_color(CARD_SKIP),  1.0);

	if (_modal_open) {
		ui_clear_interactive_rects();
		ui_input_blocked = false;
		if (ui_menu_modal == "multiplayer") {
			ui_draw_multiplayer_modal();
		} else if (ui_menu_modal == "settings") {
			ui_draw_settings_modal(false);
		}
	}
}

// ============================================================
// LOBBY 2v2 (Classic 2v2 Counting, timers: Off / 5s / 10s)
// ============================================================
function ui_draw_lobby(_st) {
	draw_set_color(ui_col_oled());
	draw_rectangle(0, 0, 1280, 720, false);
	ui_draw_ambient_glow(220, 260, 320, ui_col_cyan(), 0.06);
	ui_draw_ambient_glow(1040, 300, 320, ui_col_magenta(), 0.06);

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt());
	ui_text(48, 28, "LOBBY 2v2");
	ui_draw_gradient_bar(48, 62, 160, 2, ui_col_cyan(), ui_col_magenta(), ui_col_cyan(), 0.9);

	draw_set_font(ui_font_sm);
	draw_set_color(ui_col_txt_sec());
	ui_text(48, 76, _st.log_msg);

	// Left: 4 Seats (A1 - B1 - A2 - B2)
	var _sx = 48, _sy = 122, _sw = 580, _sh = 98;
	var _am_host = (_st.your_seat == _st.host_seat);
	var _connected_cnt = 0;
	var _has_bots = false;
	for (var _s = 0; _s < 4; _s++) {
		var _p = _st.players[_s];
		if (_p.connected) {
			_connected_cnt++;
			if (variable_struct_exists(_p, "is_bot") && _p.is_bot) _has_bots = true;
		}
		var _team = seat_get_team(_s);
		var _ry = _sy + _s * 114;
		var _tcol = (_team == 0) ? ui_col_cyan() : ui_col_crimson();
		var _is_me = (_s == _st.your_seat);

		ui_draw_chamfer_box(_sx, _ry, _sw, _sh, 8, ui_col_surf(), 0.96, _is_me ? ui_col_mint() : ui_col_brd_hi(), _is_me ? 0.95 : 0.90);
		draw_set_color(_tcol);
		draw_rectangle(_sx + 10, _ry + 16, _sx + 14, _ry + _sh - 16, false);

		draw_set_font(ui_font_xs);
		draw_set_halign(fa_left);
		draw_set_valign(fa_top);
		draw_set_color(_tcol);
		ui_text(_sx + 26, _ry + 18, "MIEJSCE " + string(_s + 1) + "  //  " + string_upper(team_get_name(_team)));

		draw_set_font(ui_font_lg);
		draw_set_color(_p.connected ? ui_col_txt() : ui_col_txt_muted());
		var _is_bot_seat = (variable_struct_exists(_p, "is_bot") && _p.is_bot);
		var _bot_tag = _is_bot_seat ? ((variable_struct_exists(_p, "bot_style") && _p.bot_style == "tactical") ? "  [BOT TAC]" : "  [BOT SAFE]") : "";
		var _pname = _p.connected ? (_p.nick + (_p.is_host_seat ? "  [HOST]" : "") + _bot_tag + (_is_me ? "  [TY]" : "")) : "-- Wolne miejsce --";
		ui_text(_sx + 26, _ry + 44, ui_clip_text(_pname, _sw - 244));

		if (!_p.connected) {
			if (_am_host) {
				ui_draw_button_fit("seat_sit_" + string(_s), _sx + _sw - 220, _ry + 28, 98, 42, "USIADZ", true, ui_col_elev(), _tcol, ui_font_sm);
				ui_draw_button_fit("seat_bot_add_" + string(_s), _sx + _sw - 114, _ry + 28, 98, 42, "+ BOT", true, make_color_rgb(26, 15, 34), ui_col_magenta(), ui_font_sm);
			} else {
				ui_draw_button("seat_sit_" + string(_s), _sx + _sw - 172, _ry + 28, 152, 42, "USIADZ TUTAJ", true, ui_col_elev(), _tcol);
			}
		} else if (_is_bot_seat && _am_host) {
			var _bst_lbl = (variable_struct_exists(_p, "bot_style") && _p.bot_style == "tactical") ? "BOT: TAC" : "BOT: SAFE";
			ui_draw_button_fit("seat_bot_cycle_" + string(_s), _sx + _sw - 220, _ry + 28, 108, 42, _bst_lbl, true, make_color_rgb(12, 32, 46), ui_col_cyan(), ui_font_sm);
			ui_draw_button_fit("seat_bot_rm_" + string(_s), _sx + _sw - 104, _ry + 28, 88, 42, "USUN", true, make_color_rgb(28, 10, 17), ui_col_crimson(), ui_font_sm);
		}
	}

	// Right: Match Settings
	var _rx = 668, _ry = 122, _rw = 564, _rh = 440;
	ui_draw_chamfer_box(_rx, _ry, _rw, _rh, 10, ui_col_surf(), 0.96, ui_col_brd_hi(), 0.95);
	ui_draw_gradient_bar(_rx + 10, _ry, _rw - 20, 2, ui_col_cyan(), ui_col_magenta(), ui_col_cyan(), 0.85);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(_rx + 24, _ry + 24, "TRYB GRY");

	ui_draw_chamfer_box(_rx + 24, _ry + 46, _rw - 48, 44, 5, make_color_rgb(12, 36, 30), 0.94, ui_col_mint(), 0.90);
	draw_set_font(ui_font_md);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(ui_col_txt());
	ui_text(_rx + _rw * 0.5, _ry + 68, mode_get_name(MODE_COUNTING));

	draw_set_font(ui_font_sm);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text_ext(_rx + 24, _ry + 100, mode_get_desc(MODE_COUNTING), 15, _rw - 48);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(_rx + 24, _ry + 158, "WARIANT STARTU RUNDY");
	var _sv_short = ["Stawka HP (25 HP)", "Kapitan (10 HP)"];
	for (var _sv = 0; _sv < START_VAR_COUNT; _sv++) {
		var _svx = _rx + 24 + _sv * 264;
		var _svsel = (_st.start_variant == _sv);
		ui_draw_button_fit("lobby_var_" + string(_sv), _svx, _ry + 180, 252, 44, _sv_short[_sv], _am_host,
			_svsel ? make_color_rgb(12, 32, 46) : ui_col_elev(), _svsel ? ui_col_cyan() : ui_col_brd_hi(), ui_font_md);
		if (!ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _svx, _ry + 180, _svx + 252, _ry + 224)) {
			ui_tooltip_anchor_mode = 0;
			ui_tooltip_text = start_variant_get_desc(_sv);
			ui_tooltip_x = ui_mx;
			ui_tooltip_y = ui_my + 26;
		}
	}
	draw_set_font(ui_font_sm);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text_ext(_rx + 24, _ry + 234, start_variant_get_desc(_st.start_variant), 15, _rw - 48);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(_rx + 24, _ry + 296, "TIMER TURY");
	var _timers = [0, 5, 10];
	var _tlabels = ["Wylaczony", "5s", "10s"];
	for (var _ti = 0; _ti < 3; _ti++) {
		var _tx = _rx + 24 + _ti * 176;
		var _tsel = (_st.turn_timer_sec == _timers[_ti]);
		ui_draw_button_fit("lobby_timer_" + string(_timers[_ti]), _tx, _ry + 318, 164, 42, _tlabels[_ti], _am_host,
			_tsel ? make_color_rgb(28, 15, 34) : ui_col_elev(), _tsel ? ui_col_magenta() : ui_col_brd_hi(), ui_font_md);
	}

	// Bottom bar
	ui_draw_button("lobby_disconnect", 48, 616, 220, 52, "ROZLACZ / MENU", true, make_color_rgb(28, 10, 17), ui_col_crimson());

	if (_am_host) {
		if (_has_bots) {
			ui_draw_button("lobby_toggle_bots", 284, 616, 344, 52, "USUN WSZYSTKIE BOTY", true, make_color_rgb(26, 15, 34), ui_col_magenta());
		} else {
			ui_draw_button("lobby_toggle_bots", 284, 616, 344, 52, "UZUPELNIJ BOTAMI", (_connected_cnt < 4), make_color_rgb(26, 15, 34), ui_col_magenta());
		}
		var _can_start = (_connected_cnt == 4);
		var _start_lbl = _can_start ? "START MECZU (4/4)" : ("CZEKAM NA GRACZY (" + string(_connected_cnt) + "/4)");
		ui_draw_button("lobby_start", 668, 612, 564, 56, _start_lbl, _can_start, make_color_rgb(12, 38, 30), ui_col_mint());
	} else {
		draw_set_font(ui_font_md);
		draw_set_halign(fa_right);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_txt_sec());
		ui_text(1232, 642, "Oczekiwanie na start przez Hosta (" + string(_connected_cnt) + "/4)...");
	}
}

// ============================================================
// TABLE HUD & SEAT BADGES
// ============================================================
function ui_get_next_turn_seat(_st) {
	if (_st.phase == PHASE_PLAY) return (_st.active_seat + _st.turn_dir + 8) mod 4;
	if (_st.phase == PHASE_BIDDING) {
		for (var _step = 1; _step <= 3; _step++) {
			var _cand = (_st.active_seat + _step) mod 4;
			if (!_st.players[_cand].passed) return _cand;
		}
		return -1;
	}
	return -1;
}

function ui_draw_seat_panel(_st, _seat_idx, _x, _y, _w, _h, _is_next = false) {
	var _p = _st.players[_seat_idx];
	var _team = seat_get_team(_seat_idx);
	var _tcol = (_team == 0) ? ui_col_cyan() : ui_col_crimson();
	var _is_act = (_st.active_seat == _seat_idx);
	var _show_next = (_is_next && !_is_act);

	var _bg  = _is_act ? make_color_rgb(11, 31, 27) : (_show_next ? make_color_rgb(10, 23, 34) : ui_col_surf2());
	var _brd = _is_act ? ui_col_mint() : (_show_next ? ui_col_cyan() : ui_col_brd());

	ui_draw_chamfer_box(_x, _y, _w, _h, 6, _bg, 0.96, _brd, (_is_act || _show_next) ? 0.95 : 0.90);

	draw_set_color(_tcol);
	draw_rectangle(_x + 8, _y + 8, _x + 11, _y + _h - 8, false);

	var _tag_txt = "";
	var _tag_bg = ui_col_elev();
	var _tag_fg = ui_col_txt();
	if (_is_act) {
		_tag_txt = (_st.phase == PHASE_PLAY && variable_struct_exists(_st, "forced_plays_left") && _st.forced_plays_left >= 2) ? "x2" : "GRA";
		_tag_bg = make_color_rgb(11, 34, 28);
		_tag_fg = ui_col_mint();
	} else if (_show_next) {
		_tag_txt = "NAST.";
		_tag_bg = make_color_rgb(10, 34, 48);
		_tag_fg = ui_col_cyan();
	} else if (_st.phase == PHASE_BIDDING && _p.passed) {
		_tag_txt = "PAS";
		_tag_bg = make_color_rgb(36, 11, 19);
		_tag_fg = ui_col_crimson();
	}

	if (_tag_txt != "") {
		var _tw = 46;
		var _tx = _x + _w - _tw - 6;
		var _ty = _y - 11;
		ui_draw_chamfer_box(_tx, _ty, _tw, 16, 3, _tag_bg, 0.96, _tag_fg, 0.95);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(_tag_fg);
		ui_text(_tx + _tw * 0.5, _ty + 8, _tag_txt);
	}

	draw_set_font(ui_font_lg);
	draw_set_halign(fa_left);
	draw_set_valign(fa_middle);
	draw_set_color(_p.connected ? ui_col_txt() : ui_col_crimson());
	var _nstr = _p.nick + (_p.connected ? "" : " !");
	ui_text(_x + 20, _y + _h * 0.5, ui_clip_text(_nstr, _w - 76));

	ui_draw_vector_icon("card_mini", _x + _w - 42, _y + _h * 0.5, ui_col_txt_sec(), ui_col_txt_sec());
	draw_set_font(ui_font_lg);
	draw_set_halign(fa_right);
	draw_set_valign(fa_middle);
	draw_set_color(ui_col_txt());
	ui_text(_x + _w - 14, _y + _h * 0.5, string(_p.hand_count));
}

function ui_draw_top_hud(_st) {
	draw_set_color(ui_col_bar());
	draw_rectangle(0, 0, 1280, 56, false);
	draw_set_color(ui_col_brd());
	draw_line(0, 55, 1280, 55);

	var _my_team = seat_get_team(_st.your_seat);
	var _max_hp = variable_struct_exists(_st, "start_hp") ? max(1, _st.start_hp) : TEAM_START_HP;
	var _seg_gap = 2;
	var _total_bar_w = 223;
	var _seg_w = max(3, floor((_total_bar_w - (_max_hp - 1) * _seg_gap) / _max_hp));
	var _seg_step = _seg_w + _seg_gap;

	// Team A HP (left)
	var _hp_a_disp = ceil(max(0, ui_hp_lerp[0]));
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_cyan());
	ui_text(24, 9, "DRUZYNA A");
	if (_my_team == 0) {
		draw_set_color(ui_col_mint());
		ui_text(98, 9, "WY");
	}
	draw_set_font(ui_font_lg);
	draw_set_halign(fa_right);
	draw_set_color(ui_col_txt());
	ui_text(24 + _max_hp * _seg_step - _seg_gap, 5, string(_hp_a_disp) + " / " + string(_max_hp));

	for (var _i = 0; _i < _max_hp; _i++) {
		var _bx = 24 + _i * _seg_step;
		draw_set_color(make_color_rgb(20, 27, 38));
		draw_rectangle(_bx, 30, _bx + _seg_w, 41, false);
		var _fill_a = clamp(ui_hp_lerp[0] - _i, 0, 1);
		if (_fill_a > 0.01) {
			draw_set_color(ui_col_cyan());
			draw_rectangle(_bx, 30, _bx + _seg_w * _fill_a, 41, false);
		}
	}
	if (ui_hp_white_flash[0] > 0.01) {
		draw_set_alpha(ui_hp_white_flash[0] * 0.85);
		draw_set_color(c_white);
		draw_rectangle(22, 28, 24 + _max_hp * _seg_step, 43, false);
		draw_set_alpha(1.0);
	}

	// Team B HP (right)
	var _hp_b_disp = ceil(max(0, ui_hp_lerp[1]));
	var _b_right_x = 1256;
	var _b_left_x = _b_right_x - (_max_hp * _seg_step - _seg_gap);
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_right);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_crimson());
	ui_text(_b_right_x, 9, "DRUZYNA B");
	if (_my_team == 1) {
		draw_set_color(ui_col_mint());
		ui_text(_b_right_x - 84, 9, "WY");
	}
	draw_set_font(ui_font_lg);
	draw_set_halign(fa_left);
	draw_set_color(ui_col_txt());
	ui_text(_b_left_x, 5, string(_hp_b_disp) + " / " + string(_max_hp));

	for (var _j = 0; _j < _max_hp; _j++) {
		var _rx = _b_right_x - _seg_w - _j * _seg_step;
		draw_set_color(make_color_rgb(20, 27, 38));
		draw_rectangle(_rx, 30, _rx + _seg_w, 41, false);
		var _fill_b = clamp(ui_hp_lerp[1] - _j, 0, 1);
		if (_fill_b > 0.01) {
			draw_set_color(ui_col_crimson());
			draw_rectangle(_rx + _seg_w * (1 - _fill_b), 30, _rx + _seg_w, 41, false);
		}
	}
	if (ui_hp_white_flash[1] > 0.01) {
		draw_set_alpha(ui_hp_white_flash[1] * 0.85);
		draw_set_color(c_white);
		draw_rectangle(_b_left_x - 2, 28, _b_right_x + 2, 43, false);
		draw_set_alpha(1.0);
	}

	// 5 Minimalist Vector Icon Buttons
	ui_draw_hud_icon_btn("hud_mute",    282, 11, 34, audio_muted ? "audio_muted" : "audio", audio_muted, ui_col_crimson(), audio_muted ? ui_col_crimson() : ui_col_cyan(), audio_muted ? "Odcisz dzwiek" : "Wycisz dzwiek");
	ui_draw_hud_icon_btn("hud_help",    324, 11, 34, "help", ui_help_open, ui_col_cyan(), ui_col_txt(), "Sciaga zasad [H]");
	ui_draw_hud_icon_btn("hud_history", 366, 11, 34, "history", ui_history_open, ui_col_cyan(), ui_col_cyan(), "Historia akcji [L]");
	ui_draw_hud_icon_btn("hud_deck",    922, 11, 34, "deck", ui_deck_tracker_open, ui_col_cyan(), ui_col_cyan(), "Deck Tracker [Tab]");
	ui_draw_hud_icon_btn("hud_esc",     964, 11, 34, "menu", esc_menu_open, ui_col_cyan(), ui_col_txt(), "Pauza i ustawienia [ESC]");

	// Center round meta + Modifier pill
	var _mdef = modifier_get(_st.mod_id);
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_center);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(640, 7, "RUNDA " + string(_st.round_number));

	var _mod_txt = string_upper(_mdef.name);
	if (_st.turn_timer_sec > 0) _mod_txt += "  |  " + string(max(0, _st.timer_sec_left)) + "s";
	var _mpw = max(204, ui_str_w(_mod_txt) + 34);
	var _mx1 = 640 - _mpw * 0.5, _my1 = 26, _mx2 = _mx1 + _mpw, _my2 = 48;
	ui_draw_chamfer_box(_mx1, _my1, _mpw, 22, 4, make_color_rgb(28, 15, 34), 0.95, ui_col_magenta(), 0.90);
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(make_color_rgb(243, 211, 238));
	ui_text(640, 37, _mod_txt);

	if (!ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _mx1, _my1, _mx2, _my2)) {
		ui_tooltip_anchor_mode = 0;
		ui_tooltip_text = _mdef.name + ": " + _mdef.desc;
		ui_tooltip_x = ui_mx;
		ui_tooltip_y = ui_my + 30;
	}
}

function ui_draw_table_arena(_st) {
	var _ar = ui_get_table_arena_rect();
	var _ax = _ar.x, _ay = _ar.y, _aw = _ar.w, _ah = _ar.h;
	var _tc = ui_get_table_center();
	var _dpos = ui_get_deck_icon_pos();

	ui_draw_chamfer_box(_ax, _ay, _aw, _ah, 10, ui_col_surf(), 0.96, ui_col_brd(), 0.95);
	ui_draw_gradient_bar(_ax + 10, _ay, _aw - 20, 2, ui_col_cyan(), ui_col_magenta(), ui_col_cyan(), 0.85);

	// Row 1: BANK (left) | LIMIT (center) | TALIA + mini card (right)
	var _hc_prev = (_st.phase == PHASE_PLAY) ? ui_hover_preview_cache : undefined;
	var _eff_lim = variable_struct_exists(_st, "effective_limit") ? _st.effective_limit : _st.round_limit;
	var _lim_unset = (_st.phase == PHASE_BIDDING || _st.phase == PHASE_SET_LIMIT);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(_ax + 24, _ay + 13, "BANK");

	var _bank_main = string(_st.bank_value);
	var _bank_col = merge_color(ui_col_cyan(), ui_col_crimson(), bank_risk_lerp);
	if (bank_flash_alpha > 0.01) _bank_col = merge_color(_bank_col, c_white, bank_flash_alpha);
	var _bjx = (bank_risk_lerp > 0.02) ? random_range(-1, 1) * bank_risk_lerp * 2.2 : 0;
	var _bjy = (bank_risk_lerp > 0.02) ? random_range(-1, 1) * bank_risk_lerp * 2.2 : 0;

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(_bank_col);
	ui_text_sc(_ax + 24 + _bjx, _ay + 26 + _bjy, _bank_main, bank_pop_scale, bank_pop_scale, 0);

	if (_hc_prev != undefined) {
		var _bw_main = ui_str_w(_bank_main) * bank_pop_scale;
		var _prev_txt = string(_hc_prev.preview_bank);
		draw_set_font(ui_font_lg);
		draw_set_color(ui_col_txt_muted());
		ui_text(_ax + 24 + _bw_main + 8, _ay + 31, "->");
		draw_set_font(ui_font_xl);
		draw_set_color(_hc_prev.self_bust ? ui_col_crimson() : ui_col_txt());
		ui_text(_ax + 24 + _bw_main + 30, _ay + 26, _prev_txt);
	}

	// Center: LIMIT
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_center);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(_tc.cx, _ay + 13, "LIMIT");

	var _lim_str = _lim_unset ? "---" : ((_eff_lim != _st.round_limit) ? (string(_eff_lim) + " (" + string(_st.round_limit) + ")") : string(_st.round_limit));
	if (!_lim_unset && _hc_prev != undefined && _hc_prev.preview_eff_limit != _eff_lim) {
		_lim_str = string(_eff_lim) + " -> " + string(_hc_prev.preview_eff_limit);
	}
	var _lim_col = (_eff_lim != _st.round_limit) ? merge_color(ui_col_magenta(), c_white, clamp_pop_alpha) : ui_col_txt();
	draw_set_font(ui_font_xl);
	draw_set_color(_lim_col);
	ui_text(_tc.cx, _ay + 26, _lim_str);

	// Right: TALIA + mini card back
	var _draw_cnt = variable_struct_exists(_st, "draw_pile_count") ? _st.draw_pile_count : 0;
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_right);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(_ax + 736, _ay + 14, "TALIA");
	draw_set_font(ui_font_xl);
	draw_set_color(ui_col_txt());
	ui_text(_ax + 736, _ay + 28, string(_draw_cnt));
	if (_draw_cnt > 0) {
		draw_card_back_ex(_dpos.cx, _dpos.cy, 30, 42, "", 1, 1, 0, 0.95);
	}

	// Row 2: Status pills + deterministic Self-Bust warning ONLY (no probability solver / hand strength!)
	var _pill_y = _ay + 68;
	var _pill_h = 20;
	var _pill_mid_y = _pill_y + _pill_h * 0.5;
	var _lp_x = _ax + 24;

	if (_st.next_mult > 1) {
		ui_draw_chamfer_box(_lp_x, _pill_y, 38, _pill_h, 4, make_color_rgb(30, 15, 36), 0.92, ui_col_magenta(), 0.90);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(make_color_rgb(242, 206, 240));
		ui_text(_lp_x + 19, _pill_mid_y, "x2");
		if (!ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _lp_x, _pill_y, _lp_x + 38, _pill_y + _pill_h)) {
			ui_tooltip_anchor_mode = 0;
			ui_tooltip_text = "Mnoznik x2 aktywny: podwaja wartosc kolejnej karty.";
			ui_tooltip_x = ui_mx;
			ui_tooltip_y = ui_my + 26;
		}
		_lp_x += 46;
	}
	if (variable_struct_exists(_st, "emp_active") && _st.emp_active) {
		ui_draw_chamfer_box(_lp_x, _pill_y, 46, _pill_h, 4, make_color_rgb(28, 15, 34), 0.92, ui_col_magenta(), 0.90);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(make_color_rgb(242, 206, 240));
		ui_text(_lp_x + 23, _pill_mid_y, "EMP");
		if (!ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _lp_x, _pill_y, _lp_x + 46, _pill_y + _pill_h)) {
			ui_tooltip_anchor_mode = 0;
			ui_tooltip_text = "EMP aktywne: gasi efekt specjalny kolejnej karty.";
			ui_tooltip_x = ui_mx;
			ui_tooltip_y = ui_my + 26;
		}
	}

	if (_st.hp_stake > 0) {
		var _spw = 54, _spx2 = _ax + _aw - 24, _spx1 = _spx2 - _spw;
		ui_draw_chamfer_box(_spx1, _pill_y, _spw, _pill_h, 4, make_color_rgb(36, 11, 19), 0.92, ui_col_crimson(), 0.90);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(make_color_rgb(244, 180, 194));
		ui_text(_spx1 + _spw * 0.5, _pill_mid_y, "+" + string(_st.hp_stake) + " HP");
		if (!ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _spx1, _pill_y, _spx2, _pill_y + _pill_h)) {
			ui_tooltip_anchor_mode = 0;
			ui_tooltip_text = "Stawka rundy: +" + string(_st.hp_stake) + " HP doliczane przegranemu.";
			ui_tooltip_x = ui_mx;
			ui_tooltip_y = ui_my + 26;
		}
	}

	if (_hc_prev != undefined && _hc_prev.self_bust) {
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_crimson());
		ui_text(_tc.cx, _pill_mid_y, "PRZEKROCZENIE LIMITU!");
	}

	// Row 3: Progress bar (Bank / Limit)
	var _pbar_x = _ax + 24, _pbar_y = _ay + 96, _pbar_w = _aw - 48, _pbar_h = 5;
	draw_set_color(make_color_rgb(20, 26, 38));
	draw_rectangle(_pbar_x, _pbar_y, _pbar_x + _pbar_w, _pbar_y + _pbar_h, false);
	if (!_lim_unset) {
		var _lim_den = max(1, _eff_lim);
		var _bfrac = clamp(_st.bank_value / _lim_den, 0, 1);
		if (_hc_prev != undefined) {
			var _pfrac = clamp(_hc_prev.preview_bank / max(1, _hc_prev.preview_eff_limit), 0, 1);
			draw_set_alpha(0.55);
			draw_set_color(_hc_prev.self_bust ? ui_col_crimson() : ui_col_mint());
			draw_rectangle(_pbar_x + _pbar_w * min(_bfrac, _pfrac), _pbar_y, _pbar_x + _pbar_w * max(_bfrac, _pfrac), _pbar_y + _pbar_h, false);
			draw_set_alpha(1.0);
		}
		var _bbar_col = (_bfrac >= 0.9) ? ui_col_crimson() : ((_bfrac >= 0.72) ? ui_col_magenta() : ui_col_cyan());
		draw_set_color(_bbar_col);
		draw_rectangle(_pbar_x, _pbar_y, _pbar_x + _pbar_w * _bfrac, _pbar_y + _pbar_h, false);
	}

	part_system_drawit(ps_gui_under);

	// Table plays row
	var _cnt = array_length(_st.table_plays);
	if (_cnt == 0) {
		draw_set_font(ui_font_md);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_txt_muted());
		ui_text(_tc.cx, _ay + 186, _st.log_msg);
	} else {
		var _cw = 84, _ch = 119;
		var _max_show = min(_cnt, 10);
		var _start_i = _cnt - _max_show;
		var _step_x_now = (_max_show <= 1) ? 0 : min(114, (_aw - 64 - _cw) / (_max_show - 1));
		var _max_nw = (_max_show <= 1) ? 90 : max(44, _step_x_now - 10);

		if (_start_i > 0) {
			ui_draw_chamfer_box(_ax + 6, _ay + 162, 22, 42, 4, ui_col_elev(), 0.94, ui_col_cyan(), 0.85);
			draw_set_font(ui_font_xs);
			draw_set_halign(fa_center);
			draw_set_valign(fa_middle);
			draw_set_color(ui_col_txt());
			ui_text(_ax + 17, _ay + 183, "+" + string(_start_i));
			if (!ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _ax + 6, _ay + 162, _ax + 28, _ay + 204)) {
				ui_tooltip_anchor_mode = 0;
				ui_tooltip_text = "Starszych kart na stosie: " + string(_start_i) + " (widoczne w Reveal).";
				ui_tooltip_x = ui_mx;
				ui_tooltip_y = ui_my;
			}
		}

		for (var _k = 0; _k < _max_show; _k++) {
			var _idx = _start_i + _k;
			var _tp = _st.table_plays[_idx];

			if (_idx < array_length(table_card_in_flight) && table_card_in_flight[_idx]) continue;
			if (_idx < array_length(table_card_undo_shrink) && table_card_undo_shrink[_idx] < 0) continue;

			var _slot = ui_get_table_card_slot_center(_idx, _cnt);
			var _ang = (_idx < array_length(table_card_angles)) ? table_card_angles[_idx] : 0;
			var _sq = (_idx < array_length(table_card_squash)) ? table_card_squash[_idx] : 0;
			var _sx = 1.0 + 0.25 * _sq * cos((1 - _sq) * pi * 2);
			var _sy = 1.0 - 0.22 * _sq * cos((1 - _sq) * pi * 2);
			var _al = 1.0;

			var _ush = (_idx < array_length(table_card_undo_shrink)) ? table_card_undo_shrink[_idx] : 0;
			if (_ush > 0) {
				_sx *= _ush;
				_sy *= _ush;
				_al = _ush;
			}

			var _hov = !ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _slot.cx - _cw * 0.5, _slot.cy - _ch * 0.5, _slot.cx + _cw * 0.5, _slot.cy + _ch * 0.5);
			var _rw_tp = (_tp.card.card_type == CARD_SURGE && variable_struct_exists(_tp, "rolled_weight")) ? _tp.rolled_weight : undefined;
			var _sup_tp = variable_struct_exists(_tp, "suppressed") ? _tp.suppressed : false;
			draw_card_face_ex(_slot.cx, _slot.cy, _cw, _ch, _tp.card, _st.mod_id, false, _hov, _tp.undone, _sx, _sy, _ang, _al, _rw_tp, false, _sup_tp, false);
			if (_hov) {
				ui_tooltip_anchor_mode = 0;
				ui_tooltip_text = card_get_tooltip(_tp.card, _st.mod_id, _rw_tp);
				ui_tooltip_x = ui_mx;
				ui_tooltip_y = ui_my;
			}

			draw_set_font(ui_font_sm);
			draw_set_halign(fa_center);
			draw_set_valign(fa_top);
			var _is_me_card = (_tp.seat == _st.your_seat);
			draw_set_color(_is_me_card ? ui_col_mint() : ui_col_txt_sec());
			var _p_nick = (_is_me_card ? "Ty" : _st.players[_tp.seat].nick) + (_tp.is_topdeck ? "*" : "");
			ui_text(_slot.cx, _slot.cy + _ch * 0.5 + 8, ui_clip_text(_p_nick, _max_nw));
		}
	}

	anim_draw_flying_cards(_st);
	anim_draw_table_vfx_overlays();
}

function ui_draw_action_bar(_st) {
	var _bx = 240, _by = 436, _bw = 800, _bh = 48;
	ui_draw_chamfer_box(_bx, _by, _bw, _bh, 7, ui_col_elev(), 0.96, ui_col_brd_hi(), 0.92);

	var _me = _st.your_seat;
	var _hand_len = array_length(_st.my_hand);
	var _mid_y = _by + _bh * 0.5;

	draw_set_font(ui_font_md);
	draw_set_halign(fa_left);
	draw_set_valign(fa_middle);

	if (_st.phase == PHASE_BIDDING) {
		if (_st.active_seat == _me) {
			var _max_s = variable_struct_exists(_st, "max_stake") ? max(1, _st.max_stake) : STAKE_MAX;
			var _min_s = _st.current_bid + 1;
			ui_bid_input = clamp(ui_bid_input, min(_min_s, _max_s), _max_s);
			draw_set_color(ui_col_cyan());
			ui_text(_bx + 16, _mid_y, "STAWKA (+" + string(_st.current_bid) + " / max +" + string(_max_s) + "):");

			if (_min_s <= _max_s) {
				ui_draw_button("bid_minus", _bx + 206, _by + 9, 34, 30, "-", ui_bid_input > _min_s, ui_col_surf(), ui_col_brd_hi());
				draw_set_font(ui_font_lg);
				draw_set_halign(fa_center);
				draw_set_color(ui_col_txt());
				ui_text(_bx + 264, _mid_y, "+" + string(ui_bid_input));
				ui_draw_button("bid_plus", _bx + 288, _by + 9, 34, 30, "+", ui_bid_input < _max_s, ui_col_surf(), ui_col_brd_hi());
				ui_draw_button("bid_raise", _bx + 336, _by + 8, 224, 32, "LICYTUJ (+" + string(ui_bid_input) + " HP)", true, make_color_rgb(28, 15, 34), ui_col_magenta());
			} else {
				draw_set_color(ui_col_txt_sec());
				ui_text(_bx + 206, _mid_y, "Osiagnieto limit stawki (+" + string(_max_s) + " HP)");
			}
			ui_draw_button("bid_pass", _bx + _bw - 134, _by + 8, 120, 32, "PAS", true, make_color_rgb(36, 11, 19), ui_col_crimson());
		} else {
			draw_set_color(ui_col_txt_sec());
			ui_text(_bx + 18, _mid_y, "Licytuje stawke HP: " + _st.players[_st.active_seat].nick + " (obecnie: +" + string(_st.current_bid) + " HP)");
		}
		return;
	}

	if (_st.phase == PHASE_SET_LIMIT) {
		if (_me == _st.bid_winner) {
			var _min_lim = modifier_get_min_limit(_st.mod_id);
			var _max_lim = modifier_get_max_limit(_st.mod_id);
			ui_limit_input = clamp(ui_limit_input, _min_lim, _max_lim);
			ui_draw_button("lim_m5", _bx + 12, _by + 9, 34, 30, "-5", ui_limit_input > _min_lim, ui_col_surf(), ui_col_brd_hi());
			ui_draw_button("lim_m1", _bx + 50, _by + 9, 34, 30, "-1", ui_limit_input > _min_lim, ui_col_surf(), ui_col_brd_hi());
			draw_set_font(ui_font_lg);
			draw_set_halign(fa_center);
			draw_set_color(ui_col_cyan());
			ui_text(_bx + 106, _mid_y, string(ui_limit_input));
			ui_draw_button("lim_p1", _bx + 128, _by + 9, 34, 30, "+1", ui_limit_input < _max_lim, ui_col_surf(), ui_col_brd_hi());
			ui_draw_button("lim_p5", _bx + 166, _by + 9, 34, 30, "+5", ui_limit_input < _max_lim, ui_col_surf(), ui_col_brd_hi());

			var _s0_sel = (ui_starter_choice == 0);
			var _s1_sel = (ui_starter_choice == 1);
			ui_draw_button_fit("lim_start_0", _bx + 216, _by + 9, 134, 30, "Zaczynam ja", true, _s0_sel ? make_color_rgb(12, 32, 46) : ui_col_surf(), _s0_sel ? ui_col_cyan() : ui_col_brd_hi(), ui_font_sm);
			ui_draw_button_fit("lim_start_1", _bx + 358, _by + 9, 210, 30, "Zaczyna rywal po lewej", true, _s1_sel ? make_color_rgb(12, 32, 46) : ui_col_surf(), _s1_sel ? ui_col_cyan() : ui_col_brd_hi(), ui_font_sm);
			ui_draw_button("lim_confirm", _bx + 584, _by + 8, 204, 32, "START RUNDY (" + string(ui_limit_input) + ")", true, make_color_rgb(12, 36, 30), ui_col_mint());
		} else {
			draw_set_color(ui_col_txt_sec());
			ui_text(_bx + 18, _mid_y, _st.players[_st.bid_winner].nick + " ustala limit i startera rundy...");
		}
		return;
	}

	if (_st.phase == PHASE_PLAY) {
		if (_st.active_seat == _me) {
			var _fl_now = variable_struct_exists(_st, "forced_plays_left") ? _st.forced_plays_left : 1;
			draw_set_color(_fl_now >= 2 ? ui_col_crimson() : ui_col_mint());
			draw_rectangle(_bx + 14, _by + 12, _bx + 18, _by + _bh - 12, false);

			if (_hand_len > 0) {
				draw_set_font(ui_font_lg);
				draw_set_halign(fa_left);
				draw_set_color(_fl_now >= 2 ? ui_col_crimson() : ui_col_mint());
				var _tt = (_fl_now >= 2) ? "PRZYMUS x2" : "TWOJA TURA";
				ui_text(_bx + 28, _mid_y, _tt);

				if (_st.bid_winner == _me) {
					var _cx_b = _bx + 28 + ui_str_w(_tt) + 18;
					ui_draw_chamfer_box(_cx_b, _by + 14, 74, 20, 4, make_color_rgb(28, 15, 34), 0.95, ui_col_magenta(), 0.85);
					draw_set_font(ui_font_xs);
					draw_set_halign(fa_center);
					draw_set_valign(fa_middle);
					draw_set_color(make_color_rgb(243, 211, 238));
					ui_text(_cx_b + 37, _mid_y, "KAPITAN");
				}
			} else {
				ui_draw_button("play_topdeck", _bx + 28, _by + 8, 290, 32, (_fl_now >= 2) ? "PRZYMUS x2: TOPDECK" : "ZAGRAJ W CIEMNO (TOPDECK)", true, make_color_rgb(30, 15, 34), ui_col_magenta());
			}

			draw_set_font(ui_font_xs);
			draw_set_halign(fa_right);
			draw_set_valign(fa_middle);
			draw_set_color(ui_col_txt_sec());
			ui_text(_bx + _bw - 22, _mid_y, "1-6  ZAGRAJ");
		} else {
			draw_set_color(ui_col_txt_sec());
			ui_text(_bx + 20, _mid_y, "Tura: " + _st.players[_st.active_seat].nick);
		}
	}
}

function ui_draw_hand(_st) {
	var _me = _st.your_seat;
	var _my_turn = false;
	if (!_st.match_paused) {
		if (_st.phase == PHASE_BIDDING || _st.phase == PHASE_SET_LIMIT || _st.phase == PHASE_PLAY) {
			_my_turn = (_st.active_seat == _me);
		}
	}

	if (_my_turn) {
		var _glow_al = max(hand_turn_flash * 0.14, 0.05 + 0.025 * sin(current_time * 0.003));
		ui_draw_ambient_glow(640, 720, 420, ui_col_cyan(), _glow_al);
	}

	var _hand = _st.my_hand;
	var _n = array_length(_hand);
	var _hl = ui_get_hand_layout(_n);
	if (_n == 0) {
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_txt_muted());
		ui_text(_hl.px, _hl.py, "(Brak kart na rece -- zagraj Topdeck z paska akcji)");
		return;
	}

	var _hovered_draw_idx = -1;
	var _hovered_cx = _hl.px;
	if (!ui_input_blocked && hovered_card_uid >= 0) {
		for (var _i = 0; _i < _n; _i++) {
			if (_hand[_i].uid == hovered_card_uid) {
				_hovered_draw_idx = _i;
				_hovered_cx = _hl.start_x + _i * (_hl.cw + _hl.gap) + _hl.cw * 0.5;
				break;
			}
		}
	}

	for (var _pass = 0; _pass < 2; _pass++) {
		for (var _i = 0; _i < _n; _i++) {
			var _is_hov = (_i == _hovered_draw_idx);
			if ((_pass == 0 && _is_hov) || (_pass == 1 && !_is_hov)) continue;

			var _card = _hand[_i];
			var _cx_mid = _hl.start_x + _i * (_hl.cw + _hl.gap) + _hl.cw * 0.5;

			var _norm = (_n > 1) ? ((_i / (_n - 1)) * 2 - 1) : 0;
			var _rest_ang = -_norm * 4.2;
			var _rest_y = abs(_norm) * 7.0;

			var _key = "u" + string(_card.uid);
			if (!variable_struct_exists(anim_hand_map, _key)) {
				variable_struct_set(anim_hand_map, _key, { off_y: _rest_y, sc: 1.0, ang: _rest_ang });
			}
			var _ast = variable_struct_get(anim_hand_map, _key);
			var _t_y = _is_hov ? -26 : _rest_y;
			var _t_sc = _is_hov ? 1.08 : 1.0;
			var _t_ang = _is_hov ? 0 : _rest_ang;

			_ast.off_y = lerp(_ast.off_y, _t_y, 0.22);
			_ast.sc = lerp(_ast.sc, _t_sc, 0.22);
			_ast.ang = lerp(_ast.ang, _t_ang, 0.22);

			var _cy_mid = _hl.base_y + _hl.ch * 0.5 + _ast.off_y;
			draw_card_face_ex(_cx_mid, _cy_mid, _hl.cw, _hl.ch, _card, _st.mod_id, false, _is_hov, false, _ast.sc, _ast.sc, _ast.ang, 1.0, undefined, false, false, false);

			if (_is_hov && !ui_input_blocked) {
				var _is_zero_vent_h = (_card.card_type == CARD_NORMAL && _card.weight == 0 && modifier_get(_st.mod_id).zero_override < 0);
				if (card_is_special(_card.card_type) || _is_zero_vent_h) {
					ui_tooltip_anchor_mode = 1;
					ui_tooltip_fixed_title = _is_zero_vent_h ? "ZERO (+2 LIMIT)" : card_get_title(_card.card_type);
					ui_tooltip_text = card_get_tooltip(_card, _st.mod_id);
					var _bar_middle_free = (_st.phase == PHASE_PLAY);
					if (_bar_middle_free) {
						ui_tooltip_fixed_x = clamp(_hovered_cx - 143, 504, 560);
						ui_tooltip_fixed_y = 434;
					} else {
						ui_tooltip_fixed_x = clamp(_hovered_cx - 143, 240, 754);
						ui_tooltip_fixed_y = 366;
					}
				}
			}
		}
	}
}

// ============================================================
// REVEAL & GAME OVER (Classic 2v2 face-up summary + stat tiles)
// ============================================================
function ui_draw_reveal_or_gameover(_st) {
	var _rev = _st.last_reveal;
	if (_rev == undefined) return;

	draw_set_alpha(0.84);
	draw_set_color(c_black);
	draw_rectangle(0, 0, 1280, 720, false);
	draw_set_alpha(1.0);

	var _mr = ui_get_reveal_modal_rect();
	var _mx = _mr.x, _my = _mr.y, _mw = _mr.w, _mh = _mr.h;
	var _mcx = _mx + _mw * 0.5;

	ui_draw_chamfer_box(_mx, _my, _mw, _mh, 10, ui_col_surf(), 0.98, ui_col_brd_hi(), 1.0);
	ui_draw_gradient_bar(_mx + 10, _my, _mw - 20, 2, ui_col_cyan(), ui_col_magenta(), ui_col_cyan(), 0.9);

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_center);
	draw_set_valign(fa_top);
	if (_st.phase == PHASE_GAME_OVER && reveal_finale_done) {
		draw_set_color(ui_col_mint());
		ui_text(_mcx, _my + 18, "KONIEC MECZU  //  WYGRYWA " + string_upper(team_get_name(_st.winner_team)));
	} else {
		draw_set_color(ui_col_crimson());
		ui_text(_mcx, _my + 18, _rev.reason);
	}

	var _rev_eff_lim = variable_struct_exists(_rev, "effective_limit") ? _rev.effective_limit : _rev.round_limit;
	var _lim_disp = (_rev_eff_lim != _rev.round_limit) ? (string(_rev_eff_lim) + " (baza " + string(_rev.round_limit) + ")") : string(_rev.round_limit);
	draw_set_font(ui_font_lg);
	draw_set_color(ui_col_txt());
	ui_text_sc(_mcx, _my + 58, "BANK: " + string(_rev.final_bank) + "   |   LIMIT: " + _lim_disp + "   |   WINNY: " + _rev.culprit_nick, reveal_bank_pop, reveal_bank_pop, 0);

	if (reveal_finale_done) {
		draw_set_font(ui_font_md);
		draw_set_color(ui_col_magenta());
		var _stk_p = variable_struct_exists(_rev, "stake_pen") ? _rev.stake_pen : 0;
		var _dmg_line = team_get_name(_rev.losing_team) + " traci -" + string(_rev.total_dmg) + " HP  (Baza: " + string(_rev.base_dmg) + " + Mod: " + string(_rev.mod_pen) + ((_stk_p > 0) ? (" + Stawka: " + string(_stk_p)) : "") + ")";
		ui_text(_mcx, _my + 92, _dmg_line);
	} else {
		draw_set_font(ui_font_md);
		draw_set_color(ui_col_txt_sec());
		ui_text(_mcx, _my + 92, "Podsumowanie rundy...");
	}

	// Reveal cards (always face-up in Classic 2v2)
	var _plays = _rev.plays;
	var _pn = array_length(_plays);
	var _max_rev = 36;
	var _start_rev = max(0, _pn - _max_rev);
	var _vis_pn = _pn - _start_rev;
	var _compact_rev = (_vis_pn > 18);
	var _cw = _compact_rev ? 68 : 84;
	var _ch = _compact_rev ? 96 : 118;

	for (var _k = 0; _k < _vis_pn; _k++) {
		var _i = _start_rev + _k;
		var _rpos = anim_get_reveal_card_center(_k, _vis_pn);
		var _rp = _plays[_i];
		var _hov = !ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _rpos.cx - _cw * 0.5, _rpos.cy - _ch * 0.5, _rpos.cx + _cw * 0.5, _rpos.cy + _ch * 0.5);
		var _rw_rp = (_rp.card.card_type == CARD_SURGE && variable_struct_exists(_rp, "rolled_weight")) ? _rp.rolled_weight : undefined;
		var _sup_rp = variable_struct_exists(_rp, "suppressed") ? _rp.suppressed : false;
		draw_card_face_ex(_rpos.cx, _rpos.cy, _cw, _ch, _rp.card, _st.mod_id, false, _hov, _rp.undone, 1.0, 1.0, 0, 1.0, _rw_rp, false, _sup_rp, false);
		if (_hov) {
			ui_tooltip_anchor_mode = 0;
			ui_tooltip_text = card_get_tooltip(_rp.card, _st.mod_id, _rw_rp);
			ui_tooltip_x = ui_mx;
			ui_tooltip_y = ui_my;
		}

		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_top);
		draw_set_color(ui_col_txt_sec());
		var _max_rlbl_w = _compact_rev ? 72 : 96;
		var _rlbl = "#" + string(_i + 1) + " " + _rp.nick;
		ui_text(_rpos.cx, _rpos.cy + _ch * 0.5 + 6, ui_clip_text(_rlbl, _max_rlbl_w));
	}

	if (reveal_finale_done) {
		if (_st.phase == PHASE_REVEAL) {
			var _ready_cnt = 0;
			for (var _s = 0; _s < 4; _s++) {
				if (_st.players[_s].ready_next) _ready_cnt++;
			}
			var _am_ready = _st.players[_st.your_seat].ready_next;
			var _rlbl_btn = _am_ready ? ("GOTOWY (" + string(_ready_cnt) + "/4)") : ("NASTEPNA RUNDA (" + string(_ready_cnt) + "/4)");
			ui_draw_button("rev_ready", _mx + 260, _my + _mh - 62, 460, 44, _rlbl_btn, !_am_ready, make_color_rgb(12, 38, 30), ui_col_mint());
			if (_st.your_seat == _st.host_seat) {
				ui_draw_button("rev_force", _mx + 740, _my + _mh - 62, 240, 44, "WYMUS START (HOST)", true, make_color_rgb(28, 15, 34), ui_col_magenta());
			}
		} else {
			if (variable_struct_exists(_st, "match_stats") && _st.match_stats != undefined) {
				var _ms = _st.match_stats;
				var _top_bust_n = "-";
				var _top_bust_c = 0;
				for (var _si = 0; _si < 4; _si++) {
					if (_ms.busts_by_seat[_si] > _top_bust_c) {
						_top_bust_c = _ms.busts_by_seat[_si];
						_top_bust_n = _st.players[_si].nick + " (" + string(_top_bust_c) + ")";
					}
				}
				var _tiles = [
					["RUNDY", string(_ms.rounds_played), ui_col_cyan()],
					["OBRAZENIA A / B", string(_ms.team_dmg_dealt[0]) + " / " + string(_ms.team_dmg_dealt[1]) + " HP", ui_col_crimson()],
					["NAJW. WYBUCHY", _top_bust_n, ui_col_magenta()],
					[(_ms.max_stake_won > 0) ? "MAX STAWKA" : "TRYB", (_ms.max_stake_won > 0) ? ("+" + string(_ms.max_stake_won) + " HP") : "CLASSIC 2v2", (_ms.max_stake_won > 0) ? ui_col_mint() : ui_col_cyan()]
				];
				var _tcnt = array_length(_tiles);
				var _tgap = 12;
				var _tw_t = floor((_mw - 48 - (_tcnt - 1) * _tgap) / _tcnt);
				var _ty_t = _my + _mh - 122;
				for (var _ti = 0; _ti < _tcnt; _ti++) {
					var _tx_t = _mx + 24 + _ti * (_tw_t + _tgap);
					ui_draw_chamfer_box(_tx_t, _ty_t, _tw_t, 48, 5, ui_col_elev(), 0.96, ui_col_brd(), 0.9);
					draw_set_font(ui_font_xs);
					draw_set_halign(fa_left);
					draw_set_valign(fa_top);
					draw_set_color(ui_col_txt_sec());
					ui_text(_tx_t + 12, _ty_t + 7, _tiles[_ti][0]);
					draw_set_font(ui_font_lg);
					draw_set_color(_tiles[_ti][2]);
					var _tv = _tiles[_ti][1];
					var _vsc = min(1.0, (_tw_t - 24) / max(1, ui_str_w(_tv)));
					ui_text_sc(_tx_t + 12, _ty_t + 22, _tv, _vsc, _vsc, 0);
				}
			}

			var _rm_ready_cnt = 0;
			for (var _rs = 0; _rs < 4; _rs++) {
				if (_st.players[_rs].ready_next) _rm_ready_cnt++;
			}
			var _am_rm_ready = _st.players[_st.your_seat].ready_next;
			var _rm_lbl = _am_rm_ready ? ("GOTOWY (" + string(_rm_ready_cnt) + "/4)") : ("REWANZ (" + string(_rm_ready_cnt) + "/4)");
			ui_draw_button("go_rematch", _mx + 24, _my + _mh - 62, 300, 44, _rm_lbl, !_am_rm_ready, make_color_rgb(12, 38, 30), ui_col_mint());
			if (_st.your_seat == _st.host_seat) {
				ui_draw_button("go_force_rematch", _mx + 338, _my + _mh - 62, 240, 44, "REWANZ TERAZ (HOST)", true, make_color_rgb(28, 15, 34), ui_col_magenta());
				ui_draw_button("go_lobby", _mx + 592, _my + _mh - 62, 200, 44, "LOBBY (HOST)", true, make_color_rgb(12, 32, 46), ui_col_cyan());
			}
			ui_draw_button("go_menu", _mx + 806, _my + _mh - 62, 190, 44, "MENU", true, make_color_rgb(36, 11, 19), ui_col_crimson());
		}
	}
}

function ui_draw_pause_overlay(_st) {
	draw_set_alpha(0.84);
	draw_set_color(c_black);
	draw_rectangle(0, 0, 1280, 720, false);
	draw_set_alpha(1.0);

	var _px = 310, _py = 220, _pw = 660, _ph = 256;
	ui_draw_chamfer_box(_px, _py, _pw, _ph, 10, ui_col_surf(), 0.98, ui_col_crimson(), 0.95);

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_center);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_crimson());
	ui_text(640, _py + 28, "MECZ WSTRZYMANY");

	draw_set_font(ui_font_md);
	draw_set_color(ui_col_txt());
	ui_text_ext(640, _py + 88, _st.pause_reason, 22, 600);

	if (_st.your_seat == _st.host_seat) {
		ui_draw_button("pause_lobby", 465, _py + 180, 350, 46, "PRZERWIJ I WROC DO LOBBY", true, make_color_rgb(36, 11, 19), ui_col_crimson());
	}
}

// ============================================================
// COLLAPSIBLE SIDE PANELS (History [L] left, Deck Tracker [Tab] right)
// ============================================================
function ui_draw_action_history(_st) {
	if (!ui_history_open) return;

	var _hx = 20, _hy = 322, _hw = 206, _hh = 256;
	ui_draw_chamfer_box(_hx, _hy, _hw, _hh, 8, ui_col_surf(), 0.95, ui_col_brd_hi(), 0.92);
	ui_draw_gradient_bar(_hx + 8, _hy, _hw - 16, 2, ui_col_cyan(), ui_col_magenta(), ui_col_cyan(), 0.7);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_cyan());
	ui_text(_hx + 12, _hy + 12, "HISTORIA AKCJI");

	var _hist = (variable_struct_exists(_st, "log_history") && is_array(_st.log_history)) ? _st.log_history : [_st.log_msg];
	var _y = _hy + 34;
	var _hlen = array_length(_hist);
	draw_set_font(ui_font_sm);
	draw_set_halign(fa_left);
	for (var _i = _hlen - 1; _i >= 0; _i--) {
		var _txt = string(_hist[_i]);
		var _is_latest = (_i == _hlen - 1);
		draw_set_color(_is_latest ? ui_col_txt() : ui_col_txt_sec());
		ui_text_ext(_hx + 12, _y, (_is_latest ? "> " : "- ") + _txt, 14, _hw - 24);
		_y += ui_str_h_ext((_is_latest ? "> " : "- ") + _txt, 14, _hw - 24) + 8;
		if (_y > _hy + _hh - 18) break;
	}
}

function ui_draw_deck_tracker(_st) {
	if (!ui_deck_tracker_open || ui_tracker_cache == undefined) return;
	var _tc = ui_tracker_cache;
	var _tx = 1054, _ty = 322, _tw = 206, _th = 268;
	ui_draw_chamfer_box(_tx, _ty, _tw, _th, 8, ui_col_surf(), 0.95, ui_col_cyan(), 0.80);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_cyan());
	ui_text(_tx + 12, _ty + 10, "NIEZNANE: " + string(_tc.total_unknown));

	draw_set_halign(fa_left);
	draw_set_color(ui_col_txt_sec());
	ui_text(_tx + 12, _ty + 32, "BAZOWE (0-4)");
	for (var _v = 0; _v <= 4; _v++) {
		var _rem = _tc.norm_rem[_v];
		draw_set_font(ui_font_sm);
		draw_set_color(_rem > 0 ? ui_col_txt() : ui_col_txt_muted());
		ui_text(_tx + 12 + _v * 38, _ty + 48, string(_v) + ":" + string(_rem));
	}

	draw_set_font(ui_font_xs);
	draw_set_color(ui_col_magenta());
	ui_text(_tx + 12, _ty + 74, "SPECJALNE (7)");
	for (var _s = 0; _s < array_length(_tc.spec_types); _s++) {
		var _ct = _tc.spec_types[_s];
		var _srem = _tc.spec_rem[_s];
		var _stot = _tc.spec_totals[_s];
		var _ry = _ty + 92 + _s * 20;
		draw_set_font(ui_font_sm);
		draw_set_color(_srem > 0 ? card_get_accent_color(_ct) : ui_col_txt_muted());
		ui_text(_tx + 12, _ry, ui_clip_text(card_get_title(_ct), _tw - 56));
		draw_set_halign(fa_right);
		ui_text(_tx + _tw - 12, _ry, string(_srem) + "/" + string(_stot));
		draw_set_halign(fa_left);
	}

	var _disc_cnt = variable_struct_exists(_st, "discard_pile_count") ? _st.discard_pile_count : 0;
	var _reshuf = variable_struct_exists(_st, "deck_reshuffle_count") ? _st.deck_reshuffle_count : 0;
	draw_set_color(ui_col_brd());
	draw_line(_tx + 12, _ty + 236, _tx + _tw - 12, _ty + 236);
	draw_set_font(ui_font_xs);
	draw_set_color(ui_col_txt_sec());
	ui_text(_tx + 12, _ty + 244, "ODRZUCONE: " + string(_disc_cnt) + "  |  #" + string(_reshuf + 1));
}

// ============================================================
// 2-TAB HELP OVERLAY [H] (7 active specials + Zero, Classic 2v2 rules)
// ============================================================
function ui_draw_help_overlay() {
	draw_set_alpha(0.84);
	draw_set_color(c_black);
	draw_rectangle(0, 0, 1280, 720, false);
	draw_set_alpha(1.0);

	var _px = 180, _py = 96, _pw = 920, _ph = 528;
	ui_draw_chamfer_box(_px, _py, _pw, _ph, 10, ui_col_surf(), 0.98, ui_col_brd_hi(), 1.0);
	ui_draw_gradient_bar(_px + 10, _py, _pw - 20, 2, ui_col_cyan(), ui_col_magenta(), ui_col_cyan(), 0.9);

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt());
	ui_text(_px + 28, _py + 20, "SCIAGA ZASAD  //  CLASSIC 2v2");

	var _t0 = (ui_help_tab == 0);
	var _t1 = (ui_help_tab == 1);
	ui_draw_button("help_tab_0", _px + 28, _py + 62, 260, 36, "KARTY SPECJALNE (7 + ZERO)", true, _t0 ? make_color_rgb(12, 32, 46) : ui_col_elev(), _t0 ? ui_col_cyan() : ui_col_brd());
	ui_draw_button("help_tab_1", _px + 300, _py + 62, 240, 36, "ZASADY I SKROTY", true, _t1 ? make_color_rgb(28, 15, 34) : ui_col_elev(), _t1 ? ui_col_magenta() : ui_col_brd());

	if (ui_help_tab == 0) {
		var _specs = [
			["Zero (+2 Limit)", "Dodaje 0 pkt i podnosi limit rundy o +2.", CARD_NORMAL],
			["Ciezka +5",       "Jesli po bazie <= limit, dodaje do +5 (soft-cap).", CARD_HEAVY],
			["Mnoznik x2",      "Podwaja wartosc punktowa kolejnej karty.", CARD_MULTIPLIER],
			["Redukcja -1",     "Zmniejsza bank o 1 (Zwarcie: znak na +).", CARD_REDUCE],
			["Cofniecie",       "Usuwa poprzednia aktywna karte ze stosu.", CARD_UNDO],
			["Pol-Reset",       "Dzieli bank na pol (floor/2) i dodaje wage.", CARD_RESET],
			["Przymus x2",      "Nastepny gra 2 karty z rzedu (odbijalne).", CARD_SKIP],
			["NULL (0)",        "Neutralna karta 0 pkt (nie zmienia limitu).", CARD_NULL]
		];
		for (var _i = 0; _i < array_length(_specs); _i++) {
			var _col_i = _i div 4;
			var _row_i = _i mod 4;
			var _cx_c = _px + 28 + _col_i * 440;
			var _cy_c = _py + 124 + _row_i * 78;
			var _cw_c = 424, _ch_c = 64;
			var _acc_c = (_i == 0) ? ui_col_mint() : card_get_accent_color(_specs[_i][2]);
			ui_draw_chamfer_box(_cx_c, _cy_c, _cw_c, _ch_c, 6, ui_col_elev(), 0.94, ui_col_brd(), 0.9);
			draw_set_color(_acc_c);
			draw_rectangle(_cx_c + 8, _cy_c + 12, _cx_c + 11, _cy_c + _ch_c - 12, false);
			draw_set_font(ui_font_md);
			draw_set_halign(fa_left);
			draw_set_valign(fa_top);
			draw_set_color(_acc_c);
			ui_text(_cx_c + 22, _cy_c + 12, _specs[_i][0]);
			draw_set_font(ui_font_sm);
			draw_set_color(ui_col_txt_sec());
			ui_text(_cx_c + 22, _cy_c + 34, _specs[_i][1]);
		}
	} else {
		ui_draw_chamfer_box(_px + 28, _py + 124, 424, 304, 8, ui_col_elev(), 0.94, ui_col_brd(), 0.9);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_left);
		draw_set_valign(fa_top);
		draw_set_color(ui_col_crimson());
		ui_text(_px + 48, _py + 144, "ZASADY CLASSIC 2v2");
		draw_set_font(ui_font_sm);
		draw_set_color(ui_col_txt());
		ui_text_ext(_px + 48, _py + 172,
			"- Obrazenia: min(4, nadmiar) HP\n\n" +
			"- Przeciazenie: +1 HP gdy baza >= 2 HP\n\n" +
			"- Stawka HP: +1..+8 HP (cap: min HP obu druzyn)\n\n" +
			"- Nagroda za licytacje: Limit (8-20) i Starter\n\n" +
			"- Talia 66 kart trwa miedzy rundami\n\n" +
			"- Timery tury: Wylaczony / 5s / 10s",
			18, 384);

		ui_draw_chamfer_box(_px + 468, _py + 124, 424, 304, 8, ui_col_elev(), 0.94, ui_col_brd(), 0.9);
		draw_set_font(ui_font_xs);
		draw_set_color(ui_col_mint());
		ui_text(_px + 488, _py + 144, "SKROTY KLAWISZOWE");
		draw_set_font(ui_font_sm);
		draw_set_color(ui_col_txt());
		ui_text_ext(_px + 488, _py + 172,
			"- 1-6: zagraj karte\n\n" +
			"- Spacja: Gotowy (Runda / Rewanz)\n\n" +
			"- Tab: Deck Tracker (pula nieznanych kart)\n\n" +
			"- L: pokaz / ukryj Historie akcji\n\n" +
			"- H: otworz / zamknij te sciage\n\n" +
			"- M / N: wycisz / nastepny utwor\n\n" +
			"- F11 / ESC: Fullscreen / Pauza",
			18, 384);
	}

	ui_draw_button("help_close", _px + _pw - 248, _py + _ph - 58, 220, 40, "ZAMKNIJ", true, make_color_rgb(12, 32, 46), ui_col_cyan());
}

// ============================================================
// MAIN TABLE & DISPATCH
// ============================================================
function ui_draw_table(_st) {
	draw_set_color(ui_col_oled());
	draw_rectangle(0, 0, 1280, 720, false);

	ui_draw_ambient_glow(440, 320, 280, ui_col_cyan(), 0.075);
	ui_draw_ambient_glow(860, 340, 280, ui_col_magenta(), 0.065);

	ui_draw_top_hud(_st);

	var _s_bottom = _st.your_seat;
	var _s_left   = (_s_bottom + 1) mod 4;
	var _s_top    = (_s_bottom + 2) mod 4;
	var _s_right  = (_s_bottom + 3) mod 4;

	var _next_s   = ui_get_next_turn_seat(_st);
	var _sr_top   = ui_get_seat_panel_rect(2);
	var _sr_left  = ui_get_seat_panel_rect(1);
	var _sr_right = ui_get_seat_panel_rect(3);

	ui_draw_seat_panel(_st, _s_top,   _sr_top.x,   _sr_top.y,   _sr_top.w,   _sr_top.h,   _s_top == _next_s);
	ui_draw_seat_panel(_st, _s_left,  _sr_left.x,  _sr_left.y,  _sr_left.w,  _sr_left.h,  _s_left == _next_s);
	ui_draw_seat_panel(_st, _s_right, _sr_right.x, _sr_right.y, _sr_right.w, _sr_right.h, _s_right == _next_s);

	ui_draw_table_arena(_st);
	ui_draw_action_bar(_st);
	ui_draw_hand(_st);
	ui_draw_action_history(_st);
	ui_draw_deck_tracker(_st);

	if (_st.phase == PHASE_REVEAL || _st.phase == PHASE_GAME_OVER) {
		ui_clear_interactive_rects();
		ui_draw_reveal_or_gameover(_st);
	}
	if (_st.match_paused) {
		ui_clear_interactive_rects();
		ui_draw_pause_overlay(_st);
	}
}

function ui_draw_esc_menu() {
	ui_draw_settings_modal(true);
}

function ui_draw_all() {
	ui_clear_interactive_rects();
	ui_tooltip_text = "";
	ui_tooltip_anchor_mode = 0;
	ui_tooltip_fixed_title = "";

	var _tdim = ui_get_target_render_dims();
	var _tw = max(1, _tdim.w);
	var _th = max(1, _tdim.h);
	if (!surface_exists(ui_render_surf) || ui_render_surf_w != _tw || ui_render_surf_h != _th) {
		if (surface_exists(ui_render_surf)) surface_free(ui_render_surf);
		ui_render_surf = surface_create(_tw, _th);
		ui_render_surf_w = _tw;
		ui_render_surf_h = _th;
		ui_load_fonts(_tw / 1280.0);
	}

	var _prev_view = matrix_get(matrix_view);
	surface_set_target(ui_render_surf);
	draw_clear_alpha(c_black, 1.0);
	matrix_set(matrix_view, matrix_build(-_tw * 0.5, -_th * 0.5, 0, 0, 0, 0, _tw / 1280.0, _th / 720.0, 1));
	gui_apply_base_matrix();

	var _show_esc = (is_connected && client_state != undefined && esc_menu_open);
	var _show_help = (is_connected && client_state != undefined && ui_help_open && !_show_esc);
	ui_input_blocked = (_show_esc || _show_help);

	if (!is_connected || client_state == undefined) {
		esc_menu_open = false;
		ui_help_open = false;
		ui_input_blocked = false;
		ui_draw_menu();
	} else if (client_state.phase == PHASE_LOBBY) {
		ui_draw_lobby(client_state);
	} else {
		ui_draw_table(client_state);
	}

	part_system_drawit(ps_gui_over);
	anim_draw_screen_overlays();

	if (_show_help) {
		ui_clear_interactive_rects();
		ui_tooltip_text = "";
		ui_input_blocked = false;
		ui_draw_help_overlay();
	} else if (_show_esc) {
		ui_clear_interactive_rects();
		ui_tooltip_text = "";
		ui_input_blocked = false;
		ui_draw_esc_menu();
	}

	ui_draw_tooltip();
	matrix_set(matrix_world, matrix_build_identity());
	matrix_set(matrix_view, _prev_view);
	surface_reset_target();

	var _prev_tf = gpu_get_texfilter();
	var _exact_1to1 = (_tw == window_get_width() && _th == window_get_height());
	gpu_set_texfilter(!_exact_1to1);
	draw_surface_stretched(ui_render_surf, 0, 0, 1280, 720);
	gpu_set_texfilter(_prev_tf);
}
