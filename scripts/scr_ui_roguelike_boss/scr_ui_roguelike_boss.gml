/// @description Pure-render Solo Roguelike 1v1 Boss HUD: top-right Boss Passive bar + right-side Boss Tell (2 shuffled candidates) (English)

function ui_draw_rg_boss_passive_bar(_st, _bdef) {
	// Reserved top-right band: x = 770..1256, y = 74..124 (symmetric to Relics Bar 24..510, zero overlap with Boss Seat 527..753)
	var _bx = 770;
	var _by = 74;
	var _bw = 486;
	var _bh = 50;
	var _bid = _st.boss_id;
	var _merged = (variable_struct_exists(_st, "boss_deck_merged") && _st.boss_deck_merged);
	var _can_hov = (!ui_input_blocked && !_st.match_paused && _st.phase != PHASE_REVEAL && _st.phase != PHASE_RUN_END && _st.phase != PHASE_GAME_OVER);

	ui_draw_chamfer_box(_bx, _by, _bw, _bh, 6, make_color_rgb(18, 9, 14), 0.96, ui_col_crimson(), 0.92);
	draw_set_color(ui_col_crimson());
	draw_rectangle(_bx + 8, _by + 8, _bx + 11, _by + _bh - 8, false);

	// Right-aligned badges on Row 1 (MERGED DECK + dynamic passive status)
	var _rx = _bx + _bw - 10;
	var _py1 = _by + 6;
	var _ph1 = 18;
	var _merged_hov = false;

	if (_merged) {
		draw_set_font(ui_font_xs);
		var _mtxt = "MERGED DECK";
		var _mw = max(78, ui_str_w(_mtxt) + 14);
		var _mx1 = _rx - _mw;
		_merged_hov = (_can_hov && ui_point_in_rect(ui_mx, ui_my, _mx1, _py1, _rx, _py1 + _ph1));
		ui_draw_chamfer_box(_mx1, _py1, _mw, _ph1, 3, make_color_rgb(12, 32, 46), 0.96, _merged_hov ? ui_col_txt() : ui_col_cyan(), 0.92);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_cyan());
		ui_text(_mx1 + _mw * 0.5, _py1 + _ph1 * 0.5, _mtxt);
		if (_merged_hov) {
			ui_tooltip_anchor_mode = 0;
			ui_tooltip_text = "House Cut: your Run Deck and " + _bdef.name + "'s upgraded deck were shuffled together and split for this duel (base Run Deck preserved).";
			ui_tooltip_x = ui_mx;
			ui_tooltip_y = ui_my + 26;
		}
		_rx = _mx1 - 6;
	}

	var _st_txt = "";
	var _st_hot = false;
	if (_bid == BOSS_THE_BROKER) {
		var _even = (_st.round_number > 0 && (_st.round_number mod 2 == 0));
		_st_txt = _even ? "MAX LIM 12" : "EVEN RDS -2";
		_st_hot = _even;
	} else if (_bid == BOSS_THE_JITTER) {
		_st_txt = "ACTIVE";
		_st_hot = true;
	} else if (_bid == BOSS_THE_AUDITOR) {
		var _pend = (variable_struct_exists(_st, "boss_auditor_pending") && _st.boss_auditor_pending);
		var _streak = variable_struct_exists(_st, "boss_auditor_streak") ? _st.boss_auditor_streak : 0;
		_st_txt = _pend ? "ARMED (-1L)" : ("AUDIT " + string(_streak) + "/2");
		_st_hot = (_pend || _streak > 0);
	}
	if (_st_txt != "") {
		draw_set_font(ui_font_xs);
		var _sw = max(56, ui_str_w(_st_txt) + 14);
		var _sx1 = _rx - _sw;
		ui_draw_chamfer_box(_sx1, _py1, _sw, _ph1, 3, _st_hot ? make_color_rgb(46, 12, 22) : ui_col_elev(), 0.96, _st_hot ? ui_col_crimson() : ui_col_brd_hi(), 0.92);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(_st_hot ? make_color_rgb(248, 178, 192) : ui_col_txt_sec());
		ui_text(_sx1 + _sw * 0.5, _py1 + _ph1 * 0.5, _st_txt);
		_rx = _sx1 - 8;
	}

	// Left title + Row 2 concise summary
	var _tx = _bx + 18;
	var _title_max = max(80, _rx - _tx);
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_middle);
	draw_set_color(ui_col_crimson());
	ui_text(_tx, _by + 15, ui_clip_text("PASSIVE: " + string_upper(_bdef.passive_title), _title_max));

	var _short_desc = _bdef.passive_desc;
	if (_bid == BOSS_THE_BROKER) _short_desc = "Every 2nd round lowers max starting limit by 2 (cap 12).";
	else if (_bid == BOSS_THE_JITTER) _short_desc = "Enforces Short Circuit every round (negatives flip +).";
	else if (_bid == BOSS_THE_AUDITOR) _short_desc = "2 base plays leaving headroom <= 2 arm -1 Limit after Boss turn.";

	draw_set_font(ui_font_xs);
	draw_set_color(ui_col_txt_sec());
	ui_text(_tx, _by + 36, ui_clip_text(_short_desc, _bw - 28));

	var _hov = (_can_hov && !_merged_hov && ui_point_in_rect(ui_mx, ui_my, _bx, _by, _bx + _bw, _by + _bh));
	if (_hov) {
		ui_tooltip_anchor_mode = 0;
		ui_tooltip_text = _bdef.name + " (" + _bdef.house_name + ") - " + _bdef.passive_title + ": " + _bdef.passive_desc;
		ui_tooltip_x = ui_mx;
		ui_tooltip_y = ui_my + 26;
	}
}

function ui_draw_rg_boss_tell_panel(_st, _bdef) {
	// Free right-side panel next to Arena in 1v1: x = 1056..1260, y = 146..366 (zero collision with arena 240..1040 or top HUD)
	var _px = 1056;
	var _py = 146;
	var _pw = 204;
	var _ph = 220;

	ui_draw_chamfer_box(_px, _py, _pw, _ph, 8, ui_col_surf(), 0.96, ui_col_crimson(), 0.90);
	ui_draw_gradient_bar(_px + 8, _py, _pw - 16, 2, ui_col_crimson(), ui_col_magenta(), ui_col_crimson(), 0.92);

	var _tell = (variable_struct_exists(_st, "boss_tell_cards") && is_array(_st.boss_tell_cards)) ? _st.boss_tell_cards : [];
	var _tcnt = array_length(_tell);
	var _show_cards = (_st.phase == PHASE_PLAY && _tcnt > 0);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_crimson());
	ui_text(_px + 12, _py + 10, "BOSS TELL");

	draw_set_halign(fa_right);
	draw_set_color(ui_col_txt_muted());
	ui_text(_px + _pw - 12, _py + 10, _show_cards ? (string(_tcnt) + ((_tcnt == 1) ? " CARD" : " CARDS")) : "1v1 READ");

	draw_set_halign(fa_left);
	draw_set_color(ui_col_txt_sec());
	ui_text(_px + 12, _py + 27, _show_cards ? "TOP CANDIDATES (SHUFFLED)" : "REVEALED IN PLAY PHASE");

	if (_show_cards) {
		var _cw = 84;
		var _ch = 118;
		var _cy = _py + 114;
		var _cxs = (_tcnt == 1) ? [_px + _pw * 0.5] : [_px + 56, _px + 148];

		var _can_hov = (!ui_input_blocked && !_st.match_paused && _st.phase == PHASE_PLAY);
		for (var _i = 0; _i < min(2, _tcnt); _i++) {
			var _card = _tell[_i];
			var _cx = _cxs[_i];
			var _hov = (_can_hov && ui_point_in_rect(ui_mx, ui_my, _cx - _cw * 0.5, _cy - _ch * 0.5, _cx + _cw * 0.5, _cy + _ch * 0.5));
			var _sc_h = _hov ? 1.05 : 1.0;
			var _y_off = _hov ? -4 : 0;
			draw_card_face_ex(_cx, _cy + _y_off, _cw, _ch, _card, _st.mod_id, false, _hov, false, _sc_h, _sc_h, 0, 1.0, undefined, false, false, false);
			if (_hov) {
				ui_tooltip_anchor_mode = 0;
				ui_tooltip_text = "Boss Tell Candidate - " + card_get_tooltip(_card, _st.mod_id);
				ui_tooltip_x = ui_mx;
				ui_tooltip_y = ui_my;
			}
		}

		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_txt_muted());
		ui_text(_px + _pw * 0.5, _py + _ph - 22, "Order randomized - hover card");
	} else {
		var _bw = 66;
		var _bh = 94;
		var _by_c = _py + 114;
		draw_card_back_ex(_px + 62,  _by_c, _bw, _bh, "?", 1, 1, -4, 0.55);
		draw_card_back_ex(_px + 142, _by_c, _bw, _bh, "?", 1, 1,  4, 0.55);

		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_txt_muted());
		ui_text(_px + _pw * 0.5, _py + _ph - 22, "Waiting for play phase...");
	}
}

function ui_draw_rg_boss_hud(_st) {
	if (!variable_struct_exists(_st, "boss_id") || _st.boss_id < 0) return;
	if (!variable_global_exists("card_sprites")) card_visuals_init();
	var _bdef = boss_get(_st.boss_id);
	ui_draw_rg_boss_passive_bar(_st, _bdef);
	ui_draw_rg_boss_tell_panel(_st, _bdef);
}
