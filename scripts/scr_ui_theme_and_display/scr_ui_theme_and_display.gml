/// @description OLED Cyber-Noir palette, TTF font loader, UI init, display scaling, and shared table layout geometry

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
	ui_help_tab = 0; // 0 = Special Cards, 1 = Rules & Shortcuts
	ui_menu_modal = ""; // "", "multiplayer", "settings"
	ui_history_open = false;
	ui_music_dragging = false;
	ui_volume_dragging = false;
	ui_input_blocked = false;
	ui_deck_tracker_open = false;
	ui_run_deck_open = false;
	ui_run_deck_remove_mode = false;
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

function ui_get_fps_preset_value(_preset) {
	if (_preset == 1) return 144;
	if (_preset == 2) return 240;
	return 60;
}

function ui_load_display_settings() {
	display_res_preset = 0;
	display_fps_preset = 0;
	is_borderless_fs = true;
	if (file_exists("settings.ini")) {
		ini_open("settings.ini");
		display_res_preset = clamp(round(ini_read_real("display", "res_preset", 0)), 0, 1);
		display_fps_preset = clamp(round(ini_read_real("display", "fps_preset", 0)), 0, 2);
		is_borderless_fs = (ini_read_real("display", "borderless", 1) >= 0.5);
		ini_close();
	}
}

function ui_save_display_settings() {
	ini_open("settings.ini");
	ini_write_real("display", "res_preset", display_res_preset);
	ini_write_real("display", "fps_preset", display_fps_preset);
	ini_write_real("display", "borderless", is_borderless_fs ? 1 : 0);
	ini_close();
}

function ui_apply_fps_setting() {
	var _fps = ui_get_fps_preset_value(variable_instance_exists(id, "display_fps_preset") ? display_fps_preset : 0);
	game_set_speed(_fps, gamespeed_fps);
}

function ui_set_fps_preset(_preset) {
	var _p = clamp(round(_preset), 0, 2);
	if (variable_instance_exists(id, "display_fps_preset") && display_fps_preset == _p) return;
	display_fps_preset = _p;
	ui_save_display_settings();
	ui_apply_fps_setting();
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
	ui_apply_fps_setting();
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
// SHARED LAYOUT GEOMETRY (1280x720 logical GUI)
// ============================================================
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

function ui_get_seat_count(_st) {
	if (!is_struct(_st)) return 4;
	var _plen = (variable_struct_exists(_st, "players") && is_array(_st.players)) ? array_length(_st.players) : 4;
	if (variable_struct_exists(_st, "seat_count")) {
		return clamp(floor(_st.seat_count), 1, max(1, _plen));
	}
	return max(1, _plen);
}

function ui_seat_is_eliminated(_st, _seat) {
	if (!is_struct(_st) || !variable_struct_exists(_st, "players") || !is_array(_st.players)) return false;
	if (_seat < 0 || _seat >= array_length(_st.players)) return true;
	var _p = _st.players[_seat];
	return (is_struct(_p) && variable_struct_exists(_p, "eliminated") && _p.eliminated);
}

function ui_get_seat_panel_rect_n(_rel, _n) {
	var _cnt = clamp(floor(_n), 2, 4);
	if (_rel == 0) return { x: 540, y: 616, w: 200, h: 46 };
	if (_cnt == 2) {
		if (_rel == 1) return { x: 527, y: 78, w: 226, h: 46 };
		return undefined;
	}
	if (_cnt == 3) {
		if (_rel == 1) return { x: 28,   y: 260, w: 186, h: 46 };
		if (_rel == 2) return { x: 1066, y: 260, w: 186, h: 46 };
		return undefined;
	}
	switch (_rel) {
		case 1: return { x: 28,   y: 260, w: 186, h: 46 };
		case 2: return { x: 547,  y: 78,  w: 186, h: 46 };
		case 3: return { x: 1066, y: 260, w: 186, h: 46 };
	}
	return undefined;
}

function ui_get_seat_panel_rect(_rel) {
	return ui_get_seat_panel_rect_n(_rel, 4);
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
