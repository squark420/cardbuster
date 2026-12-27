/// @description UI input handling executed in Step_0 (decoupled from Draw_64 render pass)

function ui_get_hand_layout(_n) {
	var _hc = ui_get_hand_center();
	var _cw = 96;
	var _ch = 136;
	var _gap = 16;
	var _total_w = _n * _cw + max(0, _n - 1) * _gap;
	return {
		cw: _cw,
		ch: _ch,
		gap: _gap,
		start_x: _hc.px - _total_w * 0.5,
		base_y: 548,
		px: _hc.px,
		py: _hc.py
	};
}

function ui_register_btn(_id, _x, _y, _w, _h, _enabled) {
	if (!variable_instance_exists(id, "ui_btn_rects")) ui_btn_rects = [];
	array_push(ui_btn_rects, { id: _id, x: _x, y: _y, w: _w, h: _h, enabled: _enabled });
}

function ui_register_slider(_id, _x, _y, _w, _h) {
	if (!variable_instance_exists(id, "ui_slider_rects")) ui_slider_rects = [];
	array_push(ui_slider_rects, { id: _id, x: _x, y: _y, w: _w, h: _h });
}

function ui_register_input(_field_id, _x, _y, _w, _h) {
	if (!variable_instance_exists(id, "ui_input_rects")) ui_input_rects = [];
	array_push(ui_input_rects, { field_id: _field_id, x: _x, y: _y, w: _w, h: _h });
}

function ui_clear_interactive_rects() {
	ui_btn_rects = [];
	ui_slider_rects = [];
	ui_input_rects = [];
}

function ui_update_window_caption() {
	var _cap = "Cardbuster — Classic 2v2";
	if (is_connected && client_state != undefined) {
		var _st = client_state;
		var _is_rg = (variable_struct_exists(_st, "mode_id") && _st.mode_id == MODE_ROGUELIKE);
		if (_is_rg) {
			if (_st.phase == PHASE_FLOOR_MAP) {
				_cap = "Cardbuster - Solo Roguelike | Act 1 Casino Floor";
			} else if (_st.phase == PHASE_SHOP) {
				_cap = "Cardbuster - Solo Roguelike | Reward Shop";
			} else {
				var _is_boss_c = (variable_struct_exists(_st, "boss_id") && _st.boss_id >= 0);
				_cap = _is_boss_c ? ("Cardbuster - Boss 1v1: " + boss_get(_st.boss_id).name) : ("Cardbuster - Solo Roguelike | " + local_nick);
				if ((_st.phase == PHASE_BLIND_BID || _st.phase == PHASE_SET_LIMIT || _st.phase == PHASE_PLAY) && _st.active_seat == _st.your_seat && !_st.match_paused) {
					_cap += " -- [YOUR TURN]";
				}
			}
		} else {
			var _tname = (_st.your_seat >= 0) ? team_get_name(seat_get_team(_st.your_seat)) : "";
			_cap += " | " + local_nick + " [" + _tname + "]";
			if (_st.phase == PHASE_PLAY || _st.phase == PHASE_BIDDING || _st.phase == PHASE_SET_LIMIT) {
				if (_st.active_seat == _st.your_seat && !_st.match_paused) {
					_cap += " -- [YOUR TURN]";
				}
			}
		}
	}
	if (!variable_instance_exists(id, "ui_last_window_caption") || _cap != ui_last_window_caption) {
		ui_last_window_caption = _cap;
		window_set_caption(_cap);
	}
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

function ui_dispatch_button(_id) {
	switch (_id) {
		// Main Menu
		case "menu_roguelike":
			net_start_roguelike_solo();
			return;
		case "menu_solo":
			net_start_solo_bots();
			return;
		case "menu_mp":
			ui_menu_modal = "multiplayer";
			ui_focus_field = "";
			sfx_modal_open();
			return;
		case "menu_settings":
			ui_menu_modal = "settings";
			ui_focus_field = "";
			sfx_modal_open();
			return;
		case "menu_quit":
			game_end();
			return;

		// Multiplayer Modal
		case "mp_host": {
			ui_focus_field = "";
			var _p = max(1024, min(65535, real((connect_port_str == "") ? string(GAME_PORT_DEFAULT) : connect_port_str)));
			if (net_start_host(_p)) ui_menu_modal = "";
			return;
		}
		case "mp_join": {
			ui_focus_field = "";
			var _p = max(1024, min(65535, real((connect_port_str == "") ? string(GAME_PORT_DEFAULT) : connect_port_str)));
			net_start_client(connect_ip, _p);
			return;
		}
		case "mp_back":
			ui_menu_modal = "";
			ui_focus_field = "";
			sfx_modal_close();
			return;

		// Settings / ESC Modal
		case "cfg_mute":
			audio_toggle_mute();
			return;
		case "cfg_next_track":
			audio_next_track();
			return;
		case "cfg_res_0":
			ui_set_resolution_preset(0);
			return;
		case "cfg_res_1":
			ui_set_resolution_preset(1);
			return;
		case "cfg_fs_1":
			ui_set_borderless_mode(true);
			return;
		case "cfg_fs_0":
			ui_set_borderless_mode(false);
			return;
		case "cfg_resume":
			esc_menu_open = false;
			ui_music_dragging = false;
			ui_volume_dragging = false;
			sfx_modal_close();
			return;
		case "cfg_to_menu":
			net_close_all();
			esc_menu_open = false;
			sfx_modal_close();
			return;
		case "cfg_close":
			ui_menu_modal = "";
			ui_music_dragging = false;
			ui_volume_dragging = false;
			sfx_modal_close();
			return;

		// Top HUD icon buttons
		case "hud_mute":
			audio_toggle_mute();
			return;
		case "hud_help":
			ui_help_open = !ui_help_open;
			if (ui_help_open) {
				esc_menu_open = false;
				ui_run_deck_open = false;
				ui_run_deck_remove_mode = false;
				ui_music_dragging = false;
				ui_volume_dragging = false;
				sfx_modal_open();
			} else {
				sfx_modal_close();
			}
			return;
		case "hud_history":
			ui_history_open = !ui_history_open;
			if (ui_history_open) sfx_modal_open(); else sfx_modal_close();
			return;
		case "hud_deck":
			ui_deck_tracker_open = !ui_deck_tracker_open;
			if (ui_deck_tracker_open) sfx_modal_open(); else sfx_modal_close();
			return;
		case "rg_open_deck":
			ui_run_deck_remove_mode = false;
			ui_run_deck_open = !ui_run_deck_open;
			if (ui_run_deck_open) {
				esc_menu_open = false;
				ui_help_open = false;
				sfx_modal_open();
			} else {
				sfx_modal_close();
			}
			return;
		case "rg_deck_close":
			ui_run_deck_open = false;
			ui_run_deck_remove_mode = false;
			sfx_modal_close();
			return;
		case "rg_shop_remove_open":
			ui_run_deck_remove_mode = true;
			ui_run_deck_open = true;
			esc_menu_open = false;
			ui_help_open = false;
			sfx_modal_open();
			return;
		case "rg_shop_exit":
			ui_run_deck_open = false;
			ui_run_deck_remove_mode = false;
			net_client_send_action({ kind: "SHOP_EXIT" });
			return;
		case "rg_map_standard":
			ui_run_deck_open = false;
			ui_run_deck_remove_mode = false;
			net_client_send_action({ kind: "ENTER_TABLE", table_key: "standard" });
			return;
		case "rg_map_high_roller":
			ui_run_deck_open = false;
			ui_run_deck_remove_mode = false;
			net_client_send_action({ kind: "ENTER_TABLE", table_key: "high_roller" });
			return;
		case "rg_map_boss":
			ui_run_deck_open = false;
			ui_run_deck_remove_mode = false;
			net_client_send_action({ kind: "ENTER_TABLE", table_key: "boss" });
			return;
		case "hud_esc":
			esc_menu_open = !esc_menu_open;
			ui_music_dragging = false;
			ui_volume_dragging = false;
			if (esc_menu_open) {
				ui_help_open = false;
				ui_run_deck_open = false;
				ui_run_deck_remove_mode = false;
				sfx_modal_open();
			} else {
				sfx_modal_close();
			}
			return;

		// Help Modal
		case "help_tab_0":
			ui_help_tab = 0;
			return;
		case "help_tab_1":
			ui_help_tab = 1;
			return;
		case "help_close":
			ui_help_open = false;
			sfx_modal_close();
			return;

		// Lobby
		case "lobby_var_0":
			net_client_send_action({ kind: "SET_CONFIG", start_variant: 0 });
			return;
		case "lobby_var_1":
			net_client_send_action({ kind: "SET_CONFIG", start_variant: 1 });
			return;
		case "lobby_timer_0":
			net_client_send_action({ kind: "SET_CONFIG", turn_timer_sec: 0 });
			return;
		case "lobby_timer_5":
			net_client_send_action({ kind: "SET_CONFIG", turn_timer_sec: 5 });
			return;
		case "lobby_timer_10":
			net_client_send_action({ kind: "SET_CONFIG", turn_timer_sec: 10 });
			return;
		case "lobby_disconnect":
			net_close_all();
			return;
		case "lobby_toggle_bots":
			net_client_send_action({ kind: "TOGGLE_SOLO_BOTS" });
			return;
		case "lobby_start":
			net_client_send_action({ kind: "START_MATCH" });
			return;

		// Action Bar: Bidding
		case "bid_minus":
			if (client_state != undefined) ui_bid_input = max(client_state.current_bid + 1, ui_bid_input - 1);
			return;
		case "bid_plus":
			if (client_state != undefined) {
				var _ms = variable_struct_exists(client_state, "max_stake") ? client_state.max_stake : STAKE_MAX;
				ui_bid_input = min(_ms, ui_bid_input + 1);
			}
			return;
		case "bid_raise":
			net_client_send_action({ kind: "BID_RAISE", amount: ui_bid_input });
			return;
		case "bid_pass":
			net_client_send_action({ kind: "BID_PASS" });
			return;

		// Action Bar: Roguelike 1-Shot Blind Bid & Lock-In Fold
		case "rg_bid_0":
			net_client_send_action({ kind: "BLIND_BID", amount: 0 });
			return;
		case "rg_bid_1":
			net_client_send_action({ kind: "BLIND_BID", amount: 1 });
			return;
		case "rg_bid_2":
			net_client_send_action({ kind: "BLIND_BID", amount: 2 });
			return;
		case "rg_bid_3":
			net_client_send_action({ kind: "BLIND_BID", amount: 3 });
			return;
		case "rg_fold":
			net_client_send_action({ kind: "FOLD" });
			return;

		// Action Bar: Set Limit
		case "lim_m5":
			if (client_state != undefined) {
				var _lmin5 = (client_state.mode_id == MODE_ROGUELIKE) ? rg_get_limit_bounds(client_state.mod_id).min_lim : modifier_get_min_limit(client_state.mod_id);
				ui_limit_input = max(_lmin5, ui_limit_input - 5);
			}
			return;
		case "lim_m1":
			if (client_state != undefined) {
				var _lmin1 = (client_state.mode_id == MODE_ROGUELIKE) ? rg_get_limit_bounds(client_state.mod_id).min_lim : modifier_get_min_limit(client_state.mod_id);
				ui_limit_input = max(_lmin1, ui_limit_input - 1);
			}
			return;
		case "lim_p1":
			if (client_state != undefined) {
				var _lmax1 = (client_state.mode_id == MODE_ROGUELIKE)
					? ((variable_struct_exists(client_state, "boss_limit_max") && client_state.boss_limit_max > 0) ? client_state.boss_limit_max : rg_get_limit_bounds(client_state.mod_id).max_lim)
					: modifier_get_max_limit(client_state.mod_id);
				ui_limit_input = min(_lmax1, ui_limit_input + 1);
			}
			return;
		case "lim_p5":
			if (client_state != undefined) {
				var _lmax5 = (client_state.mode_id == MODE_ROGUELIKE)
					? ((variable_struct_exists(client_state, "boss_limit_max") && client_state.boss_limit_max > 0) ? client_state.boss_limit_max : rg_get_limit_bounds(client_state.mod_id).max_lim)
					: modifier_get_max_limit(client_state.mod_id);
				ui_limit_input = min(_lmax5, ui_limit_input + 5);
			}
			return;
		case "lim_start_0":
			ui_starter_choice = 0;
			return;
		case "lim_start_1":
			ui_starter_choice = 1;
			return;
		case "lim_confirm":
			net_client_send_action({ kind: "SET_LIMIT", limit: ui_limit_input, starter_choice: ui_starter_choice });
			return;

		// Action Bar: Play
		case "play_topdeck":
			net_client_send_action({ kind: "TOPDECK" });
			return;

		// Reveal / Game Over / Pause
		case "rev_ready":
			net_client_send_action({ kind: "READY_NEXT_ROUND" });
			return;
		case "rev_force":
			net_client_send_action({ kind: "FORCE_NEXT_ROUND" });
			return;
		case "go_rematch":
			net_client_send_action({ kind: "REMATCH_READY" });
			return;
		case "go_force_rematch":
			net_client_send_action({ kind: "FORCE_REMATCH" });
			return;
		case "go_lobby":
		case "pause_lobby":
			net_client_send_action({ kind: "FORCE_LOBBY" });
			return;
		case "go_menu":
			net_close_all();
			return;
	}

	// Parameterized Local FPS Preset Actions (60 / 144 / 240 FPS)
	if (string_pos("cfg_fps_", _id) == 1) {
		ui_set_fps_preset(real(string_delete(_id, 1, 8)));
		return;
	}

	// Parameterized Roguelike Shop Actions
	if (string_pos("rg_shop_card_", _id) == 1) {
		var _cs = real(string_delete(_id, 1, 13));
		net_client_send_action({ kind: "SHOP_PICK_CARD", slot_idx: _cs });
		return;
	} else if (string_pos("rg_shop_relic_", _id) == 1) {
		var _rs = real(string_delete(_id, 1, 14));
		net_client_send_action({ kind: "SHOP_PICK_RELIC", slot_idx: _rs });
		return;
	} else if (string_pos("rg_rm_card_", _id) == 1) {
		var _ruid = real(string_delete(_id, 1, 11));
		ui_run_deck_open = false;
		ui_run_deck_remove_mode = false;
		net_client_send_action({ kind: "SHOP_REMOVE_CARD", card_uid: _ruid });
		return;
	}

	// Parameterized Lobby Seat Actions
	if (string_pos("seat_sit_", _id) == 1) {
		var _si = real(string_delete(_id, 1, 9));
		net_client_send_action({ kind: "SWAP_SEAT", target_seat: _si });
	} else if (string_pos("seat_bot_add_", _id) == 1) {
		var _si = real(string_delete(_id, 1, 13));
		net_client_send_action({ kind: "ADD_BOT", target_seat: _si });
	} else if (string_pos("seat_bot_cycle_", _id) == 1) {
		var _si = real(string_delete(_id, 1, 15));
		net_client_send_action({ kind: "CYCLE_BOT_STYLE", target_seat: _si });
	} else if (string_pos("seat_bot_rm_", _id) == 1) {
		var _si = real(string_delete(_id, 1, 12));
		net_client_send_action({ kind: "REMOVE_BOT", target_seat: _si });
	}
}

function ui_step_input() {
	ui_mx = device_mouse_x_to_gui(0);
	ui_my = device_mouse_y_to_gui(0);
	var _click = mouse_check_button_pressed(mb_left);
	var _held = mouse_check_button(mb_left);

	// 1. Update window caption ONLY when text changes
	ui_update_window_caption();

	// 2. Global hotkeys
	if (keyboard_check_pressed(vk_f11) || (keyboard_check(vk_alt) && keyboard_check_pressed(vk_enter))) {
		ui_toggle_fullscreen();
	}
	if (ui_focus_field == "" && keyboard_check_pressed(ord("M"))) {
		audio_toggle_mute();
	}
	if (ui_focus_field == "" && keyboard_check_pressed(ord("N"))) {
		audio_next_track();
	}
	if (ui_focus_field == "" && is_connected && client_state != undefined && keyboard_check_pressed(ord("H"))) {
		ui_help_open = !ui_help_open;
		if (ui_help_open) {
			esc_menu_open = false;
			ui_run_deck_open = false;
			ui_run_deck_remove_mode = false;
			ui_music_dragging = false;
			ui_volume_dragging = false;
			sfx_modal_open();
		} else {
			sfx_modal_close();
		}
	}
	if (ui_focus_field == "" && is_connected && client_state != undefined && ((client_state.phase >= PHASE_BIDDING && client_state.phase <= PHASE_PLAY) || client_state.phase == PHASE_BLIND_BID) && keyboard_check_pressed(ord("L"))) {
		ui_history_open = !ui_history_open;
		if (ui_history_open) sfx_modal_open(); else sfx_modal_close();
	}
	if (is_connected && client_state != undefined && keyboard_check_pressed(vk_tab)) {
		if (variable_struct_exists(client_state, "mode_id") && client_state.mode_id == MODE_ROGUELIKE) {
			if (!esc_menu_open && !ui_help_open && client_state.phase != PHASE_RUN_END) {
				ui_run_deck_remove_mode = false;
				ui_run_deck_open = !ui_run_deck_open;
				if (ui_run_deck_open) sfx_modal_open(); else sfx_modal_close();
			}
		} else if (client_state.phase >= PHASE_BIDDING && client_state.phase <= PHASE_PLAY) {
			ui_deck_tracker_open = !ui_deck_tracker_open;
			if (ui_deck_tracker_open) sfx_modal_open(); else sfx_modal_close();
		}
	}
	if (keyboard_check_pressed(vk_escape)) {
		if (is_connected && client_state != undefined) {
			if (ui_run_deck_open) {
				ui_run_deck_open = false;
				ui_run_deck_remove_mode = false;
				sfx_modal_close();
			} else if (ui_help_open) {
				ui_help_open = false;
				sfx_modal_close();
			} else {
				esc_menu_open = !esc_menu_open;
				ui_music_dragging = false;
				ui_volume_dragging = false;
				if (esc_menu_open) sfx_modal_open(); else sfx_modal_close();
			}
		} else if (ui_menu_modal != "") {
			ui_menu_modal = "";
			ui_focus_field = "";
			ui_music_dragging = false;
			ui_volume_dragging = false;
			sfx_modal_close();
		}
	}

	// 3. Spacebar ready shortcut on Reveal / Game Over
	if (is_connected && client_state != undefined && !esc_menu_open && !ui_help_open && !ui_run_deck_open && !client_state.match_paused && ui_focus_field == "" && reveal_finale_done) {
		if (keyboard_check_pressed(vk_space)) {
			var _am_ready = client_state.players[client_state.your_seat].ready_next;
			if (!_am_ready) {
				if (client_state.phase == PHASE_REVEAL) {
					net_client_send_action({ kind: "READY_NEXT_ROUND" });
					return;
				} else if (client_state.phase == PHASE_GAME_OVER) {
					net_client_send_action({ kind: "REMATCH_READY" });
					return;
				}
			}
		}
	}

	// 4. Text input focus + typing
	if (_click && !ui_music_dragging && !ui_volume_dragging) {
		for (var _i = array_length(ui_input_rects) - 1; _i >= 0; _i--) {
			var _ir = ui_input_rects[_i];
			if (ui_point_in_rect(ui_mx, ui_my, _ir.x, _ir.y, _ir.x + _ir.w, _ir.y + _ir.h)) {
				ui_focus_field = _ir.field_id;
				keyboard_string = "";
				break;
			}
		}
	}
	ui_process_text_typing();

	// 5. Audio slider dragging
	if (_click) {
		for (var _s = array_length(ui_slider_rects) - 1; _s >= 0; _s--) {
			var _sr = ui_slider_rects[_s];
			if (ui_point_in_rect(ui_mx, ui_my, _sr.x - 8, _sr.y - 10, _sr.x + _sr.w + 8, _sr.y + _sr.h + 10)) {
				if (_sr.id == "music") ui_music_dragging = true;
				else if (_sr.id == "sfx") ui_volume_dragging = true;
				break;
			}
		}
	}
	if (ui_music_dragging) {
		var _msr = undefined;
		for (var _s = 0; _s < array_length(ui_slider_rects); _s++) {
			if (ui_slider_rects[_s].id == "music") { _msr = ui_slider_rects[_s]; break; }
		}
		if (_held && _msr != undefined) {
			audio_set_music_volume(clamp((ui_mx - _msr.x) / max(1, _msr.w), 0, 1), false);
		} else {
			ui_music_dragging = false;
			audio_save_settings();
		}
	}
	if (ui_volume_dragging) {
		var _ssr = undefined;
		for (var _s = 0; _s < array_length(ui_slider_rects); _s++) {
			if (ui_slider_rects[_s].id == "sfx") { _ssr = ui_slider_rects[_s]; break; }
		}
		if (_held && _ssr != undefined) {
			audio_set_sfx_volume(clamp((ui_mx - _ssr.x) / max(1, _ssr.w), 0, 1), false);
		} else {
			ui_volume_dragging = false;
			audio_save_settings();
			sfx_click_ui();
		}
	}

	// 6. Button hover & click dispatch (reverse draw order = top-most wins)
	ui_hovered_btn_id = "";
	if (!ui_music_dragging && !ui_volume_dragging) {
		for (var _b = array_length(ui_btn_rects) - 1; _b >= 0; _b--) {
			var _br = ui_btn_rects[_b];
			if (_br.enabled && ui_point_in_rect(ui_mx, ui_my, _br.x, _br.y, _br.x + _br.w, _br.y + _br.h)) {
				ui_hovered_btn_id = _br.id;
				if (_click) {
					sfx_click_ui();
					var _act_id = _br.id;
					ui_clear_interactive_rects();
					ui_dispatch_button(_act_id);
					return;
				}
				break;
			}
		}
	}
	if (ui_hovered_btn_id != "" && ui_hovered_btn_id != ui_hovered_btn_prev) {
		sfx_hover_ui_btn();
	}
	ui_hovered_btn_prev = ui_hovered_btn_id;

	// 7. Hand card hover, deterministic preview cache, click & 1-6 shortcuts
	hovered_card_uid = -1;
	var _modal_blocking = esc_menu_open || ui_help_open || ui_run_deck_open || ui_music_dragging || ui_volume_dragging;
	if (is_connected && client_state != undefined && !_modal_blocking && !client_state.match_paused) {
		var _st = client_state;
		if ((_st.phase >= PHASE_BIDDING && _st.phase <= PHASE_PLAY) || _st.phase == PHASE_BLIND_BID) {
			var _hand = _st.my_hand;
			var _n = array_length(_hand);
			var _hl = ui_get_hand_layout(_n);
			var _hovered_card_obj = undefined;
			var _hovered_cx = _hl.px;
			var _hovered_cy = _hl.base_y + _hl.ch * 0.5;
			var _can_play = (_st.phase == PHASE_PLAY && _st.active_seat == _st.your_seat);

			for (var _i = 0; _i < _n; _i++) {
				var _cx_left = _hl.start_x + _i * (_hl.cw + _hl.gap);
				if (ui_point_in_rect(ui_mx, ui_my, _cx_left, _hl.base_y - 34, _cx_left + _hl.cw, _hl.base_y + _hl.ch)) {
					hovered_card_uid = _hand[_i].uid;
					_hovered_card_obj = _hand[_i];
					_hovered_cx = _cx_left + _hl.cw * 0.5;
				}
			}

			if (hovered_card_uid != prev_hovered_card_uid) {
				if (hovered_card_uid >= 0) sfx_hover_card();
				prev_hovered_card_uid = hovered_card_uid;
			}

			if (_can_play) {
				if (_hovered_card_obj != undefined && _click) {
					last_click_card_x = _hovered_cx;
					last_click_card_y = _hovered_cy;
					last_click_card_valid = true;
					net_client_send_action({ kind: "PLAY_CARD", card_uid: _hovered_card_obj.uid });
					return;
				}
				if (ui_focus_field == "") {
					for (var _i = 0; _i < min(_n, 6); _i++) {
						if (keyboard_check_pressed(ord(string(_i + 1)))) {
							last_click_card_x = _hl.start_x + _i * (_hl.cw + _hl.gap) + _hl.cw * 0.5;
							last_click_card_y = _hovered_cy;
							last_click_card_valid = true;
							net_client_send_action({ kind: "PLAY_CARD", card_uid: _hand[_i].uid });
							return;
						}
					}
				}
				if (hovered_card_uid != ui_hover_preview_uid) {
					ui_hover_preview_uid = hovered_card_uid;
					ui_hover_preview_cache = (_hovered_card_obj != undefined) ? tactical_eval_hover_preview(_st, _hovered_card_obj) : undefined;
				}
			} else if (ui_hover_preview_uid != -1) {
				ui_hover_preview_uid = -1;
				ui_hover_preview_cache = undefined;
			}
		} else if (ui_hover_preview_uid != -1) {
			ui_hover_preview_uid = -1;
			ui_hover_preview_cache = undefined;
		}
	} else if (ui_hover_preview_uid != -1) {
		ui_hover_preview_uid = -1;
		ui_hover_preview_cache = undefined;
	}
}
