/// @description Tick host turn timer, audio cooldowns, procedural animations, scaling, fullscreen, and ESC menu

if (keyboard_check_pressed(vk_f11) || (keyboard_check(vk_alt) && keyboard_check_pressed(vk_enter))) {
	ui_toggle_fullscreen();
}

ui_sync_display_scaling();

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
		ui_music_dragging = false;
		ui_volume_dragging = false;
	}
}

if (ui_focus_field == "" && is_connected && client_state != undefined && client_state.phase >= PHASE_BIDDING && client_state.phase <= PHASE_PLAY && keyboard_check_pressed(ord("L"))) {
	ui_history_open = !ui_history_open;
}

if (is_connected && client_state != undefined && (client_state.mode_id == MODE_COUNTING || client_state.mode_id == MODE_BLUFF) && client_state.phase >= PHASE_BIDDING && client_state.phase <= PHASE_PLAY && keyboard_check_pressed(vk_tab)) {
	ui_deck_tracker_open = !ui_deck_tracker_open;
}

if (keyboard_check_pressed(vk_escape)) {
	if (is_connected && client_state != undefined) {
		if (ui_help_open) {
			ui_help_open = false;
		} else {
			esc_menu_open = !esc_menu_open;
			ui_music_dragging = false;
			ui_volume_dragging = false;
		}
	} else if (ui_menu_modal != "") {
		ui_menu_modal = "";
		ui_focus_field = "";
		ui_music_dragging = false;
		ui_volume_dragging = false;
	}
}

server_tick_timer();
server_tick_bots();
audio_sfx_step();
anim_step();
discord_rpc_controller_step();
