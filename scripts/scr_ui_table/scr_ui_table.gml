/// @description Pure-render active game table: seats, top HUD, arena, action bar, and player hand (English)

function ui_get_next_turn_seat(_st) {
	var _sc = ui_get_seat_count(_st);
	if (_sc <= 1) return -1;
	if (_st.phase == PHASE_PLAY) {
		var _dir = (_st.turn_dir < 0) ? -1 : 1;
		for (var _step = 1; _step <= _sc; _step++) {
			var _cand = ((_st.active_seat + _step * _dir) mod _sc + _sc) mod _sc;
			var _cfold = (variable_struct_exists(_st.players[_cand], "folded") && _st.players[_cand].folded);
			if (!ui_seat_is_eliminated(_st, _cand) && !_cfold) {
				return (_cand == _st.active_seat) ? -1 : _cand;
			}
		}
		return -1;
	}
	if (_st.phase == PHASE_BIDDING) {
		for (var _step = 1; _step < _sc; _step++) {
			var _cand = (_st.active_seat + _step) mod _sc;
			if (!ui_seat_is_eliminated(_st, _cand) && !_st.players[_cand].passed) return _cand;
		}
		return -1;
	}
	return -1;
}

function ui_draw_seat_panel(_st, _seat_idx, _x, _y, _w, _h, _is_next = false) {
	var _p = _st.players[_seat_idx];
	var _is_rg = (variable_struct_exists(_st, "mode_id") && _st.mode_id == MODE_ROGUELIKE);
	var _is_elim = (_is_rg && ui_seat_is_eliminated(_st, _seat_idx));
	var _is_fold = (_is_rg && !_is_elim && variable_struct_exists(_p, "folded") && _p.folded);
	var _team = seat_get_team(_seat_idx);
	var _tcol = _is_rg
		? ((_is_elim || _is_fold) ? ui_col_txt_muted() : ((_seat_idx == _st.your_seat) ? ui_col_mint() : ui_col_magenta()))
		: ((_team == 0) ? ui_col_cyan() : ui_col_crimson());
	var _is_act = (!_is_elim && !_is_fold && _st.active_seat == _seat_idx);
	var _show_next = (!_is_elim && !_is_fold && _is_next && !_is_act);

	var _bg  = (_is_elim || _is_fold) ? ui_col_bar() : (_is_act ? make_color_rgb(11, 31, 27) : (_show_next ? make_color_rgb(10, 23, 34) : ui_col_surf2()));
	var _brd = (_is_elim || _is_fold) ? ui_col_brd() : (_is_act ? ui_col_mint() : (_show_next ? ui_col_cyan() : ui_col_brd()));
	var _fill_al = (_is_elim || _is_fold) ? 0.84 : 0.96;
	var _brd_al  = (_is_elim || _is_fold) ? 0.65 : ((_is_act || _show_next) ? 0.95 : 0.90);

	ui_draw_chamfer_box(_x, _y, _w, _h, 6, _bg, _fill_al, _brd, _brd_al);

	draw_set_color(_tcol);
	draw_rectangle(_x + 8, _y + 8, _x + 11, _y + _h - 8, false);

	var _tag_txt = "";
	var _tag_bg = ui_col_elev();
	var _tag_fg = ui_col_txt();
	var _tw = 46;
	if (_is_elim) {
		_tag_txt = "ELIMINATED";
		_tag_bg = make_color_rgb(36, 11, 19);
		_tag_fg = ui_col_crimson();
		_tw = 76;
	} else if (_is_fold) {
		_tag_txt = "FOLDED";
		_tag_bg = make_color_rgb(32, 22, 12);
		_tag_fg = ui_col_txt_sec();
		_tw = 58;
	} else if (_is_act) {
		_tag_txt = (_st.phase == PHASE_PLAY && variable_struct_exists(_st, "forced_plays_left") && _st.forced_plays_left >= 2) ? "x2" : "PLAY";
		_tag_bg = make_color_rgb(11, 34, 28);
		_tag_fg = ui_col_mint();
	} else if (_show_next) {
		_tag_txt = "NEXT";
		_tag_bg = make_color_rgb(10, 34, 48);
		_tag_fg = ui_col_cyan();
	} else if (_st.phase == PHASE_BIDDING && _p.passed) {
		_tag_txt = "PASS";
		_tag_bg = make_color_rgb(36, 11, 19);
		_tag_fg = ui_col_crimson();
	}

	if (_tag_txt != "") {
		var _tx = _x + _w - _tw - 6;
		var _ty = _y - 11;
		ui_draw_chamfer_box(_tx, _ty, _tw, 16, 3, _tag_bg, 0.96, _tag_fg, 0.95);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(_tag_fg);
		ui_text(_tx + _tw * 0.5, _ty + 8, _tag_txt);
	}

	var _nstr = _p.nick + (_p.connected ? "" : " !");
	if (!_is_rg) {
		draw_set_font(ui_font_lg);
		draw_set_halign(fa_left);
		draw_set_valign(fa_middle);
		draw_set_color(_p.connected ? ui_col_txt() : ui_col_crimson());
		ui_text(_x + 20, _y + _h * 0.5, ui_clip_text(_nstr, _w - 76));

		ui_draw_vector_icon("card_mini", _x + _w - 42, _y + _h * 0.5, ui_col_txt_sec(), ui_col_txt_sec());
		draw_set_font(ui_font_lg);
		draw_set_halign(fa_right);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_txt());
		ui_text(_x + _w - 14, _y + _h * 0.5, string(_p.hand_count));
	} else {
		var _r1_y = _y + 15;
		var _r2_y = _y + 33;
		draw_set_font(ui_font_md);
		draw_set_halign(fa_left);
		draw_set_valign(fa_middle);
		draw_set_color(_is_elim ? ui_col_txt_muted() : (_p.connected ? ui_col_txt() : ui_col_crimson()));
		ui_text(_x + 20, _r1_y, ui_clip_text(_nstr, _w - 72));

		var _ic_col = _is_elim ? ui_col_txt_muted() : ui_col_txt_sec();
		ui_draw_vector_icon("card_mini", _x + _w - 42, _r1_y, _ic_col, _ic_col);
		draw_set_font(ui_font_md);
		draw_set_halign(fa_right);
		draw_set_valign(fa_middle);
		draw_set_color(_is_elim ? ui_col_txt_muted() : ui_col_txt());
		ui_text(_x + _w - 14, _r1_y, string(_p.hand_count));

		var _chips = variable_struct_exists(_p, "chips") ? _p.chips : 0;
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_left);
		draw_set_valign(fa_middle);
		draw_set_color(_is_elim ? ui_col_txt_muted() : ((_chips <= 2) ? ui_col_crimson() : ui_col_mint()));
		ui_text(_x + 20, _r2_y, "CHIPS: " + string(_chips));
	}
}

function ui_draw_top_hud(_st) {
	if (variable_struct_exists(_st, "mode_id") && _st.mode_id == MODE_ROGUELIKE) {
		ui_draw_top_hud_roguelike(_st);
		return;
	}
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
	ui_text(24, 9, "TEAM A");
	if (_my_team == 0) {
		draw_set_color(ui_col_mint());
		ui_text(78, 9, "YOU");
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
	ui_text(_b_right_x, 9, "TEAM B");
	if (_my_team == 1) {
		draw_set_color(ui_col_mint());
		ui_text(_b_right_x - 56, 9, "YOU");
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
	ui_draw_hud_icon_btn("hud_mute",    282, 11, 34, audio_muted ? "audio_muted" : "audio", audio_muted, ui_col_crimson(), audio_muted ? ui_col_crimson() : ui_col_cyan(), audio_muted ? "Unmute audio [M]" : "Mute audio [M]");
	ui_draw_hud_icon_btn("hud_help",    324, 11, 34, "help", ui_help_open, ui_col_cyan(), ui_col_txt(), "Rules & guide [H]");
	ui_draw_hud_icon_btn("hud_history", 366, 11, 34, "history", ui_history_open, ui_col_cyan(), ui_col_cyan(), "Action history [L]");
	ui_draw_hud_icon_btn("hud_deck",    922, 11, 34, "deck", ui_deck_tracker_open, ui_col_cyan(), ui_col_cyan(), "Deck Tracker [Tab]");
	ui_draw_hud_icon_btn("hud_esc",     964, 11, 34, "menu", esc_menu_open, ui_col_cyan(), ui_col_txt(), "Pause & settings [ESC]");

	// Center round meta + Modifier pill
	var _mdef = modifier_get(_st.mod_id);
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_center);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(640, 7, "ROUND " + string(_st.round_number));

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

	// Row 1: BANK (left) | LIMIT (center) | DECK + mini card (right)
	var _hc_prev = (_st.phase == PHASE_PLAY) ? ui_hover_preview_cache : undefined;
	var _eff_lim = variable_struct_exists(_st, "effective_limit") ? _st.effective_limit : _st.round_limit;
	var _lim_unset = (_st.phase == PHASE_BIDDING || _st.phase == PHASE_SET_LIMIT || _st.phase == PHASE_BLIND_BID);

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
		var _sn_now = (variable_struct_exists(_hc_prev, "safety_net_save") && _hc_prev.safety_net_save);
		draw_set_font(ui_font_lg);
		draw_set_color(ui_col_txt_muted());
		ui_text(_ax + 24 + _bw_main + 8, _ay + 31, "->");
		draw_set_font(ui_font_xl);
		draw_set_color(_hc_prev.self_bust ? ui_col_crimson() : (_sn_now ? ui_col_mint() : ui_col_txt()));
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

	// Right: DECK + mini card back
	var _draw_cnt = variable_struct_exists(_st, "draw_pile_count") ? _st.draw_pile_count : 0;
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_right);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(_ax + 736, _ay + 14, "DECK");
	draw_set_font(ui_font_xl);
	draw_set_color(ui_col_txt());
	ui_text(_ax + 736, _ay + 28, string(_draw_cnt));
	if (_draw_cnt > 0) {
		draw_card_back_ex(_dpos.cx, _dpos.cy, 30, 42, "", 1, 1, 0, 0.95);
	}

	// Row 2: Status pills + deterministic Self-Bust warning ONLY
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
		ui_text(_lp_x + 19, _pill_mid_y, "x" + string(_st.next_mult));
		if (!ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _lp_x, _pill_y, _lp_x + 38, _pill_y + _pill_h)) {
			ui_tooltip_anchor_mode = 0;
			ui_tooltip_text = "Multiplier x" + string(_st.next_mult) + " active: multiplies the value of the next card.";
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
			ui_tooltip_text = "EMP active: jams the special effect of the next card.";
			ui_tooltip_x = ui_mx;
			ui_tooltip_y = ui_my + 26;
		}
	}

	if (variable_struct_exists(_st, "mode_id") && _st.mode_id == MODE_ROGUELIKE) {
		ui_draw_rg_arena_pills(_st, _ax, _aw, _pill_y, _pill_h);
	} else if (_st.hp_stake > 0) {
		var _spw = 54, _spx2 = _ax + _aw - 24, _spx1 = _spx2 - _spw;
		ui_draw_chamfer_box(_spx1, _pill_y, _spw, _pill_h, 4, make_color_rgb(36, 11, 19), 0.92, ui_col_crimson(), 0.90);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(make_color_rgb(244, 180, 194));
		ui_text(_spx1 + _spw * 0.5, _pill_mid_y, "+" + string(_st.hp_stake) + " HP");
		if (!ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _spx1, _pill_y, _spx2, _pill_y + _pill_h)) {
			ui_tooltip_anchor_mode = 0;
			ui_tooltip_text = "Round stake: +" + string(_st.hp_stake) + " HP added to the loser.";
			ui_tooltip_x = ui_mx;
			ui_tooltip_y = ui_my + 26;
		}
	}

	if (_hc_prev != undefined && _hc_prev.self_bust) {
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_crimson());
		ui_text(_tc.cx, _pill_mid_y, "LIMIT BREACHED!");
	} else if (_hc_prev != undefined && variable_struct_exists(_hc_prev, "safety_net_save") && _hc_prev.safety_net_save) {
		draw_set_font(ui_font_sm);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_mint());
		ui_text(_tc.cx, _pill_mid_y, "SAFETY NET SAVE!");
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
				ui_tooltip_text = "Older cards in stack: " + string(_start_i) + " (visible in Summary).";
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
			var _p_nick = (_is_me_card ? "You" : _st.players[_tp.seat].nick) + (_tp.is_topdeck ? "*" : "");
			ui_text(_slot.cx, _slot.cy + _ch * 0.5 + 8, ui_clip_text(_p_nick, _max_nw));
		}
	}

	anim_draw_flying_cards(_st);
	anim_draw_table_vfx_overlays();
}

function ui_draw_action_bar(_st) {
	var _bx = 240, _by = 436, _bw = 800, _bh = 48;
	ui_draw_chamfer_box(_bx, _by, _bw, _bh, 7, ui_col_elev(), 0.96, ui_col_brd_hi(), 0.92);
	if (variable_struct_exists(_st, "mode_id") && _st.mode_id == MODE_ROGUELIKE) {
		ui_draw_rg_action_bar(_st, _bx, _by, _bw, _bh);
		return;
	}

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
			ui_text(_bx + 16, _mid_y, "STAKE (+" + string(_st.current_bid) + " / max +" + string(_max_s) + "):");

			if (_min_s <= _max_s) {
				ui_draw_button("bid_minus", _bx + 206, _by + 9, 34, 30, "-", ui_bid_input > _min_s, ui_col_surf(), ui_col_brd_hi());
				draw_set_font(ui_font_lg);
				draw_set_halign(fa_center);
				draw_set_color(ui_col_txt());
				ui_text(_bx + 264, _mid_y, "+" + string(ui_bid_input));
				ui_draw_button("bid_plus", _bx + 288, _by + 9, 34, 30, "+", ui_bid_input < _max_s, ui_col_surf(), ui_col_brd_hi());
				ui_draw_button("bid_raise", _bx + 336, _by + 8, 224, 32, "BID (+" + string(ui_bid_input) + " HP)", true, make_color_rgb(28, 15, 34), ui_col_magenta());
			} else {
				draw_set_color(ui_col_txt_sec());
				ui_text(_bx + 206, _mid_y, "Max stake reached (+" + string(_max_s) + " HP)");
			}
			ui_draw_button("bid_pass", _bx + _bw - 134, _by + 8, 120, 32, "PASS", true, make_color_rgb(36, 11, 19), ui_col_crimson());
		} else {
			draw_set_color(ui_col_txt_sec());
			ui_text(_bx + 18, _mid_y, "Bidding HP stake: " + _st.players[_st.active_seat].nick + " (current: +" + string(_st.current_bid) + " HP)");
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
			ui_draw_button_fit("lim_start_0", _bx + 216, _by + 9, 134, 30, "I start", true, _s0_sel ? make_color_rgb(12, 32, 46) : ui_col_surf(), _s0_sel ? ui_col_cyan() : ui_col_brd_hi(), ui_font_sm);
			ui_draw_button_fit("lim_start_1", _bx + 358, _by + 9, 210, 30, "Left opponent starts", true, _s1_sel ? make_color_rgb(12, 32, 46) : ui_col_surf(), _s1_sel ? ui_col_cyan() : ui_col_brd_hi(), ui_font_sm);
			ui_draw_button("lim_confirm", _bx + 584, _by + 8, 204, 32, "START ROUND (" + string(ui_limit_input) + ")", true, make_color_rgb(12, 36, 30), ui_col_mint());
		} else {
			draw_set_color(ui_col_txt_sec());
			ui_text(_bx + 18, _mid_y, _st.players[_st.bid_winner].nick + " is setting round limit and starter...");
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
				var _tt = (_fl_now >= 2) ? "FORCE x2" : "YOUR TURN";
				ui_text(_bx + 28, _mid_y, _tt);

				if (_st.bid_winner == _me) {
					var _cx_b = _bx + 28 + ui_str_w(_tt) + 18;
					ui_draw_chamfer_box(_cx_b, _by + 14, 74, 20, 4, make_color_rgb(28, 15, 34), 0.95, ui_col_magenta(), 0.85);
					draw_set_font(ui_font_xs);
					draw_set_halign(fa_center);
					draw_set_valign(fa_middle);
					draw_set_color(make_color_rgb(243, 211, 238));
					ui_text(_cx_b + 37, _mid_y, "CAPTAIN");
				}
			} else {
				ui_draw_button("play_topdeck", _bx + 28, _by + 8, 290, 32, (_fl_now >= 2) ? "FORCE x2: TOPDECK" : "PLAY BLIND (TOPDECK)", true, make_color_rgb(30, 15, 34), ui_col_magenta());
			}

			draw_set_font(ui_font_xs);
			draw_set_halign(fa_right);
			draw_set_valign(fa_middle);
			draw_set_color(ui_col_txt_sec());
			ui_text(_bx + _bw - 22, _mid_y, "1-6  PLAY");
		} else {
			draw_set_color(ui_col_txt_sec());
			ui_text(_bx + 20, _mid_y, "Turn: " + _st.players[_st.active_seat].nick);
		}
	}
}

function ui_draw_hand(_st) {
	var _me = _st.your_seat;
	var _my_turn = false;
	if (!_st.match_paused) {
		if (_st.phase == PHASE_BLIND_BID) {
			_my_turn = !ui_seat_is_eliminated(_st, _me);
		} else if (_st.phase == PHASE_BIDDING || _st.phase == PHASE_SET_LIMIT || _st.phase == PHASE_PLAY) {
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
		ui_text(_hl.px, _hl.py, "(No cards in hand -- play Topdeck from action bar)");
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
			if (variable_instance_exists(id, "hand_card_in_flight") && variable_struct_exists(hand_card_in_flight, _key) && variable_struct_get(hand_card_in_flight, _key)) continue;
			if (!variable_struct_exists(anim_hand_map, _key)) {
				variable_struct_set(anim_hand_map, _key, { off_y: _rest_y, sc: 1.0, ang: _rest_ang });
			}
			var _ast = variable_struct_get(anim_hand_map, _key);
			var _t_y = _is_hov ? -26 : _rest_y;
			var _t_sc = _is_hov ? 1.08 : 1.0;
			var _t_ang = _is_hov ? 0 : _rest_ang;
			var _hk = 1 - power(1 - 0.22, variable_instance_exists(id, "anim_dt_scale") ? anim_dt_scale : 1.0);

			_ast.off_y = lerp(_ast.off_y, _t_y, _hk);
			_ast.sc = lerp(_ast.sc, _t_sc, _hk);
			_ast.ang = lerp(_ast.ang, _t_ang, _hk);

			var _cy_mid = _hl.base_y + _hl.ch * 0.5 + _ast.off_y;
			draw_card_face_ex(_cx_mid, _cy_mid, _hl.cw, _hl.ch, _card, _st.mod_id, false, _is_hov, false, _ast.sc, _ast.sc, _ast.ang, 1.0, undefined, false, false, false);

			if (_is_hov && !ui_input_blocked) {
				var _is_zero_vent_h = (_card.card_type == CARD_NORMAL && _card.weight == 0 && modifier_get(_st.mod_id).zero_override < 0);
				if (card_is_special(_card.card_type) || _is_zero_vent_h) {
					ui_tooltip_anchor_mode = 1;
					ui_tooltip_fixed_title = _is_zero_vent_h ? "ZERO (+2 LIMIT)" : card_get_title(_card.card_type);
					ui_tooltip_text = card_get_tooltip(_card, _st.mod_id);
					var _bar_middle_free = (_st.phase == PHASE_PLAY && (!variable_struct_exists(_st, "mode_id") || _st.mode_id != MODE_ROGUELIKE));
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
