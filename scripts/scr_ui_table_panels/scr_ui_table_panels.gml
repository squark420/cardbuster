/// @description Pure-render table panels: reveal/gameover modal, action history, deck tracker, ui_draw_table, and root ui_draw_all (English)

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
		var _stk_p = variable_struct_exists(_rev, "stake_pen") ? _rev.stake_pen : 0;
		var _dmg_line = team_get_name(_rev.losing_team) + " loses -" + string(_rev.total_dmg) + " HP  (Base: " + string(_rev.base_dmg) + " + Mod: " + string(_rev.mod_pen) + ((_stk_p > 0) ? (" + Stake: " + string(_stk_p)) : "") + ")";
		ui_text(_mcx, _my + 92, _dmg_line);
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
		if (_st.phase == PHASE_REVEAL) {
			var _ready_cnt = 0;
			for (var _s = 0; _s < 4; _s++) {
				if (_st.players[_s].ready_next) _ready_cnt++;
			}
			var _am_ready = _st.players[_st.your_seat].ready_next;
			var _rlbl_btn = _am_ready ? ("READY (" + string(_ready_cnt) + "/4)") : ("NEXT ROUND (" + string(_ready_cnt) + "/4)");
			ui_draw_button("rev_ready", _mx + 260, _my + _mh - 62, 460, 44, _rlbl_btn, !_am_ready, make_color_rgb(12, 38, 30), ui_col_mint());
			if (_st.your_seat == _st.host_seat) {
				ui_draw_button("rev_force", _mx + 740, _my + _mh - 62, 240, 44, "FORCE START (HOST)", true, make_color_rgb(28, 15, 34), ui_col_magenta());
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

			var _rm_ready_cnt = 0;
			for (var _rs = 0; _rs < 4; _rs++) {
				if (_st.players[_rs].ready_next) _rm_ready_cnt++;
			}
			var _am_rm_ready = _st.players[_st.your_seat].ready_next;
			var _rm_lbl = _am_rm_ready ? ("READY (" + string(_rm_ready_cnt) + "/4)") : ("REMATCH (" + string(_rm_ready_cnt) + "/4)");
			ui_draw_button("go_rematch", _mx + 24, _my + _mh - 62, 300, 44, _rm_lbl, !_am_rm_ready, make_color_rgb(12, 38, 30), ui_col_mint());
			if (_st.your_seat == _st.host_seat) {
				ui_draw_button("go_force_rematch", _mx + 338, _my + _mh - 62, 240, 44, "REMATCH NOW (HOST)", true, make_color_rgb(28, 15, 34), ui_col_magenta());
				ui_draw_button("go_lobby", _mx + 592, _my + _mh - 62, 200, 44, "LOBBY (HOST)", true, make_color_rgb(12, 32, 46), ui_col_cyan());
			}
			ui_draw_button("go_menu", _mx + 806, _my + _mh - 62, 190, 44, "MENU", true, make_color_rgb(36, 11, 19), ui_col_crimson());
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
