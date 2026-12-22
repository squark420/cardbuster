/// @description OLED Cyber-Noir UI (1280x720 Figma-aligned), custom TTF fonts, chamfered primitives, modals, input, and tooltips

// ============================================================
// PALETTE (OLED Cyber-Noir — matching Figma)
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
	ui_focus_field = ""; // "nick", "ip", "port"
	ui_selected_uids = [];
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
	ui_hovered_btn_prev = "";
	ui_hovered_btn_curr = "";
	ui_input_blocked = false;
	ui_deck_tracker_open = false;
	ui_mc_cache = undefined;
	ui_tracker_cache = undefined;
	ui_hand_strength_cache = undefined;
	ui_hover_bust_cache = undefined;
	ui_hover_bust_uid = -1;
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
	// Top-left
	draw_line_width(_x, _y, _x + _len, _y, 1.5);
	draw_line_width(_x, _y, _x, _y + _len, 1.5);
	// Bottom-right
	draw_line_width(_x + _w - _len, _y + _h, _x + _w, _y + _h, 1.5);
	draw_line_width(_x + _w, _y + _h - _len, _x + _w, _y + _h, 1.5);

	draw_set_color(_col_b);
	// Top-right
	draw_line_width(_x + _w - _len, _y, _x + _w, _y, 1.5);
	draw_line_width(_x + _w, _y, _x + _w, _y + _len, 1.5);
	// Bottom-left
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
			// Distinct clock icon
			draw_set_color(_col_a);
			draw_circle(_cx, _cy, 6, true);
			draw_set_color(_col_b);
			draw_line_width(_cx, _cy - 3.5, _cx, _cy, 1.4);
			draw_line_width(_cx, _cy, _cx + 2.8, _cy + 1.8, 1.4);
			break;
		case "deck":
			// Layered cards icon
			draw_set_color(_col_b);
			draw_line_width(_cx - 2.5, _cy - 6, _cx + 5.5, _cy - 6, 1.2);
			draw_line_width(_cx + 5.5, _cy - 6, _cx + 5.5, _cy + 3, 1.2);
			draw_set_color(_col_a);
			draw_roundrect_ext(_cx - 5.5, _cy - 4, _cx + 3, _cy + 6, 1.5, 1.5, true);
			break;
		case "menu":
			// Distinct sliders icon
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
// INTERACTIVE WIDGETS
// ============================================================
function ui_draw_button(_x, _y, _w, _h, _label, _enabled, _bg_col, _border_col) {
	var _mx = device_mouse_x_to_gui(0);
	var _my = device_mouse_y_to_gui(0);
	var _hov = !ui_input_blocked && _enabled && ui_point_in_rect(_mx, _my, _x, _y, _x + _w, _y + _h);
	var _clicked = _hov && mouse_check_button_pressed(mb_left);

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

	if (_hov) ui_hovered_btn_curr = string(_x) + "_" + string(_y) + "_" + string(_label);
	if (_clicked) sfx_click_ui();
	return _clicked;
}

function ui_draw_button_fit(_x, _y, _w, _h, _label, _enabled, _bg_col, _border_col, _font = ui_font_sm) {
	var _mx = device_mouse_x_to_gui(0);
	var _my = device_mouse_y_to_gui(0);
	var _hov = !ui_input_blocked && _enabled && ui_point_in_rect(_mx, _my, _x, _y, _x + _w, _y + _h);
	var _clicked = _hov && mouse_check_button_pressed(mb_left);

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

	if (_hov) ui_hovered_btn_curr = string(_x) + "_" + string(_y) + "_" + string(_label);
	if (_clicked) sfx_click_ui();
	return _clicked;
}

function ui_draw_menu_btn(_x, _y, _w, _h, _label, _bg_col, _brd_col, _accent_col, _txt_col) {
	var _mx = device_mouse_x_to_gui(0);
	var _my = device_mouse_y_to_gui(0);
	var _hov = !ui_input_blocked && ui_point_in_rect(_mx, _my, _x, _y, _x + _w, _y + _h);
	var _clicked = _hov && mouse_check_button_pressed(mb_left);

	var _fill = _hov ? merge_color(_bg_col, _accent_col, 0.18) : _bg_col;
	var _brd  = _hov ? _accent_col : _brd_col;
	var _off  = _hov ? 4 : 0;

	if (_hov) {
		ui_draw_chamfer_fill(_x - 3, _y - 3, _x + _w + 3, _y + _h + 3, 9, _accent_col, 0.12);
	}
	ui_draw_chamfer_box(_x, _y, _w, _h, 8, _fill, 0.94, _brd, _hov ? 1.0 : 0.90);

	// Left accent bar
	draw_set_color(_accent_col);
	draw_rectangle(_x + 12, _y + 12, _x + 15, _y + _h - 12, false);

	// Label
	draw_set_font(ui_font_lg);
	draw_set_halign(fa_left);
	draw_set_valign(fa_middle);
	draw_set_color(_hov ? ui_col_txt() : _txt_col);
	ui_text(_x + 28 + _off, _y + _h * 0.5, _label);

	// Right chevron
	ui_draw_vector_icon("chevron", _x + _w - 26 + (_hov ? 3 : 0), _y + _h * 0.5, _accent_col, _accent_col);

	if (_hov) ui_hovered_btn_curr = "menu_" + string(_x) + "_" + string(_y) + "_" + string(_label);
	if (_clicked) sfx_click_ui();
	return _clicked;
}

function ui_draw_hud_icon_btn(_x, _y, _sz, _icon_kind, _active, _accent_col, _icon_b_col, _tooltip_txt) {
	var _mx = device_mouse_x_to_gui(0);
	var _my = device_mouse_y_to_gui(0);
	var _hov = !ui_input_blocked && ui_point_in_rect(_mx, _my, _x, _y, _x + _sz, _y + _sz);
	var _clicked = _hov && mouse_check_button_pressed(mb_left);

	var _fill = _active ? merge_color(ui_col_elev(), _accent_col, 0.22) : (_hov ? ui_col_elev2() : ui_col_elev());
	var _brd  = _active ? _accent_col : (_hov ? ui_col_cyan() : ui_col_brd_hi());
	ui_draw_chamfer_box(_x, _y, _sz, _sz, 5, _fill, 0.95, _brd, _active ? 1.0 : 0.90);

	var _ia = (_active || _hov) ? ui_col_txt() : ui_col_txt_sec();
	ui_draw_vector_icon(_icon_kind, _x + _sz * 0.5, _y + _sz * 0.5, _ia, _icon_b_col);

	if (_hov && _tooltip_txt != "") {
		ui_tooltip_anchor_mode = 0;
		ui_tooltip_text = _tooltip_txt;
		ui_tooltip_x = _mx;
		ui_tooltip_y = _my + 36;
	}
	if (_clicked) sfx_click_ui();
	return _clicked;
}

function ui_draw_text_input(_field_id, _x, _y, _w, _h, _value, _label) {
	var _mx = device_mouse_x_to_gui(0);
	var _my = device_mouse_y_to_gui(0);
	var _active = (ui_focus_field == _field_id);

	if (!ui_input_blocked && !ui_music_dragging && !ui_volume_dragging && mouse_check_button_pressed(mb_left) && ui_point_in_rect(_mx, _my, _x, _y, _x + _w, _y + _h)) {
		ui_focus_field = _field_id;
		keyboard_string = "";
		_active = true;
	}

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

function ui_process_text_typing() {
	if (ui_focus_field == "") return;

	if (keyboard_check(vk_control) && keyboard_check_pressed(ord("V"))) {
		if (clipboard_has_text()) {
			var _clip = string_trim(clipboard_get_text());
			if (ui_focus_field == "nick") local_nick = string_copy(local_nick + _clip, 1, 16);
			if (ui_focus_field == "ip")   connect_ip = string_copy(_clip, 1, 40);
			if (ui_focus_field == "port") connect_port_str = string_digits(_clip);
			keyboard_string = "";
		}
		return;
	}

	var _cur = "";
	if (ui_focus_field == "nick") _cur = local_nick;
	else if (ui_focus_field == "ip") _cur = connect_ip;
	else if (ui_focus_field == "port") _cur = connect_port_str;

	if (keyboard_check(vk_backspace)) {
		var _do_bs = false;
		if (keyboard_check_pressed(vk_backspace)) {
			_do_bs = true;
			ui_bs_hold_frames = 0;
		} else {
			ui_bs_hold_frames++;
			if (ui_bs_hold_frames >= 18 && ((ui_bs_hold_frames - 18) mod 3 == 0)) _do_bs = true;
		}
		if (_do_bs && string_length(_cur) > 0) _cur = string_delete(_cur, string_length(_cur), 1);
		keyboard_string = "";
	} else {
		ui_bs_hold_frames = 0;
		if (keyboard_string != "") {
			for (var _i = 1; _i <= string_length(keyboard_string); _i++) {
				var _ch = string_char_at(keyboard_string, _i);
				var _code = ord(_ch);
				if (_code >= 32 && _code <= 383) {
					if (ui_focus_field == "port") {
						if (_code >= 48 && _code <= 57 && string_length(_cur) < 5) _cur += _ch;
					} else if (ui_focus_field == "ip") {
						if (string_length(_cur) < 40) _cur += _ch;
					} else if (ui_focus_field == "nick") {
						if (string_length(_cur) < 16) _cur += _ch;
					}
				}
			}
			keyboard_string = "";
		}
	}

	if (ui_focus_field == "nick") local_nick = _cur;
	else if (ui_focus_field == "ip") connect_ip = _cur;
	else if (ui_focus_field == "port") connect_port_str = _cur;
}

function ui_toggle_uid_selection(_uid, _max_sel) {
	for (var _i = 0; _i < array_length(ui_selected_uids); _i++) {
		if (ui_selected_uids[_i] == _uid) {
			array_delete(ui_selected_uids, _i, 1);
			return;
		}
	}
	if (_max_sel <= 0 || array_length(ui_selected_uids) < _max_sel) {
		array_push(ui_selected_uids, _uid);
	}
}

function ui_uid_is_selected(_uid) {
	for (var _i = 0; _i < array_length(ui_selected_uids); _i++) {
		if (ui_selected_uids[_i] == _uid) return true;
	}
	return false;
}

function ui_update_window_caption() {
	var _cap = "Karcianka 2v2";
	if (is_connected && client_state != undefined) {
		var _st = client_state;
		var _tname = (_st.your_seat >= 0) ? team_get_name(seat_get_team(_st.your_seat)) : "";
		_cap += " | " + local_nick + " [" + _tname + "]";
		if (_st.phase == PHASE_PLAY || _st.phase == PHASE_BIDDING || _st.phase == PHASE_SEMI_TRADE || _st.phase == PHASE_SET_LIMIT) {
			if (_st.active_seat == _st.your_seat && !_st.match_paused) {
				_cap += " -- [TWOJA KOLEJ]";
			}
		}
	}
	window_set_caption(_cap);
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
	var _mx = device_mouse_x_to_gui(0);
	var _my = device_mouse_y_to_gui(0);
	var _sh = 6;

	// 1. Music Volume
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_bottom);
	draw_set_color(ui_col_txt_sec());
	ui_text(_sx, _sy - 7, "MUZYKA");
	draw_set_halign(fa_right);
	draw_set_color(ui_col_txt());
	ui_text(_sx + _sw, _sy - 7, string(round(music_volume * 100)) + "%");

	if (!ui_input_blocked && mouse_check_button_pressed(mb_left) && ui_point_in_rect(_mx, _my, _sx - 8, _sy - 10, _sx + _sw + 8, _sy + _sh + 10)) {
		ui_music_dragging = true;
	}
	if (ui_music_dragging) {
		if (mouse_check_button(mb_left)) audio_set_music_volume(clamp((_mx - _sx) / _sw, 0, 1), false);
		else {
			ui_music_dragging = false;
			audio_save_settings();
		}
	}
	draw_set_color(make_color_rgb(20, 26, 38));
	draw_rectangle(_sx, _sy, _sx + _sw, _sy + _sh, false);
	draw_set_color(ui_col_magenta());
	draw_rectangle(_sx, _sy, _sx + _sw * music_volume, _sy + _sh, false);
	var _mkx = _sx + _sw * music_volume;
	ui_draw_chamfer_box(_mkx - 5, _sy + _sh * 0.5 - 8, 10, 16, 2, ui_music_dragging ? ui_col_txt() : make_color_rgb(240, 200, 235), 1.0, ui_col_magenta(), 1.0);

	// 2. SFX Volume
	var _sfy = _sy + _gap_y;
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_bottom);
	draw_set_color(ui_col_txt_sec());
	ui_text(_sx, _sfy - 7, "SFX");
	draw_set_halign(fa_right);
	draw_set_color(ui_col_txt());
	ui_text(_sx + _sw, _sfy - 7, string(round(sfx_volume * 100)) + "%");

	if (!ui_input_blocked && mouse_check_button_pressed(mb_left) && ui_point_in_rect(_mx, _my, _sx - 8, _sfy - 10, _sx + _sw + 8, _sfy + _sh + 10)) {
		ui_volume_dragging = true;
	}
	if (ui_volume_dragging) {
		if (mouse_check_button(mb_left)) audio_set_sfx_volume(clamp((_mx - _sx) / _sw, 0, 1), false);
		else {
			ui_volume_dragging = false;
			audio_save_settings();
			sfx_click_ui();
		}
	}
	draw_set_color(make_color_rgb(20, 26, 38));
	draw_rectangle(_sx, _sfy, _sx + _sw, _sfy + _sh, false);
	draw_set_color(ui_col_cyan());
	draw_rectangle(_sx, _sfy, _sx + _sw * sfx_volume, _sfy + _sh, false);
	var _kx = _sx + _sw * sfx_volume;
	ui_draw_chamfer_box(_kx - 5, _sfy + _sh * 0.5 - 8, 10, 16, 2, ui_volume_dragging ? ui_col_txt() : make_color_rgb(210, 240, 250), 1.0, ui_col_cyan(), 1.0);
}

// ============================================================
// SHARED SETTINGS MODAL (used by Main Menu USTAWIENIA & ESC)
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
	if (ui_draw_button(_px + 28, _py + 172, _pw - 56, 38, _mute_lbl, true,
		audio_muted ? make_color_rgb(36, 11, 19) : ui_col_elev(),
		audio_muted ? ui_col_crimson() : ui_col_brd_hi())) {
		audio_toggle_mute();
	}

	var _trk_lbl = "NASTEPNY UTWOR  |  " + audio_get_track_label();
	if (ui_draw_button_fit(_px + 28, _py + 218, _pw - 56, 38, _trk_lbl, true, make_color_rgb(26, 15, 34), ui_col_magenta(), ui_font_sm)) {
		audio_next_track();
	}

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(_px + 28, _py + 268, "EKRAN I ROZDZIELCZOSC");

	var _er0 = (display_res_preset == 0);
	var _er1 = (display_res_preset == 1);
	if (ui_draw_button_fit(_px + 28, _py + 288, 196, 36, "1920x1080", true,
		_er0 ? make_color_rgb(12, 34, 42) : ui_col_elev(), _er0 ? ui_col_mint() : ui_col_brd_hi(), ui_font_md)) {
		ui_set_resolution_preset(0);
	}
	if (ui_draw_button_fit(_px + 236, _py + 288, 196, 36, "2560x1440", true,
		_er1 ? make_color_rgb(12, 34, 42) : ui_col_elev(), _er1 ? ui_col_mint() : ui_col_brd_hi(), ui_font_md)) {
		ui_set_resolution_preset(1);
	}

	if (ui_draw_button_fit(_px + 28, _py + 332, 196, 36, "BORDERLESS", true,
		is_borderless_fs ? make_color_rgb(12, 32, 46) : ui_col_elev(), is_borderless_fs ? ui_col_cyan() : ui_col_brd_hi(), ui_font_sm)) {
		ui_set_borderless_mode(true);
	}
	if (ui_draw_button_fit(_px + 236, _py + 332, 196, 36, "OKNO", true,
		!is_borderless_fs ? make_color_rgb(12, 32, 46) : ui_col_elev(), !is_borderless_fs ? ui_col_cyan() : ui_col_brd_hi(), ui_font_sm)) {
		ui_set_borderless_mode(false);
	}

	if (_in_match) {
		if (ui_draw_button(_px + 28, _py + 392, _pw - 56, 42, "WROC DO GRY", true, make_color_rgb(12, 36, 30), ui_col_mint())) {
			esc_menu_open = false;
			ui_music_dragging = false;
			ui_volume_dragging = false;
			sfx_modal_close();
		}
		if (ui_draw_button(_px + 28, _py + 444, _pw - 56, 42, "WYJDZ DO MENU GLOWNEGO", true, make_color_rgb(30, 10, 17), ui_col_crimson())) {
			net_close_all();
			esc_menu_open = false;
			sfx_modal_close();
		}
	} else {
		if (ui_draw_button(_px + 28, _py + 378, _pw - 56, 36, "ZAMKNIJ", true, make_color_rgb(12, 32, 46), ui_col_cyan())) {
			ui_menu_modal = "";
			ui_music_dragging = false;
			ui_volume_dragging = false;
			sfx_modal_close();
		}
	}
}

// ============================================================
// MULTIPLAYER MODAL (from Main Menu)
// ============================================================
function ui_draw_multiplayer_modal() {
	ui_process_text_typing();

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

	var _port = max(1024, min(65535, real((connect_port_str == "") ? string(GAME_PORT_DEFAULT) : connect_port_str)));

	if (ui_draw_button(_px + 28, _py + 232, 254, 48, "HOSTUJ MECZ", true, make_color_rgb(12, 36, 30), ui_col_mint())) {
		ui_focus_field = "";
		if (net_start_host(_port)) ui_menu_modal = "";
	}
	if (ui_draw_button(_px + 300, _py + 232, 252, 48, "DOLACZ DO HOSTA", true, make_color_rgb(12, 32, 46), ui_col_cyan())) {
		ui_focus_field = "";
		net_start_client(connect_ip, _port);
	}

	if (status_banner != "") {
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_cyan());
		ui_text_ext(_px + _pw * 0.5, _py + 308, status_banner, 16, _pw - 64);
	}

	if (ui_draw_button(_px + 28, _py + _ph - 56, _pw - 56, 38, "WROC", true, ui_col_elev(), ui_col_brd_hi())) {
		ui_menu_modal = "";
		ui_focus_field = "";
		sfx_modal_close();
	}
}

// ============================================================
// 01 / MENU GLOWNE (Clean OLED Cyber-Noir — NO palette board!)
// ============================================================
function ui_draw_menu() {
	if (!variable_global_exists("card_sprites")) card_visuals_init();
	var _modal_open = (ui_menu_modal != "");
	ui_input_blocked = _modal_open;

	// Pure OLED black base
	draw_set_color(ui_col_oled());
	draw_rectangle(0, 0, 1280, 720, false);

	// Ambient subtle OLED glows
	ui_draw_ambient_glow(960, 260, 340, ui_col_cyan(), 0.14);
	ui_draw_ambient_glow(840, 480, 320, ui_col_magenta(), 0.12);
	ui_draw_ambient_glow(80,  260, 260, ui_col_cyan(), 0.05);

	// Minimal Cyber-Noir structural hairlines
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

	// Left Column: Brand + EXACTLY 4 Buttons
	ui_draw_gradient_bar(120, 148, 64, 3, ui_col_cyan(), ui_col_magenta(), ui_col_magenta(), 1.0);

	draw_set_font(ui_font_hero);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt());
	ui_text(120, 160, "KARCIANKA");

	draw_set_font(ui_font_lg);
	draw_set_color(ui_col_cyan());
	ui_text(122, 232, "2v2");
	draw_set_color(ui_col_magenta());
	ui_text(162, 232, "//");
	draw_set_color(ui_col_txt_sec());
	ui_text(190, 232, "BLEF I RYZYKO");

	var _bx = 120, _by = 304, _bw = 300, _bh = 52, _bgap = 14;
	if (ui_draw_menu_btn(_bx, _by + (_bh + _bgap) * 0, _bw, _bh, "GRAJ SOLO",   make_color_rgb(13, 36, 48), ui_col_cyan(),    ui_col_cyan(),    ui_col_txt())) {
		net_start_solo_bots();
	}
	if (ui_draw_menu_btn(_bx, _by + (_bh + _bgap) * 1, _bw, _bh, "MULTIPLAYER", ui_col_elev(),              ui_col_brd_hi(),  ui_col_txt_sec(), ui_col_txt())) {
		ui_menu_modal = "multiplayer";
		ui_focus_field = "";
		sfx_modal_open();
	}
	if (ui_draw_menu_btn(_bx, _by + (_bh + _bgap) * 2, _bw, _bh, "USTAWIENIA",  ui_col_elev(),              ui_col_brd_hi(),  ui_col_txt_sec(), ui_col_txt())) {
		ui_menu_modal = "settings";
		ui_focus_field = "";
		sfx_modal_open();
	}
	if (ui_draw_menu_btn(_bx, _by + (_bh + _bgap) * 3, _bw, _bh, "WYJSCIE",     make_color_rgb(24, 10, 16), ui_col_crimson(), ui_col_crimson(), make_color_rgb(242, 186, 198))) {
		game_end();
	}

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
	ui_text(120, 672, "v2.4");

	// Right Showcase: subtle corner brackets + floating 3-card fan (no weight badges)
	ui_draw_corner_brackets(624, 104, 560, 500, 24, ui_col_cyan(), ui_col_magenta(), 0.35);

	var _bob = sin(current_time * 0.0014) * 5;
	var _sw1 = sin(current_time * 0.0011 + 1.0) * 3.5;
	var _sw2 = sin(current_time * 0.0012 + 2.2) * 3.5;
	draw_card_art_only(760, 352 + _sw1, 214, 304, global.card_sprites.back,  12,  ui_col_magenta(), 1.0);
	draw_card_art_only(1048, 344 + _sw2, 214, 304, global.card_sprites.heavy, -12, ui_col_crimson(), 1.0);
	draw_card_art_only(904, 336 + _bob, 232, 329, global.card_sprites.emp,   0,   ui_col_cyan(),    1.0);

	// Modals above menu
	if (_modal_open) {
		ui_input_blocked = false;
		if (ui_menu_modal == "multiplayer") {
			ui_draw_multiplayer_modal();
		} else if (ui_menu_modal == "settings") {
			ui_draw_settings_modal(false);
		}
	}
}

// ============================================================
// LOBBY 2v2 (OLED Cyber-Noir, clean & compact)
// ============================================================
function ui_draw_lobby(_st) {
	var _mx = device_mouse_x_to_gui(0);
	var _my = device_mouse_y_to_gui(0);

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
				if (ui_draw_button_fit(_sx + _sw - 220, _ry + 28, 98, 42, "USIADZ", true, ui_col_elev(), _tcol, ui_font_sm)) {
					net_client_send_action({ kind: "SWAP_SEAT", target_seat: _s });
				}
				if (ui_draw_button_fit(_sx + _sw - 114, _ry + 28, 98, 42, "+ BOT", true, make_color_rgb(26, 15, 34), ui_col_magenta(), ui_font_sm)) {
					net_client_send_action({ kind: "ADD_BOT", target_seat: _s });
				}
			} else {
				if (ui_draw_button(_sx + _sw - 172, _ry + 28, 152, 42, "USIADZ TUTAJ", true, ui_col_elev(), _tcol)) {
					net_client_send_action({ kind: "SWAP_SEAT", target_seat: _s });
				}
			}
		} else if (_is_bot_seat && _am_host) {
			var _bst_lbl = (variable_struct_exists(_p, "bot_style") && _p.bot_style == "tactical") ? "BOT: TAC" : "BOT: SAFE";
			if (ui_draw_button_fit(_sx + _sw - 220, _ry + 28, 108, 42, _bst_lbl, true, make_color_rgb(12, 32, 46), ui_col_cyan(), ui_font_sm)) {
				net_client_send_action({ kind: "CYCLE_BOT_STYLE", target_seat: _s });
			}
			if (ui_draw_button_fit(_sx + _sw - 104, _ry + 28, 88, 42, "USUN", true, make_color_rgb(28, 10, 17), ui_col_crimson(), ui_font_sm)) {
				net_client_send_action({ kind: "REMOVE_BOT", target_seat: _s });
			}
		}
	}

	// Right: Match Settings (compact, tooltips for full descriptions)
	var _rx = 668, _ry = 122, _rw = 564, _rh = 440;
	ui_draw_chamfer_box(_rx, _ry, _rw, _rh, 10, ui_col_surf(), 0.96, ui_col_brd_hi(), 0.95);
	ui_draw_gradient_bar(_rx + 10, _ry, _rw - 20, 2, ui_col_cyan(), ui_col_magenta(), ui_col_cyan(), 0.85);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(_rx + 24, _ry + 24, "TRYB GRY");

	for (var _m = 0; _m < MODE_COUNT; _m++) {
		var _bx = _rx + 24 + _m * 264;
		var _sel = (_st.mode_id == _m);
		if (ui_draw_button_fit(_bx, _ry + 46, 252, 44, mode_get_name(_m), _am_host,
			_sel ? make_color_rgb(12, 36, 30) : ui_col_elev(), _sel ? ui_col_mint() : ui_col_brd_hi(), ui_font_md)) {
			net_client_send_action({ kind: "SET_CONFIG", mode_id: _m });
		}
		if (!ui_input_blocked && ui_point_in_rect(_mx, _my, _bx, _ry + 46, _bx + 252, _ry + 90)) {
			ui_tooltip_anchor_mode = 0;
			ui_tooltip_text = mode_get_desc(_m);
			ui_tooltip_x = _mx;
			ui_tooltip_y = _my + 26;
		}
	}
	draw_set_font(ui_font_sm);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text_ext(_rx + 24, _ry + 100, mode_get_desc(_st.mode_id), 15, _rw - 48);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(_rx + 24, _ry + 158, "WARIANT STARTU RUNDY");
	var _sv_short = ["Stawka HP (25 HP)", "Kapitan (10 HP)"];
	for (var _sv = 0; _sv < START_VAR_COUNT; _sv++) {
		var _svx = _rx + 24 + _sv * 264;
		var _svsel = (_st.start_variant == _sv);
		if (ui_draw_button_fit(_svx, _ry + 180, 252, 44, _sv_short[_sv], _am_host,
			_svsel ? make_color_rgb(12, 32, 46) : ui_col_elev(), _svsel ? ui_col_cyan() : ui_col_brd_hi(), ui_font_md)) {
			net_client_send_action({ kind: "SET_CONFIG", start_variant: _sv });
		}
		if (!ui_input_blocked && ui_point_in_rect(_mx, _my, _svx, _ry + 180, _svx + 252, _ry + 224)) {
			ui_tooltip_anchor_mode = 0;
			ui_tooltip_text = start_variant_get_desc(_sv);
			ui_tooltip_x = _mx;
			ui_tooltip_y = _my + 26;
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
	var _timers = [0, 30, 60];
	var _tlabels = ["Wylaczony", "30s", "60s"];
	for (var _ti = 0; _ti < 3; _ti++) {
		var _tx = _rx + 24 + _ti * 176;
		var _tsel = (_st.turn_timer_sec == _timers[_ti]);
		if (ui_draw_button_fit(_tx, _ry + 318, 164, 42, _tlabels[_ti], _am_host,
			_tsel ? make_color_rgb(28, 15, 34) : ui_col_elev(), _tsel ? ui_col_magenta() : ui_col_brd_hi(), ui_font_md)) {
			net_client_send_action({ kind: "SET_CONFIG", turn_timer_sec: _timers[_ti] });
		}
	}

	// Bottom bar
	if (ui_draw_button(48, 616, 220, 52, "ROZLACZ / MENU", true, make_color_rgb(28, 10, 17), ui_col_crimson())) {
		net_close_all();
		return;
	}

	if (_am_host) {
		if (_has_bots) {
			if (ui_draw_button(284, 616, 344, 52, "USUN WSZYSTKIE BOTY", true, make_color_rgb(26, 15, 34), ui_col_magenta())) {
				net_client_send_action({ kind: "TOGGLE_SOLO_BOTS" });
			}
		} else {
			if (ui_draw_button(284, 616, 344, 52, "UZUPELNIJ BOTAMI", (_connected_cnt < 4), make_color_rgb(26, 15, 34), ui_col_magenta())) {
				net_client_send_action({ kind: "TOGGLE_SOLO_BOTS" });
			}
		}
		var _can_start = (_connected_cnt == 4);
		var _start_lbl = _can_start ? "START MECZU (4/4)" : ("CZEKAM NA GRACZY (" + string(_connected_cnt) + "/4)");
		if (ui_draw_button(668, 612, 564, 56, _start_lbl, _can_start, make_color_rgb(12, 38, 30), ui_col_mint())) {
			net_client_send_action({ kind: "START_MATCH" });
		}
	} else {
		draw_set_font(ui_font_md);
		draw_set_halign(fa_right);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_txt_sec());
		ui_text(1232, 642, "Oczekiwanie na start przez Hosta (" + string(_connected_cnt) + "/4)...");
	}
}

// ============================================================
// TABLE HUD & SEAT BADGES (exact Figma 02 / Stol Gry layout)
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
	if (_st.phase == PHASE_SEMI_TRADE && _st.bid_winner >= 0) {
		if (_st.trade_stage == 0) return (_st.bid_winner + 2) mod 4;
		if (_st.trade_stage == 2) return _st.bid_winner;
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

	// Left team color bar
	draw_set_color(_tcol);
	draw_rectangle(_x + 8, _y + 8, _x + 11, _y + _h - 8, false);

	// Small status tag floating on top-right edge (ONLY when active / next / pass / forced x2)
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

	// Player Name (strictly ONLY name + mini card icon + card count!)
	draw_set_font(ui_font_lg);
	draw_set_halign(fa_left);
	draw_set_valign(fa_middle);
	draw_set_color(_p.connected ? ui_col_txt() : ui_col_crimson());
	var _nstr = _p.nick + (_p.connected ? "" : " !");
	ui_text(_x + 20, _y + _h * 0.5, ui_clip_text(_nstr, _w - 76));

	// Mini card icon + card count
	ui_draw_vector_icon("card_mini", _x + _w - 42, _y + _h * 0.5, ui_col_txt_sec(), ui_col_txt_sec());
	draw_set_font(ui_font_lg);
	draw_set_halign(fa_right);
	draw_set_valign(fa_middle);
	draw_set_color(ui_col_txt());
	ui_text(_x + _w - 14, _y + _h * 0.5, string(_p.hand_count));
}

function ui_draw_top_hud(_st) {
	var _mx = device_mouse_x_to_gui(0);
	var _my = device_mouse_y_to_gui(0);

	// Bar base (56px, #06080E)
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

	// 5 Minimalist SVG-style Vector Icon Buttons (NO text labels!)
	if (ui_draw_hud_icon_btn(282, 11, 34, audio_muted ? "audio_muted" : "audio", audio_muted, ui_col_crimson(), audio_muted ? ui_col_crimson() : ui_col_cyan(), audio_muted ? "Odcisz dzwiek" : "Wycisz dzwiek")) {
		audio_toggle_mute();
	}
	if (ui_draw_hud_icon_btn(324, 11, 34, "help", ui_help_open, ui_col_cyan(), ui_col_txt(), "Sciaga zasad")) {
		ui_help_open = !ui_help_open;
		if (ui_help_open) sfx_modal_open(); else sfx_modal_close();
	}
	if (ui_draw_hud_icon_btn(366, 11, 34, "history", ui_history_open, ui_col_cyan(), ui_col_cyan(), "Historia akcji")) {
		ui_history_open = !ui_history_open;
		if (ui_history_open) sfx_modal_open(); else sfx_modal_close();
	}

	var _deck_tip = (_st.mode_id == MODE_COUNTING) ? "Deck Tracker" : "Karty w rundzie";
	if (ui_draw_hud_icon_btn(922, 11, 34, "deck", ui_deck_tracker_open, ui_col_cyan(), ui_col_cyan(), _deck_tip)) {
		ui_deck_tracker_open = !ui_deck_tracker_open;
		if (ui_deck_tracker_open) sfx_modal_open(); else sfx_modal_close();
	}
	if (ui_draw_hud_icon_btn(964, 11, 34, "menu", esc_menu_open, ui_col_cyan(), ui_col_txt(), "Pauza i ustawienia")) {
		esc_menu_open = !esc_menu_open;
		if (esc_menu_open) sfx_modal_open(); else sfx_modal_close();
	}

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

	if (!ui_input_blocked && ui_point_in_rect(_mx, _my, _mx1, _my1, _mx2, _my2)) {
		ui_tooltip_anchor_mode = 0;
		ui_tooltip_text = _mdef.name + ": " + _mdef.desc;
		ui_tooltip_x = _mx;
		ui_tooltip_y = _my + 30;
	}
}

function ui_draw_table_arena(_st) {
	var _ar = ui_get_table_arena_rect();
	var _ax = _ar.x, _ay = _ar.y, _aw = _ar.w, _ah = _ar.h;
	var _tc = ui_get_table_center();
	var _dpos = ui_get_deck_icon_pos();
	var _mx = device_mouse_x_to_gui(0);
	var _my = device_mouse_y_to_gui(0);

	// Chamfered obsidian arena + cyan -> magenta top accent strip
	ui_draw_chamfer_box(_ax, _ay, _aw, _ah, 10, ui_col_surf(), 0.96, ui_col_brd(), 0.95);
	ui_draw_gradient_bar(_ax + 10, _ay, _aw - 20, 2, ui_col_cyan(), ui_col_magenta(), ui_col_cyan(), 0.85);

	// Row 1: BANK (left) | LIMIT (center) | TALIA + mini card (right)
	var _hc_prev = (_st.phase == PHASE_PLAY && _st.mode_id == MODE_COUNTING) ? ui_hover_bust_cache : undefined;
	var _eff_lim = variable_struct_exists(_st, "effective_limit") ? _st.effective_limit : _st.round_limit;
	var _lim_unset = (_st.phase == PHASE_BIDDING || _st.phase == PHASE_SEMI_TRADE || _st.phase == PHASE_SET_LIMIT);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(_ax + 24, _ay + 13, "BANK");

	var _bank_main = _st.bank_visible ? string(_st.bank_value) : "???";
	var _bank_col = _st.bank_visible ? merge_color(ui_col_cyan(), ui_col_crimson(), bank_risk_lerp) : ui_col_magenta();
	if (bank_flash_alpha > 0.01) _bank_col = merge_color(_bank_col, c_white, bank_flash_alpha);
	var _bjx = (_st.bank_visible && bank_risk_lerp > 0.02) ? random_range(-1, 1) * bank_risk_lerp * 2.2 : 0;
	var _bjy = (_st.bank_visible && bank_risk_lerp > 0.02) ? random_range(-1, 1) * bank_risk_lerp * 2.2 : 0;

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(_bank_col);
	ui_text_sc(_ax + 24 + _bjx, _ay + 26 + _bjy, _bank_main, bank_pop_scale, bank_pop_scale, 0);

	if (_st.bank_visible && _hc_prev != undefined && variable_struct_exists(_hc_prev, "preview_bank_lo")) {
		var _bw_main = ui_str_w(_bank_main) * bank_pop_scale;
		var _prev_txt = _hc_prev.is_surge_split
			? (string(_hc_prev.preview_bank_lo) + "/" + string(_hc_prev.preview_bank_hi))
			: string(_hc_prev.preview_bank_hi);
		draw_set_font(ui_font_lg);
		draw_set_color(ui_col_txt_muted());
		ui_text(_ax + 24 + _bw_main + 8, _ay + 31, "->");
		draw_set_font(ui_font_xl);
		draw_set_color((_hc_prev.preview_bank_hi > _hc_prev.preview_eff_limit) ? ui_col_crimson() : ui_col_txt());
		ui_text(_ax + 24 + _bw_main + 30, _ay + 26, _prev_txt);
	}

	// Center: LIMIT
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_center);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(_tc.cx, _ay + 13, "LIMIT");

	var _lim_str = _lim_unset ? "---" : ((_st.bank_visible && _eff_lim != _st.round_limit) ? (string(_eff_lim) + " (" + string(_st.round_limit) + ")") : string(_st.round_limit));
	if (!_lim_unset && _st.bank_visible && _hc_prev != undefined && variable_struct_exists(_hc_prev, "preview_eff_limit") && _hc_prev.preview_eff_limit != _eff_lim) {
		_lim_str = string(_eff_lim) + " -> " + string(_hc_prev.preview_eff_limit);
	}
	var _lim_col = (_st.bank_visible && _eff_lim != _st.round_limit) ? merge_color(ui_col_magenta(), c_white, clamp_pop_alpha) : ui_col_txt();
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

	// Row 2: Compact status pills (left/right) + center tactical readout
	var _pill_y = _ay + 68;
	var _pill_h = 20;
	var _pill_mid_y = _pill_y + _pill_h * 0.5;
	var _lp_x = _ax + 24;

	if (_st.bank_visible && _st.next_mult > 1) {
		ui_draw_chamfer_box(_lp_x, _pill_y, 38, _pill_h, 4, make_color_rgb(30, 15, 36), 0.92, ui_col_magenta(), 0.90);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(make_color_rgb(242, 206, 240));
		ui_text(_lp_x + 19, _pill_mid_y, "x2");
		if (!ui_input_blocked && ui_point_in_rect(_mx, _my, _lp_x, _pill_y, _lp_x + 38, _pill_y + _pill_h)) {
			ui_tooltip_anchor_mode = 0;
			ui_tooltip_text = "Mnoznik x2 aktywny: podwaja wartosc kolejnej karty.";
			ui_tooltip_x = _mx;
			ui_tooltip_y = _my + 26;
		}
		_lp_x += 46;
	}
	if (_st.bank_visible && variable_struct_exists(_st, "emp_active") && _st.emp_active) {
		ui_draw_chamfer_box(_lp_x, _pill_y, 46, _pill_h, 4, make_color_rgb(28, 15, 34), 0.92, ui_col_magenta(), 0.90);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(make_color_rgb(242, 206, 240));
		ui_text(_lp_x + 23, _pill_mid_y, "EMP");
		if (!ui_input_blocked && ui_point_in_rect(_mx, _my, _lp_x, _pill_y, _lp_x + 46, _pill_y + _pill_h)) {
			ui_tooltip_anchor_mode = 0;
			ui_tooltip_text = "EMP aktywne: gasi efekt specjalny kolejnej karty.";
			ui_tooltip_x = _mx;
			ui_tooltip_y = _my + 26;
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
		if (!ui_input_blocked && ui_point_in_rect(_mx, _my, _spx1, _pill_y, _spx2, _pill_y + _pill_h)) {
			ui_tooltip_anchor_mode = 0;
			ui_tooltip_text = "Stawka rundy: +" + string(_st.hp_stake) + " HP doliczane przegranemu.";
			ui_tooltip_x = _mx;
			ui_tooltip_y = _my + 26;
		}
	}

	// Center tactical line
	draw_set_font(ui_font_sm);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	if (_st.phase >= PHASE_BIDDING && _st.phase <= PHASE_SET_LIMIT && ui_hand_strength_cache != undefined) {
		var _hs = ui_hand_strength_cache;
		var _hsc = (_hs.rating < 38) ? ui_col_crimson() : ((_hs.rating >= 75) ? ui_col_mint() : ui_col_cyan());
		draw_set_color(_hsc);
		ui_text(_tc.cx, _pill_mid_y, "Sila: " + string(_hs.rating) + " (" + _hs.tier + ")  |  Kontr: " + string(_hs.ctrl_count));
	} else if (_st.phase == PHASE_PLAY && _st.mode_id == MODE_BLUFF) {
		draw_set_color(ui_col_txt_sec());
		ui_text(_tc.cx, _pill_mid_y, "Kart na stole: " + string(array_length(_st.table_plays)));
	} else if (_st.phase == PHASE_PLAY && _st.mode_id == MODE_COUNTING && ui_hover_bust_cache != undefined) {
		var _hc = ui_hover_bust_cache;
		if (_hc.self_bust_pct >= 100) {
			draw_set_color(ui_col_crimson());
			ui_text(_tc.cx, _pill_mid_y, "Self-Bust!");
		} else if (variable_struct_exists(_hc, "next_is_self") && _hc.next_is_self) {
			draw_set_color(_hc.bust_pct >= 35 ? ui_col_crimson() : ui_col_magenta());
			ui_text(_tc.cx, _pill_mid_y, "Ryzyko 2. karty: " + string(_hc.bust_pct) + "%");
		} else if (_hc.next_is_partner) {
			draw_set_color(_hc.bust_pct >= 35 ? ui_col_crimson() : ui_col_magenta());
			ui_text(_tc.cx, _pill_mid_y, "Ryzyko partnera: " + string(_hc.bust_pct) + "%");
		} else {
			draw_set_color(_hc.bust_pct >= 40 ? ui_col_mint() : ui_col_cyan());
			ui_text(_tc.cx, _pill_mid_y, "Bust wroga: " + string(_hc.bust_pct) + "%");
		}
	}

	// Row 3: Sleek 5px progress bar (Bank / Limit or Bluff pressure)
	var _pbar_x = _ax + 24, _pbar_y = _ay + 96, _pbar_w = _aw - 48, _pbar_h = 5;
	draw_set_color(make_color_rgb(20, 26, 38));
	draw_rectangle(_pbar_x, _pbar_y, _pbar_x + _pbar_w, _pbar_y + _pbar_h, false);
	if (_st.bank_visible && !_lim_unset) {
		var _lim_den = max(1, _eff_lim);
		var _bfrac = clamp(_st.bank_value / _lim_den, 0, 1);
		if (_hc_prev != undefined && variable_struct_exists(_hc_prev, "preview_bank_hi")) {
			var _pfrac = clamp(_hc_prev.preview_bank_hi / max(1, _hc_prev.preview_eff_limit), 0, 1);
			draw_set_alpha(0.55);
			draw_set_color((_hc_prev.preview_bank_hi > _hc_prev.preview_eff_limit) ? ui_col_crimson() : ui_col_mint());
			draw_rectangle(_pbar_x + _pbar_w * min(_bfrac, _pfrac), _pbar_y, _pbar_x + _pbar_w * max(_bfrac, _pfrac), _pbar_y + _pbar_h, false);
			draw_set_alpha(1.0);
		}
		var _bbar_col = (_bfrac >= 0.9) ? ui_col_crimson() : ((_bfrac >= 0.72) ? ui_col_magenta() : ui_col_cyan());
		draw_set_color(_bbar_col);
		draw_rectangle(_pbar_x, _pbar_y, _pbar_x + _pbar_w * _bfrac, _pbar_y + _pbar_h, false);
	} else if (_st.phase == PHASE_PLAY && _st.mode_id == MODE_BLUFF) {
		var _press = clamp(array_length(_st.table_plays) / 14.0, 0, 1);
		draw_set_color(merge_color(ui_col_magenta(), ui_col_crimson(), _press));
		draw_rectangle(_pbar_x, _pbar_y, _pbar_x + _pbar_w * _press, _pbar_y + _pbar_h, false);
	}

	// Under-card particles
	part_system_drawit(ps_gui_under);

	// Table plays row (centered!)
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
			if (!ui_input_blocked && ui_point_in_rect(_mx, _my, _ax + 6, _ay + 162, _ax + 28, _ay + 204)) {
				ui_tooltip_anchor_mode = 0;
				ui_tooltip_text = "Starszych kart na stosie: " + string(_start_i) + " (widoczne w Reveal).";
				ui_tooltip_x = _mx;
				ui_tooltip_y = _my;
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

			if (_tp.hidden) {
				draw_card_back_ex(_slot.cx, _slot.cy, _cw, _ch, "ZAKRYTA", _sx, _sy, _ang, _al);
			} else {
				var _hov = !ui_input_blocked && ui_point_in_rect(_mx, _my, _slot.cx - _cw * 0.5, _slot.cy - _ch * 0.5, _slot.cx + _cw * 0.5, _slot.cy + _ch * 0.5);
				var _rw_tp = (_tp.card.card_type == CARD_SURGE && variable_struct_exists(_tp, "rolled_weight")) ? _tp.rolled_weight : undefined;
				var _op_tp = variable_struct_exists(_tp, "own_peek") ? _tp.own_peek : false;
				var _sup_tp = variable_struct_exists(_tp, "suppressed") ? _tp.suppressed : false;
				draw_card_face_ex(_slot.cx, _slot.cy, _cw, _ch, _tp.card, _st.mod_id, false, _hov, _tp.undone, _sx, _sy, _ang, _al, _rw_tp, _op_tp, _sup_tp, false);
				if (_hov) {
					ui_tooltip_anchor_mode = 0;
					ui_tooltip_text = card_get_tooltip(_tp.card, _st.mod_id, _rw_tp);
					ui_tooltip_x = _mx;
					ui_tooltip_y = _my;
				}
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
			var _my_hp = max(0, _st.team_hp[seat_get_team(_me)]);
			var _min_s = _st.current_bid + 1;
			ui_bid_input = clamp(ui_bid_input, min(_min_s, max(1, _my_hp)), max(1, _my_hp));
			draw_set_color(ui_col_cyan());
			ui_text(_bx + 16, _mid_y, "STAWKA (+" + string(_st.current_bid) + " / +" + string(_my_hp) + "):");

			if (_min_s <= _my_hp) {
				if (ui_draw_button(_bx + 184, _by + 9, 34, 30, "-", ui_bid_input > _min_s, ui_col_surf(), ui_col_brd_hi())) ui_bid_input--;
				draw_set_font(ui_font_lg);
				draw_set_halign(fa_center);
				draw_set_color(ui_col_txt());
				ui_text(_bx + 242, _mid_y, "+" + string(ui_bid_input));
				if (ui_draw_button(_bx + 266, _by + 9, 34, 30, "+", ui_bid_input < _my_hp, ui_col_surf(), ui_col_brd_hi())) ui_bid_input++;
				if (ui_draw_button(_bx + 314, _by + 8, 224, 32, "LICYTUJ (+" + string(ui_bid_input) + " HP)", true, make_color_rgb(28, 15, 34), ui_col_magenta())) {
					net_client_send_action({ kind: "BID_RAISE", amount: ui_bid_input });
				}
			} else {
				draw_set_color(ui_col_txt_sec());
				ui_text(_bx + 184, _mid_y, "Brak HP na przebicie (max +" + string(_my_hp) + " HP)");
			}
			if (ui_draw_button(_bx + _bw - 134, _by + 8, 120, 32, "PAS", true, make_color_rgb(36, 11, 19), ui_col_crimson())) {
				net_client_send_action({ kind: "BID_PASS" });
			}
		} else {
			draw_set_color(ui_col_txt_sec());
			ui_text(_bx + 18, _mid_y, "Licytuje stawke HP: " + _st.players[_st.active_seat].nick + " (obecnie: +" + string(_st.current_bid) + " HP)");
		}
		return;
	}

	if (_st.phase == PHASE_SEMI_TRADE) {
		var _partner = (_st.bid_winner + 2) mod 4;
		if (_st.trade_stage == 0) {
			if (_me == _st.bid_winner) {
				var _k = array_length(ui_selected_uids);
				var _max_k = min(array_length(_st.my_hand), _st.players[_partner].hand_count);
				draw_set_color(ui_col_mint());
				ui_text(_bx + 18, _mid_y, "Handel K-za-K (0-" + string(_max_k) + " kart): wybierz karty na rece");
				var _tr_lbl = (_k == 0) ? "POMIN HANDEL" : ("WYSLIJ " + string(_k) + " KART(Y)");
				if (ui_draw_button(_bx + _bw - 246, _by + 8, 232, 32, _tr_lbl, true, make_color_rgb(12, 32, 46), ui_col_cyan())) {
					net_client_send_action({ kind: "TRADE_OFFER", card_uids: ui_selected_uids });
				}
			} else {
				draw_set_color(ui_col_txt_sec());
				ui_text(_bx + 18, _mid_y, _st.players[_st.bid_winner].nick + " decyduje o handlu K-za-K...");
			}
		} else if (_st.trade_stage == 1) {
			if (_me == _partner) {
				var _tcnt = max(1, _st.trade_count);
				draw_set_color(ui_col_cyan());
				ui_text(_bx + 18, _mid_y, "Oferta partnera (w ciemno): " + string(_tcnt) + " za " + string(_tcnt));
				var _acc_lbl = "AKCEPTUJ (" + string(_tcnt) + " za " + string(_tcnt) + ")";
				if (ui_draw_button_fit(_bx + 422, _by + 8, 186, 32, _acc_lbl, true, make_color_rgb(12, 36, 30), ui_col_mint(), ui_font_sm)) {
					net_client_send_action({ kind: "TRADE_ACCEPT_OPEN" });
				}
				if (ui_draw_button_fit(_bx + 618, _by + 8, 168, 32, "ODRZUC WYMIANE", true, make_color_rgb(36, 11, 19), ui_col_crimson(), ui_font_sm)) {
					net_client_send_action({ kind: "TRADE_REJECT" });
				}
			} else {
				draw_set_color(ui_col_txt_sec());
				ui_text(_bx + 18, _mid_y, "Partner " + _st.players[_partner].nick + " decyduje w ciemno (" + string(_st.trade_count) + " za " + string(_st.trade_count) + ")...");
			}
		} else {
			if (_me == _partner) {
				var _pk = array_length(ui_selected_uids);
				var _need_k = max(1, _st.trade_count);
				var _inc_arr = (variable_struct_exists(_st, "trade_incoming_cards") && is_array(_st.trade_incoming_cards)) ? _st.trade_incoming_cards : [];
				var _ic_cnt = array_length(_inc_arr);
				draw_set_font(ui_font_sm);
				draw_set_color(ui_col_mint());
				ui_text(_bx + 16, _mid_y, "Otrzymano (" + string(_ic_cnt) + ")  |  Odeslij: " + string(_pk) + "/" + string(_need_k));

				var _cw_t = 30, _ch_t = 40;
				var _step_t = (_ic_cnt <= 1) ? 0 : min(34, floor((290 - _cw_t) / (_ic_cnt - 1)));
				var _mx_t = device_mouse_x_to_gui(0);
				var _my_t = device_mouse_y_to_gui(0);
				for (var _ti = 0; _ti < _ic_cnt; _ti++) {
					var _ic = _inc_arr[_ti];
					var _tcx = _bx + 242 + _cw_t * 0.5 + _ti * _step_t;
					var _tcy = _by + _bh * 0.5;
					var _thov = !ui_input_blocked && ui_point_in_rect(_mx_t, _my_t, _tcx - _cw_t * 0.5, _tcy - _ch_t * 0.5, _tcx + _cw_t * 0.5, _tcy + _ch_t * 0.5);
					draw_card_face_ex(_tcx, _tcy, _cw_t, _ch_t, _ic, _st.mod_id, false, _thov, false, 1, 1, 0, 1, undefined, false, false, false);
					if (_thov) {
						ui_tooltip_anchor_mode = 0;
						ui_tooltip_text = card_get_tooltip(_ic, _st.mod_id);
						ui_tooltip_x = _mx_t;
						ui_tooltip_y = _my_t;
					}
				}
				if (ui_draw_button(_bx + _bw - 216, _by + 8, 202, 32, "ODESLIJ (" + string(_pk) + "/" + string(_need_k) + ")", (_pk == _need_k), make_color_rgb(12, 36, 30), ui_col_mint())) {
					net_client_send_action({ kind: "TRADE_ACCEPT", card_uids: ui_selected_uids });
				}
			} else {
				draw_set_color(ui_col_txt_sec());
				ui_text(_bx + 18, _mid_y, "Partner " + _st.players[_partner].nick + " wybiera " + string(_st.trade_count) + " do odeslania...");
			}
		}
		return;
	}

	if (_st.phase == PHASE_SET_LIMIT) {
		if (_me == _st.bid_winner) {
			var _min_lim = modifier_get_min_limit(_st.mod_id);
			var _max_lim = modifier_get_max_limit(_st.mod_id);
			ui_limit_input = clamp(ui_limit_input, _min_lim, _max_lim);
			if (ui_draw_button(_bx + 12, _by + 9, 34, 30, "-5", ui_limit_input > _min_lim, ui_col_surf(), ui_col_brd_hi())) ui_limit_input = max(_min_lim, ui_limit_input - 5);
			if (ui_draw_button(_bx + 50, _by + 9, 34, 30, "-1", ui_limit_input > _min_lim, ui_col_surf(), ui_col_brd_hi())) ui_limit_input = max(_min_lim, ui_limit_input - 1);
			draw_set_font(ui_font_lg);
			draw_set_halign(fa_center);
			draw_set_color(ui_col_cyan());
			ui_text(_bx + 106, _mid_y, string(ui_limit_input));
			if (ui_draw_button(_bx + 128, _by + 9, 34, 30, "+1", ui_limit_input < _max_lim, ui_col_surf(), ui_col_brd_hi())) ui_limit_input = min(_max_lim, ui_limit_input + 1);
			if (ui_draw_button(_bx + 166, _by + 9, 34, 30, "+5", ui_limit_input < _max_lim, ui_col_surf(), ui_col_brd_hi())) ui_limit_input = min(_max_lim, ui_limit_input + 5);

			var _s0_sel = (ui_starter_choice == 0);
			var _s1_sel = (ui_starter_choice == 1);
			if (ui_draw_button_fit(_bx + 216, _by + 9, 134, 30, "Zaczynam ja", true, _s0_sel ? make_color_rgb(12, 32, 46) : ui_col_surf(), _s0_sel ? ui_col_cyan() : ui_col_brd_hi(), ui_font_sm)) {
				ui_starter_choice = 0;
			}
			if (ui_draw_button_fit(_bx + 358, _by + 9, 210, 30, "Zaczyna rywal po lewej", true, _s1_sel ? make_color_rgb(12, 32, 46) : ui_col_surf(), _s1_sel ? ui_col_cyan() : ui_col_brd_hi(), ui_font_sm)) {
				ui_starter_choice = 1;
			}
			if (ui_draw_button(_bx + 584, _by + 8, 204, 32, "START RUNDY (" + string(ui_limit_input) + ")", true, make_color_rgb(12, 36, 30), ui_col_mint())) {
				net_client_send_action({ kind: "SET_LIMIT", limit: ui_limit_input, starter_choice: ui_starter_choice });
			}
		} else {
			draw_set_color(ui_col_txt_sec());
			ui_text(_bx + 18, _mid_y, _st.players[_st.bid_winner].nick + " ustala limit i startera rundy...");
		}
		return;
	}

	if (_st.phase == PHASE_PLAY) {
		if (_st.active_seat == _me) {
			var _fl_now = variable_struct_exists(_st, "forced_plays_left") ? _st.forced_plays_left : 1;
			// Mint vertical accent bar on left
			draw_set_color(_fl_now >= 2 ? ui_col_crimson() : ui_col_mint());
			draw_rectangle(_bx + 14, _by + 12, _bx + 18, _by + _bh - 12, false);

			if (_hand_len > 0) {
				draw_set_font(ui_font_lg);
				draw_set_halign(fa_left);
				draw_set_color(_fl_now >= 2 ? ui_col_crimson() : ui_col_mint());
				var _tt = (_fl_now >= 2) ? "PRZYMUS x2" : "TWOJA TURA";
				ui_text(_bx + 28, _mid_y, _tt);

				// Discreet KAPITAN badge replacing removed TY player panel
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
				if (ui_draw_button(_bx + 28, _by + 8, 290, 32, (_fl_now >= 2) ? "PRZYMUS x2: TOPDECK" : "ZAGRAJ W CIEMNO (TOPDECK)", true, make_color_rgb(30, 15, 34), ui_col_magenta())) {
					net_client_send_action({ kind: "TOPDECK" });
				}
			}

			if (_st.mode_id == MODE_BLUFF && array_length(_st.table_plays) >= 1) {
				if (ui_draw_button(_bx + _bw - 188, _by + 8, 174, 32, "SPRAWDZAM!", true, make_color_rgb(38, 11, 19), ui_col_crimson())) {
					net_client_send_action({ kind: "CALL_BLUFF" });
				}
			} else {
				draw_set_font(ui_font_xs);
				draw_set_halign(fa_right);
				draw_set_valign(fa_middle);
				draw_set_color(ui_col_txt_sec());
				ui_text(_bx + _bw - 22, _mid_y, "1-6  ZAGRAJ");
			}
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
		if (_st.phase == PHASE_BIDDING || _st.phase == PHASE_SEMI_TRADE || _st.phase == PHASE_SET_LIMIT || _st.phase == PHASE_PLAY) {
			_my_turn = (_st.active_seat == _me);
		}
	}

	// NO pulsing green rectangle around hand! Ultra-subtle OLED floor glow on player's turn only.
	if (_my_turn) {
		var _glow_al = max(hand_turn_flash * 0.14, 0.05 + 0.025 * sin(current_time * 0.003));
		ui_draw_ambient_glow(640, 720, 420, ui_col_cyan(), _glow_al);
	}

	var _hc = ui_get_hand_center();
	var _hand = _st.my_hand;
	var _n = array_length(_hand);
	if (_n == 0) {
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_txt_muted());
		ui_text(_hc.px, _hc.py, "(Brak kart na rece -- zagraj Topdeck z paska akcji)");
		return;
	}

	var _cw = 96, _ch = 136;
	var _gap = 16;
	var _total_w = _n * _cw + (_n - 1) * _gap;
	var _start_x = _hc.px - _total_w * 0.5;
	var _base_y = 548;

	var _mx = device_mouse_x_to_gui(0);
	var _my = device_mouse_y_to_gui(0);
	var _click = mouse_check_button_pressed(mb_left);

	var _can_select_trade = (_st.phase == PHASE_SEMI_TRADE && ((_st.trade_stage == 0 && _me == _st.bid_winner) || (_st.trade_stage == 2 && _me == (_st.bid_winner + 2) mod 4)));
	var _can_play = (_st.phase == PHASE_PLAY && _st.active_seat == _me && !_st.match_paused);
	var _hovered_card_obj = undefined;
	var _hovered_draw_idx = -1;
	var _hovered_cx = _hc.px;

	hovered_card_uid = -1;

	// First pass: hit detection + update smooth hover/select lerp
	for (var _i = 0; _i < _n; _i++) {
		var _card = _hand[_i];
		var _cx_left = _start_x + _i * (_cw + _gap);
		var _cx_mid = _cx_left + _cw * 0.5;
		var _hov = !ui_input_blocked && ui_point_in_rect(_mx, _my, _cx_left, _base_y - 34, _cx_left + _cw, _base_y + _ch);
		if (_hov) {
			hovered_card_uid = _card.uid;
			_hovered_card_obj = _card;
			_hovered_draw_idx = _i;
			_hovered_cx = _cx_mid;
		}
	}

	// Second pass: draw non-hovered cards first, hovered card last (clean overlap!)
	for (var _pass = 0; _pass < 2; _pass++) {
		for (var _i = 0; _i < _n; _i++) {
			var _is_hov = (_i == _hovered_draw_idx);
			if ((_pass == 0 && _is_hov) || (_pass == 1 && !_is_hov)) continue;

			var _card = _hand[_i];
			var _cx_left = _start_x + _i * (_cw + _gap);
			var _cx_mid = _cx_left + _cw * 0.5;
			var _sel = ui_uid_is_selected(_card.uid);

			var _norm = (_n > 1) ? ((_i / (_n - 1)) * 2 - 1) : 0;
			var _rest_ang = -_norm * 4.2;
			var _rest_y = abs(_norm) * 7.0;

			var _key = "u" + string(_card.uid);
			if (!variable_struct_exists(anim_hand_map, _key)) {
				variable_struct_set(anim_hand_map, _key, { off_y: _rest_y, sc: 1.0, ang: _rest_ang });
			}
			var _ast = variable_struct_get(anim_hand_map, _key);
			var _t_y = _sel ? -32 : (_is_hov ? -26 : _rest_y);
			var _t_sc = _sel ? (_is_hov ? 1.10 : 1.06) : (_is_hov ? 1.08 : 1.0);
			var _t_ang = (_sel || _is_hov) ? 0 : _rest_ang;

			_ast.off_y = lerp(_ast.off_y, _t_y, 0.22);
			_ast.sc = lerp(_ast.sc, _t_sc, 0.22);
			_ast.ang = lerp(_ast.ang, _t_ang, 0.22);

			var _cy_mid = _base_y + _ch * 0.5 + _ast.off_y;
			draw_card_face_ex(_cx_mid, _cy_mid, _cw, _ch, _card, _st.mod_id, _sel, _is_hov, false, _ast.sc, _ast.sc, _ast.ang, 1.0, undefined, false, false, false);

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

				if (_click && !_st.match_paused) {
					if (_can_select_trade) {
						var _partner_t = (_st.bid_winner + 2) mod 4;
						var _trade_max_sel = (_st.trade_stage == 0) ? min(_n, _st.players[_partner_t].hand_count) : _st.trade_count;
						ui_toggle_uid_selection(_card.uid, _trade_max_sel);
						sfx_select_card(ui_uid_is_selected(_card.uid));
					} else if (_can_play) {
						last_click_card_x = _cx_mid;
						last_click_card_y = _cy_mid;
						last_click_card_valid = true;
						net_client_send_action({ kind: "PLAY_CARD", card_uid: _card.uid });
					}
				}
			}

			// Keyboard shortcut 1-6
			if (!ui_input_blocked && ui_focus_field == "" && !_st.match_paused && _i < 6 && keyboard_check_pressed(ord(string(_i + 1)))) {
				if (_can_select_trade) {
					var _partner_k = (_st.bid_winner + 2) mod 4;
					var _trade_max_k = (_st.trade_stage == 0) ? min(_n, _st.players[_partner_k].hand_count) : _st.trade_count;
					ui_toggle_uid_selection(_card.uid, _trade_max_k);
					sfx_select_card(ui_uid_is_selected(_card.uid));
				} else if (_can_play) {
					last_click_card_x = _cx_mid;
					last_click_card_y = _cy_mid;
					last_click_card_valid = true;
					net_client_send_action({ kind: "PLAY_CARD", card_uid: _card.uid });
				}
			}
		}
	}

	if (!ui_input_blocked && hovered_card_uid != prev_hovered_card_uid) {
		if (hovered_card_uid >= 0) sfx_hover_card();
		prev_hovered_card_uid = hovered_card_uid;
	}

	if (_can_play && _st.mode_id == MODE_COUNTING && !ui_input_blocked) {
		if (hovered_card_uid != ui_hover_bust_uid) {
			ui_hover_bust_uid = hovered_card_uid;
			ui_hover_bust_cache = (_hovered_card_obj != undefined) ? tactical_eval_counting_hover(_st, _hovered_card_obj) : undefined;
		}
	} else if (ui_hover_bust_uid != -1) {
		ui_hover_bust_uid = -1;
		ui_hover_bust_cache = undefined;
	}
}

// ============================================================
// REVEAL & GAME OVER (OLED Cyber-Noir + stat tiles)
// ============================================================
function ui_draw_reveal_or_gameover(_st) {
	if (sprawdzam_intro_timer > 0 || freeze_frames > 0) return;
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

	var _shown_bank = reveal_finale_done ? _rev.final_bank : reveal_shown_bank;
	var _rev_eff_lim = variable_struct_exists(_rev, "effective_limit") ? _rev.effective_limit : _rev.round_limit;
	var _lim_disp = (_rev_eff_lim != _rev.round_limit) ? (string(_rev_eff_lim) + " (baza " + string(_rev.round_limit) + ")") : string(_rev.round_limit);
	draw_set_font(ui_font_lg);
	draw_set_color(ui_col_txt());
	ui_text_sc(_mcx, _my + 58, "BANK: " + string(_shown_bank) + "   |   LIMIT: " + _lim_disp + "   |   WINNY: " + _rev.culprit_nick, reveal_bank_pop, reveal_bank_pop, 0);

	if (reveal_finale_done) {
		draw_set_font(ui_font_md);
		draw_set_color(ui_col_magenta());
		var _stk_p = variable_struct_exists(_rev, "stake_pen") ? _rev.stake_pen : 0;
		var _dmg_line = team_get_name(_rev.losing_team) + " traci -" + string(_rev.total_dmg) + " HP  (Baza: " + string(_rev.base_dmg) + " + Mod: " + string(_rev.mod_pen) + ((_stk_p > 0) ? (" + Stawka: " + string(_stk_p)) : "") + ")";
		ui_text(_mcx, _my + 92, _dmg_line);
	} else {
		draw_set_font(ui_font_md);
		draw_set_color(ui_col_txt_sec());
		ui_text(_mcx, _my + 92, "Odkrywanie stosu...");
	}

	// Reveal cards
	var _plays = _rev.plays;
	var _pn = array_length(_plays);
	var _max_rev = 36;
	var _start_rev = max(0, _pn - _max_rev);
	var _vis_pn = _pn - _start_rev;
	var _compact_rev = (_vis_pn > 18);
	var _cw = _compact_rev ? 68 : 84;
	var _ch = _compact_rev ? 96 : 118;
	var _gx = device_mouse_x_to_gui(0);
	var _gy = device_mouse_y_to_gui(0);

	for (var _k = 0; _k < _vis_pn; _k++) {
		var _i = _start_rev + _k;
		var _rpos = anim_get_reveal_card_center(_k, _vis_pn);
		var _rp = _plays[_i];
		var _prog = (_i < array_length(reveal_card_prog)) ? reveal_card_prog[_i] : 1.0;

		var _ush = (_i < array_length(reveal_card_undo_shrink)) ? reveal_card_undo_shrink[_i] : 0;
		var _sc_u = (_ush > 0) ? _ush : ((_ush < 0) ? 0.85 : 1.0);
		var _al_u = (_ush > 0) ? max(0.35, _ush) : ((_ush < 0) ? 0.72 : 1.0);

		if (_prog < 0.5) {
			var _sx_back = max(0.03, cos(_prog * pi));
			draw_card_back_ex(_rpos.cx, _rpos.cy, _cw, _ch, "?", _sx_back, 1.0, 0, 1.0);
		} else {
			var _sx_face = max(0.03, abs(cos(_prog * pi))) * _sc_u;
			var _hov = !ui_input_blocked && ui_point_in_rect(_gx, _gy, _rpos.cx - _cw * 0.5, _rpos.cy - _ch * 0.5, _rpos.cx + _cw * 0.5, _rpos.cy + _ch * 0.5);
			var _show_undone = _rp.undone && reveal_finale_done;
			var _rw_rp = (_rp.card.card_type == CARD_SURGE && variable_struct_exists(_rp, "rolled_weight")) ? _rp.rolled_weight : undefined;
			var _sup_rp = variable_struct_exists(_rp, "suppressed") ? _rp.suppressed : false;
			draw_card_face_ex(_rpos.cx, _rpos.cy, _cw, _ch, _rp.card, _st.mod_id, false, _hov, _show_undone, _sx_face, _sc_u, 0, _al_u, _rw_rp, false, _sup_rp, false);
			if (_hov) {
				ui_tooltip_anchor_mode = 0;
				ui_tooltip_text = card_get_tooltip(_rp.card, _st.mod_id, _rw_rp);
				ui_tooltip_x = _gx;
				ui_tooltip_y = _gy;
			}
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
		var _space_ok = (!ui_input_blocked && ui_focus_field == "" && keyboard_check_pressed(vk_space));
		if (_st.phase == PHASE_REVEAL) {
			var _ready_cnt = 0;
			for (var _s = 0; _s < 4; _s++) {
				if (_st.players[_s].ready_next) _ready_cnt++;
			}
			var _am_ready = _st.players[_st.your_seat].ready_next;
			var _rlbl = _am_ready ? ("GOTOWY (" + string(_ready_cnt) + "/4)") : ("NASTEPNA RUNDA (" + string(_ready_cnt) + "/4)");
			if (ui_draw_button(_mx + 260, _my + _mh - 62, 460, 44, _rlbl, !_am_ready, make_color_rgb(12, 38, 30), ui_col_mint()) || (_space_ok && !_am_ready)) {
				net_client_send_action({ kind: "READY_NEXT_ROUND" });
			}
			if (_st.your_seat == _st.host_seat) {
				if (ui_draw_button(_mx + 740, _my + _mh - 62, 240, 44, "WYMUS START (HOST)", true, make_color_rgb(28, 15, 34), ui_col_magenta())) {
					net_client_send_action({ kind: "FORCE_NEXT_ROUND" });
				}
			}
		} else {
			// Compact Match Summary Stat Tiles (replacing crammed single line!)
			if (variable_struct_exists(_st, "match_stats") && _st.match_stats != undefined) {
				var _ms = _st.match_stats;
				var _top_bust_n = "-";
				var _top_bust_c = 0;
				var _chk_ok = 0;
				var _chk_fail = 0;
				for (var _si = 0; _si < 4; _si++) {
					_chk_ok += _ms.checks_ok_by_seat[_si];
					_chk_fail += _ms.checks_fail_by_seat[_si];
					if (_ms.busts_by_seat[_si] > _top_bust_c) {
						_top_bust_c = _ms.busts_by_seat[_si];
						_top_bust_n = _st.players[_si].nick + " (" + string(_top_bust_c) + ")";
					}
				}
				var _tiles = [
					["RUNDY", string(_ms.rounds_played), ui_col_cyan()],
					["OBRAZENIA A / B", string(_ms.team_dmg_dealt[0]) + " / " + string(_ms.team_dmg_dealt[1]) + " HP", ui_col_crimson()],
					["NAJW. WYBUCHY", _top_bust_n, ui_col_magenta()],
				];
				if (_st.mode_id == MODE_BLUFF) {
					array_push(_tiles, ["SPRAWDZAM OK/BLAD", string(_chk_ok) + " / " + string(_chk_fail), ui_col_mint()]);
				} else if (_ms.max_stake_won > 0) {
					array_push(_tiles, ["MAX STAWKA", "+" + string(_ms.max_stake_won) + " HP", ui_col_mint()]);
				} else {
					array_push(_tiles, ["TRYB", "LICZENIE", ui_col_cyan()]);
				}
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
			if (ui_draw_button(_mx + 24, _my + _mh - 62, 300, 44, _rm_lbl, !_am_rm_ready, make_color_rgb(12, 38, 30), ui_col_mint()) || (_space_ok && !_am_rm_ready)) {
				net_client_send_action({ kind: "REMATCH_READY" });
			}
			if (_st.your_seat == _st.host_seat) {
				if (ui_draw_button(_mx + 338, _my + _mh - 62, 240, 44, "REWANZ TERAZ (HOST)", true, make_color_rgb(28, 15, 34), ui_col_magenta())) {
					net_client_send_action({ kind: "FORCE_REMATCH" });
				}
				if (ui_draw_button(_mx + 592, _my + _mh - 62, 200, 44, "LOBBY (HOST)", true, make_color_rgb(12, 32, 46), ui_col_cyan())) {
					net_client_send_action({ kind: "FORCE_LOBBY" });
				}
			}
			if (ui_draw_button(_mx + 806, _my + _mh - 62, 190, 44, "MENU", true, make_color_rgb(36, 11, 19), ui_col_crimson())) {
				net_close_all();
			}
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
		if (ui_draw_button(465, _py + 180, 350, 46, "PRZERWIJ I WROC DO LOBBY", true, make_color_rgb(36, 11, 19), ui_col_crimson())) {
			net_client_send_action({ kind: "FORCE_LOBBY" });
		}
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
	if (!ui_deck_tracker_open || _st.mode_id != MODE_COUNTING || ui_tracker_cache == undefined) return;
	var _tc = ui_tracker_cache;
	var _tx = 1054, _ty = 322, _tw = 206, _th = 368;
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
	ui_text(_tx + 12, _ty + 74, "SPECJALNE (12)");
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
	draw_line(_tx + 12, _ty + 336, _tx + _tw - 12, _ty + 336);
	draw_set_font(ui_font_xs);
	draw_set_color(ui_col_txt_sec());
	ui_text(_tx + 12, _ty + 344, "ODRZUCONE: " + string(_disc_cnt) + "  |  #" + string(_reshuf + 1));
}

function ui_draw_bluff_round_pool(_st) {
	if (!ui_deck_tracker_open || _st.mode_id != MODE_BLUFF || _st.phase < PHASE_BIDDING || _st.phase > PHASE_PLAY) return;
	var _pool = (variable_struct_exists(_st, "round_dealt_pool_anon") && is_array(_st.round_dealt_pool_anon)) ? _st.round_dealt_pool_anon : [];
	var _plen = array_length(_pool);

	var _norm_cnt = [0, 0, 0, 0, 0];
	var _spec_groups = [];
	for (var _i = 0; _i < _plen; _i++) {
		var _c = _pool[_i];
		if (_c.card_type == CARD_NORMAL) {
			_norm_cnt[clamp(_c.weight, 0, 4)]++;
		} else {
			var _found = false;
			for (var _g = 0; _g < array_length(_spec_groups); _g++) {
				if (_spec_groups[_g].card_type == _c.card_type && _spec_groups[_g].weight == _c.weight) {
					_spec_groups[_g].cnt++;
					_found = true;
					break;
				}
			}
			if (!_found) array_push(_spec_groups, { card_type: _c.card_type, weight: _c.weight, cnt: 1 });
		}
	}
	array_sort(_spec_groups, function(_a, _b) {
		if (_a.card_type != _b.card_type) return _a.card_type - _b.card_type;
		return _a.weight - _b.weight;
	});

	var _gcnt = array_length(_spec_groups);
	var _use_two_col = (_gcnt > 14);
	var _rows_needed = _use_two_col ? ceil(_gcnt / 2) : max(1, _gcnt);
	var _tx = 1054, _ty = 322, _tw = 206;
	var _th = clamp(120 + _rows_needed * 18, 168, 376);

	ui_draw_chamfer_box(_tx, _ty, _tw, _th, 8, ui_col_surf(), 0.95, ui_col_magenta(), 0.85);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_magenta());
	ui_text(_tx + 12, _ty + 10, "W RUNDZIE: " + string(_plen));

	draw_set_halign(fa_left);
	draw_set_color(ui_col_txt_sec());
	ui_text(_tx + 12, _ty + 32, "BAZOWE (0-4)");
	for (var _v = 0; _v <= 4; _v++) {
		var _cnt_v = _norm_cnt[_v];
		draw_set_font(ui_font_sm);
		draw_set_color(_cnt_v > 0 ? ui_col_txt() : ui_col_txt_muted());
		ui_text(_tx + 12 + _v * 38, _ty + 48, string(_v) + ":" + string(_cnt_v));
	}

	draw_set_font(ui_font_xs);
	draw_set_color(ui_col_cyan());
	ui_text(_tx + 12, _ty + 74, "SPECJALNE (ANON)");
	if (_gcnt == 0) {
		draw_set_font(ui_font_sm);
		draw_set_color(ui_col_txt_muted());
		ui_text(_tx + 12, _ty + 94, "(Brak)");
		return;
	}

	draw_set_font(ui_font_sm);
	for (var _gi = 0; _gi < _gcnt; _gi++) {
		var _sg = _spec_groups[_gi];
		var _wtxt = (_sg.weight > 0) ? ("+" + string(_sg.weight)) : string(_sg.weight);
		var _sname = (_sg.card_type == CARD_HEAVY) ? "Ciezka" : card_get_title(_sg.card_type);
		draw_set_color(card_get_accent_color(_sg.card_type));
		if (_use_two_col) {
			var _col = _gi mod 2;
			var _row = _gi div 2;
			var _lbl2 = card_get_short_code(_sg.card_type) + " x" + string(_sg.cnt);
			var _sc2 = min(1.0, 90 / max(1, ui_str_w(_lbl2)));
			ui_text_sc(_tx + 12 + _col * 94, _ty + 94 + _row * 18, _lbl2, _sc2, _sc2, 0);
		} else {
			var _ry = _ty + 94 + _gi * 18;
			ui_text(_tx + 12, _ry, ui_clip_text(_sname + " (" + _wtxt + ")", _tw - 48));
			draw_set_halign(fa_right);
			ui_text(_tx + _tw - 12, _ry, "x" + string(_sg.cnt));
			draw_set_halign(fa_left);
		}
	}
}

// ============================================================
// 2-TAB HELP OVERLAY [H] (OLED Cyber-Noir)
// ============================================================
function ui_draw_help_overlay() {
	draw_set_alpha(0.84);
	draw_set_color(c_black);
	draw_rectangle(0, 0, 1280, 720, false);
	draw_set_alpha(1.0);

	var _px = 180, _py = 76, _pw = 920, _ph = 568;
	ui_draw_chamfer_box(_px, _py, _pw, _ph, 10, ui_col_surf(), 0.98, ui_col_brd_hi(), 1.0);
	ui_draw_gradient_bar(_px + 10, _py, _pw - 20, 2, ui_col_cyan(), ui_col_magenta(), ui_col_cyan(), 0.9);

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt());
	ui_text(_px + 28, _py + 20, "SCIAGA ZASAD");

	// 2 Tabs
	var _t0 = (ui_help_tab == 0);
	var _t1 = (ui_help_tab == 1);
	if (ui_draw_button(_px + 28, _py + 62, 240, 36, "KARTY SPECJALNE (12)", true, _t0 ? make_color_rgb(12, 32, 46) : ui_col_elev(), _t0 ? ui_col_cyan() : ui_col_brd())) {
		ui_help_tab = 0;
	}
	if (ui_draw_button(_px + 280, _py + 62, 240, 36, "ZASADY I SKROTY", true, _t1 ? make_color_rgb(28, 15, 34) : ui_col_elev(), _t1 ? ui_col_magenta() : ui_col_brd())) {
		ui_help_tab = 1;
	}

	if (ui_help_tab == 0) {
		var _specs = [
			["Ciezka +5",   "Jesli po bazie <= limit, dodaje do +5 (soft-cap).", CARD_HEAVY],
			["Mnoznik x2",  "Podwaja wartosc punktowa kolejnej karty.", CARD_MULTIPLIER],
			["Redukcja -1", "Zmniejsza bank o 1 (Zwarcie: znak na +).", CARD_REDUCE],
			["Cofniecie",   "Usuwa poprzednia aktywna karte ze stosu.", CARD_UNDO],
			["Odwrocenie",  "Zmienia kierunek kolejki w rundzie.", CARD_REVERSE],
			["Pol-Reset",   "Dzieli bank na pol (floor/2) i dodaje wage.", CARD_RESET],
			["Przymus x2",  "Nastepny gra 2 karty z rzedu (odbijalne).", CARD_SKIP],
			["Zacisk -2",   "Obniza limit rundy o 2 (min 1). Cofalne.", CARD_CLAMP],
			["Tlumik EMP",  "Gasi efekt specjalny nastepnej karty.", CARD_EMP],
			["Lustro",      "Kopiuje delte ostatniej aktywnej karty.", CARD_MIRROR],
			["Przepiecie",  "50/50 losuje -2 lub +3 (Zwarcie: -2 -> +2).", CARD_SURGE],
			["NULL (0)",    "Neutralna karta 0 pkt (Zero daje +2L).", CARD_NULL]
		];
		for (var _i = 0; _i < array_length(_specs); _i++) {
			var _col_i = _i div 6;
			var _row_i = _i mod 6;
			var _cx_c = _px + 28 + _col_i * 440;
			var _cy_c = _py + 120 + _row_i * 60;
			var _cw_c = 424, _ch_c = 50;
			var _acc_c = card_get_accent_color(_specs[_i][2]);
			ui_draw_chamfer_box(_cx_c, _cy_c, _cw_c, _ch_c, 6, ui_col_elev(), 0.94, ui_col_brd(), 0.9);
			draw_set_color(_acc_c);
			draw_rectangle(_cx_c + 8, _cy_c + 10, _cx_c + 11, _cy_c + _ch_c - 10, false);
			draw_set_font(ui_font_md);
			draw_set_halign(fa_left);
			draw_set_valign(fa_top);
			draw_set_color(_acc_c);
			ui_text(_cx_c + 20, _cy_c + 7, _specs[_i][0]);
			draw_set_font(ui_font_sm);
			draw_set_color(ui_col_txt_sec());
			ui_text(_cx_c + 20, _cy_c + 26, _specs[_i][1]);
		}
	} else {
		// Left box: Damage rules
		ui_draw_chamfer_box(_px + 28, _py + 120, 424, 344, 8, ui_col_elev(), 0.94, ui_col_brd(), 0.9);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_left);
		draw_set_valign(fa_top);
		draw_set_color(ui_col_crimson());
		ui_text(_px + 48, _py + 140, "WZORY OBRAZEN");
		draw_set_font(ui_font_sm);
		draw_set_color(ui_col_txt());
		ui_text_ext(_px + 48, _py + 168,
			"- Gra z liczeniem: min(4, nadmiar) HP\n\n" +
			"- Gra z blefami: min(4, ceil(nadmiar / 2)) HP\n\n" +
			"- Bledne SPRAWDZAM!: 1 HP\n\n" +
			"- Przeciazenie: +1 HP gdy baza >= 2 HP\n\n" +
			"- Stawka HP: +1..+8 HP dodane przegranemu\n\n" +
			"- Talia 77 kart trwa miedzy rundami",
			18, 384);

		// Right box: Keyboard shortcuts
		ui_draw_chamfer_box(_px + 468, _py + 120, 424, 344, 8, ui_col_elev(), 0.94, ui_col_brd(), 0.9);
		draw_set_font(ui_font_xs);
		draw_set_color(ui_col_mint());
		ui_text(_px + 488, _py + 140, "SKROTY KLAWISZOWE");
		draw_set_font(ui_font_sm);
		draw_set_color(ui_col_txt());
		ui_text_ext(_px + 488, _py + 168,
			"- 1-6: zagraj karte / wybierz w handlu\n\n" +
			"- Spacja: Gotowy (Runda / Rewanz)\n\n" +
			"- Tab: Deck Tracker / Karty w rundzie\n\n" +
			"- L: pokaz / ukryj Historie akcji\n\n" +
			"- H: otworz / zamknij te sciage\n\n" +
			"- M / N: wycisz / nastepny utwor\n\n" +
			"- F11 / ESC: Fullscreen / Pauza",
			18, 384);
	}

	if (ui_draw_button(_px + _pw - 248, _py + _ph - 58, 220, 40, "ZAMKNIJ", true, make_color_rgb(12, 32, 46), ui_col_cyan())) {
		ui_help_open = false;
	}
}

// ============================================================
// MAIN TABLE & DISPATCH
// ============================================================
function ui_draw_table(_st) {
	draw_set_color(ui_col_oled());
	draw_rectangle(0, 0, 1280, 720, false);

	// Subtle ambient glows behind arena (matching Figma OLED feel)
	ui_draw_ambient_glow(440, 320, 280, ui_col_cyan(), 0.075);
	ui_draw_ambient_glow(860, 340, 280, ui_col_magenta(), 0.065);

	ui_draw_top_hud(_st);

	// Relative table seats: me = bottom (NO separate panel!), +1 = left, +2 = top (partner), +3 = right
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
	ui_draw_bluff_round_pool(_st);

	if (_st.phase == PHASE_REVEAL || _st.phase == PHASE_GAME_OVER) {
		ui_draw_reveal_or_gameover(_st);
	}
	if (_st.match_paused) {
		ui_draw_pause_overlay(_st);
	}
}

function ui_draw_esc_menu() {
	ui_draw_settings_modal(true);
}

function ui_draw_all() {
	ui_tooltip_text = "";
	ui_tooltip_anchor_mode = 0;
	ui_tooltip_fixed_title = "";
	ui_hovered_btn_curr = "";
	ui_update_window_caption();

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
		ui_tooltip_text = "";
		hovered_card_uid = -1;
		ui_input_blocked = false;
		ui_draw_help_overlay();
	} else if (_show_esc) {
		ui_tooltip_text = "";
		hovered_card_uid = -1;
		ui_input_blocked = false;
		ui_draw_esc_menu();
	}

	ui_draw_tooltip();
	if (ui_hovered_btn_curr != "" && ui_hovered_btn_curr != ui_hovered_btn_prev) {
		sfx_hover_ui_btn();
	}
	ui_hovered_btn_prev = ui_hovered_btn_curr;
	matrix_set(matrix_world, matrix_build_identity());
	matrix_set(matrix_view, _prev_view);
	surface_reset_target();

	// Present offscreen native-res UI surface onto 1280x720 GUI canvas
	var _prev_tf = gpu_get_texfilter();
	var _exact_1to1 = (_tw == window_get_width() && _th == window_get_height());
	gpu_set_texfilter(!_exact_1to1);
	draw_surface_stretched(ui_render_surf, 0, 0, 1280, 720);
	gpu_set_texfilter(_prev_tf);
}
