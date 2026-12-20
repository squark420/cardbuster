/// @description Full 1280x720 GUI rendering, mouse/keyboard input, clipboard IP paste, and tooltips

function ui_init() {
	ui_focus_field = ""; // "nick", "ip", "port", "dev_pass"
	ui_selected_uids = [];
	ui_bid_input = 1;
	ui_limit_input = 10;
	ui_starter_choice = 0;
	local_prev_phase = -1;
	local_prev_seat = -1;
	dev_prompt_open = false;
	dev_pass_input = "";
	ui_tooltip_text = "";
	ui_tooltip_x = 0;
	ui_tooltip_y = 0;
	esc_menu_open = false;
	ui_help_open = false;
	ui_music_dragging = false;
	ui_volume_dragging = false;
	ui_input_blocked = false;
	ui_deck_tracker_open = false;
	ui_mc_cache = undefined;
	ui_tracker_cache = undefined;
	ui_hand_strength_cache = undefined;
	ui_hover_bust_cache = undefined;
	ui_hover_bust_uid = -1;
	ui_bs_hold_frames = 0;
}

function ui_toggle_fullscreen() {
	if (!is_borderless_fs) {
		saved_win_x = window_get_x();
		saved_win_y = window_get_y();
		saved_win_w = window_get_width();
		saved_win_h = window_get_height();
		var _dw = display_get_width();
		var _dh = display_get_height();
		window_set_showborder(false);
		window_set_rectangle(0, 0, _dw, _dh);
		is_borderless_fs = true;
	} else {
		window_set_showborder(true);
		window_set_rectangle(saved_win_x, saved_win_y, max(960, saved_win_w), max(540, saved_win_h));
		is_borderless_fs = false;
	}
	prev_win_w = -1;
	prev_win_h = -1;
}

function ui_sync_display_scaling() {
	var _ww = window_get_width();
	var _wh = window_get_height();
	if (_ww <= 0 || _wh <= 0) return;
	if (_ww == prev_win_w && _wh == prev_win_h) return;

	prev_win_w = _ww;
	prev_win_h = _wh;
	surface_resize(application_surface, _ww, _wh);

	var _sc = min(_ww / 1280, _wh / 720);
	var _ox = floor((_ww - 1280 * _sc) * 0.5);
	var _oy = floor((_wh - 720 * _sc) * 0.5);
	display_set_gui_maximize(_sc, _sc, _ox, _oy);
}

function ui_point_in_rect(_px, _py, _x1, _y1, _x2, _y2) {
	return (_px >= _x1 && _px <= _x2 && _py >= _y1 && _py <= _y2);
}

function ui_draw_button(_x, _y, _w, _h, _label, _enabled, _bg_col, _border_col) {
	var _mx = device_mouse_x_to_gui(0);
	var _my = device_mouse_y_to_gui(0);
	var _hov = !ui_input_blocked && _enabled && ui_point_in_rect(_mx, _my, _x, _y, _x + _w, _y + _h);
	var _clicked = _hov && mouse_check_button_pressed(mb_left);

	var _fill = _enabled ? (_hov ? merge_color(_bg_col, c_white, 0.16) : _bg_col) : make_color_rgb(35, 38, 44);
	var _brd  = _enabled ? (_hov ? c_white : _border_col) : make_color_rgb(70, 74, 84);
	var _txt  = _enabled ? c_white : make_color_rgb(130, 135, 145);

	draw_set_color(_fill);
	draw_rectangle(_x, _y, _x + _w, _y + _h, false);
	draw_set_color(_brd);
	draw_rectangle(_x, _y, _x + _w, _y + _h, true);

	draw_set_font(ui_font_md);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(_txt);
	draw_text(_x + _w * 0.5, _y + _h * 0.5, _label);

	if (_clicked) {
		sfx_click_ui();
	}

	return _clicked;
}

function ui_draw_button_fit(_x, _y, _w, _h, _label, _enabled, _bg_col, _border_col, _font = ui_font_sm) {
	var _mx = device_mouse_x_to_gui(0);
	var _my = device_mouse_y_to_gui(0);
	var _hov = !ui_input_blocked && _enabled && ui_point_in_rect(_mx, _my, _x, _y, _x + _w, _y + _h);
	var _clicked = _hov && mouse_check_button_pressed(mb_left);

	var _fill = _enabled ? (_hov ? merge_color(_bg_col, c_white, 0.16) : _bg_col) : make_color_rgb(35, 38, 44);
	var _brd  = _enabled ? (_hov ? c_white : _border_col) : make_color_rgb(70, 74, 84);
	var _txt  = _enabled ? c_white : make_color_rgb(130, 135, 145);

	draw_set_color(_fill);
	draw_rectangle(_x, _y, _x + _w, _y + _h, false);
	draw_set_color(_brd);
	draw_rectangle(_x, _y, _x + _w, _y + _h, true);

	draw_set_font(_font);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(_txt);
	var _sc = min(1.0, max(0.1, (_w - 10) / max(1, string_width(_label))));
	draw_text_transformed(_x + _w * 0.5, _y + _h * 0.5, _label, _sc, _sc, 0);

	if (_clicked) {
		sfx_click_ui();
	}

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

	draw_set_font(ui_font_sm);
	draw_set_halign(fa_left);
	draw_set_valign(fa_bottom);
	draw_set_color(c_ltgray);
	draw_text(_x, _y - 4, _label);

	draw_set_color(_active ? make_color_rgb(30, 42, 58) : make_color_rgb(20, 24, 32));
	draw_rectangle(_x, _y, _x + _w, _y + _h, false);
	draw_set_color(_active ? make_color_rgb(80, 200, 245) : make_color_rgb(75, 85, 105));
	draw_rectangle(_x, _y, _x + _w, _y + _h, true);

	var _shown = _value;
	if (_active && ((current_time div 450) mod 2 == 0)) {
		_shown += "|";
	}
	draw_set_font(ui_font_md);
	var _max_tw = max(16, _w - 20);
	while (string_length(_shown) > 1 && string_width(_shown) > _max_tw) {
		_shown = string_delete(_shown, 1, 1);
	}
	draw_set_halign(fa_left);
	draw_set_valign(fa_middle);
	draw_set_color(c_white);
	draw_text(_x + 10, _y + _h * 0.5, _shown);
}

function ui_process_text_typing() {
	if (ui_focus_field == "") return;

	// Handle Ctrl+V paste (especially handy for Hamachi IP addresses)
	if (keyboard_check(vk_control) && keyboard_check_pressed(ord("V"))) {
		if (clipboard_has_text()) {
			var _clip = string_trim(clipboard_get_text());
			if (ui_focus_field == "nick") local_nick = string_copy(local_nick + _clip, 1, 16);
			if (ui_focus_field == "ip") connect_ip = string_copy(_clip, 1, 40);
			if (ui_focus_field == "port") connect_port_str = string_digits(_clip);
			if (ui_focus_field == "dev_pass") dev_pass_input = string_copy(dev_pass_input + _clip, 1, 24);
			keyboard_string = "";
		}
		return;
	}

	var _cur = "";
	if (ui_focus_field == "nick") _cur = local_nick;
	else if (ui_focus_field == "ip") _cur = connect_ip;
	else if (ui_focus_field == "port") _cur = connect_port_str;
	else if (ui_focus_field == "dev_pass") _cur = dev_pass_input;

	if (keyboard_check(vk_backspace)) {
		var _do_bs = false;
		if (keyboard_check_pressed(vk_backspace)) {
			_do_bs = true;
			ui_bs_hold_frames = 0;
		} else {
			ui_bs_hold_frames++;
			if (ui_bs_hold_frames >= 18 && ((ui_bs_hold_frames - 18) mod 3 == 0)) {
				_do_bs = true;
			}
		}
		if (_do_bs && string_length(_cur) > 0) {
			_cur = string_delete(_cur, string_length(_cur), 1);
		}
		keyboard_string = "";
	} else {
		ui_bs_hold_frames = 0;
		if (keyboard_string != "") {
			// Append printable ASCII + Polish chars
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
					} else if (ui_focus_field == "dev_pass") {
						if (string_length(_cur) < 24) _cur += _ch;
					}
				}
			}
			keyboard_string = "";
		}
	}

	if (ui_focus_field == "nick") local_nick = _cur;
	else if (ui_focus_field == "ip") connect_ip = _cur;
	else if (ui_focus_field == "port") connect_port_str = _cur;
	else if (ui_focus_field == "dev_pass") dev_pass_input = _cur;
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
		if (dev_mode) {
			var _persp_nick = (_st.your_seat >= 0) ? _st.players[_st.your_seat].nick : local_nick;
			_cap += " [DEV SOLO] | Perspektywa: " + _persp_nick + " [" + _tname + "]";
		} else {
			_cap += " | " + local_nick + " [" + _tname + "]";
			if (_st.phase == PHASE_PLAY || _st.phase == PHASE_BIDDING || _st.phase == PHASE_SEMI_TRADE || _st.phase == PHASE_SET_LIMIT) {
				var _my_turn = (_st.active_seat == _st.your_seat);
				if (_my_turn && !_st.match_paused) {
					_cap += " -- [TWOJA KOLEJ!]";
				}
			}
		}
	}
	window_set_caption(_cap);
}

function ui_draw_tooltip() {
	if (ui_tooltip_text == "") return;
	draw_set_font(ui_font_sm);
	var _tw = min(380, string_width_ext(ui_tooltip_text, 18, 360) + 20);
	var _th = string_height_ext(ui_tooltip_text, 18, 360) + 16;
	var _tx = clamp(ui_tooltip_x + 14, 8, 1280 - _tw - 8);
	var _ty = clamp(ui_tooltip_y - _th - 10, 8, 720 - _th - 8);

	draw_set_color(make_color_rgb(12, 15, 22));
	draw_rectangle(_tx, _ty, _tx + _tw, _ty + _th, false);
	draw_set_color(make_color_rgb(110, 210, 240));
	draw_rectangle(_tx, _ty, _tx + _tw, _ty + _th, true);

	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(c_white);
	draw_text_ext(_tx + 10, _ty + 8, ui_tooltip_text, 18, 360);
}

function ui_draw_audio_sliders(_sx, _sy, _sw, _gap_y) {
	var _mx = device_mouse_x_to_gui(0);
	var _my = device_mouse_y_to_gui(0);
	var _sh = 14;

	// 1. Music Volume Slider
	draw_set_font(ui_font_md);
	draw_set_halign(fa_left);
	draw_set_valign(fa_bottom);
	draw_set_color(c_white);
	draw_text(_sx, _sy - 8, "Muzyka: " + string(round(music_volume * 100)) + "%");

	if (!ui_input_blocked && mouse_check_button_pressed(mb_left) && ui_point_in_rect(_mx, _my, _sx - 10, _sy - 10, _sx + _sw + 10, _sy + _sh + 10)) {
		ui_music_dragging = true;
	}
	if (ui_music_dragging) {
		if (mouse_check_button(mb_left)) {
			audio_set_music_volume(clamp((_mx - _sx) / _sw, 0, 1));
		} else {
			ui_music_dragging = false;
		}
	}
	draw_set_color(make_color_rgb(35, 42, 54));
	draw_rectangle(_sx, _sy, _sx + _sw, _sy + _sh, false);
	draw_set_color(make_color_rgb(165, 110, 245));
	draw_rectangle(_sx, _sy, _sx + _sw * music_volume, _sy + _sh, false);
	draw_set_color(make_color_rgb(95, 115, 145));
	draw_rectangle(_sx, _sy, _sx + _sw, _sy + _sh, true);
	var _mkx = _sx + _sw * music_volume;
	draw_set_color(ui_music_dragging ? c_white : make_color_rgb(230, 215, 255));
	draw_rectangle(_mkx - 7, _sy + _sh * 0.5 - 11, _mkx + 7, _sy + _sh * 0.5 + 11, false);

	// 2. SFX Volume Slider
	var _sfy = _sy + _gap_y;
	draw_set_font(ui_font_md);
	draw_set_halign(fa_left);
	draw_set_valign(fa_bottom);
	draw_set_color(c_white);
	draw_text(_sx, _sfy - 8, "SFX: " + string(round(sfx_volume * 100)) + "%");

	if (!ui_input_blocked && mouse_check_button_pressed(mb_left) && ui_point_in_rect(_mx, _my, _sx - 10, _sfy - 10, _sx + _sw + 10, _sfy + _sh + 10)) {
		ui_volume_dragging = true;
	}
	if (ui_volume_dragging) {
		if (mouse_check_button(mb_left)) {
			audio_set_sfx_volume(clamp((_mx - _sx) / _sw, 0, 1));
		} else {
			ui_volume_dragging = false;
			sfx_click_ui();
		}
	}
	draw_set_color(make_color_rgb(35, 42, 54));
	draw_rectangle(_sx, _sfy, _sx + _sw, _sfy + _sh, false);
	draw_set_color(make_color_rgb(80, 185, 250));
	draw_rectangle(_sx, _sfy, _sx + _sw * sfx_volume, _sfy + _sh, false);
	draw_set_color(make_color_rgb(95, 115, 145));
	draw_rectangle(_sx, _sfy, _sx + _sw, _sfy + _sh, true);
	var _kx = _sx + _sw * sfx_volume;
	draw_set_color(ui_volume_dragging ? c_white : make_color_rgb(230, 240, 255));
	draw_rectangle(_kx - 7, _sfy + _sh * 0.5 - 11, _kx + 7, _sfy + _sh * 0.5 + 11, false);
}

function ui_draw_menu() {
	ui_process_text_typing();

	draw_set_color(make_color_rgb(15, 18, 24));
	draw_rectangle(0, 0, 1280, 720, false);

	// Title header
	draw_set_font(ui_font_xl);
	draw_set_halign(fa_center);
	draw_set_valign(fa_top);
	draw_set_color(make_color_rgb(240, 200, 80));
	draw_text(640, 56, "KARCIANKA 2v2 -- BLEF I RYZYKO");

	var _fs_lbl = is_borderless_fs ? "TRYB OKNA (F11)" : "PELNY EKRAN (F11)";
	if (ui_draw_button(1040, 20, 220, 38, _fs_lbl, true, make_color_rgb(35, 45, 62), make_color_rgb(95, 130, 175))) {
		ui_toggle_fullscreen();
	}
	var _mute_lbl = audio_muted ? "DZWIEK: OFF [M]" : "DZWIEK: ON [M]";
	if (ui_draw_button(20, 20, 170, 38, _mute_lbl, true, audio_muted ? make_color_rgb(95, 40, 45) : make_color_rgb(35, 58, 62), audio_muted ? make_color_rgb(220, 95, 100) : make_color_rgb(95, 200, 190))) {
		audio_toggle_mute();
	}

	// Left side Audio panel in Main Menu
	var _ax = 20, _ay = 146, _aw = 260, _ah = 228;
	draw_set_color(make_color_rgb(22, 26, 36));
	draw_rectangle(_ax, _ay, _ax + _aw, _ay + _ah, false);
	draw_set_color(make_color_rgb(70, 90, 120));
	draw_rectangle(_ax, _ay, _ax + _aw, _ay + _ah, true);
	draw_set_font(ui_font_md);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(make_color_rgb(240, 200, 80));
	draw_text(_ax + 16, _ay + 12, "AUDIO");

	ui_draw_audio_sliders(_ax + 16, _ay + 54, _aw - 32, 56);

	draw_set_font(ui_font_sm);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(c_ltgray);
	draw_text(_ax + 16, _ay + 148, audio_get_track_label());
	if (ui_draw_button(_ax + 16, _ay + 174, _aw - 32, 36, "NASTEPNY UTWOR [N]", true, make_color_rgb(48, 42, 76), make_color_rgb(165, 130, 240))) {
		audio_next_track();
	}

	draw_set_font(ui_font_md);
	draw_set_halign(fa_center);
	draw_set_valign(fa_top);
	draw_set_color(c_ltgray);
	draw_text(640, 102, "Listen Server TCP (Host + 3 Klientow) | Localhost / LAN / Hamachi");

	// Center Card Panel
	var _px = 300, _py = 146, _pw = 680, _ph = 446;
	draw_set_color(make_color_rgb(22, 26, 36));
	draw_rectangle(_px, _py, _px + _pw, _py + _ph, false);
	draw_set_color(make_color_rgb(70, 90, 120));
	draw_rectangle(_px, _py, _px + _pw, _py + _ph, true);

	ui_draw_text_input("nick", _px + 36, _py + 46, 608, 40, local_nick, "Twoj Nick:");
	ui_draw_text_input("ip",   _px + 36, _py + 126, 430, 40, connect_ip, "IP Serwera (Ctrl+V z Hamachi / 127.0.0.1):");
	ui_draw_text_input("port", _px + 486, _py + 126, 158, 40, connect_port_str, "Port TCP:");

	var _port = max(1024, min(65535, real((connect_port_str == "") ? string(GAME_PORT_DEFAULT) : connect_port_str)));

	if (ui_draw_button(_px + 36, _py + 194, 290, 52, "HOSTUJ MECZ", true, make_color_rgb(38, 110, 75), make_color_rgb(90, 220, 145))) {
		net_start_host(_port);
	}
	if (ui_draw_button(_px + 354, _py + 194, 290, 52, "DOLACZ DO HOSTA", true, make_color_rgb(42, 82, 138), make_color_rgb(100, 180, 255))) {
		net_start_client(connect_ip, _port);
	}
	if (ui_draw_button(_px + 36, _py + 258, 608, 44, "GRAJ SOLO (SOJUSZNIK TACTICAL vs 2 SAFE)", true, make_color_rgb(68, 52, 112), make_color_rgb(165, 135, 245))) {
		net_start_solo_bots();
	}

	// Status banner
	draw_set_font(ui_font_md);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(make_color_rgb(245, 195, 90));
	draw_text_ext(640, _py + 324, status_banner, 18, _pw - 72);

	// Network tip
	draw_set_font(ui_font_sm);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(c_ltgray);
	draw_text_ext(_px + 36, _py + 352, "Wskazowka do gry na odleglosc: zainstalujcie darmowe Hamachi (do 5 osob), polaczcie sie do jednej sieci, Host klika HOSTUJ MECZ, a reszta wkleja jego IPv4 (25.x.x.x).", 18, 608);

	// Temporary Developer Mode (Solo Hotseat) toggle + password prompt
	if (ui_draw_button(_px, 618, 250, 42, "TRYB DEWELOPERA (SOLO)", true, make_color_rgb(56, 44, 78), make_color_rgb(165, 120, 235))) {
		dev_prompt_open = !dev_prompt_open;
		dev_pass_input = "";
		keyboard_string = "";
		if (dev_prompt_open) {
			ui_focus_field = "dev_pass";
		} else if (ui_focus_field == "dev_pass") {
			ui_focus_field = "";
		}
	}

	if (dev_prompt_open) {
		var _masked = string_repeat("*", string_length(dev_pass_input));
		ui_draw_text_input("dev_pass", _px + 266, 618, 274, 42, _masked, "Haslo Dev:");
		var _submit_dev = ui_draw_button(_px + 556, 618, 124, 42, "WEJDZ", true, make_color_rgb(45, 105, 78), make_color_rgb(100, 230, 150));
		if (ui_focus_field == "dev_pass" && keyboard_check_pressed(vk_enter)) {
			_submit_dev = true;
		}
		if (_submit_dev) {
			if (dev_pass_input == "squark") {
				dev_prompt_open = false;
				dev_pass_input = "";
				ui_focus_field = "";
				net_start_dev_solo();
			} else {
				status_banner = "Bledne haslo trybu developera.";
				dev_pass_input = "";
				keyboard_string = "";
			}
		}
	}
}

function ui_draw_lobby(_st) {
	draw_set_color(make_color_rgb(15, 18, 24));
	draw_rectangle(0, 0, 1280, 720, false);

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(make_color_rgb(240, 200, 80));
	draw_text(48, 32, "LOBBY 2v2 -- WYBOR MIEJSC I ZASAD");

	draw_set_font(ui_font_md);
	draw_set_color(c_ltgray);
	draw_text(48, 78, _st.log_msg);

	// Left Panel: 4 Seats (Alternating A1 - B1 - A2 - B2)
	var _sx = 48, _sy = 130, _sw = 580, _sh = 98;
	var _connected_cnt = 0;
	var _human_cnt = 0;
	var _has_bots = false;
	for (var _s = 0; _s < 4; _s++) {
		var _p = _st.players[_s];
		if (_p.connected) {
			_connected_cnt++;
			if (variable_struct_exists(_p, "is_bot") && _p.is_bot) _has_bots = true;
			else _human_cnt++;
		}
		var _team = seat_get_team(_s);
		var _ry = _sy + _s * 116;
		var _tcol = (_team == 0) ? make_color_rgb(65, 165, 240) : make_color_rgb(235, 90, 90);
		var _is_me = (_s == _st.your_seat);

		draw_set_color(make_color_rgb(24, 29, 38));
		draw_rectangle(_sx, _ry, _sx + _sw, _ry + _sh, false);
		draw_set_color(_is_me ? make_color_rgb(245, 215, 75) : _tcol);
		draw_rectangle(_sx, _ry, _sx + _sw, _ry + _sh, true);

		draw_set_font(ui_font_md);
		draw_set_halign(fa_left);
		draw_set_valign(fa_top);
		draw_set_color(_tcol);
		var _slot_lbl = "Miejsce " + string(_s + 1) + " (" + team_get_name(_team) + ")";
		draw_text(_sx + 18, _ry + 14, _slot_lbl);

		draw_set_font(ui_font_lg);
		draw_set_color(_p.connected ? c_white : make_color_rgb(100, 110, 125));
		var _is_bot_seat = (variable_struct_exists(_p, "is_bot") && _p.is_bot);
		var _bot_tag = _is_bot_seat ? ((variable_struct_exists(_p, "bot_style") && _p.bot_style == "tactical") ? " [BOT TAC]" : " [BOT SAFE]") : "";
		var _pname = _p.connected ? (_p.nick + (_p.is_host_seat ? " [HOST]" : "") + _bot_tag + (_is_me ? " [TY]" : "")) : "-- Wolne miejsce --";
		draw_text(_sx + 18, _ry + 44, _pname);

		if (!_p.connected) {
			if (ui_draw_button(_sx + _sw - 170, _ry + 24, 150, 48, "USIADZ TUTAJ", true, make_color_rgb(42, 65, 95), _tcol)) {
				net_client_send_action({ kind: "SWAP_SEAT", target_seat: _s });
			}
		}
	}

	// Right Panel: Match Settings
	var _rx = 668, _ry = 130, _rw = 564, _rh = 446;
	draw_set_color(make_color_rgb(22, 26, 35));
	draw_rectangle(_rx, _ry, _rx + _rw, _ry + _rh, false);
	draw_set_color(make_color_rgb(75, 90, 115));
	draw_rectangle(_rx, _ry, _rx + _rw, _ry + _rh, true);

	var _am_host = (_st.your_seat == _st.host_seat);

	draw_set_font(ui_font_lg);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(c_white);
	draw_text(_rx + 22, _ry + 18, "Tryb Gry:");

	for (var _m = 0; _m < MODE_COUNT; _m++) {
		var _bx = _rx + 22 + _m * 266;
		var _sel = (_st.mode_id == _m);
		var _bcol = _sel ? make_color_rgb(42, 105, 85) : make_color_rgb(30, 35, 45);
		var _brd  = _sel ? make_color_rgb(100, 235, 165) : make_color_rgb(70, 80, 95);
		if (ui_draw_button(_bx, _ry + 48, 254, 38, mode_get_name(_m), _am_host, _bcol, _brd)) {
			net_client_send_action({ kind: "SET_CONFIG", mode_id: _m });
		}
	}
	draw_set_color(make_color_rgb(16, 20, 28));
	draw_rectangle(_rx + 22, _ry + 94, _rx + _rw - 22, _ry + 146, false);
	draw_set_color(make_color_rgb(52, 70, 92));
	draw_rectangle(_rx + 22, _ry + 94, _rx + _rw - 22, _ry + 146, true);
	draw_set_font(ui_font_sm);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(c_ltgray);
	draw_text_ext(_rx + 32, _ry + 100, mode_get_desc(_st.mode_id), 15, _rw - 56);

	draw_set_font(ui_font_md);
	draw_set_color(c_white);
	draw_text(_rx + 22, _ry + 162, "Wariant Startu Rundy:");
	var _sv_short = ["Stawka HP (25 HP)", "Kapitan (10 HP)"];
	for (var _sv = 0; _sv < START_VAR_COUNT; _sv++) {
		var _svx = _rx + 22 + _sv * 266;
		var _svsel = (_st.start_variant == _sv);
		if (ui_draw_button(_svx, _ry + 190, 254, 38, _sv_short[_sv], _am_host, _svsel ? make_color_rgb(48, 88, 145) : make_color_rgb(30, 35, 45), _svsel ? make_color_rgb(110, 195, 255) : make_color_rgb(70, 80, 95))) {
			net_client_send_action({ kind: "SET_CONFIG", start_variant: _sv });
		}
	}
	draw_set_color(make_color_rgb(16, 20, 28));
	draw_rectangle(_rx + 22, _ry + 236, _rx + _rw - 22, _ry + 292, false);
	draw_set_color(make_color_rgb(52, 70, 92));
	draw_rectangle(_rx + 22, _ry + 236, _rx + _rw - 22, _ry + 292, true);
	draw_set_font(ui_font_sm);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(c_ltgray);
	draw_text_ext(_rx + 32, _ry + 244, start_variant_get_name(_st.start_variant) + ": " + start_variant_get_desc(_st.start_variant), 16, _rw - 64);

	draw_set_font(ui_font_md);
	draw_set_color(c_white);
	draw_text(_rx + 22, _ry + 314, "Timer Tury:");
	var _timers = [0, 30, 60];
	var _tlabels = ["Wylaczony", "30s", "60s"];
	for (var _ti = 0; _ti < 3; _ti++) {
		var _tx = _rx + 22 + _ti * 176;
		var _tsel = (_st.turn_timer_sec == _timers[_ti]);
		if (ui_draw_button(_tx, _ry + 344, 168, 40, _tlabels[_ti], _am_host, _tsel ? make_color_rgb(120, 90, 38) : make_color_rgb(30, 35, 45), _tsel ? make_color_rgb(245, 200, 80) : make_color_rgb(70, 80, 95))) {
			net_client_send_action({ kind: "SET_CONFIG", turn_timer_sec: _timers[_ti] });
		}
	}

	// Bottom bar buttons
	if (ui_draw_button(48, 620, 220, 52, "ROZLACZ / MENU", true, make_color_rgb(95, 38, 42), make_color_rgb(220, 90, 95))) {
		net_close_all();
		return;
	}

	if (_am_host) {
		if (_has_bots) {
			if (ui_draw_button(284, 620, 364, 52, "USUN BOTY (4 GRACZY)", true, make_color_rgb(82, 52, 128), make_color_rgb(190, 140, 255))) {
				net_client_send_action({ kind: "TOGGLE_DUO_BOTS" });
			}
		} else {
			if (ui_draw_button(284, 620, 176, 52, "DUO (vs 2 SAFE)", (_human_cnt <= 2), make_color_rgb(38, 62, 92), make_color_rgb(100, 175, 240))) {
				net_client_send_action({ kind: "TOGGLE_DUO_BOTS" });
			}
			if (ui_draw_button(468, 620, 180, 52, "SOLO (TAC vs 2 SAFE)", (_human_cnt == 1), make_color_rgb(68, 52, 112), make_color_rgb(165, 135, 245))) {
				net_client_send_action({ kind: "TOGGLE_SOLO_BOTS" });
			}
		}

		var _can_start = (_connected_cnt == 4);
		var _start_lbl = _can_start ? "START MECZU (4/4)" : ("CZEKAM NA GRACZY (" + string(_connected_cnt) + "/4)");
		if (ui_draw_button(668, 610, 564, 62, _start_lbl, _can_start, make_color_rgb(38, 125, 78), make_color_rgb(100, 240, 150))) {
			net_client_send_action({ kind: "START_MATCH" });
		}
	} else {
		draw_set_font(ui_font_md);
		draw_set_halign(fa_right);
		draw_set_valign(fa_middle);
		draw_set_color(c_ltgray);
		draw_text(1232, 641, "Oczekiwanie na start meczu przez Hosta (" + string(_connected_cnt) + "/4)...");
	}
}

function ui_get_next_turn_seat(_st) {
	if (_st.phase == PHASE_PLAY) {
		return (_st.active_seat + _st.turn_dir + 8) mod 4;
	}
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

function ui_draw_seat_panel(_st, _seat_idx, _x, _y, _w, _h, _role_tag, _is_next = false) {
	var _p = _st.players[_seat_idx];
	var _team = seat_get_team(_seat_idx);
	var _tcol = (_team == 0) ? make_color_rgb(75, 175, 245) : make_color_rgb(240, 95, 95);
	var _is_act = (_st.active_seat == _seat_idx);
	var _is_winner = (_st.bid_winner == _seat_idx);
	var _show_next = (_is_next && !_is_act);

	var _bg = _is_act ? make_color_rgb(38, 46, 62) : (_show_next ? make_color_rgb(24, 34, 46) : make_color_rgb(18, 22, 30));
	var _brd = _is_act ? make_color_rgb(245, 215, 75) : (_show_next ? make_color_rgb(95, 200, 235) : merge_color(_tcol, make_color_rgb(35, 42, 55), 0.45));

	draw_set_color(_bg);
	draw_rectangle(_x, _y, _x + _w, _y + _h, false);
	draw_set_color(_brd);
	draw_rectangle(_x, _y, _x + _w, _y + _h, true);
	if (_is_act) {
		draw_rectangle(_x - 1, _y - 1, _x + _w + 1, _y + _h + 1, true);
	}

	if (_is_act || _show_next) {
		var _tag_txt = _is_act ? "GRA" : "NAST.";
		var _tag_w = _is_act ? 40 : 48;
		var _tag_bg = _is_act ? make_color_rgb(85, 68, 20) : make_color_rgb(20, 62, 82);
		var _tag_fg = _is_act ? make_color_rgb(255, 225, 95) : make_color_rgb(125, 225, 255);
		draw_set_color(_tag_bg);
		draw_rectangle(_x + _w - _tag_w - 6, _y + 6, _x + _w - 6, _y + 22, false);
		draw_set_color(_tag_fg);
		draw_rectangle(_x + _w - _tag_w - 6, _y + 6, _x + _w - 6, _y + 22, true);
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_text(_x + _w - _tag_w * 0.5 - 6, _y + 14, _tag_txt);
	}

	draw_set_font(ui_font_sm);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(_tcol);
	draw_text(_x + 10, _y + 6, _role_tag + " | " + team_get_name(_team));

	draw_set_font(ui_font_md);
	draw_set_color(_p.connected ? c_white : make_color_rgb(235, 85, 85));
	var _is_bot_p = (variable_struct_exists(_p, "is_bot") && _p.is_bot);
	var _bot_ptag = _is_bot_p ? ((variable_struct_exists(_p, "bot_style") && _p.bot_style == "tactical") ? " [TAC]" : " [SAFE]") : "";
	var _nstr = _p.nick + _bot_ptag + (_p.connected ? "" : " [ROZL.]");
	draw_text(_x + 10, _y + 24, _nstr);

	draw_set_font(ui_font_sm);
	draw_set_color(c_ltgray);
	var _info = "Karty: " + string(_p.hand_count);
	if (_is_winner) _info += " | KAPITAN";
	if (_st.phase == PHASE_PLAY && _is_act && variable_struct_exists(_st, "forced_plays_left") && _st.forced_plays_left >= 2) _info += " | PRZYMUS x2";
	if (_st.phase == PHASE_BIDDING && _p.passed) _info += " | PAS";
	draw_text(_x + 10, _y + 48, _info);
}

function ui_draw_top_hud(_st) {
	var _mx = device_mouse_x_to_gui(0);
	var _my = device_mouse_y_to_gui(0);

	draw_set_color(make_color_rgb(18, 22, 30));
	draw_rectangle(0, 0, 1280, 62, false);
	draw_set_color(make_color_rgb(60, 72, 95));
	draw_line(0, 62, 1280, 62);

	var _my_team = seat_get_team(_st.your_seat);
	var _max_hp = variable_struct_exists(_st, "start_hp") ? max(1, _st.start_hp) : TEAM_START_HP;
	var _seg_step = (_max_hp > 20) ? 9 : ((_max_hp > 10) ? 11 : 22);
	var _seg_w = (_max_hp > 20) ? 7 : ((_max_hp > 10) ? 9 : 18);

	// Team A HP (left) with smooth lerp & white damage flash
	var _hp_a_disp = ceil(max(0, ui_hp_lerp[0]));
	draw_set_font(ui_font_md);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(make_color_rgb(80, 185, 250));
	draw_text(20, 8, "Druzyna A" + ((_my_team == 0) ? " (WY)" : "") + ": " + string(_hp_a_disp) + "/" + string(_max_hp) + " HP");
	for (var _i = 0; _i < _max_hp; _i++) {
		var _bx = 20 + _i * _seg_step;
		draw_set_color(make_color_rgb(35, 42, 52));
		draw_rectangle(_bx, 34, _bx + _seg_w, 50, false);
		var _fill_a = clamp(ui_hp_lerp[0] - _i, 0, 1);
		if (_fill_a > 0.01) {
			draw_set_color(make_color_rgb(65, 175, 245));
			draw_rectangle(_bx, 34, _bx + _seg_w * _fill_a, 50, false);
		}
	}
	if (ui_hp_white_flash[0] > 0.01) {
		draw_set_alpha(ui_hp_white_flash[0] * 0.85);
		draw_set_color(c_white);
		draw_rectangle(18, 32, 238, 52, false);
		draw_set_alpha(1.0);
	}

	// Team B HP (right) with smooth lerp & white damage flash (shifted left slightly from FPS counter)
	var _hp_b_disp = ceil(max(0, ui_hp_lerp[1]));
	draw_set_halign(fa_right);
	draw_set_color(make_color_rgb(240, 95, 95));
	draw_text(1236, 8, "Druzyna B" + ((_my_team == 1) ? " (WY)" : "") + ": " + string(_hp_b_disp) + "/" + string(_max_hp) + " HP");
	for (var _j = 0; _j < _max_hp; _j++) {
		var _rx = 1260 - _seg_w - _j * _seg_step;
		draw_set_color(make_color_rgb(35, 42, 52));
		draw_rectangle(_rx, 34, _rx + _seg_w, 50, false);
		var _fill_b = clamp(ui_hp_lerp[1] - _j, 0, 1);
		if (_fill_b > 0.01) {
			draw_set_color(make_color_rgb(235, 85, 85));
			draw_rectangle(_rx + _seg_w * (1 - _fill_b), 34, _rx + _seg_w, 50, false);
		}
	}
	if (ui_hp_white_flash[1] > 0.01) {
		draw_set_alpha(ui_hp_white_flash[1] * 0.85);
		draw_set_color(c_white);
		draw_rectangle(1042, 32, 1262, 52, false);
		draw_set_alpha(1.0);
	}

	// Quick corner controls: Mute [M], Help [H], and Deck Tracker [Tab] (Counting mode only)
	if (ui_draw_button(260, 14, 108, 34, audio_muted ? "MUTE [M]" : "AUDIO [M]", true, audio_muted ? make_color_rgb(95, 38, 42) : make_color_rgb(30, 44, 54), audio_muted ? make_color_rgb(225, 90, 95) : make_color_rgb(90, 195, 190))) {
		audio_toggle_mute();
	}
	if (ui_draw_button(374, 14, 58, 34, "?[H]", true, ui_help_open ? make_color_rgb(58, 86, 128) : make_color_rgb(28, 36, 48), make_color_rgb(145, 190, 245))) {
		ui_help_open = !ui_help_open;
	}
	if (_st.mode_id == MODE_COUNTING && _st.phase >= PHASE_BIDDING && _st.phase <= PHASE_PLAY) {
		var _dt_col = ui_deck_tracker_open ? make_color_rgb(48, 92, 130) : make_color_rgb(28, 36, 48);
		if (ui_draw_button(912, 14, 114, 34, "TALIA [Tab]", true, _dt_col, make_color_rgb(100, 195, 245))) {
			ui_deck_tracker_open = !ui_deck_tracker_open;
		}
	} else if (_st.mode_id == MODE_BLUFF && _st.phase >= PHASE_BIDDING && _st.phase <= PHASE_PLAY) {
		var _bp_col = ui_deck_tracker_open ? make_color_rgb(95, 72, 26) : make_color_rgb(28, 36, 48);
		if (ui_draw_button_fit(848, 14, 180, 34, "Karty w rundzie [Tab]", true, _bp_col, make_color_rgb(245, 200, 95), ui_font_sm)) {
			ui_deck_tracker_open = !ui_deck_tracker_open;
		}
	}

	// Center round + modifier badge
	var _mdef = modifier_get(_st.mod_id);
	draw_set_font(ui_font_sm);
	draw_set_halign(fa_center);
	draw_set_valign(fa_top);
	draw_set_color(c_white);
	draw_text(640, 9, "Runda " + string(_st.round_number) + "  |  " + mode_get_name(_st.mode_id));

	// Modifier pill (hoverable)
	var _mx1 = 440, _my1 = 31, _mx2 = 840, _my2 = 55;
	draw_set_color(make_color_rgb(42, 34, 62));
	draw_rectangle(_mx1, _my1, _mx2, _my2, false);
	draw_set_color(make_color_rgb(175, 120, 245));
	draw_rectangle(_mx1, _my1, _mx2, _my2, true);
	draw_set_font(ui_font_sm);
	draw_set_valign(fa_middle);
	draw_set_color(make_color_rgb(230, 195, 255));
	var _mod_txt = "Modyfikator: " + _mdef.name;
	if (_st.turn_timer_sec > 0) {
		_mod_txt += "  |  Czas: " + string(max(0, _st.timer_sec_left)) + "s";
	}
	draw_text(640, 43, _mod_txt);

	if (!ui_input_blocked && ui_point_in_rect(_mx, _my, _mx1, _my1, _mx2, _my2)) {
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
	var _mod_acc = modifier_get_accent_color(_st.mod_id);
	var _mx = device_mouse_x_to_gui(0);
	var _my = device_mouse_y_to_gui(0);

	draw_set_color(make_color_rgb(20, 25, 34));
	draw_rectangle(_ax, _ay, _ax + _aw, _ay + _ah, false);
	// Subtle modifier tint strip at top of arena
	draw_set_alpha(0.11);
	draw_set_color(_mod_acc);
	draw_rectangle(_ax + 1, _ay + 1, _ax + _aw - 1, _ay + 72, false);
	draw_set_alpha(1.0);
	draw_set_color(merge_color(make_color_rgb(60, 75, 100), _mod_acc, 0.48));
	draw_rectangle(_ax, _ay, _ax + _aw, _ay + _ah, true);

	// Row 1: Bank (left) | Limit (center) | Deck count (right)
	var _bank_str = _st.bank_visible ? string(_st.bank_value) : "???";
	var _hc_prev = (_st.phase == PHASE_PLAY && _st.mode_id == MODE_COUNTING) ? ui_hover_bust_cache : undefined;
	if (_st.bank_visible && _hc_prev != undefined && variable_struct_exists(_hc_prev, "preview_bank_lo")) {
		if (_hc_prev.is_surge_split) {
			_bank_str += " -> " + string(_hc_prev.preview_bank_lo) + "/" + string(_hc_prev.preview_bank_hi);
		} else {
			_bank_str += " -> " + string(_hc_prev.preview_bank_hi);
		}
	}
	var _eff_lim = variable_struct_exists(_st, "effective_limit") ? _st.effective_limit : _st.round_limit;
	var _lim_unset = (_st.phase == PHASE_BIDDING || _st.phase == PHASE_SEMI_TRADE || _st.phase == PHASE_SET_LIMIT);
	var _lim_str = _lim_unset ? "Ustalanie..." : ((_st.bank_visible && _eff_lim != _st.round_limit) ? (string(_eff_lim) + " (" + string(_st.round_limit) + ")") : string(_st.round_limit));
	if (!_lim_unset && _st.bank_visible && _hc_prev != undefined && variable_struct_exists(_hc_prev, "preview_eff_limit") && _hc_prev.preview_eff_limit != _eff_lim) {
		_lim_str = string(_eff_lim) + " -> " + string(_hc_prev.preview_eff_limit);
	}

	var _bank_col = _st.bank_visible ? merge_color(make_color_rgb(100, 235, 255), make_color_rgb(255, 55, 55), bank_risk_lerp) : make_color_rgb(245, 200, 80);
	if (bank_flash_alpha > 0.01) {
		_bank_col = merge_color(_bank_col, c_white, bank_flash_alpha);
	}
	var _bjx = (_st.bank_visible && bank_risk_lerp > 0.02) ? random_range(-1, 1) * bank_risk_lerp * 2.6 : 0;
	var _bjy = (_st.bank_visible && bank_risk_lerp > 0.02) ? random_range(-1, 1) * bank_risk_lerp * 2.6 : 0;

	draw_set_font(ui_font_lg);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(_bank_col);
	draw_text_transformed(_ax + 16 + _bjx, _ay + 10 + _bjy, "BANK: " + _bank_str, bank_pop_scale, bank_pop_scale, 0);

	draw_set_halign(fa_center);
	var _lim_col = (_st.bank_visible && _eff_lim != _st.round_limit) ? merge_color(make_color_rgb(245, 110, 175), c_white, clamp_pop_alpha) : make_color_rgb(245, 205, 85);
	draw_set_color(_lim_col);
	draw_text(_tc.cx, _ay + 10, "LIMIT: " + _lim_str);

	var _draw_cnt = variable_struct_exists(_st, "draw_pile_count") ? _st.draw_pile_count : 0;
	var _disc_cnt = variable_struct_exists(_st, "discard_pile_count") ? _st.discard_pile_count : 0;
	var _deck_lbl = "Talia: " + string(_draw_cnt) + " | Odrzucone: " + string(_disc_cnt);
	draw_set_halign(fa_right);
	draw_set_font(ui_font_sm);
	draw_set_color(c_ltgray);
	var _deck_txt_x = _dpos.cx - 22;
	var _deck_max_w = max(120, _deck_txt_x - (_tc.cx + 110));
	var _deck_sc = min(1.0, _deck_max_w / max(1, string_width(_deck_lbl)));
	draw_text_transformed(_deck_txt_x, _ay + 15, _deck_lbl, _deck_sc, _deck_sc, 0);

	// Visual deck icon for Topdeck flight origin
	if (_draw_cnt > 0) {
		draw_card_back_ex(_dpos.cx, _dpos.cy, 28, 40, "", 1, 1, 0, 0.90);
	}

	// Row 2: Compact status pills (left/right) & tactical summary (center), y = _ay+36.._ay+56
	var _pill_y = _ay + 36;
	var _pill_h = 20;
	var _status_mid_y = _pill_y + _pill_h * 0.5;
	if (_st.bank_visible && _st.next_mult > 1) {
		var _px1 = _ax + 16, _pw1 = 42;
		draw_set_color(make_color_rgb(72, 58, 16));
		draw_rectangle(_px1, _pill_y, _px1 + _pw1, _pill_y + _pill_h, false);
		draw_set_color(make_color_rgb(255, 210, 60));
		draw_rectangle(_px1, _pill_y, _px1 + _pw1, _pill_y + _pill_h, true);
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_text(_px1 + _pw1 * 0.5, _status_mid_y, "x2");
		if (!ui_input_blocked && ui_point_in_rect(_mx, _my, _px1, _pill_y, _px1 + _pw1, _pill_y + _pill_h)) {
			ui_tooltip_text = "Mnoznik x2 aktywny: podwaja wartosc kolejnej karty.";
			ui_tooltip_x = _mx;
			ui_tooltip_y = _my + 26;
		}
	} else if (_st.bank_visible && variable_struct_exists(_st, "emp_active") && _st.emp_active) {
		var _px1 = _ax + 16, _pw1 = 50;
		draw_set_color(make_color_rgb(44, 34, 78));
		draw_rectangle(_px1, _pill_y, _px1 + _pw1, _pill_y + _pill_h, false);
		draw_set_color(make_color_rgb(170, 155, 255));
		draw_rectangle(_px1, _pill_y, _px1 + _pw1, _pill_y + _pill_h, true);
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_text(_px1 + _pw1 * 0.5, _status_mid_y, "EMP");
		if (!ui_input_blocked && ui_point_in_rect(_mx, _my, _px1, _pill_y, _px1 + _pw1, _pill_y + _pill_h)) {
			ui_tooltip_text = "EMP aktywne: gasi efekt specjalny kolejnej karty.";
			ui_tooltip_x = _mx;
			ui_tooltip_y = _my + 26;
		}
	}

	if (_st.hp_stake > 0) {
		var _spw = 64, _spx2 = _ax + _aw - 52, _spx1 = _spx2 - _spw;
		draw_set_color(make_color_rgb(76, 28, 32));
		draw_rectangle(_spx1, _pill_y, _spx2, _pill_y + _pill_h, false);
		draw_set_color(make_color_rgb(255, 115, 115));
		draw_rectangle(_spx1, _pill_y, _spx2, _pill_y + _pill_h, true);
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_text(_spx1 + _spw * 0.5, _status_mid_y, "+" + string(_st.hp_stake) + " HP");
		if (!ui_input_blocked && ui_point_in_rect(_mx, _my, _spx1, _pill_y, _spx2, _pill_y + _pill_h)) {
			ui_tooltip_text = "Stawka rundy: +" + string(_st.hp_stake) + " HP doliczane przegranemu.";
			ui_tooltip_x = _mx;
			ui_tooltip_y = _my + 26;
		}
	}

	// Center tactical line (short & clean, guaranteed within 340..910)
	draw_set_font(ui_font_sm);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	if (_st.phase >= PHASE_BIDDING && _st.phase <= PHASE_SET_LIMIT && ui_hand_strength_cache != undefined) {
		var _hs = ui_hand_strength_cache;
		var _hsc = make_color_rgb(235, 195, 95);
		if (_hs.rating < 38) _hsc = make_color_rgb(245, 105, 95);
		else if (_hs.rating >= 75) _hsc = make_color_rgb(95, 245, 155);
		else if (_hs.rating >= 57) _hsc = make_color_rgb(120, 225, 255);
		draw_set_color(_hsc);
		draw_text(_ax + _aw * 0.5, _status_mid_y, "Sila: " + string(_hs.rating) + " (" + _hs.tier + ")  |  Kontr: " + string(_hs.ctrl_count));
	} else if (_st.phase == PHASE_PLAY && _st.mode_id == MODE_BLUFF) {
		draw_set_color(make_color_rgb(215, 200, 150));
		draw_text(_ax + _aw * 0.5, _status_mid_y, "Kart na stole: " + string(array_length(_st.table_plays)));
	} else if (_st.phase == PHASE_PLAY && _st.mode_id == MODE_COUNTING && ui_hover_bust_cache != undefined) {
		var _hc = ui_hover_bust_cache;
		if (_hc.self_bust_pct >= 100) {
			draw_set_color(make_color_rgb(255, 75, 75));
			draw_text(_ax + _aw * 0.5, _status_mid_y, "Self-Bust!");
		} else if (variable_struct_exists(_hc, "next_is_self") && _hc.next_is_self) {
			draw_set_color(_hc.bust_pct >= 35 ? make_color_rgb(255, 95, 75) : make_color_rgb(255, 205, 95));
			draw_text(_ax + _aw * 0.5, _status_mid_y, "Ryzyko 2. karty: " + string(_hc.bust_pct) + "%");
		} else if (_hc.next_is_partner) {
			draw_set_color(_hc.bust_pct >= 35 ? make_color_rgb(255, 95, 75) : make_color_rgb(255, 195, 95));
			draw_text(_ax + _aw * 0.5, _status_mid_y, "Ryzyko partnera: " + string(_hc.bust_pct) + "%");
		} else {
			draw_set_color(_hc.bust_pct >= 40 ? make_color_rgb(100, 245, 150) : make_color_rgb(245, 220, 120));
			draw_text(_ax + _aw * 0.5, _status_mid_y, "Bust wroga: " + string(_hc.bust_pct) + "% (" + string(_hc.deadly_num) + "/" + string(_hc.pool_total) + ")");
		}
	}

	// Row 3: Progress bar (Bank vs Limit / Bluff pressure), y = _ay+62
	var _pbar_x = _ax + 16, _pbar_y = _ay + 62, _pbar_w = _aw - 32, _pbar_h = 8;
	draw_set_color(make_color_rgb(12, 16, 24));
	draw_rectangle(_pbar_x, _pbar_y, _pbar_x + _pbar_w, _pbar_y + _pbar_h, false);
	if (_st.bank_visible && !_lim_unset) {
		var _lim_den = max(1, _eff_lim);
		var _bfrac = clamp(_st.bank_value / _lim_den, 0, 1);
		var _bbar_col = (_bfrac >= 0.9) ? make_color_rgb(255, 70, 70) : ((_bfrac >= 0.7) ? make_color_rgb(245, 185, 65) : make_color_rgb(70, 210, 240));
		draw_set_color(_bbar_col);
		draw_rectangle(_pbar_x, _pbar_y, _pbar_x + _pbar_w * _bfrac, _pbar_y + _pbar_h, false);
		if (_hc_prev != undefined && variable_struct_exists(_hc_prev, "preview_bank_hi")) {
			var _pfrac = clamp(_hc_prev.preview_bank_hi / max(1, _hc_prev.preview_eff_limit), 0, 1);
			draw_set_alpha(0.55);
			draw_set_color((_hc_prev.preview_bank_hi > _hc_prev.preview_eff_limit) ? make_color_rgb(255, 55, 55) : make_color_rgb(255, 245, 150));
			var _px1 = _pbar_x + _pbar_w * min(_bfrac, _pfrac);
			var _px2 = _pbar_x + _pbar_w * max(_bfrac, _pfrac);
			draw_rectangle(_px1, _pbar_y, _px2, _pbar_y + _pbar_h, false);
			draw_set_alpha(1.0);
		}
	} else if (_st.phase == PHASE_PLAY && _st.mode_id == MODE_BLUFF) {
		var _press = clamp(array_length(_st.table_plays) / 14.0, 0, 1);
		draw_set_color(merge_color(make_color_rgb(215, 185, 85), make_color_rgb(245, 75, 75), _press));
		draw_rectangle(_pbar_x, _pbar_y, _pbar_x + _pbar_w * _press, _pbar_y + _pbar_h, false);
	}
	draw_set_color(make_color_rgb(55, 70, 92));
	draw_rectangle(_pbar_x, _pbar_y, _pbar_x + _pbar_w, _pbar_y + _pbar_h, true);

	// Under-card GUI particles (landing ring, dust, gold motes)
	part_system_drawit(ps_gui_under);

	// Table plays row
	var _cnt = array_length(_st.table_plays);
	if (_cnt == 0) {
		draw_set_font(ui_font_md);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(make_color_rgb(120, 130, 150));
		draw_text(_ax + _aw * 0.5, _ay + _ah * 0.58, _st.log_msg);
	} else {
		var _cw = 76, _ch = 108;
		var _max_show = min(_cnt, 10);
		var _start_i = _cnt - _max_show;
		var _step_x_now = min(94, (_aw - 48 - _cw) / max(1, _max_show - 1));
		var _max_nw = max(44, _step_x_now - 8);

		if (_start_i > 0) {
			draw_set_color(make_color_rgb(30, 38, 54));
			draw_rectangle(_ax + 4, _ay + 114, _ax + 24, _ay + 162, false);
			draw_set_color(make_color_rgb(130, 165, 215));
			draw_rectangle(_ax + 4, _ay + 114, _ax + 24, _ay + 162, true);
			draw_set_font(ui_font_sm);
			draw_set_halign(fa_center);
			draw_set_valign(fa_middle);
			draw_set_color(make_color_rgb(220, 235, 255));
			draw_text(_ax + 14, _ay + 138, "+" + string(_start_i));
			if (!ui_input_blocked && ui_point_in_rect(_mx, _my, _ax + 4, _ay + 114, _ax + 24, _ay + 162)) {
				ui_tooltip_text = "Starszych kart na stosie: " + string(_start_i) + " (widoczne w Reveal po zakonczeniu rundy).";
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
				draw_card_face_ex(_slot.cx, _slot.cy, _cw, _ch, _tp.card, _st.mod_id, false, _hov, _tp.undone, _sx, _sy, _ang, _al, _rw_tp, _op_tp, _sup_tp);
				if (_hov) {
					ui_tooltip_text = card_get_tooltip(_tp.card, _st.mod_id, _rw_tp);
					ui_tooltip_x = _mx;
					ui_tooltip_y = _my;
				}
			}
			draw_set_font(ui_font_sm);
			draw_set_halign(fa_center);
			draw_set_valign(fa_top);
			draw_set_color(c_ltgray);
			var _p_nick = _st.players[_tp.seat].nick + (_tp.is_topdeck ? "*" : "");
			if (string_width(_p_nick) > _max_nw) {
				while (string_length(_p_nick) > 2 && string_width(_p_nick + ".") > _max_nw) {
					_p_nick = string_delete(_p_nick, string_length(_p_nick), 1);
				}
				_p_nick += ".";
			}
			draw_text(_slot.cx, _slot.cy + _ch * 0.5 + 8, _p_nick);
		}
	}

	// Flying cards & table-level special VFX overlays
	anim_draw_flying_cards(_st);
	anim_draw_table_vfx_overlays();
}

function ui_draw_action_bar(_st) {
	var _ar_ab = ui_get_table_arena_rect();
	var _bx = _ar_ab.x, _by = _ar_ab.y + _ar_ab.h + 12, _bw = _ar_ab.w, _bh = 74;
	draw_set_color(make_color_rgb(24, 28, 38));
	draw_rectangle(_bx, _by, _bx + _bw, _by + _bh, false);
	draw_set_color(make_color_rgb(75, 92, 120));
	draw_rectangle(_bx, _by, _bx + _bw, _by + _bh, true);

	var _me = _st.your_seat;
	var _hand_len = array_length(_st.my_hand);
	var _max_bid = max(0, _hand_len - 1);

	draw_set_font(ui_font_md);
	draw_set_halign(fa_left);
	draw_set_valign(fa_middle);

	if (_st.phase == PHASE_BIDDING) {
		// START_VAR_HP_STAKE (upward +1..+STAKE_MAX HP)
		if (_st.active_seat == _me) {
			var _min_s = _st.current_bid + 1;
			ui_bid_input = clamp(ui_bid_input, min(_min_s, STAKE_MAX), STAKE_MAX);
			draw_set_color(make_color_rgb(245, 215, 80));
			draw_text(_bx + 16, _by + 20, "LICYTACJA STAWKI HP (Obecnie: +" + string(_st.current_bid) + " HP, max +" + string(STAKE_MAX) + ")");

			if (_min_s <= STAKE_MAX) {
				if (ui_draw_button(_bx + 16, _by + 38, 36, 28, "-", ui_bid_input > _min_s, make_color_rgb(45, 55, 75), c_ltgray)) ui_bid_input--;
				draw_set_halign(fa_center);
				draw_set_color(c_white);
				draw_text(_bx + 76, _by + 52, "+" + string(ui_bid_input));
				if (ui_draw_button(_bx + 96, _by + 38, 36, 28, "+", ui_bid_input < STAKE_MAX, make_color_rgb(45, 55, 75), c_ltgray)) ui_bid_input++;
				if (ui_draw_button(_bx + 148, _by + 36, 230, 32, "LICYTUJ (+" + string(ui_bid_input) + " HP)", true, make_color_rgb(135, 75, 38), make_color_rgb(245, 175, 95))) {
					net_client_send_action({ kind: "BID_RAISE", amount: ui_bid_input });
				}
			} else {
				draw_set_color(c_ltgray);
				draw_text(_bx + 16, _by + 52, "Osiagnieto maksymalna stawke +" + string(STAKE_MAX) + " HP.");
			}
			if (ui_draw_button(_bx + 610, _by + 16, 150, 42, "PAS", true, make_color_rgb(120, 45, 48), make_color_rgb(235, 95, 95))) {
				net_client_send_action({ kind: "BID_PASS" });
			}
		} else {
			draw_set_color(c_ltgray);
			draw_text(_bx + 16, _by + 37, "Licytuje stawke HP: " + _st.players[_st.active_seat].nick + " (obecnie: +" + string(_st.current_bid) + " HP)");
		}
		return;
	}

	if (_st.phase == PHASE_SEMI_TRADE) {
		var _partner = (_st.bid_winner + 2) mod 4;
		if (_st.trade_stage == 0) {
			if (_me == _st.bid_winner) {
				var _k = array_length(ui_selected_uids);
				var _max_k = min(array_length(_st.my_hand), _st.players[_partner].hand_count);
				draw_set_color(make_color_rgb(245, 215, 80));
				draw_text(_bx + 14, _by + 22, "Handel pol-jawny (0-" + string(_max_k) + " kart): partner zobaczy wyslane karty.");
				draw_set_font(ui_font_sm);
				draw_set_color(c_ltgray);
				draw_text(_bx + 14, _by + 48, "Kliknij 0-" + string(_max_k) + " kart na rece albo pomin wymiane.");
				var _tr_lbl = (_k == 0) ? "POMIN HANDEL" : ("WYSLIJ " + string(_k) + " KART(Y)");
				if (ui_draw_button(_bx + 496, _by + 16, 268, 44, _tr_lbl, true, make_color_rgb(45, 95, 145), make_color_rgb(105, 195, 255))) {
					net_client_send_action({ kind: "TRADE_OFFER", card_uids: ui_selected_uids });
				}
			} else {
				draw_set_color(c_ltgray);
				draw_text(_bx + 16, _by + 37, _st.players[_st.bid_winner].nick + " decyduje o handlu pol-jawnym K-za-K...");
			}
		} else if (_st.trade_stage == 1) {
			if (_me == _partner) {
				var _tcnt = max(1, _st.trade_count);
				var _hdr_b = "Partner oferuje wymiane " + string(_tcnt) + " za " + string(_tcnt) + " (w ciemno):";
				draw_set_font(ui_font_sm);
				draw_set_halign(fa_left);
				draw_set_valign(fa_top);
				draw_set_color(make_color_rgb(245, 215, 80));
				var _hdr_sc = min(1.0, 362 / max(1, string_width(_hdr_b)));
				draw_text_transformed(_bx + 12, _by + 8, _hdr_b, _hdr_sc, _hdr_sc, 0);

				var _bw_c = 32, _bh_c = 42;
				var _step_b = (_tcnt <= 1) ? 0 : min(38, floor((352 - _bw_c) / (_tcnt - 1)));
				for (var _bi = 0; _bi < _tcnt; _bi++) {
					var _bcx = _bx + 14 + _bw_c * 0.5 + _bi * _step_b;
					var _bcy = _by + 48;
					draw_card_back_ex(_bcx, _bcy, _bw_c, _bh_c, "?", 1, 1, 0, 1);
				}

				var _acc_lbl = "AKCEPTUJ WYMIANE (" + string(_tcnt) + " za " + string(_tcnt) + ")";
				if (ui_draw_button_fit(_bx + 384, _by + 14, 216, 46, _acc_lbl, true, make_color_rgb(45, 115, 85), make_color_rgb(105, 235, 160), ui_font_sm)) {
					net_client_send_action({ kind: "TRADE_ACCEPT_OPEN" });
				}
				if (ui_draw_button_fit(_bx + 608, _by + 14, 160, 46, "ODRZUC WYMIANE", true, make_color_rgb(130, 45, 48), make_color_rgb(240, 100, 105), ui_font_sm)) {
					net_client_send_action({ kind: "TRADE_REJECT" });
				}
			} else {
				var _wtxt1 = "Partner " + _st.players[_partner].nick + " decyduje w ciemno (" + string(_st.trade_count) + " za " + string(_st.trade_count) + ")...";
				draw_set_color(c_ltgray);
				var _wsc1 = min(1.0, (_bw - 32) / max(1, string_width(_wtxt1)));
				draw_text_transformed(_bx + 16, _by + 37, _wtxt1, _wsc1, _wsc1, 0);
			}
		} else {
			if (_me == _partner) {
				var _pk = array_length(ui_selected_uids);
				var _need_k = max(1, _st.trade_count);
				var _inc_arr = (variable_struct_exists(_st, "trade_incoming_cards") && is_array(_st.trade_incoming_cards)) ? _st.trade_incoming_cards : [];
				var _ic_cnt = array_length(_inc_arr);
				draw_set_color(make_color_rgb(245, 215, 80));
				draw_text(_bx + 14, _by + 20, "Otrzymano (" + string(_ic_cnt) + "):");
				draw_set_font(ui_font_sm);
				draw_set_color(c_ltgray);
				draw_text(_bx + 14, _by + 48, "Wybierz do odeslania (" + string(_pk) + "/" + string(_need_k) + ").");

				var _cw_t = 38, _ch_t = 54;
				var _step_t = (_ic_cnt <= 1) ? 0 : min(44, floor((268 - _cw_t) / (_ic_cnt - 1)));
				var _mx_t = device_mouse_x_to_gui(0);
				var _my_t = device_mouse_y_to_gui(0);
				for (var _ti = 0; _ti < _ic_cnt; _ti++) {
					var _ic = _inc_arr[_ti];
					var _tcx = _bx + 215 + _cw_t * 0.5 + _ti * _step_t;
					var _tcy = _by + 37;
					var _thov = !ui_input_blocked && ui_point_in_rect(_mx_t, _my_t, _tcx - _cw_t * 0.5, _tcy - _ch_t * 0.5, _tcx + _cw_t * 0.5, _tcy + _ch_t * 0.5);
					draw_card_face_ex(_tcx, _tcy, _cw_t, _ch_t, _ic, _st.mod_id, false, _thov, false, 1, 1, 0, 1, undefined, false);
					if (_thov) {
						ui_tooltip_text = card_get_tooltip(_ic, _st.mod_id);
						ui_tooltip_x = _mx_t;
						ui_tooltip_y = _my_t;
					}
				}
				if (ui_draw_button(_bx + 496, _by + 16, 268, 44, "ODESLIJ (" + string(_pk) + "/" + string(_need_k) + ")", (_pk == _need_k), make_color_rgb(45, 115, 85), make_color_rgb(105, 235, 160))) {
					net_client_send_action({ kind: "TRADE_ACCEPT", card_uids: ui_selected_uids });
				}
			} else {
				draw_set_color(c_ltgray);
				draw_text(_bx + 16, _by + 37, "Partner " + _st.players[_partner].nick + " oglada karty i wybiera " + string(_st.trade_count) + " do odeslania...");
			}
		}
		return;
	}

	if (_st.phase == PHASE_SET_LIMIT) {
		if (_me == _st.bid_winner) {
			var _min_lim = modifier_get_min_limit(_st.mod_id);
			var _max_lim = modifier_get_max_limit(_st.mod_id);
			ui_limit_input = clamp(ui_limit_input, _min_lim, _max_lim);
			draw_set_color(make_color_rgb(245, 215, 80));
			draw_text(_bx + 14, _by + 16, "Limit (" + string(_min_lim) + "-" + string(_max_lim) + ") i wybor startera rundy:");
			if (ui_draw_button(_bx + 14, _by + 36, 36, 30, "-5", ui_limit_input > _min_lim, make_color_rgb(45, 55, 75), c_ltgray)) ui_limit_input = max(_min_lim, ui_limit_input - 5);
			if (ui_draw_button(_bx + 54, _by + 36, 36, 30, "-1", ui_limit_input > _min_lim, make_color_rgb(45, 55, 75), c_ltgray)) ui_limit_input = max(_min_lim, ui_limit_input - 1);
			draw_set_font(ui_font_md);
			draw_set_halign(fa_center);
			draw_set_valign(fa_middle);
			draw_set_color(make_color_rgb(110, 235, 255));
			draw_text(_bx + 110, _by + 51, string(ui_limit_input));
			if (ui_draw_button(_bx + 130, _by + 36, 36, 30, "+1", ui_limit_input < _max_lim, make_color_rgb(45, 55, 75), c_ltgray)) ui_limit_input = min(_max_lim, ui_limit_input + 1);
			if (ui_draw_button(_bx + 170, _by + 36, 36, 30, "+5", ui_limit_input < _max_lim, make_color_rgb(45, 55, 75), c_ltgray)) ui_limit_input = min(_max_lim, ui_limit_input + 5);

			var _s0_sel = (ui_starter_choice == 0);
			var _s1_sel = (ui_starter_choice == 1);
			if (ui_draw_button(_bx + 218, _by + 36, 122, 30, "Zaczynam ja", true, _s0_sel ? make_color_rgb(48, 88, 145) : make_color_rgb(30, 35, 45), _s0_sel ? make_color_rgb(110, 195, 255) : make_color_rgb(70, 80, 95))) {
				ui_starter_choice = 0;
			}
			if (ui_draw_button(_bx + 346, _by + 36, 206, 30, "Zaczyna rywal po lewej", true, _s1_sel ? make_color_rgb(48, 88, 145) : make_color_rgb(30, 35, 45), _s1_sel ? make_color_rgb(110, 195, 255) : make_color_rgb(70, 80, 95))) {
				ui_starter_choice = 1;
			}

			if (ui_draw_button(_bx + 564, _by + 14, 202, 46, "START RUNDY (" + string(ui_limit_input) + ")", true, make_color_rgb(40, 115, 78), make_color_rgb(100, 235, 150))) {
				net_client_send_action({ kind: "SET_LIMIT", limit: ui_limit_input, starter_choice: ui_starter_choice });
			}
		} else {
			draw_set_color(c_ltgray);
			draw_text(_bx + 16, _by + 37, _st.players[_st.bid_winner].nick + " ustala limit i startera rundy...");
		}
		return;
	}

	if (_st.phase == PHASE_PLAY) {
		if (_st.active_seat == _me) {
			var _fl_now = variable_struct_exists(_st, "forced_plays_left") ? _st.forced_plays_left : 1;
			if (_hand_len > 0) {
				if (_fl_now >= 2) {
					draw_set_color(make_color_rgb(255, 180, 65));
					draw_text(_bx + 16, _by + 37, "PRZYMUS x2 -- zagraj 2 karty");
				} else {
					draw_set_color(make_color_rgb(110, 240, 155));
					draw_text(_bx + 16, _by + 37, "TWOJA TURA");
				}
			} else {
				draw_set_color(make_color_rgb(245, 195, 80));
				draw_text(_bx + 16, _by + 22, (_fl_now >= 2) ? "PRZYMUS x2! Pusta reka -- zagraj Topdeck:" : "Pusta reka! Zagraj losowa karte z wierzchu talii:");
				if (ui_draw_button(_bx + 16, _by + 36, 280, 32, "ZAGRAJ W CIEMNO (TOPDECK)", true, make_color_rgb(140, 90, 35), make_color_rgb(245, 195, 80))) {
					net_client_send_action({ kind: "TOPDECK" });
				}
			}

			if (_st.mode_id == MODE_BLUFF && array_length(_st.table_plays) >= 1) {
				if (ui_draw_button(_bx + 560, _by + 14, 200, 46, "SPRAWDZAM!", true, make_color_rgb(165, 38, 45), make_color_rgb(255, 110, 115))) {
					net_client_send_action({ kind: "CALL_BLUFF" });
				}
			}
		} else {
			draw_set_color(c_ltgray);
			draw_text(_bx + 16, _by + 37, "Tura: " + _st.players[_st.active_seat].nick);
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

	// Trigger 1.3: Subtle hand zone flash / slow pulse on local player's active turn
	if (_my_turn) {
		var _zone_al = max(hand_turn_flash * 0.85, 0.18 + 0.16 * sin(current_time * 0.004));
		var _zcol = merge_color(make_color_rgb(90, 225, 165), make_color_rgb(245, 225, 120), hand_turn_flash);
		draw_set_alpha(_zone_al);
		draw_set_color(_zcol);
		draw_rectangle(246, 520, 1034, 708, true);
		draw_rectangle(247, 521, 1033, 707, true);
		draw_set_alpha(1.0);
	}

	var _hc = ui_get_hand_center();
	var _hand = _st.my_hand;
	var _n = array_length(_hand);
	if (_n == 0) {
		draw_set_font(ui_font_md);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(make_color_rgb(120, 130, 145));
		draw_text(_hc.px, _hc.py + 10, "(Brak kart na rece -- w swojej turze zagrywasz Topdeck w ciemno)");
		return;
	}

	var _cw = 96, _ch = 136;
	var _gap = 14;
	var _total_w = _n * _cw + (_n - 1) * _gap;
	var _start_x = _hc.px - _total_w * 0.5;
	var _base_y = 550;

	var _mx = device_mouse_x_to_gui(0);
	var _my = device_mouse_y_to_gui(0);
	var _click = mouse_check_button_pressed(mb_left);

	var _can_select_trade = (_st.phase == PHASE_SEMI_TRADE && ((_st.trade_stage == 0 && _me == _st.bid_winner) || (_st.trade_stage == 2 && _me == (_st.bid_winner + 2) mod 4)));
	var _can_play = (_st.phase == PHASE_PLAY && _st.active_seat == _me && !_st.match_paused);
	var _hovered_card_obj = undefined;

	hovered_card_uid = -1;

	for (var _i = 0; _i < _n; _i++) {
		var _card = _hand[_i];
		var _cx_left = _start_x + _i * (_cw + _gap);
		var _cx_mid = _cx_left + _cw * 0.5;
		var _sel = ui_uid_is_selected(_card.uid);
		var _hov = !ui_input_blocked && ui_point_in_rect(_mx, _my, _cx_left, _base_y - 34, _cx_left + _cw, _base_y + _ch);
		if (_hov) {
			hovered_card_uid = _card.uid;
			_hovered_card_obj = _card;
		}

		// Trigger 1.1 & 1.2: Smooth lerp for hover (Y lift, 1.12 scale, 0 deg) & selection (higher lift + pulsing border)
		var _norm = (_n > 1) ? ((_i / (_n - 1)) * 2 - 1) : 0;
		var _rest_ang = -_norm * 3.5;
		var _rest_y = abs(_norm) * 5.0;

		var _key = "u" + string(_card.uid);
		if (!variable_struct_exists(anim_hand_map, _key)) {
			variable_struct_set(anim_hand_map, _key, { off_y: _rest_y, sc: 1.0, ang: _rest_ang });
		}
		var _ast = variable_struct_get(anim_hand_map, _key);
		var _t_y = _sel ? -34 : (_hov ? -20 : _rest_y);
		var _t_sc = _sel ? (_hov ? 1.14 : 1.08) : (_hov ? 1.12 : 1.0);
		var _t_ang = (_sel || _hov) ? 0 : _rest_ang;

		_ast.off_y = lerp(_ast.off_y, _t_y, 0.22);
		_ast.sc = lerp(_ast.sc, _t_sc, 0.22);
		_ast.ang = lerp(_ast.ang, _t_ang, 0.22);

		var _cy_mid = _base_y + _ch * 0.5 + _ast.off_y;
		draw_card_face_ex(_cx_mid, _cy_mid, _cw, _ch, _card, _st.mod_id, _sel, _hov, false, _ast.sc, _ast.sc, _ast.ang, 1.0);

		if (_hov && !ui_input_blocked) {
			var _is_zero_vent_h = (_card.card_type == CARD_NORMAL && _card.weight == 0 && modifier_get(_st.mod_id).zero_override < 0);
			if (card_is_special(_card.card_type) || _is_zero_vent_h) {
				ui_tooltip_text = card_get_tooltip(_card, _st.mod_id);
				ui_tooltip_x = _cx_mid - 160;
				ui_tooltip_y = 514;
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

		// Keyboard shortcut 1-6 to select (trade) or play card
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

	if (!ui_input_blocked && hovered_card_uid != prev_hovered_card_uid) {
		if (hovered_card_uid >= 0) sfx_hover_card();
		prev_hovered_card_uid = hovered_card_uid;
	}

	// Update MODE_COUNTING hover Bust % cache ONLY on hovered card change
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

function ui_draw_reveal_or_gameover(_st) {
	if (sprawdzam_intro_timer > 0 || freeze_frames > 0) return;
	var _rev = _st.last_reveal;
	if (_rev == undefined) return;

	draw_set_alpha(0.78);
	draw_set_color(c_black);
	draw_rectangle(0, 0, 1280, 720, false);
	draw_set_alpha(1.0);

	var _mr = ui_get_reveal_modal_rect();
	var _mx = _mr.x, _my = _mr.y, _mw = _mr.w, _mh = _mr.h;
	var _mcx = _mx + _mw * 0.5;
	draw_set_color(make_color_rgb(20, 24, 33));
	draw_rectangle(_mx, _my, _mx + _mw, _my + _mh, false);
	draw_set_color(make_color_rgb(235, 195, 75));
	draw_rectangle(_mx, _my, _mx + _mw, _my + _mh, true);

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_center);
	draw_set_valign(fa_top);
	if (_st.phase == PHASE_GAME_OVER && reveal_finale_done) {
		draw_set_color(make_color_rgb(100, 245, 155));
		draw_text(_mcx, _my + 18, "KONIEC MECZU -- WYGRYWA " + string_upper(team_get_name(_st.winner_team)) + "!");
	} else {
		draw_set_color(make_color_rgb(245, 110, 95));
		draw_text(_mcx, _my + 18, _rev.reason);
	}

	// Dynamic bank counter with pop-in during sequential Reveal (Trigger 4.3)
	var _shown_bank = reveal_finale_done ? _rev.final_bank : reveal_shown_bank;
	var _rev_eff_lim = variable_struct_exists(_rev, "effective_limit") ? _rev.effective_limit : _rev.round_limit;
	var _lim_disp = (_rev_eff_lim != _rev.round_limit) ? (string(_rev_eff_lim) + " (baza " + string(_rev.round_limit) + ")") : string(_rev.round_limit);
	draw_set_font(ui_font_lg);
	draw_set_color(c_white);
	draw_text_transformed(_mcx, _my + 68, "Bank: " + string(_shown_bank) + "   |   Limit rundy: " + _lim_disp + "   |   Winny: " + _rev.culprit_nick, reveal_bank_pop, reveal_bank_pop, 0);

	if (reveal_finale_done) {
		draw_set_font(ui_font_md);
		draw_set_color(make_color_rgb(245, 195, 95));
		var _stk_p = variable_struct_exists(_rev, "stake_pen") ? _rev.stake_pen : 0;
		var _dmg_line = team_get_name(_rev.losing_team) + " traci -" + string(_rev.total_dmg) + " HP  (Baza: " + string(_rev.base_dmg) + " + Modyfikator: " + string(_rev.mod_pen) + ((_stk_p > 0) ? (" + Stawka: " + string(_stk_p)) : "") + ")";
		draw_text(_mcx, _my + 104, _dmg_line);
	} else {
		draw_set_font(ui_font_md);
		draw_set_color(c_ltgray);
		draw_text(_mcx, _my + 104, "Odkrywanie stosu...");
	}

	// Reveal all played cards in stack order (supports up to 36 cards; auto-scales rows/cols)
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
			draw_card_face_ex(_rpos.cx, _rpos.cy, _cw, _ch, _rp.card, _st.mod_id, false, _hov, _show_undone, _sx_face, _sc_u, 0, _al_u, _rw_rp, false, _sup_rp);
			if (_hov) {
				ui_tooltip_text = card_get_tooltip(_rp.card, _st.mod_id, _rw_rp);
				ui_tooltip_x = _gx;
				ui_tooltip_y = _gy;
			}
		}

		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_top);
		draw_set_color(c_ltgray);
		var _max_rlbl_w = _compact_rev ? 72 : 96;
		var _rlbl = "#" + string(_i + 1) + " " + _rp.nick;
		if (string_width(_rlbl) > _max_rlbl_w) {
			while (string_length(_rlbl) > 3 && string_width(_rlbl + ".") > _max_rlbl_w) {
				_rlbl = string_delete(_rlbl, string_length(_rlbl), 1);
			}
			_rlbl += ".";
		}
		draw_text(_rpos.cx, _rpos.cy + _ch * 0.5 + 6, _rlbl);
	}

	// Bottom modal buttons (after reveal finishes)
	if (reveal_finale_done) {
		var _space_ok = (!ui_input_blocked && ui_focus_field == "" && keyboard_check_pressed(vk_space));
		if (_st.phase == PHASE_REVEAL) {
			var _ready_cnt = 0;
			for (var _s = 0; _s < 4; _s++) {
				if (_st.players[_s].ready_next) _ready_cnt++;
			}
			var _am_ready = _st.players[_st.your_seat].ready_next;
			var _rlbl = _am_ready ? ("GOTOWY (" + string(_ready_cnt) + "/4)") : ("NASTEPNA RUNDA [Spacja] (" + string(_ready_cnt) + "/4)");
			if (ui_draw_button(_mx + 260, _my + _mh - 64, 460, 46, _rlbl, !_am_ready, make_color_rgb(38, 120, 78), make_color_rgb(100, 240, 155)) || (_space_ok && !_am_ready)) {
				net_client_send_action({ kind: "READY_NEXT_ROUND" });
			}
			if (_st.your_seat == _st.host_seat) {
				if (ui_draw_button(_mx + 740, _my + _mh - 64, 240, 46, "WYMUS START (HOST)", true, make_color_rgb(95, 78, 36), make_color_rgb(235, 195, 80))) {
					net_client_send_action({ kind: "FORCE_NEXT_ROUND" });
				}
			}
		} else {
			// Match Summary strip (from srv.match_stats)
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
				var _stat_line = "Rundy: " + string(_ms.rounds_played) + "  |  Obr. A/B: " + string(_ms.team_dmg_dealt[0]) + " / " + string(_ms.team_dmg_dealt[1]) + " HP  |  Wybuchy: " + _top_bust_n;
				if (_st.mode_id == MODE_BLUFF) {
					_stat_line += "  |  SPRAWDZAM: " + string(_chk_ok) + "/" + string(_chk_fail);
				}
				if (_ms.max_stake_won > 0) {
					_stat_line += "  |  Max stawka: +" + string(_ms.max_stake_won) + " HP (" + _ms.max_stake_nick + ")";
				}
				draw_set_color(make_color_rgb(16, 22, 32));
				draw_rectangle(_mx + 24, _my + _mh - 108, _mx + _mw - 24, _my + _mh - 74, false);
				draw_set_color(make_color_rgb(75, 115, 155));
				draw_rectangle(_mx + 24, _my + _mh - 108, _mx + _mw - 24, _my + _mh - 74, true);
				draw_set_font(ui_font_sm);
				draw_set_halign(fa_center);
				draw_set_valign(fa_middle);
				draw_set_color(make_color_rgb(220, 235, 250));
				var _ms_max_w = _mw - 64;
				var _ms_sc = min(1.0, _ms_max_w / max(1, string_width(_stat_line)));
				draw_text_transformed(_mcx, _my + _mh - 91, _stat_line, _ms_sc, _ms_sc, 0);
			}

			var _rm_ready_cnt = 0;
			for (var _rs = 0; _rs < 4; _rs++) {
				if (_st.players[_rs].ready_next) _rm_ready_cnt++;
			}
			var _am_rm_ready = _st.players[_st.your_seat].ready_next;
			var _rm_lbl = _am_rm_ready ? ("GOTOWY NA REWANZ (" + string(_rm_ready_cnt) + "/4)") : ("REWANZ [Spacja] (" + string(_rm_ready_cnt) + "/4)");
			if (ui_draw_button(_mx + 24, _my + _mh - 64, 300, 46, _rm_lbl, !_am_rm_ready, make_color_rgb(38, 125, 78), make_color_rgb(100, 245, 155)) || (_space_ok && !_am_rm_ready)) {
				net_client_send_action({ kind: "REMATCH_READY" });
			}
			if (_st.your_seat == _st.host_seat) {
				if (ui_draw_button(_mx + 338, _my + _mh - 64, 240, 46, "REWANZ TERAZ (HOST)", true, make_color_rgb(95, 78, 36), make_color_rgb(235, 195, 80))) {
					net_client_send_action({ kind: "FORCE_REMATCH" });
				}
				if (ui_draw_button(_mx + 592, _my + _mh - 64, 200, 46, "LOBBY (HOST)", true, make_color_rgb(42, 82, 128), make_color_rgb(105, 185, 245))) {
					net_client_send_action({ kind: "FORCE_LOBBY" });
				}
			}
			if (ui_draw_button(_mx + 806, _my + _mh - 64, 190, 46, "MENU", true, make_color_rgb(105, 42, 46), make_color_rgb(235, 95, 100))) {
				net_close_all();
			}
		}
	}
}

function ui_draw_pause_overlay(_st) {
	draw_set_alpha(0.82);
	draw_set_color(c_black);
	draw_rectangle(0, 0, 1280, 720, false);
	draw_set_alpha(1.0);

	var _px = 290, _py = 220, _pw = 700, _ph = 260;
	draw_set_color(make_color_rgb(26, 22, 28));
	draw_rectangle(_px, _py, _px + _pw, _py + _ph, false);
	draw_set_color(make_color_rgb(245, 110, 95));
	draw_rectangle(_px, _py, _px + _pw, _py + _ph, true);

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_center);
	draw_set_valign(fa_top);
	draw_set_color(make_color_rgb(245, 110, 95));
	draw_text(640, _py + 28, "MECZ WSTRZYMANY (PAUZA)");

	draw_set_font(ui_font_md);
	draw_set_color(c_white);
	draw_text_ext(640, _py + 90, _st.pause_reason, 22, 640);

	if (_st.your_seat == _st.host_seat) {
		if (ui_draw_button(465, _py + 185, 350, 48, "PRZERWIJ I WROC DO LOBBY", true, make_color_rgb(130, 48, 52), make_color_rgb(240, 110, 115))) {
			net_client_send_action({ kind: "FORCE_LOBBY" });
		}
	}
}

function ui_draw_deck_tracker(_st) {
	if (!ui_deck_tracker_open || _st.mode_id != MODE_COUNTING || ui_tracker_cache == undefined) return;
	var _tc = ui_tracker_cache;
	var _tx = 1042, _ty = 296, _tw = 222, _th = 382;
	draw_set_alpha(0.95);
	draw_set_color(make_color_rgb(16, 20, 28));
	draw_rectangle(_tx, _ty, _tx + _tw, _ty + _th, false);
	draw_set_alpha(1.0);
	draw_set_color(make_color_rgb(95, 190, 240));
	draw_rectangle(_tx, _ty, _tx + _tw, _ty + _th, true);

	draw_set_font(ui_font_md);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(make_color_rgb(245, 210, 95));
	draw_text(_tx + 10, _ty + 8, "Nieznane: " + string(_tc.total_unknown) + " [Tab]");

	draw_set_font(ui_font_sm);
	draw_set_color(make_color_rgb(140, 200, 250));
	draw_text(_tx + 10, _ty + 30, "BAZOWE (0-4):");
	var _bx = _tx + 10;
	for (var _v = 0; _v <= 4; _v++) {
		var _rem = _tc.norm_rem[_v];
		draw_set_color(_rem > 0 ? c_white : make_color_rgb(90, 96, 108));
		draw_text(_bx + _v * 41, _ty + 48, string(_v) + ":" + string(_rem));
	}

	draw_set_color(make_color_rgb(205, 165, 255));
	draw_text(_tx + 10, _ty + 74, "SPECJALNE (12 typow):");
	for (var _s = 0; _s < array_length(_tc.spec_types); _s++) {
		var _ct = _tc.spec_types[_s];
		var _srem = _tc.spec_rem[_s];
		var _stot = _tc.spec_totals[_s];
		var _ry = _ty + 94 + _s * 21;
		draw_set_color(_srem > 0 ? card_get_accent_color(_ct) : make_color_rgb(80, 86, 98));
		draw_text(_tx + 10, _ry, card_get_title(_ct));
		draw_set_halign(fa_right);
		draw_text(_tx + _tw - 10, _ry, string(_srem) + "/" + string(_stot));
		draw_set_halign(fa_left);
	}

	var _disc_cnt = variable_struct_exists(_st, "discard_pile_count") ? _st.discard_pile_count : 0;
	var _reshuf = variable_struct_exists(_st, "deck_reshuffle_count") ? _st.deck_reshuffle_count : 0;
	draw_set_color(make_color_rgb(55, 75, 102));
	draw_line(_tx + 10, _ty + 349, _tx + _tw - 10, _ty + 349);
	draw_set_color(c_ltgray);
	var _ft_lbl = "Odrzucone: " + string(_disc_cnt) + " | Cykl: #" + string(_reshuf + 1);
	var _ft_sc = min(1.0, (_tw - 20) / max(1, string_width(_ft_lbl)));
	draw_text_transformed(_tx + 10, _ty + 356, _ft_lbl, _ft_sc, _ft_sc, 0);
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
			if (!_found) {
				array_push(_spec_groups, { card_type: _c.card_type, weight: _c.weight, cnt: 1 });
			}
		}
	}
	array_sort(_spec_groups, function(_a, _b) {
		if (_a.card_type != _b.card_type) return _a.card_type - _b.card_type;
		return _a.weight - _b.weight;
	});

	var _gcnt = array_length(_spec_groups);
	var _use_two_col = (_gcnt > 16);
	var _rows_needed = _use_two_col ? ceil(_gcnt / 2) : max(1, _gcnt);
	var _tx = 1042, _ty = 296, _tw = 222;
	var _th = clamp(124 + _rows_needed * 18, 170, 412);

	draw_set_alpha(0.95);
	draw_set_color(make_color_rgb(16, 20, 28));
	draw_rectangle(_tx, _ty, _tx + _tw, _ty + _th, false);
	draw_set_alpha(1.0);
	draw_set_color(make_color_rgb(245, 195, 85));
	draw_rectangle(_tx, _ty, _tx + _tw, _ty + _th, true);

	draw_set_font(ui_font_sm);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(make_color_rgb(245, 210, 95));
	var _hdr = "KARTY W RUNDZIE (" + string(_plen) + ") [Tab]";
	var _hsc = min(1.0, (_tw - 20) / max(1, string_width(_hdr)));
	draw_text_transformed(_tx + 10, _ty + 8, _hdr, _hsc, _hsc, 0);

	draw_set_color(c_ltgray);
	draw_text_ext(_tx + 10, _ty + 26, "Suma kart rozdanych 4 graczom (bez wlascicieli)", 13, _tw - 20);

	draw_set_color(make_color_rgb(140, 200, 250));
	draw_text(_tx + 10, _ty + 58, "BAZOWE (0-4):");
	for (var _v = 0; _v <= 4; _v++) {
		var _cnt_v = _norm_cnt[_v];
		draw_set_color(_cnt_v > 0 ? c_white : make_color_rgb(90, 96, 108));
		draw_text(_tx + 10 + _v * 41, _ty + 75, string(_v) + ":" + string(_cnt_v));
	}

	draw_set_color(make_color_rgb(205, 165, 255));
	draw_text(_tx + 10, _ty + 96, "SPECJALNE:");
	if (_gcnt == 0) {
		draw_set_color(make_color_rgb(110, 118, 132));
		draw_text(_tx + 10, _ty + 114, "(Brak kart specjalnych)");
		return;
	}

	for (var _gi = 0; _gi < _gcnt; _gi++) {
		var _sg = _spec_groups[_gi];
		var _wtxt = (_sg.weight > 0) ? ("+" + string(_sg.weight)) : string(_sg.weight);
		var _sname = (_sg.card_type == CARD_HEAVY) ? "Ciezka" : card_get_title(_sg.card_type);
		draw_set_color(card_get_accent_color(_sg.card_type));

		if (_use_two_col) {
			var _col = _gi mod 2;
			var _row = _gi div 2;
			var _cx = _tx + 10 + _col * 102;
			var _cy = _ty + 114 + _row * 18;
			var _lbl2 = card_get_short_code(_sg.card_type) + "(" + _wtxt + ") x" + string(_sg.cnt);
			var _sc2 = min(1.0, 98 / max(1, string_width(_lbl2)));
			draw_text_transformed(_cx, _cy, _lbl2, _sc2, _sc2, 0);
		} else {
			var _ry = _ty + 114 + _gi * 18;
			var _lbl_l = _sname + " (" + _wtxt + ")";
			var _lbl_r = "x" + string(_sg.cnt);
			var _max_lw = _tw - 48;
			var _scl = min(1.0, _max_lw / max(1, string_width(_lbl_l)));
			draw_text_transformed(_tx + 10, _ry, _lbl_l, _scl, _scl, 0);
			draw_set_halign(fa_right);
			draw_text(_tx + _tw - 10, _ry, _lbl_r);
			draw_set_halign(fa_left);
		}
	}
}

function ui_draw_action_history(_st) {
	var _hx = 20, _hy = 302, _hw = 210, _hh = 254;
	draw_set_alpha(0.92);
	draw_set_color(make_color_rgb(16, 20, 28));
	draw_rectangle(_hx, _hy, _hx + _hw, _hy + _hh, false);
	draw_set_alpha(1.0);
	draw_set_color(make_color_rgb(65, 82, 110));
	draw_rectangle(_hx, _hy, _hx + _hw, _hy + _hh, true);

	draw_set_font(ui_font_sm);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(make_color_rgb(245, 210, 95));
	draw_text(_hx + 10, _hy + 8, "HISTORIA AKCJI");

	var _hist = (variable_struct_exists(_st, "log_history") && is_array(_st.log_history)) ? _st.log_history : [_st.log_msg];
	var _y = _hy + 28;
	var _hlen = array_length(_hist);
	for (var _i = _hlen - 1; _i >= 0; _i--) {
		var _txt = string(_hist[_i]);
		var _is_latest = (_i == _hlen - 1);
		draw_set_color(_is_latest ? c_white : make_color_rgb(155, 165, 185));
		draw_text_ext(_hx + 10, _y, (_is_latest ? "> " : "- ") + _txt, 14, _hw - 20);
		_y += string_height_ext((_is_latest ? "> " : "- ") + _txt, 14, _hw - 20) + 6;
		if (_y > _hy + _hh - 18) break;
	}
}

function ui_draw_help_overlay() {
	draw_set_alpha(0.82);
	draw_set_color(c_black);
	draw_rectangle(0, 0, 1280, 720, false);
	draw_set_alpha(1.0);

	var _px = 70, _py = 56, _pw = 1140, _ph = 608;
	var _div_x = _px + 668;
	draw_set_color(make_color_rgb(18, 22, 32));
	draw_rectangle(_px, _py, _px + _pw, _py + _ph, false);
	draw_set_color(make_color_rgb(110, 195, 245));
	draw_rectangle(_px, _py, _px + _pw, _py + _ph, true);
	draw_set_color(make_color_rgb(55, 72, 98));
	draw_line(_div_x, _py + 60, _div_x, _py + _ph - 82);

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_center);
	draw_set_valign(fa_top);
	draw_set_color(make_color_rgb(245, 210, 85));
	draw_text(640, _py + 16, "SCIAGA ZASAD, OBRAZEN I SKROTOW [H]");

	// Left column: 12 special cards
	draw_set_halign(fa_left);
	draw_set_font(ui_font_md);
	draw_set_color(make_color_rgb(120, 220, 255));
	draw_text(_px + 24, _py + 66, "12 KART SPECJALNYCH (talia 77 kart):");

	var _specs = [
		["Ciezka +5",   "Jesli po bazie <= limit, dodaje do +5 (soft-cap na limicie)."],
		["Mnoznik x2",  "Podwaja wartosc punktowa kolejnej karty (kazdego typu)."],
		["Redukcja -1", "Zmniejsza bank o 1 (Zwarcie zmienia znak na +)."],
		["Cofniecie",   "Usuwa poprzednia aktywna karte ze stosu (nie cofa Przymusu)."],
		["Odwrocenie",  "Zmienia kierunek kolejki w rundzie."],
		["Pol-Reset",   "Dzieli bank na pol (floor(bank/2)) i dodaje swoja wage."],
		["Przymus x2",  "Nastepny gracz gra 2 karty z rzedu (odbijalne drugim)."],
		["Zacisk -2",   "Obniza efektywny limit rundy o 2 (min. 1). Cofalne Undo."],
		["Tlumik EMP",  "Gasi efekt specjalny bezposrednio nastepnej karty."],
		["Lustro",      "Kopiuje delte poprzedniej aktywnej karty (pomija wage Undo; 0 na starcie/po Reset)."],
		["Przepiecie",  "50/50 losuje -2 lub +3 przy zagraniu (Zwarcie: -2 -> +2)."],
		["NULL (0)",    "Neutralna karta 0 pkt (Zero bazowe daje +2 do limitu)."]
	];
	var _desc_x = _px + 136;
	var _max_desc_w = _div_x - _desc_x - 16;
	draw_set_font(ui_font_sm);
	for (var _i = 0; _i < array_length(_specs); _i++) {
		var _sy = _py + 100 + _i * 33;
		draw_set_color(make_color_rgb(245, 210, 120));
		draw_text(_px + 24, _sy, _specs[_i][0]);
		draw_set_color(make_color_rgb(210, 220, 235));
		var _dtxt = _specs[_i][1];
		var _dsc = min(1.0, _max_desc_w / max(1, string_width(_dtxt)));
		draw_text_transformed(_desc_x, _sy, _dtxt, _dsc, _dsc, 0);
	}

	// Right column: Damage formula & controls
	var _rx = _div_x + 22;
	var _rw = _px + _pw - _rx - 20;
	draw_set_font(ui_font_md);
	draw_set_color(make_color_rgb(255, 130, 130));
	draw_text(_rx, _py + 66, "OBRAZENIA:");
	draw_set_font(ui_font_sm);
	draw_set_color(c_white);
	draw_text_ext(_rx, _py + 100,
		"- Gra z liczeniem: min(4, nadmiar) HP\n" +
		"- Gra z blefami: min(4, ceil(nadmiar / 2)) HP\n" +
		"- Bledne SPRAWDZAM!: 1 HP\n" +
		"- Przeciazenie: +1 HP gdy baza >= 2 HP\n" +
		"- Stawka HP: +1..+8 HP dodane przegranemu rundy",
		24, _rw);

	draw_set_font(ui_font_md);
	draw_set_color(make_color_rgb(130, 240, 175));
	draw_text(_rx, _py + 252, "SKROTY KLAWISZOWE:");
	draw_set_font(ui_font_sm);
	draw_set_color(c_white);
	draw_text_ext(_rx, _py + 286,
		"- 1-6: zagraj karte / wybierz w handlu K-za-K\n" +
		"- Spacja: Gotowy (Nastepna runda / Rewanz)\n" +
		"- Tab: Deck Tracker (Liczenie) / Karty w rundzie (Blef)\n" +
		"- H: otworz / zamknij te sciage\n" +
		"- M: wycisz / odcisz wszystko\n" +
		"- N: nastepny utwor muzyczny (playlista 5)\n" +
		"- F11 / Alt+Enter: Borderless Fullscreen\n" +
		"- ESC: menu pauzy i suwaki glosnosci\n" +
		"- Talia 77 trwa miedzy rundami (auto-przetasowanie)\n" +
		"- Liczenie: wymiana 3-etapowa (mozna odrzucic w ciemno)",
		24, _rw);

	if (ui_draw_button(640 - 150, _py + _ph - 62, 300, 44, "ZAMKNIJ [H / ESC]", true, make_color_rgb(42, 92, 130), make_color_rgb(110, 200, 250))) {
		ui_help_open = false;
	}
}

function ui_draw_table(_st) {
	draw_set_color(make_color_rgb(14, 17, 23));
	draw_rectangle(0, 0, 1280, 720, false);

	ui_draw_top_hud(_st);

	// Relative table seats: me = bottom, +1 = left, +2 = top (partner), +3 = right
	var _s_bottom = _st.your_seat;
	var _s_left   = (_s_bottom + 1) mod 4;
	var _s_top    = (_s_bottom + 2) mod 4;
	var _s_right  = (_s_bottom + 3) mod 4;

	var _next_s = ui_get_next_turn_seat(_st);
	var _sr_top    = ui_get_seat_panel_rect(2);
	var _sr_left   = ui_get_seat_panel_rect(1);
	var _sr_right  = ui_get_seat_panel_rect(3);
	var _sr_bottom = ui_get_seat_panel_rect(0);
	ui_draw_seat_panel(_st, _s_top,    _sr_top.x,    _sr_top.y,    _sr_top.w,    _sr_top.h,    "PARTNER", _s_top == _next_s);
	ui_draw_seat_panel(_st, _s_left,   _sr_left.x,   _sr_left.y,   _sr_left.w,   _sr_left.h,   "WROG L",  _s_left == _next_s);
	ui_draw_seat_panel(_st, _s_right,  _sr_right.x,  _sr_right.y,  _sr_right.w,  _sr_right.h,  "WROG P",  _s_right == _next_s);
	ui_draw_seat_panel(_st, _s_bottom, _sr_bottom.x, _sr_bottom.y, _sr_bottom.w, _sr_bottom.h, "TY",      _s_bottom == _next_s);

	ui_draw_action_history(_st);
	ui_draw_table_arena(_st);
	ui_draw_action_bar(_st);
	ui_draw_hand(_st);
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
	draw_set_alpha(0.75);
	draw_set_color(c_black);
	draw_rectangle(0, 0, 1280, 720, false);
	draw_set_alpha(1.0);

	var _px = 410, _py = 122, _pw = 460, _ph = 476;
	draw_set_color(make_color_rgb(22, 26, 36));
	draw_rectangle(_px, _py, _px + _pw, _py + _ph, false);
	draw_set_color(make_color_rgb(100, 180, 255));
	draw_rectangle(_px, _py, _px + _pw, _py + _ph, true);

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_center);
	draw_set_valign(fa_top);
	draw_set_color(make_color_rgb(240, 200, 80));
	draw_text(640, _py + 20, "MENU PAUZY");

	ui_draw_audio_sliders(450, _py + 92, 380, 56);

	var _mute_lbl = audio_muted ? "ODCISZ DZWIEK [M]" : "WYCISZ WSZYSTKO [M]";
	if (ui_draw_button(_px + 30, _py + 194, 400, 42, _mute_lbl, true, audio_muted ? make_color_rgb(105, 48, 52) : make_color_rgb(42, 62, 78), audio_muted ? make_color_rgb(235, 105, 110) : make_color_rgb(100, 195, 200))) {
		audio_toggle_mute();
	}
	var _trk_lbl = "NASTEPNY UTWOR [N] -- " + audio_get_track_label();
	if (ui_draw_button(_px + 30, _py + 246, 400, 42, _trk_lbl, true, make_color_rgb(48, 42, 76), make_color_rgb(165, 130, 240))) {
		audio_next_track();
	}
	var _esc_fs_lbl = is_borderless_fs ? "TRYB OKNA (F11)" : "PELNY EKRAN (F11)";
	if (ui_draw_button(_px + 30, _py + 298, 400, 42, _esc_fs_lbl, true, make_color_rgb(35, 45, 62), make_color_rgb(95, 130, 175))) {
		ui_toggle_fullscreen();
	}
	if (ui_draw_button(_px + 30, _py + 350, 400, 42, "WROC DO GRY (ESC)", true, make_color_rgb(38, 110, 75), make_color_rgb(90, 220, 145))) {
		esc_menu_open = false;
		ui_music_dragging = false;
		ui_volume_dragging = false;
	}
	if (ui_draw_button(_px + 30, _py + 402, 400, 42, "WYJDZ DO MENU GLOWNEGO", true, make_color_rgb(120, 45, 48), make_color_rgb(235, 95, 95))) {
		net_close_all();
		esc_menu_open = false;
	}
}

function ui_draw_all() {
	ui_tooltip_text = "";
	ui_update_window_caption();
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
	matrix_set(matrix_world, matrix_build_identity());
}
