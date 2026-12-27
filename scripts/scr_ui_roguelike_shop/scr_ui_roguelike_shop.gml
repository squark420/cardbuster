/// @description Pure-render Solo Roguelike Reward Shop screen (PHASE_SHOP: 2-section layout, single-currency Chips, no Restore Chips) (English)

function ui_draw_shop_card_offer(_co, _slot_idx, _px, _py, _pw, _ph, _free_left, _paid_left, _my_chips) {
	var _card = _co.card;
	var _claimed = _co.claimed;
	var _tier = variable_struct_exists(_co, "tier") ? _co.tier : 1;
	var _acc = card_get_accent_color(_card.card_type);
	var _is_zero_vent = (_card.card_type == CARD_NORMAL && _card.weight == 0);
	if (_is_zero_vent) _acc = ui_col_mint();

	var _panel_brd = _claimed ? ui_col_brd() : ((_tier >= 2) ? ui_col_magenta() : _acc);
	ui_draw_chamfer_box(_px, _py, _pw, _ph, 10, _claimed ? ui_col_bar() : ui_col_surf(), 0.97, _panel_brd, _claimed ? 0.55 : 0.88);
	draw_set_alpha(_claimed ? 0.35 : 0.95);
	draw_set_color(_panel_brd);
	draw_rectangle(_px + 10, _py, _px + _pw - 10, _py + 2, false);
	draw_set_alpha(1.0);

	// Real card graphic on the left
	var _cw = 114;
	var _ch = 162;
	var _cx = _px + 75;
	var _cy = _py + 124;
	var _card_hov = (!_claimed && !ui_input_blocked && ui_point_in_rect(ui_mx, ui_my, _cx - _cw * 0.5, _cy - _ch * 0.5, _cx + _cw * 0.5, _cy + _ch * 0.5));
	var _sc_h = _card_hov ? 1.05 : 1.0;
	var _y_off = _card_hov ? -4 : 0;
	draw_card_face_ex(_cx, _cy + _y_off, _cw, _ch, _card, MOD_OVERLOAD, false, _card_hov, false, _sc_h, _sc_h, 0, _claimed ? 0.35 : 1.0, undefined, false, false, false);

	if (_card_hov) {
		ui_tooltip_anchor_mode = 0;
		ui_tooltip_text = card_get_tooltip(_card, MOD_OVERLOAD);
		ui_tooltip_x = ui_mx;
		ui_tooltip_y = ui_my + 26;
	}

	// Right info column
	var _ix = _px + 146;
	var _iw = _pw - 164;

	// Top row badges: Tier + Price / Status
	draw_set_font(ui_font_xs);
	var _tier_lbl = (_tier >= 2) ? "TIER 2" : "TIER 1";
	var _tier_col = (_tier >= 2) ? ui_col_magenta() : ui_col_cyan();
	var _tier_bg  = (_tier >= 2) ? make_color_rgb(28, 15, 34) : make_color_rgb(12, 32, 46);
	var _tw = 58;
	ui_draw_chamfer_box(_ix, _py + 16, _tw, 20, 4, _claimed ? ui_col_elev() : _tier_bg, 0.95, _claimed ? ui_col_brd() : _tier_col, 0.90);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(_claimed ? ui_col_txt_muted() : _tier_col);
	ui_text(_ix + _tw * 0.5, _py + 26, _tier_lbl);

	var _st_txt = "LOCKED";
	var _st_col = ui_col_txt_muted();
	var _st_bg  = ui_col_elev();
	var _can_afford = (_my_chips > RG_SHOP_COST_CARD);
	if (_claimed) {
		_st_txt = "CLAIMED";
		_st_col = ui_col_mint();
		_st_bg  = make_color_rgb(12, 38, 30);
	} else if (_free_left > 0) {
		_st_txt = "FREE";
		_st_col = ui_col_mint();
		_st_bg  = make_color_rgb(12, 38, 30);
	} else if (_paid_left > 0) {
		_st_txt = "-" + string(RG_SHOP_COST_CARD) + " CHIPS";
		_st_col = _can_afford ? ui_col_cyan() : ui_col_crimson();
		_st_bg  = _can_afford ? make_color_rgb(12, 32, 46) : make_color_rgb(36, 11, 19);
	}
	var _sw = max(64, ui_str_w(_st_txt) + 16);
	var _sx = _ix + _iw - _sw;
	ui_draw_chamfer_box(_sx, _py + 16, _sw, 20, 4, _st_bg, 0.95, _st_col, 0.92);
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(_st_col);
	ui_text(_sx + _sw * 0.5, _py + 26, _st_txt);

	// Card title & weight tag
	var _ctitle = _is_zero_vent ? "ZERO (+2 LIMIT)" : string_upper(card_get_title(_card.card_type));
	draw_set_font(ui_font_lg);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(_claimed ? ui_col_txt_muted() : ui_col_txt());
	ui_text(_ix, _py + 46, ui_clip_text(_ctitle, _iw));

	var _eff_w = card_get_effective_weight(_card, MOD_OVERLOAD);
	var _wsub = _is_zero_vent ? "BASE 0  |  +2 LIMIT" : ("BASE WEIGHT: " + ((_eff_w > 0) ? ("+" + string(_eff_w)) : string(_eff_w)));
	draw_set_font(ui_font_xs);
	draw_set_color(_claimed ? ui_col_txt_muted() : _acc);
	ui_text(_ix, _py + 72, _wsub);

	// Rule description
	draw_set_font(ui_font_sm);
	draw_set_color(_claimed ? ui_col_txt_muted() : ui_col_txt_sec());
	ui_text_ext(_ix, _py + 92, card_get_tooltip(_card, MOD_OVERLOAD), 15, _iw);

	// Action button
	var _btn_lbl = "SHOP COMPLETE";
	var _btn_en  = false;
	var _btn_bg  = ui_col_surf();
	var _btn_brd = ui_col_brd();
	if (_claimed) {
		_btn_lbl = "CLAIMED";
		_btn_brd = ui_col_mint();
	} else if (_free_left > 0) {
		_btn_lbl = "CLAIM FREE";
		_btn_en  = true;
		_btn_bg  = make_color_rgb(12, 38, 30);
		_btn_brd = ui_col_mint();
	} else if (_paid_left > 0) {
		if (_can_afford) {
			_btn_lbl = "BUY (-" + string(RG_SHOP_COST_CARD) + " CHIPS)";
			_btn_en  = true;
			_btn_bg  = make_color_rgb(12, 32, 46);
			_btn_brd = ui_col_cyan();
		} else {
			_btn_lbl = "NEED >" + string(RG_SHOP_COST_CARD) + " CHIPS";
			_btn_brd = ui_col_crimson();
		}
	}
	ui_draw_button_fit("rg_shop_card_" + string(_slot_idx), _ix, _py + _ph - 52, _iw, 38, _btn_lbl, _btn_en, _btn_bg, _btn_brd, ui_font_sm);
}

function ui_draw_shop_relic_offer(_ro, _slot_idx, _px, _py, _pw, _ph, _free_left, _paid_left, _my_chips) {
	if (_ro == undefined) {
		ui_draw_chamfer_box(_px, _py, _pw, _ph, 10, ui_col_bar(), 0.90, ui_col_brd(), 0.65);
		draw_set_font(ui_font_md);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(ui_col_txt_muted());
		ui_text(_px + _pw * 0.5, _py + _ph * 0.5, "NO MORE UNOWNED RELICS");
		return;
	}

	var _rd = relic_get(_ro.relic_id);
	var _claimed = _ro.claimed;
	var _acc = _claimed ? ui_col_mint() : _rd.accent_col;

	ui_draw_chamfer_box(_px, _py, _pw, _ph, 10, _claimed ? ui_col_bar() : ui_col_surf(), 0.97, _claimed ? ui_col_brd() : _acc, _claimed ? 0.55 : 0.88);
	draw_set_alpha(_claimed ? 0.35 : 0.95);
	draw_set_color(_acc);
	draw_rectangle(_px + 10, _py, _px + _pw - 10, _py + 2, false);
	draw_rectangle(_px + 16, _py + 18, _px + 20, _py + 66, false);
	draw_set_alpha(1.0);

	// Top tags: short_tag + archetype + price pill
	var _ix = _px + 30;
	draw_set_font(ui_font_xs);
	var _tw = max(62, ui_str_w(_rd.short_tag) + 16);
	ui_draw_chamfer_box(_ix, _py + 16, _tw, 20, 4, ui_col_elev(), 0.96, _claimed ? ui_col_brd() : _acc, 0.92);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(_claimed ? ui_col_txt_muted() : _acc);
	ui_text(_ix + _tw * 0.5, _py + 26, _rd.short_tag);

	var _st_txt = "LOCKED";
	var _st_col = ui_col_txt_muted();
	var _st_bg  = ui_col_elev();
	var _can_afford = (_my_chips > RG_SHOP_COST_RELIC);
	if (_claimed) {
		_st_txt = "CLAIMED";
		_st_col = ui_col_mint();
		_st_bg  = make_color_rgb(12, 38, 30);
	} else if (_free_left > 0) {
		_st_txt = "FREE";
		_st_col = ui_col_mint();
		_st_bg  = make_color_rgb(12, 38, 30);
	} else if (_paid_left > 0) {
		_st_txt = "-" + string(RG_SHOP_COST_RELIC) + " CHIPS";
		_st_col = _can_afford ? ui_col_magenta() : ui_col_crimson();
		_st_bg  = _can_afford ? make_color_rgb(28, 15, 34) : make_color_rgb(36, 11, 19);
	}
	var _sw = max(64, ui_str_w(_st_txt) + 16);
	var _sx = _px + _pw - 18 - _sw;
	ui_draw_chamfer_box(_sx, _py + 16, _sw, 20, 4, _st_bg, 0.95, _st_col, 0.92);
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(_st_col);
	ui_text(_sx + _sw * 0.5, _py + 26, _st_txt);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_middle);
	draw_set_color(_claimed ? ui_col_txt_muted() : ui_col_txt_sec());
	var _arch_max = max(40, (_sx - 10) - (_ix + _tw + 10));
	ui_text(_ix + _tw + 10, _py + 26, ui_clip_text(string_upper(_rd.archetype), _arch_max));

	// Relic Name + Full Description
	draw_set_font(ui_font_lg);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(_claimed ? ui_col_txt_muted() : ui_col_txt());
	ui_text(_ix, _py + 44, ui_clip_text(_rd.name, _pw - 48));

	draw_set_font(ui_font_sm);
	draw_set_color(_claimed ? ui_col_txt_muted() : ui_col_txt_sec());
	ui_text_ext(_px + 20, _py + 76, _rd.desc, 16, _pw - 40);

	// Action button
	var _btn_lbl = "SHOP COMPLETE";
	var _btn_en  = false;
	var _btn_bg  = ui_col_surf();
	var _btn_brd = ui_col_brd();
	if (_claimed) {
		_btn_lbl = "CLAIMED";
		_btn_brd = ui_col_mint();
	} else if (_free_left > 0) {
		_btn_lbl = "CLAIM FREE";
		_btn_en  = true;
		_btn_bg  = make_color_rgb(12, 38, 30);
		_btn_brd = ui_col_mint();
	} else if (_paid_left > 0) {
		if (_can_afford) {
			_btn_lbl = "BUY (-" + string(RG_SHOP_COST_RELIC) + " CHIPS)";
			_btn_en  = true;
			_btn_bg  = make_color_rgb(28, 15, 34);
			_btn_brd = _acc;
		} else {
			_btn_lbl = "NEED >" + string(RG_SHOP_COST_RELIC) + " CHIPS";
			_btn_brd = ui_col_crimson();
		}
	}
	ui_draw_button_fit("rg_shop_relic_" + string(_slot_idx), _px + 20, _py + _ph - 52, _pw - 40, 38, _btn_lbl, _btn_en, _btn_bg, _btn_brd, ui_font_sm);
}

function ui_draw_shop_remove_tile(_shop, _deck_n, _px, _py, _pw, _ph, _free_left, _paid_left, _my_chips) {
	var _used = _shop.remove_used;
	var _at_min = (_deck_n <= RG_SHOP_MIN_DECK_SIZE);
	var _dim = (_used || _at_min || (_free_left <= 0 && _paid_left <= 0));
	var _acc = _used ? ui_col_mint() : ui_col_crimson();

	ui_draw_chamfer_box(_px, _py, _pw, _ph, 10, _dim ? ui_col_bar() : ui_col_surf(), 0.97, _dim ? ui_col_brd() : _acc, _dim ? 0.55 : 0.88);
	draw_set_alpha(_dim ? 0.35 : 0.95);
	draw_set_color(_acc);
	draw_rectangle(_px + 10, _py, _px + _pw - 10, _py + 2, false);
	draw_rectangle(_px + 16, _py + 18, _px + 20, _py + 66, false);
	draw_set_alpha(1.0);

	var _ix = _px + 30;
	draw_set_font(ui_font_xs);
	ui_draw_chamfer_box(_ix, _py + 16, 76, 20, 4, make_color_rgb(36, 11, 19), 0.95, _dim ? ui_col_brd() : ui_col_crimson(), 0.90);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(_dim ? ui_col_txt_muted() : ui_col_crimson());
	ui_text(_ix + 38, _py + 26, "SERVICE");

	var _can_afford = (_my_chips > RG_SHOP_COST_REMOVE);
	var _st_txt = "LOCKED";
	var _st_col = ui_col_txt_muted();
	var _st_bg  = ui_col_elev();
	if (_used) {
		_st_txt = "USED";
		_st_col = ui_col_mint();
		_st_bg  = make_color_rgb(12, 38, 30);
	} else if (_at_min) {
		_st_txt = "MIN " + string(RG_SHOP_MIN_DECK_SIZE);
		_st_col = ui_col_crimson();
		_st_bg  = make_color_rgb(36, 11, 19);
	} else if (_free_left > 0) {
		_st_txt = "FREE";
		_st_col = ui_col_mint();
		_st_bg  = make_color_rgb(12, 38, 30);
	} else if (_paid_left > 0) {
		_st_txt = "-" + string(RG_SHOP_COST_REMOVE) + " CHIPS";
		_st_col = _can_afford ? ui_col_crimson() : ui_col_txt_muted();
		_st_bg  = make_color_rgb(36, 11, 19);
	}
	var _sw = max(64, ui_str_w(_st_txt) + 16);
	var _sx = _px + _pw - 18 - _sw;
	ui_draw_chamfer_box(_sx, _py + 16, _sw, 20, 4, _st_bg, 0.95, _st_col, 0.92);
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(_st_col);
	ui_text(_sx + _sw * 0.5, _py + 26, _st_txt);

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_middle);
	draw_set_color(ui_col_txt_sec());
	var _dk_max = max(40, (_sx - 8) - (_ix + 86));
	ui_text(_ix + 86, _py + 26, ui_clip_text("DECK: " + string(_deck_n) + " CARDS", _dk_max));

	draw_set_font(ui_font_lg);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(_dim ? ui_col_txt_muted() : ui_col_txt());
	ui_text(_ix, _py + 44, "REMOVE A CARD");

	draw_set_font(ui_font_sm);
	draw_set_color(_dim ? ui_col_txt_muted() : ui_col_txt_sec());
	ui_text_ext(_px + 20, _py + 76, "Permanently remove 1 chosen card from your Run Deck to tighten draws (requires > " + string(RG_SHOP_MIN_DECK_SIZE) + " cards).", 16, _pw - 40);

	var _btn_lbl = "SHOP COMPLETE";
	var _btn_en  = false;
	var _btn_bg  = ui_col_surf();
	var _btn_brd = ui_col_brd();
	if (_used) {
		_btn_lbl = "CARD REMOVED";
		_btn_brd = ui_col_mint();
	} else if (_at_min) {
		_btn_lbl = "DECK AT MIN SIZE (" + string(RG_SHOP_MIN_DECK_SIZE) + ")";
		_btn_brd = ui_col_crimson();
	} else if (_free_left > 0) {
		_btn_lbl = "REMOVE (FREE)";
		_btn_en  = true;
		_btn_bg  = make_color_rgb(36, 11, 19);
		_btn_brd = ui_col_crimson();
	} else if (_paid_left > 0) {
		if (_can_afford) {
			_btn_lbl = "REMOVE (-" + string(RG_SHOP_COST_REMOVE) + " CHIPS)";
			_btn_en  = true;
			_btn_bg  = make_color_rgb(36, 11, 19);
			_btn_brd = ui_col_crimson();
		} else {
			_btn_lbl = "NEED >" + string(RG_SHOP_COST_REMOVE) + " CHIPS";
			_btn_brd = ui_col_crimson();
		}
	}
	ui_draw_button_fit("rg_shop_remove_open", _px + 20, _py + _ph - 52, _pw - 40, 38, _btn_lbl, _btn_en, _btn_bg, _btn_brd, ui_font_sm);
}

function ui_draw_shop(_st) {
	if (!variable_global_exists("card_sprites")) card_visuals_init();

	draw_set_color(ui_col_oled());
	draw_rectangle(0, 0, 1280, 720, false);

	var _shop = (variable_struct_exists(_st, "shop_state") && is_struct(_st.shop_state))
		? _st.shop_state
		: { free_picks_left: 0, paid_picks_left: 0, card_offers: [], relic_offers: [], remove_used: false, from_high_roller: false };

	var _free_left = _shop.free_picks_left;
	var _paid_left = _shop.paid_picks_left;
	var _from_hr   = _shop.from_high_roller;
	var _my_chips  = (array_length(_st.players) > 0 && variable_struct_exists(_st.players[0], "chips")) ? _st.players[0].chips : 0;
	var _deck_n    = (variable_struct_exists(_st, "run_deck") && is_array(_st.run_deck)) ? array_length(_st.run_deck) : 0;

	// Ambient OLED glows
	ui_draw_ambient_glow(320, 260, 300, ui_col_cyan(), 0.065);
	ui_draw_ambient_glow(960, 260, 300, ui_col_magenta(), _from_hr ? 0.085 : 0.060);
	ui_draw_ambient_glow(640, 560, 320, ui_col_mint(), (_free_left > 0) ? 0.055 : 0.035);

	// === TOP HUD BAR (0..56) ===
	draw_set_color(ui_col_bar());
	draw_rectangle(0, 0, 1280, 56, false);
	draw_set_color(ui_col_brd());
	draw_line(0, 55, 1280, 55);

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
	draw_set_color(_from_hr ? ui_col_magenta() : ui_col_txt_sec());
	ui_text(640, 7, _from_hr ? "ACT 1  //  HIGH-ROLLER REWARD SHOP" : "ACT 1  //  REWARD SHOP");

	var _badge_txt = "SHOP COMPLETE";
	var _badge_col = ui_col_magenta();
	var _badge_bg  = make_color_rgb(28, 15, 34);
	if (_free_left > 0) {
		_badge_txt = "1 FREE PICK REMAINING";
		_badge_col = ui_col_mint();
		_badge_bg  = make_color_rgb(12, 38, 30);
	} else if (_paid_left > 0) {
		_badge_txt = "OPTIONAL PAID PICK (1 LEFT)";
		_badge_col = ui_col_cyan();
		_badge_bg  = make_color_rgb(12, 32, 46);
	}
	var _bpw = max(230, ui_str_w(_badge_txt) + 34);
	ui_draw_chamfer_box(640 - _bpw * 0.5, 26, _bpw, 22, 4, _badge_bg, 0.96, _badge_col, 0.92);
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(_badge_col);
	ui_text(640, 37, _badge_txt);

	ui_draw_button_fit("rg_open_deck", 942, 10, 174, 36, "MY DECK (" + string(_deck_n) + ") [TAB]", true, make_color_rgb(12, 32, 46), ui_col_cyan(), ui_font_xs);
	ui_draw_hud_icon_btn("hud_mute", 1126, 11, 34, audio_muted ? "audio_muted" : "audio", audio_muted, ui_col_crimson(), audio_muted ? ui_col_crimson() : ui_col_cyan(), audio_muted ? "Unmute audio [M]" : "Mute audio [M]");
	ui_draw_hud_icon_btn("hud_help", 1168, 11, 34, "help", ui_help_open, ui_col_cyan(), ui_col_txt(), "Rules & guide [H]");
	ui_draw_hud_icon_btn("hud_esc",  1210, 11, 34, "menu", esc_menu_open, ui_col_cyan(), ui_col_txt(), "Pause & settings [ESC]");

	// === RELICS BAR (locked x: 24..510, y: 78..112) + RIGHT ECONOMY PILL ===
	ui_draw_rg_relics_bar(_st);

	var _econ_txt = _from_hr
		? "HIGH-ROLLER TIER-2 ODDS  |  1 FREE + 1 FOR CHIPS (MIN 1 CHIP KEPT)"
		: "SINGLE CURRENCY: CHIPS  |  1 FREE + 1 OPTIONAL PAID PICK (MIN 1 CHIP KEPT)";
	draw_set_font(ui_font_xs);
	var _epw = min(680, ui_str_w(_econ_txt) + 28);
	var _epx = 1256 - _epw;
	ui_draw_chamfer_box(_epx, 78, _epw, 34, 5, ui_col_surf(), 0.90, _from_hr ? ui_col_magenta() : ui_col_brd_hi(), 0.85);
	draw_set_halign(fa_center);
	draw_set_valign(fa_middle);
	draw_set_color(_from_hr ? make_color_rgb(243, 211, 238) : ui_col_txt_sec());
	ui_text(_epx + _epw * 0.5, 95, ui_clip_text(_econ_txt, _epw - 16));

	// === SECTION 1: TOP ROW (3 CARD REWARDS) ===
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_cyan());
	ui_text(44, 125, "ADD A CARD TO YOUR RUN DECK");

	draw_set_halign(fa_right);
	draw_set_color((_free_left > 0) ? ui_col_mint() : ((_paid_left > 0) ? ui_col_cyan() : ui_col_txt_muted()));
	var _s1_rtxt = (_free_left > 0) ? "1ST PICK: FREE" : ((_paid_left > 0) ? ("2ND PICK: -" + string(RG_SHOP_COST_CARD) + " CHIPS") : "SHOP COMPLETE");
	ui_text(1236, 125, _s1_rtxt);

	var _col_xs = [44, 450, 856];
	var _card_offers = _shop.card_offers;
	for (var _ci = 0; _ci < min(3, array_length(_card_offers)); _ci++) {
		ui_draw_shop_card_offer(_card_offers[_ci], _ci, _col_xs[_ci], 146, 380, 248, _free_left, _paid_left, _my_chips);
	}

	// === SECTION 2: BOTTOM ROW (2 RELICS + REMOVE A CARD) ===
	draw_set_font(ui_font_xs);
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	draw_set_color(ui_col_magenta());
	ui_text(44, 409, "RELICS & DECK TRIMMING");

	draw_set_halign(fa_right);
	draw_set_color((_free_left > 0) ? ui_col_mint() : ((_paid_left > 0) ? ui_col_txt_sec() : ui_col_txt_muted()));
	var _s2_rtxt = (_free_left > 0)
		? "RELIC: FREE  |  REMOVE CARD: FREE"
		: ((_paid_left > 0) ? ("RELIC: -" + string(RG_SHOP_COST_RELIC) + " CHIPS  |  REMOVE CARD: -" + string(RG_SHOP_COST_REMOVE) + " CHIPS") : "NO PICKS REMAINING");
	ui_text(1236, 409, _s2_rtxt);

	var _relic_offers = _shop.relic_offers;
	for (var _ri = 0; _ri < 2; _ri++) {
		var _ro = (_ri < array_length(_relic_offers)) ? _relic_offers[_ri] : undefined;
		ui_draw_shop_relic_offer(_ro, _ri, _col_xs[_ri], 430, 380, 208, _free_left, _paid_left, _my_chips);
	}
	ui_draw_shop_remove_tile(_shop, _deck_n, _col_xs[2], 430, 380, 208, _free_left, _paid_left, _my_chips);

	// === BOTTOM BAR (y: 652..720) ===
	draw_set_color(ui_col_brd());
	draw_line(0, 652, 1280, 652);

	ui_draw_button("go_menu", 24, 665, 156, 38, "EXIT TO MENU", true, make_color_rgb(36, 11, 19), ui_col_crimson());

	var _any_unclaimed = false;
	for (var _ci2 = 0; _ci2 < array_length(_card_offers); _ci2++) {
		if (!_card_offers[_ci2].claimed) { _any_unclaimed = true; break; }
	}
	if (!_any_unclaimed) {
		for (var _ri2 = 0; _ri2 < array_length(_relic_offers); _ri2++) {
			if (!_relic_offers[_ri2].claimed) { _any_unclaimed = true; break; }
		}
	}
	if (!_any_unclaimed && !_shop.remove_used && _deck_n > RG_SHOP_MIN_DECK_SIZE) _any_unclaimed = true;

	var _can_exit = (_free_left <= 0 || !_any_unclaimed);
	ui_draw_button("rg_shop_exit", 420, 663, 440, 42, "RETURN TO FLOOR MAP", _can_exit,
		_can_exit ? make_color_rgb(12, 38, 30) : ui_col_surf(),
		_can_exit ? ui_col_mint() : ui_col_brd());

	draw_set_font(ui_font_xs);
	draw_set_halign(fa_right);
	draw_set_valign(fa_middle);
	if (!_can_exit) {
		draw_set_color(ui_col_mint());
		ui_text(1256, 684, "Pick 1 free reward first");
	} else if (_paid_left > 0) {
		draw_set_color(ui_col_txt_sec());
		ui_text(1256, 684, "Buy 1 extra item for Chips or return now");
	} else {
		draw_set_color(ui_col_mint());
		ui_text(1256, 684, "All picks claimed  |  Return to Casino Floor");
	}
}
