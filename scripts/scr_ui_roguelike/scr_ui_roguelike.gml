/// @description Pure-render Solo Roguelike screens: Act 1 Casino Floor Map, Relics Bar, Run Deck viewer (with Remove Card mode), and Run End modal (English)

function ui_draw_rg_table_blueprint(_cx, _cy, _seats, _col, _dim) {
	var _al = _dim ? 0.42 : 0.92;
	var _tw = (_seats == 2) ? 108 : 96;
	var _th = (_seats == 2) ? 66 : 82;
	var _x1 = _cx - _tw * 0.5;
	var _y1 = _cy - _th * 0.5;
	ui_draw_chamfer_box(_x1, _y1, _tw, _th, 14, ui_col_elev(), _dim ? 0.55 : 0.95, _col, _al);
	ui_draw_chamfer_outline(_x1 + 8, _y1 + 8, _x1 + _tw - 8, _y1 + _th - 8, 10, _col, _al * 0.35);

	var _you_col = ui_col_mint();
	if (_seats == 2) {
		// Top Boss seat + Bottom You seat
		ui_draw_chamfer_box(_cx - 24, _y1 - 20, 48, 13, 3, make_color_rgb(36, 11, 19), 0.95, _col, _al);
		ui_draw_chamfer_box(_cx - 24, _y1 + _th + 7, 48, 13, 3, make_color_rgb(12, 38, 30), 0.95, _you_col, _al);
		if (_dim) {
			// Vector padlock icon
			ui_draw_chamfer_box(_cx - 10, _cy - 5, 20, 16, 3, ui_col_brd(), 0.95, _col, 0.90);
			draw_set_alpha(0.90);
			draw_set_color(_col);
			draw_line_width(_cx - 5, _cy - 5, _cx - 5, _cy - 11, 1.8);
			draw_line_width(_cx + 5, _cy - 5, _cx + 5, _cy - 11, 1.8);
			draw_line_width(_cx - 5, _cy - 11, _cx + 5, _cy - 11, 1.8);
			draw_set_alpha(1.0);
		} else {
			draw_set_alpha(0.75);
			draw_set_color(_col);
			draw_circle(_cx, _cy, 13, true);
			draw_set_alpha(1.0);
			draw_circle(_cx, _cy, 5, false);
		}
	} else {
		// 4 seats around FFA table (Top, Left, Right, Bottom=You)
		ui_draw_chamfer_box(_cx - 20, _y1 - 19, 40, 12, 3, ui_col_elev2(), 0.95, _col, _al);
		ui_draw_chamfer_box(_x1 - 19, _cy - 20, 12, 40, 3, ui_col_elev2(), 0.95, _col, _al);
		ui_draw_chamfer_box(_x1 + _tw + 7, _cy - 20, 12, 40, 3, ui_col_elev2(), 0.95, _col, _al);
		ui_draw_chamfer_box(_cx - 20, _y1 + _th + 7, 40, 12, 3, make_color_rgb(12, 38, 30), 0.95, _you_col, 0.95);
		draw_set_alpha(_al * 0.45);
		draw_set_color(_col);
		draw_circle(_cx, _cy, 15, true);
		draw_set_alpha(1.0);
	}
}

function ui_draw_rg_relics_bar(_st) {
	// Locked top-left band: x = 24..510, y = 78..112 (zero collision with seats, arena, or M2.5 Boss Tell)
	var _bx = 24;
	var _by = 78;
	var _bh = 34;
	var _relics = (variable_struct_exists(_st, "relics") && is_array(_st.relics)) ? _st.relics : [];
	var _rcnt = array_length(_relics);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_middle);
	draw_set_color(ui_col_txt_muted());
	var _cap = "RELICS:";
	ui_text(_bx, _by + _bh * 0.5, _cap);

	var _px = _bx + ui_str_w(_cap) + 10;
	if (_rcnt > 0) {
		var _avail_w = max(80, 510 - _px);
		var _gap = 8;
		var _max_each = floor((_avail_w - (_rcnt - 1) * _gap) / _rcnt);
		for (var _i = 0; _i < _rcnt; _i++) {
			var _rd = relic_get(_relics[_i]);
			var _nat_w = max(76, ui_str_w(_rd.short_tag) + 26);
			var _pw = min(_nat_w, max(62, _max_each));
			if (_px + _pw > 510) break;
			var _hov = !ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _px, _by, _px + _pw, _by + _bh);
			ui_draw_chamfer_box(_px, _by, _pw, _bh, 5, ui_col_elev(), 0.96, _hov ? _rd.accent_col : ui_col_brd_hi(), _hov ? 1.0 : 0.92);
			draw_set_color(_rd.accent_col);
			draw_rectangle(_px + 8, _by + 8, _px + 11, _by + _bh - 8, false);
			draw_set_font(ui_font_xs);
			draw_set_halign(fa_left);
			draw_set_valign(fa_middle);
			draw_set_color(ui_col_txt());
			var _tsc = min(1.0, max(0.55, (_pw - 24) / max(1, ui_str_w(_rd.short_tag))));
			ui_text_sc(_px + 18, _by + _bh * 0.5, _rd.short_tag, _tsc, _tsc, 0);
			if (_hov) {
				ui_tooltip_anchor_mode = 0;
				ui_tooltip_text = _rd.name + " (" + _rd.archetype + "): " + _rd.desc;
				ui_tooltip_x = ui_mx;
				ui_tooltip_y = ui_my + 26;
			}
			_px += _pw + _gap;
		}
	} else {
		for (var _k = 0; _k < 3; _k++) {
			var _sw = 78;
			if (_px + _sw > 510) break;
			var _shov = !ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _px, _by, _px + _sw, _by + _bh);
			ui_draw_chamfer_box(_px, _by, _sw, _bh, 5, ui_col_surf(), 0.65, _shov ? ui_col_cyan() : ui_col_brd(), _shov ? 0.85 : 0.75);
			draw_set_font(ui_font_xs);
			draw_set_halign(fa_center);
			draw_set_valign(fa_middle);
			draw_set_color(ui_col_txt_muted());
			ui_text(_px + _sw * 0.5, _by + _bh * 0.5, "SLOT " + string(_k + 1));
			if (_shov) {
				ui_tooltip_anchor_mode = 0;
				ui_tooltip_text = "Empty Relic slot - win an FFA table to claim Relics in the Reward Shop.";
				ui_tooltip_x = ui_mx;
				ui_tooltip_y = ui_my + 26;
			}
			_px += _sw + 8;
		}
	}
}

function ui_draw_floor_map(_st) {
	draw_set_color(ui_col_oled());
	draw_rectangle(0, 0, 1280, 720, false);

	var _fs = (variable_struct_exists(_st, "floor_state") && is_struct(_st.floor_state))
		? _st.floor_state
		: { standard_cleared: false, high_roller_cleared: false, boss_unlocked: false, boss_cleared: false, active_table: "" };

	var _std_clr = _fs.standard_cleared;
	var _hr_clr  = _fs.high_roller_cleared;
	var _boss_open = _fs.boss_unlocked;
	var _clr_cnt = (_std_clr ? 1 : 0) + (_hr_clr ? 1 : 0);

	// Ambient OLED glows
	ui_draw_ambient_glow(340, 520, 290, ui_col_cyan(), _std_clr ? 0.04 : 0.08);
	ui_draw_ambient_glow(940, 520, 290, ui_col_magenta(), _hr_clr ? 0.04 : 0.08);
	ui_draw_ambient_glow(640, 230, 260, ui_col_crimson(), _boss_open ? 0.10 : 0.04);

	// Subtle blueprint guide lines
	draw_set_alpha(0.06);
	draw_set_color(ui_col_cyan());
	draw_line(96, 56, 96, 658);
	draw_set_color(ui_col_magenta());
	draw_line(1184, 56, 1184, 658);
	draw_set_color(ui_col_txt());
	draw_set_alpha(0.04);
	draw_line(0, 370, 1280, 370);
	draw_line(640, 56, 640, 658);
	draw_set_alpha(0.90);
	draw_set_color(ui_col_brd());
	draw_line(0, 658, 1280, 658);
	draw_set_alpha(1.0);

	// Orthogonal neon circuit paths from FFA tables -> Boss Table
	var _p1_col = _std_clr ? ui_col_mint() : ui_col_cyan();
	var _p1_al  = _std_clr ? 0.92 : 0.48;
	var _p1_w   = _std_clr ? 2.5 : 1.8;
	draw_set_alpha(_p1_al);
	draw_set_color(_p1_col);
	draw_line_width(340, 404, 340, 366, _p1_w);
	draw_line_width(340, 366, 550, 366, _p1_w);
	draw_line_width(550, 366, 550, 340, _p1_w);
	draw_circle(340, 404, 4, false);
	draw_circle(550, 340, 4, false);

	var _p2_col = _hr_clr ? ui_col_mint() : ui_col_magenta();
	var _p2_al  = _hr_clr ? 0.92 : 0.48;
	var _p2_w   = _hr_clr ? 2.5 : 1.8;
	draw_set_alpha(_p2_al);
	draw_set_color(_p2_col);
	draw_line_width(940, 404, 940, 366, _p2_w);
	draw_line_width(940, 366, 730, 366, _p2_w);
	draw_line_width(730, 366, 730, 340, _p2_w);
	draw_circle(940, 404, 4, false);
	draw_circle(730, 340, 4, false);
	draw_set_alpha(1.0);

	// === TOP HUD BAR (0..56) ===
	draw_set_color(ui_col_bar());
	draw_rectangle(0, 0, 1280, 56, false);
	draw_set_color(ui_col_brd());
	draw_line(0, 55, 1280, 55);

	var _my_chips = (array_length(_st.players) > 0 && variable_struct_exists(_st.players[0], "chips")) ? _st.players[0].chips : RG_START_CHIPS;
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

	var _fill = clamp(_my_chips / max(RG_START_CHIPS, max(1, _my_chips)), 0, 1);
	draw_set_color(make_color_rgb(20, 27, 38));
	draw_rectangle(24, 30, 247, 41, false);
	if (_fill > 0.01) {
		draw_set_color(_chip_col);
		draw_rectangle(24, 30, 24 + 223 * _fill, 41, false);
	}

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_center);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_txt_sec());
	ui_text(640, 7, "ACT 1  //  CASINO FLOOR");

	var _prog_txt = string(_clr_cnt) + " / 2 TABLES CLEARED  |  " + (_boss_open ? "BOSS UNLOCKED" : "BOSS LOCKED");
	var _ppw = max(248, ui_str_w(_prog_txt) + 32);
	var _ppx = 640 - _ppw * 0.5;
	ui_draw_chamfer_box(_ppx, 26, _ppw, 22, 4, _boss_open ? make_color_rgb(12, 38, 30) : make_color_rgb(28, 15, 34), 0.95, _boss_open ? ui_col_mint() : ui_col_magenta(), 0.92);
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(_boss_open ? ui_col_mint() : make_color_rgb(243, 211, 238));
	ui_text(640, 37, _prog_txt);

	var _deck_n = (variable_struct_exists(_st, "run_deck") && is_array(_st.run_deck)) ? array_length(_st.run_deck) : 0;
	ui_draw_button_fit("rg_open_deck", 942, 10, 174, 36, "MY DECK (" + string(_deck_n) + ") [TAB]", true, make_color_rgb(12, 32, 46), ui_col_cyan(), ui_font_xs);
	ui_draw_hud_icon_btn("hud_mute", 1126, 11, 34, audio_muted ? "audio_muted" : "audio", audio_muted, ui_col_crimson(), audio_muted ? ui_col_crimson() : ui_col_cyan(), audio_muted ? "Unmute audio [M]" : "Mute audio [M]");
	ui_draw_hud_icon_btn("hud_help", 1168, 11, 34, "help", ui_help_open, ui_col_cyan(), ui_col_txt(), "Rules & guide [H]");
	ui_draw_hud_icon_btn("hud_esc",  1210, 11, 34, "menu", esc_menu_open, ui_col_cyan(), ui_col_txt(), "Pause & settings [ESC]");

	// Relics Bar (locked x: 24..510, y: 76..124)
	ui_draw_rg_relics_bar(_st);

	// === BOSS TABLE 1v1 (Top-Center Elevated: x=380, y=142, w=520, h=198) ===
	var _bx = 380, _by = 142, _bw = 520, _bh = 198;
	var _floor_bid = (variable_struct_exists(_fs, "boss_id") && _fs.boss_id >= 0) ? _fs.boss_id : 0;
	var _bdef = boss_get(_floor_bid);

	ui_draw_chamfer_box(_bx, _by, _bw, _bh, 10, _boss_open ? make_color_rgb(18, 9, 14) : ui_col_surf(), 0.97, _boss_open ? ui_col_crimson() : ui_col_brd_hi(), _boss_open ? 0.96 : 0.72);
	draw_set_alpha(_boss_open ? 0.95 : 0.35);
	draw_set_color(ui_col_crimson());
	draw_rectangle(_bx + 10, _by, _bx + _bw - 10, _by + 2, false);
	draw_set_alpha(1.0);

	ui_draw_rg_table_blueprint(_bx + 94, _by + 99, 2, ui_col_crimson(), !_boss_open);

	var _bix = _bx + 188;
	draw_set_font(ui_font_xs);
	var _bs_lbl = _boss_open ? "UNLOCKED  //  1v1 DUEL" : "LOCKED  //  ACT 1 BOSS";
	var _bs_w = max(140, ui_str_w(_bs_lbl) + 18);
	ui_draw_chamfer_box(_bix, _by + 16, _bs_w, 20, 4, _boss_open ? make_color_rgb(36, 11, 19) : ui_col_elev(), 0.95, _boss_open ? ui_col_crimson() : ui_col_txt_muted(), 0.92);
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(_boss_open ? ui_col_crimson() : ui_col_txt_muted());
	ui_text(_bix + _bs_w * 0.5, _by + 26, _bs_lbl);

	var _bc_lbl = string(_bdef.start_chips) + " CHIPS";
	var _bc_w = max(62, ui_str_w(_bc_lbl) + 16);
	ui_draw_chamfer_box(_bix + _bs_w + 8, _by + 16, _bc_w, 20, 4, ui_col_elev(), 0.95, ui_col_crimson(), 0.85);
	draw_set_color(make_color_rgb(244, 180, 194));
	ui_text(_bix + _bs_w + 8 + _bc_w * 0.5, _by + 26, _bc_lbl);

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(_boss_open ? ui_col_txt() : ui_col_txt_sec());
	ui_text(_bix, _by + 40, ui_clip_text(string_upper(_bdef.name), 308));

	draw_set_font(ui_font_xs);
	draw_set_color(_boss_open ? ui_col_crimson() : ui_col_txt_muted());
	ui_text(_bix, _by + 70, ui_clip_text(string_upper(_bdef.house_name) + "  |  " + string_upper(_bdef.passive_title), 308));

	draw_set_font(ui_font_sm);
	draw_set_color(ui_col_txt_sec());
	ui_text_ext(_bix, _by + 88, _bdef.passive_desc, 15, 308);

	if (!ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _bx, _by, _bx + _bw, _by + 140)) {
		ui_tooltip_anchor_mode = 0;
		ui_tooltip_text = _bdef.name + " (" + _bdef.house_name + ") - " + _bdef.passive_title + ": " + _bdef.passive_desc + " House Cut merges your Run Deck with the Boss's upgraded deck for this 1v1 duel.";
		ui_tooltip_x = ui_mx;
		ui_tooltip_y = ui_my + 26;
	}

	ui_draw_button_fit("rg_map_boss", _bix, _by + 146, 308, 38,
		_boss_open ? "CHALLENGE BOSS (1v1 DUEL)" : "LOCKED (CLEAR 1 TABLE FIRST)",
		_boss_open,
		_boss_open ? make_color_rgb(36, 11, 19) : ui_col_elev(),
		_boss_open ? ui_col_crimson() : ui_col_brd(),
		ui_font_sm);

	// === TWO FFA 4P TABLES (Standard left / High-Roller right) ===
	var _tables = [
		{
			btn_id: "rg_map_standard",
			x: 105,
			title: "STANDARD TABLE",
			subtitle: "Safer base modifiers  |  Steady stakes",
			ante: "ANTE 1 CHIP",
			mods: "Hot Start / High Floor / Heavy Zeros",
			accent: ui_col_cyan(),
			accent_bg: make_color_rgb(12, 32, 46),
			cleared: _std_clr
		},
		{
			btn_id: "rg_map_high_roller",
			x: 705,
			title: "HIGH-ROLLER TABLE",
			subtitle: "Higher stakes  |  Volatile modifiers",
			ante: "ANTE 2 CHIPS",
			mods: "Overload / Short Circuit / Special Echo",
			accent: ui_col_magenta(),
			accent_bg: make_color_rgb(28, 15, 34),
			cleared: _hr_clr
		}
	];

	for (var _ti = 0; _ti < 2; _ti++) {
		var _t = _tables[_ti];
		var _tx = _t.x, _ty = 404, _tw = 470, _th = 234;
		var _clr = _t.cleared;
		var _acc = _clr ? ui_col_mint() : _t.accent;

		ui_draw_chamfer_box(_tx, _ty, _tw, _th, 10, _clr ? ui_col_bar() : ui_col_surf(), 0.97, _acc, _clr ? 0.55 : 0.88);
		draw_set_alpha(_clr ? 0.55 : 0.95);
		draw_set_color(_acc);
		draw_rectangle(_tx + 10, _ty, _tx + _tw - 10, _ty + 2, false);
		draw_set_alpha(1.0);

		ui_draw_rg_table_blueprint(_tx + 90, _ty + 116, 4, _acc, _clr);

		var _ix = _tx + 180;
		draw_set_font(ui_font_xs);
		var _p1_txt = _clr ? "CLEARED" : _t.ante;
		var _pill1_w = max(84, ui_str_w(_p1_txt) + 18);
		ui_draw_chamfer_box(_ix, _ty + 20, _pill1_w, 20, 4, _clr ? make_color_rgb(12, 38, 30) : _t.accent_bg, 0.95, _acc, 0.90);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(_acc);
		ui_text(_ix + _pill1_w * 0.5, _ty + 30, _p1_txt);

		ui_draw_chamfer_box(_ix + _pill1_w + 8, _ty + 20, 56, 20, 4, ui_col_elev(), 0.95, ui_col_brd_hi(), 0.90);
		draw_set_color(ui_col_txt_sec());
		ui_text(_ix + _pill1_w + 36, _ty + 30, "FFA 4P");

		draw_set_font(ui_font_xl);
		draw_set_halign(fa_left);
		draw_set_valign(fa_top);
		draw_set_color(_clr ? ui_col_txt_sec() : ui_col_txt());
		ui_text(_ix, _ty + 48, _t.title);

		draw_set_font(ui_font_sm);
		draw_set_color(_clr ? ui_col_txt_muted() : ui_col_txt_sec());
		ui_text(_ix, _ty + 80, _t.subtitle);

		ui_draw_chamfer_box(_ix, _ty + 108, 268, 52, 5, ui_col_elev(), 0.92, ui_col_brd(), 0.90);
		draw_set_font(ui_font_xs);
		draw_set_color(ui_col_txt_muted());
		ui_text(_ix + 10, _ty + 116, "MODIFIER POOL");
		draw_set_font(ui_font_sm);
		draw_set_color(_clr ? ui_col_txt_muted() : ui_col_txt());
		ui_text(_ix + 10, _ty + 134, ui_clip_text(_t.mods, 248));

		ui_draw_button(_t.btn_id, _ix, _ty + 174, 268, 40,
			_clr ? "TABLE CLEARED (1/1)" : "ENTER TABLE",
			!_clr,
			_clr ? ui_col_surf() : _t.accent_bg,
			_acc);
	}

	// Bottom bar
	ui_draw_button("go_menu", 24, 670, 156, 36, "EXIT TO MENU", true, make_color_rgb(36, 11, 19), ui_col_crimson());
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_right);
	draw_set_valign(fa_middle);
	draw_set_color(ui_col_txt_muted());
	ui_text(1256, 688, "CHIPS PERSIST ACROSS TABLES  //  0 CHIPS = DEFEAT  //  DEFEAT BOSS TO EXIT ACT 1");
}

function ui_draw_rg_run_deck_modal(_st) {
	if (!variable_global_exists("card_sprites")) card_visuals_init();

	draw_set_alpha(0.86);
	draw_set_color(c_black);
	draw_rectangle(0, 0, 1280, 720, false);
	draw_set_alpha(1.0);

	var _rm_mode = (variable_instance_exists(id, "ui_run_deck_remove_mode") && ui_run_deck_remove_mode && _st.phase == PHASE_SHOP);
	var _mx = 120, _my = 52, _mw = 1040, _mh = 616;
	ui_draw_chamfer_box(_mx, _my, _mw, _mh, 10, ui_col_surf(), 0.98, _rm_mode ? ui_col_crimson() : ui_col_brd_hi(), 1.0);
	ui_draw_gradient_bar(_mx + 10, _my, _mw - 20, 2, _rm_mode ? ui_col_crimson() : ui_col_cyan(), _rm_mode ? ui_col_magenta() : ui_col_magenta(), _rm_mode ? ui_col_crimson() : ui_col_cyan(), 0.92);

	// Group run_deck by unique (card_type, weight) into Base and Special lists
	var _deck = (variable_struct_exists(_st, "run_deck") && is_array(_st.run_deck)) ? _st.run_deck : [];
	var _base_groups = [];
	var _spec_groups = [];
	var _base_total = 0;
	var _spec_total = 0;

	for (var _i = 0; _i < array_length(_deck); _i++) {
		var _c = _deck[_i];
		var _is_base = (_c.card_type == CARD_NORMAL);
		var _arr = _is_base ? _base_groups : _spec_groups;
		if (_is_base) _base_total++; else _spec_total++;
		var _found = -1;
		for (var _g = 0; _g < array_length(_arr); _g++) {
			if (_arr[_g].card_type == _c.card_type && _arr[_g].weight == _c.weight) {
				_found = _g;
				break;
			}
		}
		if (_found >= 0) {
			_arr[_found].qty++;
		} else {
			array_push(_arr, { card_type: _c.card_type, weight: _c.weight, qty: 1, sample_card: _c });
		}
	}

	// Deterministic sort: Base by weight asc; Special by card_type asc then weight asc
	array_sort(_base_groups, function(_a, _b) { return _a.weight - _b.weight; });
	array_sort(_spec_groups, function(_a, _b) {
		if (_a.card_type != _b.card_type) return _a.card_type - _b.card_type;
		return _a.weight - _b.weight;
	});

	// Header + 3 Composition Pills
	draw_set_font(ui_font_xl);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(_rm_mode ? ui_col_crimson() : ui_col_txt());
	ui_text(_mx + 28, _my + 20, _rm_mode ? "SELECT A CARD TO REMOVE" : "YOUR RUN DECK");

	draw_set_font(ui_font_xs);
	draw_set_color(_rm_mode ? make_color_rgb(244, 180, 194) : ui_col_txt_sec());
	var _rm_free = (_rm_mode && variable_struct_exists(_st, "shop_state") && is_struct(_st.shop_state) && _st.shop_state.free_picks_left > 0);
	var _sub_lbl = _rm_mode
		? ("CLICK ANY CARD BELOW TO REMOVE 1 COPY  |  COST: " + (_rm_free ? "FREE PICK" : ("-" + string(RG_SHOP_COST_REMOVE) + " CHIPS")))
		: "PERSONAL DRAW DECK  |  UNIQUE CARD TYPES GROUPED WITH QUANTITY BADGES";
	ui_text(_mx + 28, _my + 50, _sub_lbl);

	var _pills = [
		[string(array_length(_deck)) + " CARDS TOTAL", ui_col_cyan(), make_color_rgb(12, 32, 46)],
		[string(_base_total) + " BASE", ui_col_txt(), ui_col_elev()],
		[string(_spec_total) + " SPECIAL", ui_col_magenta(), make_color_rgb(28, 15, 34)]
	];
	var _prx = _mx + _mw - 28;
	for (var _pi = 2; _pi >= 0; _pi--) {
		var _ptxt = _pills[_pi][0];
		var _pw = max(78, ui_str_w(_ptxt) + 24);
		var _px1 = _prx - _pw;
		ui_draw_chamfer_box(_px1, _my + 22, _pw, 26, 4, _pills[_pi][2], 0.96, _pills[_pi][1], 0.85);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(_pills[_pi][1]);
		ui_text(_px1 + _pw * 0.5, _my + 35, _ptxt);
		_prx = _px1 - 10;
	}

	var _disp_mod = (_st.phase == PHASE_FLOOR_MAP || _st.phase == PHASE_SHOP || _st.phase == PHASE_RUN_END) ? MOD_OVERLOAD : _st.mod_id;
	var _hov_grp = undefined;

	// Helper layout for both rows using REAL rendered card faces (draw_card_face_ex)
	var _rows = [
		{ label: "BASE CARDS  (" + string(_base_total) + ")", col: ui_col_cyan(), y: _my + 84, groups: _base_groups },
		{ label: "SPECIAL CARDS  (" + string(_spec_total) + "  |  ACTIVE M1 POOL)", col: ui_col_magenta(), y: _my + 298, groups: _spec_groups }
	];

	for (var _ri = 0; _ri < 2; _ri++) {
		var _row = _rows[_ri];
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_left);
		draw_set_valign(fa_top);
		draw_set_color(_row.col);
		ui_text(_mx + 28, _row.y, _row.label);

		var _grps = _row.groups;
		var _gn = array_length(_grps);
		if (_gn == 0) {
			draw_set_font(ui_font_sm);
			draw_set_color(ui_col_txt_muted());
			ui_text(_mx + 28, _row.y + 30, "(No cards in this group)");
			continue;
		}

		var _cw = 104;
		var _ch = 148;
		var _max_row_w = _mw - 56;
		var _gap = 18;
		if (_gn * _cw + (_gn - 1) * _gap > _max_row_w) {
			_cw = max(72, floor((_max_row_w - (_gn - 1) * 10) / _gn));
			_ch = round(_cw * 1.42);
			_gap = 10;
		}
		var _cy = _row.y + 24 + _ch * 0.5;

		for (var _gi = 0; _gi < _gn; _gi++) {
			var _grp = _grps[_gi];
			var _cx = _mx + 28 + _gi * (_cw + _gap) + _cw * 0.5;
			var _x1 = _cx - _cw * 0.5;
			var _y1 = _cy - _ch * 0.5;
			if (_rm_mode) {
				ui_register_btn("rg_rm_card_" + string(_grp.sample_card.uid), _x1, _y1, _cw, _ch, true);
			}
			var _hov = ui_point_in_rect(ui_mx, ui_my, _x1, _y1, _x1 + _cw, _y1 + _ch);
			if (_hov) _hov_grp = _grp;

			var _sc_h = _hov ? 1.05 : 1.0;
			var _y_off = _hov ? -5 : 0;
			if (_rm_mode && _hov) {
				ui_draw_chamfer_fill(_x1 - 5, _y1 + _y_off - 5, _x1 + _cw + 5, _y1 + _y_off + _ch + 5, 8, ui_col_crimson(), 0.28);
			}
			draw_card_face_ex(_cx, _cy + _y_off, _cw, _ch, _grp.sample_card, _disp_mod, false, (_hov && !_rm_mode), false, _sc_h, _sc_h, 0, 1.0, undefined, false, false, false);
			if (_rm_mode && _hov) {
				var _hw = _cw * _sc_h * 0.5;
				var _hh = _ch * _sc_h * 0.5;
				draw_set_color(ui_col_crimson());
				draw_roundrect_ext(_cx - _hw - 1, _cy + _y_off - _hh - 1, _cx + _hw + 1, _cy + _y_off + _hh + 1, 8, 8, true);
				draw_roundrect_ext(_cx - _hw, _cy + _y_off - _hh, _cx + _hw, _cy + _y_off + _hh, 7, 7, true);
				ui_draw_chamfer_box(_cx - 32, _cy + _y_off + _hh - 20, 64, 18, 3, make_color_rgb(36, 11, 19), 0.96, ui_col_crimson(), 0.98);
				draw_set_font(ui_font_xs);
				draw_set_halign(fa_center);
				draw_set_valign(fa_middle);
				draw_set_color(make_color_rgb(244, 180, 194));
				ui_text(_cx, _cy + _y_off + _hh - 11, "REMOVE");
			}

			// Quantity badge (xN) on top-right corner of the real card
			draw_set_font(ui_font_xs);
			var _qtxt = "x" + string(_grp.qty);
			var _qw = max(30, ui_str_w(_qtxt) + 14);
			var _qh = 20;
			var _qx = _cx + _cw * 0.5 - _qw - 5;
			var _qy = _cy + _y_off - _ch * 0.5 + 5;
			ui_draw_chamfer_box(_qx, _qy, _qw, _qh, 4, make_color_rgb(10, 34, 26), 0.96, ui_col_mint(), 0.96);
			draw_set_font(ui_font_xs);
			draw_set_halign(fa_center);
			draw_set_valign(fa_middle);
			draw_set_color(ui_col_mint());
			ui_text(_qx + _qw * 0.5, _qy + _qh * 0.5, _qtxt);
		}
	}

	// Bottom Hover Tooltip Bar + Close/Cancel Button
	var _fy = _my + _mh - 74;
	var _hov_col = (_hov_grp != undefined) ? (_rm_mode ? ui_col_crimson() : card_get_accent_color(_hov_grp.card_type)) : (_rm_mode ? ui_col_crimson() : ui_col_brd_hi());
	ui_draw_chamfer_box(_mx + 28, _fy, 764, 54, 6, ui_col_elev(), 0.96, _hov_col, (_hov_grp != undefined) ? 0.90 : 0.70);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	if (_hov_grp != undefined) {
		var _is_zv = (_hov_grp.card_type == CARD_NORMAL && _hov_grp.weight == 0 && modifier_get(_disp_mod).zero_override < 0);
		var _htitle = _is_zv ? "ZERO (+2 LIMIT)" : string_upper(card_get_title(_hov_grp.card_type));
		draw_set_font(ui_font_xs);
		draw_set_color(_hov_col);
		var _hmeta = _rm_mode
			? ("REMOVE 1x " + _htitle + "  (x" + string(_hov_grp.qty) + " -> x" + string(_hov_grp.qty - 1) + ")")
			: (_htitle + "  |  x" + string(_hov_grp.qty) + " IN DECK");
		ui_text(_mx + 42, _fy + 10, _hmeta);
		draw_set_font(ui_font_sm);
		draw_set_color(ui_col_txt());
		ui_text(_mx + 42, _fy + 28, ui_clip_text(card_get_tooltip(_hov_grp.sample_card, _disp_mod), 736));
	} else {
		draw_set_font(ui_font_xs);
		draw_set_color(_rm_mode ? ui_col_crimson() : ui_col_txt_muted());
		ui_text(_mx + 42, _fy + 10, _rm_mode ? "REMOVE CARD MODE" : "CARD INSPECTOR");
		draw_set_font(ui_font_sm);
		draw_set_color(ui_col_txt_sec());
		ui_text(_mx + 42, _fy + 28, _rm_mode
			? "Click any card above to permanently remove 1 copy, or click Cancel [ESC]."
			: "Hover any card above to inspect its rules and effective value.");
	}

	ui_draw_button("rg_deck_close", _mx + _mw - 228, _fy, 200, 54,
		_rm_mode ? "CANCEL [ESC]" : "CLOSE [TAB / ESC]",
		true,
		_rm_mode ? make_color_rgb(36, 11, 19) : make_color_rgb(12, 32, 46),
		_rm_mode ? ui_col_crimson() : ui_col_cyan());
}

function ui_draw_rg_run_end_modal(_st) {
	draw_set_alpha(0.86);
	draw_set_color(c_black);
	draw_rectangle(0, 0, 1280, 720, false);
	draw_set_alpha(1.0);

	var _mx = 240, _my = 128, _mw = 800, _mh = 464;
	var _mcx = _mx + _mw * 0.5;
	var _win = (variable_struct_exists(_st, "run_victory") && _st.run_victory);
	var _acc = _win ? ui_col_mint() : ui_col_crimson();

	ui_draw_chamfer_box(_mx, _my, _mw, _mh, 10, ui_col_surf(), 0.98, _acc, 0.96);
	ui_draw_gradient_bar(_mx + 10, _my, _mw - 20, 2, _acc, ui_col_cyan(), _acc, 0.92);

	draw_set_font(ui_font_xl);
	draw_set_halign(fa_center);
	draw_set_valign(fa_top);
	draw_set_color(_acc);
	ui_text(_mcx, _my + 30, _win ? "ACT 1 VICTORY  //  FLOOR CLEARED" : "RUN ENDED  //  OUT OF CHIPS");

	var _fs = (variable_struct_exists(_st, "floor_state") && is_struct(_st.floor_state))
		? _st.floor_state
		: { standard_cleared: false, high_roller_cleared: false, boss_cleared: false, boss_id: 0 };
	var _end_bid = (variable_struct_exists(_st, "boss_id") && _st.boss_id >= 0) ? _st.boss_id : ((variable_struct_exists(_fs, "boss_id") && _fs.boss_id >= 0) ? _fs.boss_id : 0);
	var _end_bdef = boss_get(_end_bid);

	draw_set_font(ui_font_md);
	draw_set_color(ui_col_txt_sec());
	ui_text(_mcx, _my + 76, _win
		? ("You defeated " + _end_bdef.name + " (" + _end_bdef.house_name + ") and conquered Act 1!")
		: "Your Chip stack reached 0. Return to the Casino Floor for a fresh run.");
	var _ffa_clr = (_fs.standard_cleared ? 1 : 0) + (_fs.high_roller_cleared ? 1 : 0);
	var _chips = (array_length(_st.players) > 0 && variable_struct_exists(_st.players[0], "chips")) ? _st.players[0].chips : 0;
	var _deck_n = (variable_struct_exists(_st, "run_deck") && is_array(_st.run_deck)) ? array_length(_st.run_deck) : 0;
	var _rnds = variable_struct_exists(_st, "run_rounds_total") ? _st.run_rounds_total : 0;

	var _tiles = [
		["FFA TABLES", string(_ffa_clr) + " / 2 CLEARED", ui_col_cyan()],
		["FINAL CHIPS", string(_chips) + " CHIPS", (_chips > 0) ? ui_col_mint() : ui_col_crimson()],
		["RUN DECK", string(_deck_n) + " CARDS", ui_col_magenta()],
		["TOTAL ROUNDS", string(_rnds), ui_col_txt()]
	];
	var _tgap = 14;
	var _tw = floor((_mw - 56 - 3 * _tgap) / 4);
	var _ty = _my + 150;
	for (var _i = 0; _i < 4; _i++) {
		var _tx = _mx + 28 + _i * (_tw + _tgap);
		ui_draw_chamfer_box(_tx, _ty, _tw, 78, 6, ui_col_elev(), 0.96, ui_col_brd_hi(), 0.90);
		draw_set_font(ui_font_xs);
		draw_set_halign(fa_left);
		draw_set_valign(fa_top);
		draw_set_color(ui_col_txt_sec());
		ui_text(_tx + 14, _ty + 14, _tiles[_i][0]);
		draw_set_font(ui_font_lg);
		draw_set_color(_tiles[_i][2]);
		ui_text(_tx + 14, _ty + 38, _tiles[_i][1]);
	}

	ui_draw_button("go_force_rematch", _mx + 28, _my + _mh - 78, 362, 48, "NEW RUN (SOLO ROGUELIKE)", true, make_color_rgb(12, 38, 30), ui_col_mint());
	ui_draw_button("go_menu",          _mx + 410, _my + _mh - 78, 362, 48, "MAIN MENU", true, make_color_rgb(36, 11, 19), ui_col_crimson());
}
