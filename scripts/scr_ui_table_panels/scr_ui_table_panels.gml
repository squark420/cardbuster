/// @description Pure-render table panels: reveal/gameover modal, action history, deck tracker, ui_draw_table, and root ui_draw_all (English)

function ui_draw_top_hud_roguelike(_st) {
	draw_set_color(ui_col_bar());
	draw_rectangle(0, 0, 1280, 56, false);
	draw_set_color(ui_col_brd());
	draw_line(0, 55, 1280, 55);

	var _sc = ui_get_seat_count(_st);
	var _me = clamp(_st.your_seat, 0, max(0, _sc - 1));
	var _my_chips = (array_length(_st.players) > _me && variable_struct_exists(_st.players[_me], "chips")) ? _st.players[_me].chips : 0;
	var _alive_cnt = 0;
	for (var _s = 0; _s < _sc; _s++) {
		if (!ui_seat_is_eliminated(_st, _s)) _alive_cnt++;
	}

	// Left: Player Chips (HP + Currency)
	var _chip_col = (_my_chips <= 3) ? ui_col_crimson() : ui_col_mint();
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(24, 9, "YOUR CHIPS");
	draw_set_font(ui_font_lg);
	draw_set_halign(fa_right);
	draw_set_color(_chip_col);
	ui_text(247, 5, string(_my_chips) + " CHIPS");

	var _bar_max = max(RG_START_CHIPS, _my_chips);
	var _bar_w = 223;
	var _fill = clamp(_my_chips / max(1, _bar_max), 0, 1);
	draw_set_color(make_color_rgb(20, 27, 38));
	draw_rectangle(24, 30, 24 + _bar_w, 41, false);
	if (_fill > 0.01) {
		draw_set_color(_chip_col);
		draw_rectangle(24, 30, 24 + _bar_w * _fill, 41, false);
	}

	// Right: Table Alive + Stake (or Boss 1v1 header)
	var _stk = variable_struct_exists(_st, "current_stake") ? _st.current_stake : 1;
	var _is_boss = (variable_struct_exists(_st, "boss_id") && _st.boss_id >= 0);
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_right);
	draw_set_valign(fa_top);
	draw_set_color(_is_boss ? ui_col_crimson() : ui_col_magenta());
	ui_text(1256, 9, _is_boss ? ("BOSS 1v1  //  " + string_upper(boss_get(_st.boss_id).name)) : ("SOLO ROGUELIKE  //  FFA " + string(_sc) + "P"));
	draw_set_font(ui_font_lg);
	draw_set_color(ui_col_txt());
	ui_text(1256, 26, "ALIVE " + string(_alive_cnt) + "/" + string(_sc) + "   |   STAKE " + string(_stk) + "C");

	// Icon Buttons
	ui_draw_hud_icon_btn("hud_mute",    282, 11, 34, audio_muted ? "audio_muted" : "audio", audio_muted, ui_col_crimson(), audio_muted ? ui_col_crimson() : ui_col_cyan(), audio_muted ? "Unmute audio [M]" : "Mute audio [M]");
	ui_draw_hud_icon_btn("hud_help",    324, 11, 34, "help", ui_help_open, ui_col_cyan(), ui_col_txt(), "Rules & guide [H]");
	ui_draw_hud_icon_btn("hud_history", 366, 11, 34, "history", ui_history_open, ui_col_cyan(), ui_col_cyan(), "Action history [L]");
	ui_draw_hud_icon_btn("rg_open_deck", 922, 11, 34, "deck", ui_run_deck_open, ui_col_cyan(), ui_col_cyan(), "Your Run Deck [Tab]");
	ui_draw_hud_icon_btn("hud_esc",     964, 11, 34, "menu", esc_menu_open, ui_col_cyan(), ui_col_txt(), "Pause & settings [ESC]");

	// Center round meta + Modifier pill
	var _mdef = modifier_get(_st.mod_id);
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_center);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(640, 7, "ROUND " + string(_st.round_number));

	var _mod_txt = string_upper(_mdef.name);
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

function ui_draw_rg_arena_pills(_st, _ax, _aw, _pill_y, _pill_h) {
	var _mid_y = _pill_y + _pill_h * 0.5;
	var _rx = _ax + _aw - 24;

	// Stake pill (rightmost)
	var _stk = variable_struct_exists(_st, "current_stake") ? _st.current_stake : 1;
	var _stxt = "STAKE " + string(_stk) + "C";
	var _sw = max(72, ui_str_w(_stxt) + 18);
	var _sx1 = _rx - _sw;
	ui_draw_chamfer_box(_sx1, _pill_y, _sw, _pill_h, 4, make_color_rgb(36, 11, 19), 0.92, ui_col_crimson(), 0.90);
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(make_color_rgb(244, 180, 194));
	ui_text(_sx1 + _sw * 0.5, _mid_y, _stxt);
	if (!ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _sx1, _pill_y, _rx, _pill_y + _pill_h)) {
		ui_tooltip_anchor_mode = 0;
		ui_tooltip_text = "Current round stake: " + string(_stk) + " Chips lost on bust.";
		ui_tooltip_x = ui_mx;
		ui_tooltip_y = ui_my + 26;
	}
	_rx = _sx1 - 8;

	// BOOST IN: X pill
	var _bin = variable_struct_exists(_st, "cards_until_boost") ? _st.cards_until_boost : 0;
	if (_bin > 0) {
		var _btxt = "BOOST IN: " + string(_bin);
		var _bw = max(84, ui_str_w(_btxt) + 18);
		var _bx1 = _rx - _bw;
		var _bhot = (_bin == 1);
		var _bbg = _bhot ? make_color_rgb(12, 38, 30) : make_color_rgb(10, 28, 40);
		var _bcol = _bhot ? ui_col_mint() : ui_col_cyan();
		ui_draw_chamfer_box(_bx1, _pill_y, _bw, _pill_h, 4, _bbg, 0.94, _bcol, 0.92);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(_bcol);
		ui_text(_bx1 + _bw * 0.5, _mid_y, _btxt);
		if (!ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _bx1, _pill_y, _rx, _pill_y + _pill_h)) {
			var _alive_b = 0;
			var _sc_b = ui_get_seat_count(_st);
			for (var _sb = 0; _sb < _sc_b; _sb++) {
				if (!ui_seat_is_eliminated(_st, _sb)) _alive_b++;
			}
			var _bl_step = (_alive_b <= 2) ? RG_BOOST_LIMIT_1V1 : RG_BOOST_LIMIT;
			var _bl_add = max(0, min(RG_BOOST_LIMIT_CAP, _st.round_limit + _bl_step) - _st.round_limit);
			var _bl_desc = (_bl_add > 0)
				? ("Limit +" + string(_bl_add) + " (cap " + string(RG_BOOST_LIMIT_CAP) + "), Stake +" + string(RG_BOOST_STAKE) + " Chip.")
				: ("Limit capped at " + string(RG_BOOST_LIMIT_CAP) + ", Stake +" + string(RG_BOOST_STAKE) + " Chip.");
			ui_tooltip_anchor_mode = 0;
			ui_tooltip_text = "Table Boost in " + string(_bin) + " card(s): " + _bl_desc;
			ui_tooltip_x = ui_mx;
			ui_tooltip_y = ui_my + 26;
		}
		_rx = _bx1 - 8;
	}

	// LOCK-IN pill (when bank >= floor(effective_limit / 2))
	if (variable_struct_exists(_st, "lock_in_active") && _st.lock_in_active && _st.phase == PHASE_PLAY) {
		var _ltxt = "LOCK-IN";
		var _lw = 66;
		var _lx1 = _rx - _lw;
		ui_draw_chamfer_box(_lx1, _pill_y, _lw, _pill_h, 4, make_color_rgb(38, 12, 20), 0.94, ui_col_crimson(), 0.92);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_crimson());
		ui_text(_lx1 + _lw * 0.5, _mid_y, _ltxt);
		if (!ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _lx1, _pill_y, _rx, _pill_y + _pill_h)) {
			ui_tooltip_anchor_mode = 0;
			ui_tooltip_text = "LOCK-IN active (bank >= 50% limit): FOLD is locked for this round.";
			ui_tooltip_x = ui_mx;
			ui_tooltip_y = ui_my + 26;
		}
	}
}

function ui_draw_rg_action_bar(_st, _bx, _by, _bw, _bh) {
	var _me = _st.your_seat;
	var _mid_y = _by + _bh * 0.5;
	var _hand_len = array_length(_st.my_hand);
	var _starter_nick = (_st.round_starter >= 0 && _st.round_starter < array_length(_st.players)) ? _st.players[_st.round_starter].nick : "-";

	draw_set_font(ui_font_md);
	draw_set_halign(fa_left);
	draw_set_valign(fa_middle);

	if (_st.phase == PHASE_BLIND_BID) {
		var _bmax = variable_struct_exists(_st, "blind_bid_max") ? _st.blind_bid_max : 0;
		draw_set_color(ui_col_magenta());
		ui_text(_bx + 16, _mid_y, "1-SHOT BLIND BID:");

		ui_draw_button("rg_bid_0", _bx + 166, _by + 8, 86, 32, "0", true, ui_col_surf(), ui_col_brd_hi());
		ui_draw_button("rg_bid_1", _bx + 260, _by + 8, 96, 32, "+1 CHIP",  _bmax >= 1, make_color_rgb(12, 32, 46), ui_col_cyan());
		ui_draw_button("rg_bid_2", _bx + 364, _by + 8, 102, 32, "+2 CHIPS", _bmax >= 2, make_color_rgb(28, 15, 34), ui_col_magenta());
		ui_draw_button("rg_bid_3", _bx + 474, _by + 8, 102, 32, "+3 CHIPS", _bmax >= 3, make_color_rgb(36, 11, 19), ui_col_crimson());

		draw_set_font(ui_font_xs);
		draw_set_halign(fa_right);
		draw_set_color(ui_col_txt_sec());
		ui_text(_bx + _bw - 16, _mid_y, "STARTER: " + ui_clip_text(_starter_nick, 140));
		return;
	}

	if (_st.phase == PHASE_SET_LIMIT) {
		if (_me == _st.bid_winner) {
			var _lb = rg_get_limit_bounds(_st.mod_id);
			var _lim_hi = (variable_struct_exists(_st, "boss_limit_max") && _st.boss_limit_max > 0) ? _st.boss_limit_max : _lb.max_lim;
			var _lim_lo = min(_lb.min_lim, _lim_hi);
			ui_limit_input = clamp(ui_limit_input, _lim_lo, _lim_hi);
			draw_set_color(ui_col_cyan());
			ui_text(_bx + 16, _mid_y, "SET LIMIT (" + string(_lim_lo) + "-" + string(_lim_hi) + "):");

			ui_draw_button("lim_m1", _bx + 164, _by + 9, 38, 30, "-1", ui_limit_input > _lim_lo, ui_col_surf(), ui_col_brd_hi());
			draw_set_font(ui_font_lg);
			draw_set_halign(fa_center);
			draw_set_color(ui_col_cyan());
			ui_text(_bx + 226, _mid_y, string(ui_limit_input));
			ui_draw_button("lim_p1", _bx + 250, _by + 9, 38, 30, "+1", ui_limit_input < _lim_hi, ui_col_surf(), ui_col_brd_hi());

			draw_set_font(ui_font_xs);
			draw_set_halign(fa_left);
			draw_set_color(ui_col_txt_sec());
			ui_text(_bx + 306, _mid_y, "FIXED STARTER: " + ui_clip_text(_starter_nick, 180));

			ui_draw_button("lim_confirm", _bx + 584, _by + 8, 204, 32, "START ROUND (" + string(ui_limit_input) + ")", true, make_color_rgb(12, 36, 30), ui_col_mint());
		} else {
			draw_set_color(ui_col_txt_sec());
			ui_text(_bx + 18, _mid_y, _st.players[_st.bid_winner].nick + " is setting round limit...");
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
				ui_text(_bx + 28, _mid_y, (_fl_now >= 2) ? "FORCE x2" : "YOUR TURN");
			} else {
				ui_draw_button("play_topdeck", _bx + 28, _by + 8, 240, 32, (_fl_now >= 2) ? "FORCE x2: TOPDECK" : "PLAY BLIND (TOPDECK)", true, make_color_rgb(30, 15, 34), ui_col_magenta());
			}

			var _can_f = (variable_struct_exists(_st, "can_fold") && _st.can_fold);
			var _fcost = variable_struct_exists(_st, "fold_cost") ? _st.fold_cost : 1;
			var _locked = (variable_struct_exists(_st, "lock_in_active") && _st.lock_in_active);
			if (_can_f) {
				ui_draw_button("rg_fold", _bx + 516, _by + 8, 174, 32, "FOLD (-" + string(_fcost) + " CHIP" + ((_fcost == 1) ? ")" : "S)"), true, make_color_rgb(36, 11, 19), ui_col_crimson());
			} else if (_locked) {
				ui_draw_chamfer_box(_bx + 548, _by + 10, 142, 28, 4, make_color_rgb(28, 10, 16), 0.90, ui_col_brd(), 0.85);
				draw_set_font(ui_font_xs);
				draw_set_halign(fa_center);
				draw_set_valign(fa_middle);
				draw_set_color(ui_col_crimson());
				ui_text(_bx + 619, _mid_y, "LOCK-IN (NO FOLD)");
			}

			draw_set_font(ui_font_xs);
			draw_set_halign(fa_right);
			draw_set_valign(fa_middle);
			draw_set_color(ui_col_txt_sec());
			ui_text(_bx + _bw - 20, _mid_y, "1-4  PLAY");
		} else {
			draw_set_color(ui_col_txt_sec());
			ui_text(_bx + 20, _mid_y, "Turn: " + _st.players[_st.active_seat].nick);
			draw_set_font(ui_font_xs);
			draw_set_halign(fa_right);
			draw_set_color(ui_col_cyan());
			ui_text(_bx + _bw - 20, _mid_y, "BOOST IN: " + string(_st.cards_until_boost));
		}
	}
}

function ui_draw_reveal_or_gameover(_st) {
	var _rev = _st.last_reveal;
	if (_rev == undefined) return;
	var _is_rg = (variable_struct_exists(_st, "mode_id") && _st.mode_id == MODE_ROGUELIKE);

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
	var _rg_tbl_clr = (_is_rg && variable_struct_exists(_st, "table_cleared_pending") && _st.table_cleared_pending);
	var _rg_boss_win = (_rg_tbl_clr && variable_struct_exists(_st, "boss_id") && _st.boss_id >= 0);
	if (_st.phase == PHASE_RUN_END && reveal_finale_done) {
		var _rg_win = (variable_struct_exists(_st, "rg_table_winner_seat") && _st.rg_table_winner_seat == _st.your_seat);
		draw_set_color(_rg_win ? ui_col_mint() : ui_col_crimson());
		ui_text(_mcx, _my + 18, _rg_win ? "ACT 1 VICTORY  //  FLOOR CLEARED" : "RUN ENDED  //  OUT OF CHIPS");
	} else if (_rg_boss_win && reveal_finale_done) {
		draw_set_color(ui_col_mint());
		ui_text(_mcx, _my + 18, "BOSS DEFEATED!");
	} else if (_rg_tbl_clr && reveal_finale_done) {
		draw_set_color(ui_col_mint());
		ui_text(_mcx, _my + 18, "TABLE CLEARED  //  BOSS UNLOCKED");
	} else if (_st.phase == PHASE_GAME_OVER && reveal_finale_done) {
		draw_set_color(ui_col_mint());
		ui_text(_mcx, _my + 18, "MATCH OVER  //  " + string_upper(team_get_name(_st.winner_team)) + " WINS");
	} else {
		draw_set_color(ui_col_crimson());
		ui_text(_mcx, _my + 18, _rev.reason);
	}

	var _rev_eff_lim = variable_struct_exists(_rev, "effective_limit") ? _rev.effective_limit : _rev.round_limit;
	var _lim_disp = (_rev_eff_lim != _rev.round_limit) ? (string(_rev_eff_lim) + " (base " + string(_rev.round_limit) + ")") : string(_rev.round_limit);
	draw_set_font(ui_font_lg);
	draw_set_color(ui_col_txt());
	ui_text_sc(_mcx, _my + 58, "BANK: " + string(_rev.final_bank) + "   |   LIMIT: " + _lim_disp + "   |   CULPRIT: " + _rev.culprit_nick, reveal_bank_pop, reveal_bank_pop, 0);

	if (reveal_finale_done) {
		draw_set_font(ui_font_md);
		draw_set_color(ui_col_magenta());
		if (_is_rg && variable_struct_exists(_rev, "rg_summary")) {
			ui_text(_mcx, _my + 92, _rev.rg_summary);
		} else {
			var _stk_p = variable_struct_exists(_rev, "stake_pen") ? _rev.stake_pen : 0;
			var _dmg_line = team_get_name(_rev.losing_team) + " loses -" + string(_rev.total_dmg) + " HP  (Base: " + string(_rev.base_dmg) + " + Mod: " + string(_rev.mod_pen) + ((_stk_p > 0) ? (" + Stake: " + string(_stk_p)) : "") + ")";
			ui_text(_mcx, _my + 92, _dmg_line);
		}
	} else {
		draw_set_font(ui_font_md);
		draw_set_color(ui_col_txt_sec());
		ui_text(_mcx, _my + 92, "Round summary...");
	}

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
		var _sc_rev = ui_get_seat_count(_st);
		if (_st.phase == PHASE_REVEAL) {
			if (_rg_tbl_clr) {
				ui_draw_button("rev_ready", _mx + 260, _my + _mh - 62, 500, 44, _rg_boss_win ? "CLAIM ACT 1 VICTORY" : "CLAIM REWARD / SHOP", true, make_color_rgb(12, 38, 30), ui_col_mint());
			} else {
				var _ready_cnt = 0;
				var _alive_cnt = 0;
				for (var _s = 0; _s < _sc_rev; _s++) {
					if (ui_seat_is_eliminated(_st, _s)) continue;
					_alive_cnt++;
					if (_st.players[_s].ready_next) _ready_cnt++;
				}
				var _denom = max(1, _alive_cnt);
				var _am_ready = (_st.your_seat >= 0 && _st.your_seat < _sc_rev) ? _st.players[_st.your_seat].ready_next : true;
				var _rlbl_btn = _am_ready ? ("READY (" + string(_ready_cnt) + "/" + string(_denom) + ")") : ("NEXT ROUND (" + string(_ready_cnt) + "/" + string(_denom) + ")");
				ui_draw_button("rev_ready", _mx + 260, _my + _mh - 62, 460, 44, _rlbl_btn, !_am_ready, make_color_rgb(12, 38, 30), ui_col_mint());
				if (!_is_rg && _st.your_seat == _st.host_seat) {
					ui_draw_button("rev_force", _mx + 740, _my + _mh - 62, 240, 44, "FORCE START (HOST)", true, make_color_rgb(28, 15, 34), ui_col_magenta());
				}
			}
		} else {
			if (variable_struct_exists(_st, "match_stats") && _st.match_stats != undefined) {
				var _ms = _st.match_stats;
				var _top_bust_n = "-";
				var _top_bust_c = 0;
				var _bust_lim = min(_sc_rev, array_length(_ms.busts_by_seat));
				for (var _si = 0; _si < _bust_lim; _si++) {
					if (_ms.busts_by_seat[_si] > _top_bust_c) {
						_top_bust_c = _ms.busts_by_seat[_si];
						_top_bust_n = _st.players[_si].nick + " (" + string(_top_bust_c) + ")";
					}
				}
				var _my_ch = (_st.your_seat >= 0 && _st.your_seat < _sc_rev) ? _st.players[_st.your_seat].chips : 0;
				var _tiles = _is_rg ? [
					["ROUNDS", string(_ms.rounds_played), ui_col_cyan()],
					["YOUR CHIPS", string(_my_ch) + " CHIPS", (_my_ch > 0) ? ui_col_mint() : ui_col_crimson()],
					["MOST BUSTS", _top_bust_n, ui_col_magenta()],
					["MAX STAKE", string(max(1, _ms.max_stake_won)) + " CHIPS", ui_col_cyan()]
				] : [
					["ROUNDS", string(_ms.rounds_played), ui_col_cyan()],
					["DAMAGE A / B", string(_ms.team_dmg_dealt[0]) + " / " + string(_ms.team_dmg_dealt[1]) + " HP", ui_col_crimson()],
					["MOST BUSTS", _top_bust_n, ui_col_magenta()],
					[(_ms.max_stake_won > 0) ? "MAX STAKE" : "MODE", (_ms.max_stake_won > 0) ? ("+" + string(_ms.max_stake_won) + " HP") : "CLASSIC 2v2", (_ms.max_stake_won > 0) ? ui_col_mint() : ui_col_cyan()]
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

			if (_is_rg) {
				ui_draw_button("go_force_rematch", _mx + 24, _my + _mh - 62, 460, 44, "PLAY AGAIN (SOLO ROGUELIKE)", true, make_color_rgb(12, 38, 30), ui_col_mint());
				ui_draw_button("go_menu", _mx + 506, _my + _mh - 62, 490, 44, "MAIN MENU", true, make_color_rgb(36, 11, 19), ui_col_crimson());
			} else {
				var _rm_ready_cnt = 0;
				var _rm_alive_cnt = 0;
				for (var _rs = 0; _rs < _sc_rev; _rs++) {
					if (ui_seat_is_eliminated(_st, _rs)) continue;
					_rm_alive_cnt++;
					if (_st.players[_rs].ready_next) _rm_ready_cnt++;
				}
				var _rm_denom = max(1, _rm_alive_cnt);
				var _am_rm_ready = (_st.your_seat >= 0 && _st.your_seat < _sc_rev) ? _st.players[_st.your_seat].ready_next : true;
				var _rm_lbl = _am_rm_ready ? ("READY (" + string(_rm_ready_cnt) + "/" + string(_rm_denom) + ")") : ("REMATCH (" + string(_rm_ready_cnt) + "/" + string(_rm_denom) + ")");
				ui_draw_button("go_rematch", _mx + 24, _my + _mh - 62, 300, 44, _rm_lbl, !_am_rm_ready, make_color_rgb(12, 38, 30), ui_col_mint());
				if (_st.your_seat == _st.host_seat) {
					ui_draw_button("go_force_rematch", _mx + 338, _my + _mh - 62, 240, 44, "REMATCH NOW (HOST)", true, make_color_rgb(28, 15, 34), ui_col_magenta());
					ui_draw_button("go_lobby", _mx + 592, _my + _mh - 62, 200, 44, "LOBBY (HOST)", true, make_color_rgb(12, 32, 46), ui_col_cyan());
				}
				ui_draw_button("go_menu", _mx + 806, _my + _mh - 62, 190, 44, "MENU", true, make_color_rgb(36, 11, 19), ui_col_crimson());
			}
		}
	}
}

function ui_draw_action_history(_st) {
	if (!ui_history_open) return;

	var _hx = 20, _hy = 322, _hw = 206, _hh = 256;
	ui_draw_chamfer_box(_hx, _hy, _hw, _hh, 8, ui_col_surf(), 0.95, ui_col_brd_hi(), 0.92);
	ui_draw_gradient_bar(_hx + 8, _hy, _hw - 16, 2, ui_col_cyan(), ui_col_magenta(), ui_col_cyan(), 0.7);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_cyan());
	ui_text(_hx + 12, _hy + 12, "ACTION HISTORY");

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
	ui_text(_tx + 12, _ty + 10, "UNKNOWN: " + string(_tc.total_unknown));

	draw_set_halign(fa_left);
	draw_set_color(ui_col_txt_sec());
	ui_text(_tx + 12, _ty + 32, "BASE (0-4)");
	for (var _v = 0; _v <= 4; _v++) {
		var _rem = _tc.norm_rem[_v];
		draw_set_font(ui_font_sm);
		draw_set_color(_rem > 0 ? ui_col_txt() : ui_col_txt_muted());
		ui_text(_tx + 12 + _v * 38, _ty + 48, string(_v) + ":" + string(_rem));
	}

	draw_set_font(ui_font_xs);
	draw_set_color(ui_col_magenta());
	ui_text(_tx + 12, _ty + 74, "SPECIALS (7)");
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
	ui_text(_tx + 12, _ty + 244, "DISCARDED: " + string(_disc_cnt) + "  |  #" + string(_reshuf + 1));
}

function ui_draw_table(_st) {
	draw_set_color(ui_col_oled());
	draw_rectangle(0, 0, 1280, 720, false);

	ui_draw_ambient_glow(440, 320, 280, ui_col_cyan(), 0.075);
	ui_draw_ambient_glow(860, 340, 280, ui_col_magenta(), 0.065);

	ui_draw_top_hud(_st);
	if (variable_struct_exists(_st, "mode_id") && _st.mode_id == MODE_ROGUELIKE) {
		ui_draw_rg_relics_bar(_st);
		if (variable_struct_exists(_st, "boss_id") && _st.boss_id >= 0) {
			ui_draw_rg_boss_hud(_st);
		}
	}

	var _sc = ui_get_seat_count(_st);
	var _s_bottom = clamp(_st.your_seat, 0, max(0, _sc - 1));
	var _next_s = ui_get_next_turn_seat(_st);

	for (var _rel = 1; _rel < _sc; _rel++) {
		var _seat_idx = (_s_bottom + _rel) mod _sc;
		var _sr = ui_get_seat_panel_rect_n(_rel, _sc);
		if (_sr != undefined) {
			ui_draw_seat_panel(_st, _seat_idx, _sr.x, _sr.y, _sr.w, _sr.h, _seat_idx == _next_s);
		}
	}

	ui_draw_table_arena(_st);
	ui_draw_action_bar(_st);
	ui_draw_hand(_st);
	anim_draw_deal_flights(_st);
	ui_draw_action_history(_st);
	ui_draw_deck_tracker(_st);

	if (_st.phase == PHASE_REVEAL || _st.phase == PHASE_GAME_OVER || _st.phase == PHASE_RUN_END) {
		ui_clear_interactive_rects();
		ui_draw_reveal_or_gameover(_st);
	}
	if (_st.match_paused) {
		ui_clear_interactive_rects();
		ui_draw_pause_overlay(_st);
	}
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
	var _show_run_deck = (is_connected && client_state != undefined && variable_struct_exists(client_state, "mode_id") && client_state.mode_id == MODE_ROGUELIKE && ui_run_deck_open && !_show_esc && !_show_help);
	ui_input_blocked = (_show_esc || _show_help || _show_run_deck);

	if (!is_connected || client_state == undefined) {
		esc_menu_open = false;
		ui_help_open = false;
		ui_run_deck_open = false;
		ui_run_deck_remove_mode = false;
		ui_input_blocked = false;
		ui_draw_menu();
	} else if (client_state.phase == PHASE_LOBBY) {
		ui_draw_lobby(client_state);
	} else if (client_state.phase == PHASE_FLOOR_MAP) {
		ui_draw_floor_map(client_state);
	} else if (client_state.phase == PHASE_SHOP) {
		ui_draw_shop(client_state);
	} else if (client_state.phase == PHASE_RUN_END && client_state.last_reveal == undefined) {
		ui_draw_floor_map(client_state);
		ui_clear_interactive_rects();
		ui_draw_rg_run_end_modal(client_state);
	} else {
		ui_draw_table(client_state);
	}

	part_system_drawit(ps_gui_over);
	anim_draw_screen_overlays();

	if (_show_run_deck) {
		ui_clear_interactive_rects();
		ui_tooltip_text = "";
		ui_input_blocked = false;
		ui_draw_rg_run_deck_modal(client_state);
	} else if (_show_help) {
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
