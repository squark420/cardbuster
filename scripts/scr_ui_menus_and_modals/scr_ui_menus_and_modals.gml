/// @description Pure-render Main Menu, Lobby, Settings/ESC, Multiplayer, Pause, and Help [H] modals (English)

function ui_draw_settings_modal(_in_match) {
	draw_set_alpha(0.80);
	draw_set_color(c_black);
	draw_rectangle(0, 0, 1280, 720, false);
	draw_set_alpha(1.0);

	var _pw = 460;
	var _ph = _in_match ? 574 : 488;
	var _px = (1280 - _pw) * 0.5;
	var _py = (720 - _ph) * 0.5;

	ui_draw_chamfer_box(_px, _py, _pw, _ph, 10, ui_col_surf(), 0.98, ui_col_brd_hi(), 1.0);
	ui_draw_gradient_bar(_px + 10, _py, _pw - 20, 2, ui_col_cyan(), ui_col_magenta(), ui_col_cyan(), 0.9);

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt());
	ui_text(_px + 28, _py + 20, _in_match ? "PAUSE / SETTINGS" : "SETTINGS");

	ui_draw_audio_sliders(_px + 28, _py + 88, _pw - 56, 52);

	var _mute_lbl = audio_muted ? "UNMUTE AUDIO" : "MUTE ALL";
	ui_draw_button("cfg_mute", _px + 28, _py + 172, _pw - 56, 38, _mute_lbl, true,
		audio_muted ? make_color_rgb(36, 11, 19) : ui_col_elev(),
		audio_muted ? ui_col_crimson() : ui_col_brd_hi());

	var _trk_lbl = "NEXT TRACK  |  " + audio_get_track_label();
	ui_draw_button_fit("cfg_next_track", _px + 28, _py + 218, _pw - 56, 38, _trk_lbl, true, make_color_rgb(26, 15, 34), ui_col_magenta(), ui_font_sm);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(_px + 28, _py + 268, "DISPLAY & RESOLUTION");

	var _er0 = (display_res_preset == 0);
	var _er1 = (display_res_preset == 1);
	ui_draw_button_fit("cfg_res_0", _px + 28, _py + 288, 196, 36, "1920x1080", true,
		_er0 ? make_color_rgb(12, 34, 42) : ui_col_elev(), _er0 ? ui_col_mint() : ui_col_brd_hi(), ui_font_md);
	ui_draw_button_fit("cfg_res_1", _px + 236, _py + 288, 196, 36, "2560x1440", true,
		_er1 ? make_color_rgb(12, 34, 42) : ui_col_elev(), _er1 ? ui_col_mint() : ui_col_brd_hi(), ui_font_md);

	ui_draw_button_fit("cfg_fs_1", _px + 28, _py + 332, 196, 36, "BORDERLESS", true,
		is_borderless_fs ? make_color_rgb(12, 32, 46) : ui_col_elev(), is_borderless_fs ? ui_col_cyan() : ui_col_brd_hi(), ui_font_sm);
	ui_draw_button_fit("cfg_fs_0", _px + 236, _py + 332, 196, 36, "WINDOWED", true,
		!is_borderless_fs ? make_color_rgb(12, 32, 46) : ui_col_elev(), !is_borderless_fs ? ui_col_cyan() : ui_col_brd_hi(), ui_font_sm);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(_px + 28, _py + 378, "FRAME RATE (LOCAL FPS)");

	var _fps_cur = variable_instance_exists(id, "display_fps_preset") ? display_fps_preset : 0;
	var _fps_lbls = ["60 FPS", "144 FPS", "240 FPS"];
	for (var _fi = 0; _fi < 3; _fi++) {
		var _fsel = (_fps_cur == _fi);
		ui_draw_button_fit("cfg_fps_" + string(_fi), _px + 28 + _fi * 138, _py + 398, 128, 34, _fps_lbls[_fi], true,
			_fsel ? make_color_rgb(12, 34, 42) : ui_col_elev(), _fsel ? ui_col_mint() : ui_col_brd_hi(), ui_font_sm);
	}

	if (_in_match) {
		ui_draw_button("cfg_resume", _px + 28, _py + 454, _pw - 56, 42, "RESUME GAME", true, make_color_rgb(12, 36, 30), ui_col_mint());
		ui_draw_button("cfg_to_menu", _px + 28, _py + 506, _pw - 56, 42, "EXIT TO MAIN MENU", true, make_color_rgb(30, 10, 17), ui_col_crimson());
	} else {
		ui_draw_button("cfg_close", _px + 28, _py + 442, _pw - 56, 36, "CLOSE", true, make_color_rgb(12, 32, 46), ui_col_cyan());
	}
}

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

	ui_draw_text_input("nick", _px + 28, _py + 96,  _pw - 56, 38, local_nick,       "Your Nickname:");
	ui_draw_text_input("ip",   _px + 28, _py + 168, 372,      38, connect_ip,       "Host IP (Ctrl+V from Hamachi / 127.0.0.1):");
	ui_draw_text_input("port", _px + 414,_py + 168, 138,      38, connect_port_str, "TCP Port:");

	ui_draw_button("mp_host", _px + 28, _py + 232, 254, 48, "HOST MATCH", true, make_color_rgb(12, 36, 30), ui_col_mint());
	ui_draw_button("mp_join", _px + 300, _py + 232, 252, 48, "JOIN HOST", true, make_color_rgb(12, 32, 46), ui_col_cyan());

	if (status_banner != "") {
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_cyan());
		ui_text_ext(_px + _pw * 0.5, _py + 308, status_banner, 16, _pw - 64);
	}

	ui_draw_button("mp_back", _px + 28, _py + _ph - 56, _pw - 56, 38, "BACK", true, ui_col_elev(), ui_col_brd_hi());
}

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
	ui_text(282, 232, "SOLO ROGUELIKE");

	var _bx = 120, _by = 282, _bw = 300, _bh = 48, _bgap = 12;
	ui_draw_menu_btn("menu_roguelike", _bx, _by + (_bh + _bgap) * 0, _bw, _bh, "SOLO ROGUELIKE", make_color_rgb(32, 14, 38), ui_col_magenta(), ui_col_magenta(), ui_col_txt());
	ui_draw_menu_btn("menu_solo",      _bx, _by + (_bh + _bgap) * 1, _bw, _bh, "CLASSIC 2v2",    make_color_rgb(13, 36, 48), ui_col_cyan(),    ui_col_cyan(),    ui_col_txt());
	ui_draw_menu_btn("menu_mp",        _bx, _by + (_bh + _bgap) * 2, _bw, _bh, "MULTIPLAYER",    ui_col_elev(),              ui_col_brd_hi(),  ui_col_txt_sec(), ui_col_txt());
	ui_draw_menu_btn("menu_settings",  _bx, _by + (_bh + _bgap) * 3, _bw, _bh, "SETTINGS",       ui_col_elev(),              ui_col_brd_hi(),  ui_col_txt_sec(), ui_col_txt());
	ui_draw_menu_btn("menu_quit",      _bx, _by + (_bh + _bgap) * 4, _bw, _bh, "EXIT",           make_color_rgb(24, 10, 16), ui_col_crimson(), ui_col_crimson(), make_color_rgb(242, 186, 198));

	if (!_modal_open && status_banner != "") {
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_left);
		draw_set_valign(fa_top);
		draw_set_color(ui_col_cyan());
		ui_text_ext(120, 588, status_banner, 16, 360);
	}

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_muted());
	ui_text(120, 672, "v2.6  //  M2 SOLO ROGUELIKE");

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
		ui_text(_sx + 26, _ry + 18, "SEAT " + string(_s + 1) + "  //  " + string_upper(team_get_name(_team)));

		draw_set_font(ui_font_lg);
		draw_set_color(_p.connected ? ui_col_txt() : ui_col_txt_muted());
		var _is_bot_seat = (variable_struct_exists(_p, "is_bot") && _p.is_bot);
		var _bot_tag = _is_bot_seat ? ((variable_struct_exists(_p, "bot_style") && _p.bot_style == "tactical") ? "  [BOT TAC]" : "  [BOT SAFE]") : "";
		var _pname = _p.connected ? (_p.nick + (_p.is_host_seat ? "  [HOST]" : "") + _bot_tag + (_is_me ? "  [YOU]" : "")) : "-- Open Seat --";
		ui_text(_sx + 26, _ry + 44, ui_clip_text(_pname, _sw - 244));

		if (!_p.connected) {
			if (_am_host) {
				ui_draw_button_fit("seat_sit_" + string(_s), _sx + _sw - 220, _ry + 28, 98, 42, "SIT", true, ui_col_elev(), _tcol, ui_font_sm);
				ui_draw_button_fit("seat_bot_add_" + string(_s), _sx + _sw - 114, _ry + 28, 98, 42, "+ BOT", true, make_color_rgb(26, 15, 34), ui_col_magenta(), ui_font_sm);
			} else {
				ui_draw_button("seat_sit_" + string(_s), _sx + _sw - 172, _ry + 28, 152, 42, "SIT HERE", true, ui_col_elev(), _tcol);
			}
		} else if (_is_bot_seat && _am_host) {
			var _bst_lbl = (variable_struct_exists(_p, "bot_style") && _p.bot_style == "tactical") ? "BOT: TAC" : "BOT: SAFE";
			ui_draw_button_fit("seat_bot_cycle_" + string(_s), _sx + _sw - 220, _ry + 28, 108, 42, _bst_lbl, true, make_color_rgb(12, 32, 46), ui_col_cyan(), ui_font_sm);
			ui_draw_button_fit("seat_bot_rm_" + string(_s), _sx + _sw - 104, _ry + 28, 88, 42, "REMOVE", true, make_color_rgb(28, 10, 17), ui_col_crimson(), ui_font_sm);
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
	ui_text(_rx + 24, _ry + 24, "GAME MODE");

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
	ui_text(_rx + 24, _ry + 158, "ROUND START VARIANT");
	var _sv_short = ["HP Stake (25 HP)", "Captain (10 HP)"];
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
	ui_text(_rx + 24, _ry + 296, "TURN TIMER");
	var _timers = [0, 5, 10];
	var _tlabels = ["Off", "5s", "10s"];
	for (var _ti = 0; _ti < 3; _ti++) {
		var _tx = _rx + 24 + _ti * 176;
		var _tsel = (_st.turn_timer_sec == _timers[_ti]);
		ui_draw_button_fit("lobby_timer_" + string(_timers[_ti]), _tx, _ry + 318, 164, 42, _tlabels[_ti], _am_host,
			_tsel ? make_color_rgb(28, 15, 34) : ui_col_elev(), _tsel ? ui_col_magenta() : ui_col_brd_hi(), ui_font_md);
	}

	// Bottom bar
	ui_draw_button("lobby_disconnect", 48, 616, 220, 52, "LEAVE / MENU", true, make_color_rgb(28, 10, 17), ui_col_crimson());

	if (_am_host) {
		if (_has_bots) {
			ui_draw_button("lobby_toggle_bots", 284, 616, 344, 52, "REMOVE ALL BOTS", true, make_color_rgb(26, 15, 34), ui_col_magenta());
		} else {
			ui_draw_button("lobby_toggle_bots", 284, 616, 344, 52, "FILL WITH BOTS", (_connected_cnt < 4), make_color_rgb(26, 15, 34), ui_col_magenta());
		}
		var _can_start = (_connected_cnt == 4);
		var _start_lbl = _can_start ? "START MATCH (4/4)" : ("WAITING FOR PLAYERS (" + string(_connected_cnt) + "/4)");
		ui_draw_button("lobby_start", 668, 612, 564, 56, _start_lbl, _can_start, make_color_rgb(12, 38, 30), ui_col_mint());
	} else {
		draw_set_font(ui_font_md);
		draw_set_halign(fa_right);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_txt_sec());
		ui_text(1232, 642, "Waiting for Host to start (" + string(_connected_cnt) + "/4)...");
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
	ui_text(640, _py + 28, "MATCH PAUSED");

	draw_set_font(ui_font_md);
	draw_set_color(ui_col_txt());
	ui_text_ext(640, _py + 88, _st.pause_reason, 22, 600);

	if (_st.your_seat == _st.host_seat) {
		ui_draw_button("pause_lobby", 465, _py + 180, 350, 46, "ABORT & RETURN TO LOBBY", true, make_color_rgb(36, 11, 19), ui_col_crimson());
	}
}

function ui_draw_help_overlay() {
	var _is_rg_help = (client_state != undefined && variable_struct_exists(client_state, "mode_id") && client_state.mode_id == MODE_ROGUELIKE);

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
	ui_text(_px + 28, _py + 20, _is_rg_help ? "RULES & GUIDE  //  SOLO ROGUELIKE" : "RULES & GUIDE  //  CLASSIC 2v2");

	var _t0 = (ui_help_tab == 0);
	var _t1 = (ui_help_tab == 1);
	ui_draw_button("help_tab_0", _px + 28, _py + 62, 260, 36, "SPECIAL CARDS (7 + ZERO)", true, _t0 ? make_color_rgb(12, 32, 46) : ui_col_elev(), _t0 ? ui_col_cyan() : ui_col_brd());
	ui_draw_button("help_tab_1", _px + 300, _py + 62, 240, 36, "RULES & SHORTCUTS", true, _t1 ? make_color_rgb(28, 15, 34) : ui_col_elev(), _t1 ? ui_col_magenta() : ui_col_brd());

	if (ui_help_tab == 0) {
		var _specs = [
			["Zero (+2 Limit)", "Adds 0 pts and raises round limit by +2.", CARD_NORMAL],
			["Heavy +5",        "If bank <= limit after base weight, adds up to +5.", CARD_HEAVY],
			["Multiplier x2",   "Doubles the point value of the next played card.", CARD_MULTIPLIER],
			["Reduce -1",       "Lowers bank by 1 (Short Circuit flips to +1).", CARD_REDUCE],
			["Undo",            "Removes the previous active card from the stack.", CARD_UNDO],
			["Half-Reset",      "Halves the bank (floor/2) and adds its weight.", CARD_RESET],
			["Force x2",        "Next player must play 2 cards in a row (reflectable).", CARD_SKIP],
			["NULL (0)",        "Neutral 0 pt card (does not change the limit).", CARD_NULL]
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
		draw_set_color(_is_rg_help ? ui_col_magenta() : ui_col_crimson());
		ui_text(_px + 48, _py + 144, _is_rg_help ? "SOLO ROGUELIKE RULES" : "CLASSIC 2v2 RULES");
		draw_set_font(ui_font_sm);
		draw_set_color(ui_col_txt());
		if (_is_rg_help) {
			ui_text_ext(_px + 48, _py + 170,
				"- Chips = HP & Shop currency (0 Chips = defeat)\n\n" +
				"- 1-Shot Blind Bid (0..+3C): winner sets Limit (8-14)\n\n" +
				"- Lock-In Fold: fold for half stake before bank >= 50% limit\n\n" +
				"- Boost: every N+1 cards (1v1: 5) -> +Limit (cap 20), +1C\n\n" +
				"- Reward Shop: 1 free + 1 paid pick (must keep >= 1 Chip)\n\n" +
				"- Boss 1v1: House Cut merges decks; Boss Tell shows 2 cards",
				16, 384);
		} else {
			ui_text_ext(_px + 48, _py + 172,
				"- Damage: min(4, excess) HP\n\n" +
				"- Overload: +1 HP when base dmg >= 2 HP\n\n" +
				"- HP Stake: +1..+8 HP (cap: min HP of both teams)\n\n" +
				"- Bid reward: set Limit (8-20) and starter\n\n" +
				"- 66-card deck persists between rounds\n\n" +
				"- Turn timers: Off / 5s / 10s",
				18, 384);
		}

		ui_draw_chamfer_box(_px + 468, _py + 124, 424, 304, 8, ui_col_elev(), 0.94, ui_col_brd(), 0.9);
		draw_set_font(ui_font_xs);
		draw_set_color(ui_col_mint());
		ui_text(_px + 488, _py + 144, "KEYBOARD SHORTCUTS");
		draw_set_font(ui_font_sm);
		draw_set_color(ui_col_txt());
		if (_is_rg_help) {
			ui_text_ext(_px + 488, _py + 172,
				"- 1-4: play card from hand\n\n" +
				"- Space: Ready (Next round / Continue)\n\n" +
				"- Tab: Your Run Deck viewer\n\n" +
				"- L: toggle Action History\n\n" +
				"- H: toggle this guide\n\n" +
				"- M / N: mute / next track\n\n" +
				"- F11 / ESC: Fullscreen / Pause",
				18, 384);
		} else {
			ui_text_ext(_px + 488, _py + 172,
				"- 1-6: play card\n\n" +
				"- Space: Ready (Next round / Rematch)\n\n" +
				"- Tab: Deck Tracker (unknown card pool)\n\n" +
				"- L: toggle Action History\n\n" +
				"- H: toggle this guide\n\n" +
				"- M / N: mute / next track\n\n" +
				"- F11 / ESC: Fullscreen / Pause",
				18, 384);
		}
	}

	ui_draw_button("help_close", _px + _pw - 248, _py + _ph - 58, 220, 40, "CLOSE", true, make_color_rgb(12, 32, 46), ui_col_cyan());
}

function ui_draw_esc_menu() {
	ui_draw_settings_modal(true);
}
