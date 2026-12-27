/// @description TCP network transport helpers (Host-Client Listen Server) + client tactical cache

function net_load_settings() {
	if (file_exists("settings.ini")) {
		ini_open("settings.ini");
		var _n = string_trim(ini_read_string("network", "nick", local_nick));
		var _ip = string_trim(ini_read_string("network", "ip", connect_ip));
		var _p = string_digits(ini_read_string("network", "port", connect_port_str));
		ini_close();
		if (_n != "") local_nick = string_copy(_n, 1, 16);
		if (_ip != "") connect_ip = string_copy(_ip, 1, 40);
		if (_p != "") connect_port_str = string_copy(_p, 1, 5);
	}
}

function net_save_settings() {
	ini_open("settings.ini");
	ini_write_string("network", "nick", local_nick);
	ini_write_string("network", "ip", connect_ip);
	ini_write_string("network", "port", connect_port_str);
	ini_close();
}

function net_init() {
	is_host = false;
	is_connected = false;
	local_prev_seat = -1;
	net_server_sock = -1;
	net_client_sock = -1;
	net_pending_sockets = [];
	my_seat = -1;
	local_nick = "Player_" + string(irandom_range(100, 999));
	connect_ip = "127.0.0.1";
	connect_port_str = string(GAME_PORT_DEFAULT);
	status_banner = "";
	client_state = undefined;
	net_load_settings();
}

function net_send_packet(_sock_id, _pkt) {
	if (_sock_id < 0) return;
	var _json = json_stringify(_pkt);
	var _buf = buffer_create(256, buffer_grow, 1);
	buffer_seek(_buf, buffer_seek_start, 0);
	buffer_write(_buf, buffer_string, _json);
	network_send_packet(_sock_id, _buf, buffer_tell(_buf));
	buffer_delete(_buf);
}

function net_deep_clone(_struct) {
	return json_parse(json_stringify(_struct));
}

function net_close_all() {
	if (net_server_sock >= 0) {
		network_destroy(net_server_sock);
		net_server_sock = -1;
	}
	if (net_client_sock >= 0) {
		network_destroy(net_client_sock);
		net_client_sock = -1;
	}
	net_pending_sockets = [];
	is_host = false;
	is_connected = false;
	local_prev_seat = -1;
	my_seat = -1;
	client_state = undefined;
	esc_menu_open = false;
	ui_help_open = false;
	ui_music_dragging = false;
	ui_volume_dragging = false;
	ui_input_blocked = false;
	ui_deck_tracker_open = false;
	ui_run_deck_open = false;
	ui_run_deck_remove_mode = false;
	ui_history_open = false;
	ui_menu_modal = "";
	ui_help_tab = 0;
	ui_tracker_cache = undefined;
	ui_hover_preview_cache = undefined;
	ui_hover_preview_uid = -1;
	ui_btn_rects = [];
	ui_slider_rects = [];
	ui_input_rects = [];
	if (variable_instance_exists(id, "anim_hand_map")) {
		anim_reset_match();
	}
}

function net_start_solo_bots() {
	net_save_settings();
	net_close_all();
	is_host = true;
	is_connected = true;
	server_init_match(local_nick);
	my_seat = 0;
	server_handle_action(0, { kind: "TOGGLE_SOLO_BOTS" });
	status_banner = "";
	return true;
}

function net_start_roguelike_solo() {
	net_save_settings();
	net_close_all();
	is_host = true;
	is_connected = true;
	server_init_match(local_nick);
	my_seat = 0;
	rg_start_run();
	status_banner = "";
	return true;
}

function net_start_host(_port) {
	net_save_settings();
	net_close_all();
	var _srv = network_create_server(network_socket_tcp, _port, 8);
	if (_srv < 0) {
		status_banner = "Error: could not open TCP server on port " + string(_port);
		return false;
	}
	net_server_sock = _srv;
	is_host = true;
	is_connected = true;
	server_init_match(local_nick);
	my_seat = 0;
	status_banner = "Hosting on port " + string(_port);
	server_broadcast_state();
	return true;
}

function net_start_client(_ip, _port) {
	net_save_settings();
	net_close_all();
	var _sock = network_create_socket(network_socket_tcp);
	if (_sock < 0) {
		status_banner = "Error creating TCP socket.";
		return false;
	}
	net_client_sock = _sock;
	is_host = false;
	is_connected = false;
	status_banner = "Connecting to " + _ip + ":" + string(_port) + "...";
	network_connect_async(_sock, _ip, _port);
	return true;
}

function net_client_send_action(_action) {
	if (is_host) {
		server_handle_action(my_seat, net_deep_clone(_action));
		return;
	}
	if (net_client_sock >= 0 && is_connected) {
		net_send_packet(net_client_sock, {
			pkt_type: PKT_ACTION,
			action: _action
		});
	}
}

function net_handle_async_event() {
	var _ev_type = async_load[? "type"];
	var _ev_sock = async_load[? "id"];

	if (is_host) {
		if (_ev_type == network_type_connect) {
			var _new_sock = async_load[? "socket"];
			array_push(net_pending_sockets, _new_sock);
			return;
		}
		if (_ev_type == network_type_disconnect) {
			var _dc_sock = async_load[? "socket"];
			for (var _p = array_length(net_pending_sockets) - 1; _p >= 0; _p--) {
				if (net_pending_sockets[_p] == _dc_sock) {
					array_delete(net_pending_sockets, _p, 1);
				}
			}
			server_on_socket_disconnect(_dc_sock);
			return;
		}
		if (_ev_type == network_type_data) {
			var _rbuf = async_load[? "buffer"];
			buffer_seek(_rbuf, buffer_seek_start, 0);
			var _json_str = buffer_read(_rbuf, buffer_string);
			try {
				var _pkt = json_parse(_json_str);
				server_handle_network_packet(_ev_sock, _pkt);
			} catch (_err) {
				// Ignore malformed packet
			}
			return;
		}
	} else {
		if (_ev_type == network_type_non_blocking_connect) {
			var _ok = async_load[? "succeeded"];
			if (_ok) {
				is_connected = true;
				status_banner = "Connected, sending nickname...";
				net_send_packet(net_client_sock, {
					pkt_type: PKT_HELLO,
					protocol_version: PROTOCOL_VERSION,
					nick: local_nick
				});
			} else {
				status_banner = "Failed to connect to host.";
				net_close_all();
			}
			return;
		}
		if (_ev_type == network_type_disconnect) {
			status_banner = "Disconnected from host.";
			net_close_all();
			return;
		}
		if (_ev_type == network_type_data) {
			var _rbuf = async_load[? "buffer"];
			buffer_seek(_rbuf, buffer_seek_start, 0);
			var _json_str = buffer_read(_rbuf, buffer_string);
			try {
				var _pkt = json_parse(_json_str);
				client_handle_network_packet(_pkt);
			} catch (_err) {
				// Ignore malformed packet
			}
			return;
		}
	}
}

function client_handle_network_packet(_pkt) {
	if (!is_struct(_pkt) || !variable_struct_exists(_pkt, "pkt_type")) return;
	switch (_pkt.pkt_type) {
		case PKT_WELCOME:
			my_seat = _pkt.seat;
			if (variable_struct_exists(_pkt, "nick")) {
				local_nick = _pkt.nick;
			}
			status_banner = _pkt.reconnected ? "Reconnected to match!" : "Joined the lobby.";
			break;
		case PKT_REJECT:
			status_banner = "Rejected: " + string(_pkt.reason);
			net_close_all();
			break;
		case PKT_STATE:
			client_apply_state(_pkt.state);
			break;
		case PKT_TIMER:
			if (variable_struct_exists(_pkt, "timer_sec_left")) {
				client_apply_timer(_pkt.timer_sec_left);
			}
			break;
	}
}

function client_apply_timer(_sec) {
	if (client_state == undefined) return;
	client_state.timer_sec_left = _sec;
	anim_on_timer_tick(_sec);
}

function client_apply_state(_state) {
	var _prev_state = client_state;
	client_state = _state;
	if (variable_struct_exists(_state, "your_seat")) {
		my_seat = _state.your_seat;
	}
	var _phase_changed = variable_struct_exists(_state, "phase") && (_state.phase != local_prev_phase);
	var _seat_changed = variable_struct_exists(_state, "your_seat") && (_state.your_seat != local_prev_seat);
	var _mid = variable_struct_exists(_state, "mod_id") ? _state.mod_id : MOD_HOT_START;
	var _is_rg_st = (variable_struct_exists(_state, "mode_id") && _state.mode_id == MODE_ROGUELIKE);
	var _min_lim = _is_rg_st ? rg_get_limit_bounds(_mid).min_lim : modifier_get_min_limit(_mid);
	var _max_lim = _is_rg_st
		? ((variable_struct_exists(_state, "boss_limit_max") && _state.boss_limit_max > 0) ? _state.boss_limit_max : rg_get_limit_bounds(_mid).max_lim)
		: modifier_get_max_limit(_mid);
	if (_min_lim > _max_lim) _min_lim = _max_lim;

	var _max_stake = variable_struct_exists(_state, "max_stake") ? max(1, _state.max_stake) : STAKE_MAX;

	if (_phase_changed || _seat_changed) {
		ui_run_deck_remove_mode = false;
		ui_starter_choice = 0;
		var _cb = variable_struct_exists(_state, "current_bid") ? _state.current_bid : 0;
		ui_bid_input = clamp(_cb + 1, 1, _max_stake);
		ui_limit_input = clamp(_is_rg_st ? 12 : 14, _min_lim, _max_lim);
		if (variable_struct_exists(_state, "phase")) local_prev_phase = _state.phase;
		if (variable_struct_exists(_state, "your_seat")) local_prev_seat = _state.your_seat;
	} else if (variable_struct_exists(_state, "phase") && _state.phase == PHASE_BIDDING) {
		ui_bid_input = clamp(ui_bid_input, min(_state.current_bid + 1, _max_stake), _max_stake);
	}

	// Recompute Deck Tracker cache ONCE per state update (never in Step/Draw)
	ui_hover_preview_uid = -1;
	ui_hover_preview_cache = undefined;
	if (!_is_rg_st && variable_struct_exists(_state, "phase") && _state.phase >= PHASE_BIDDING && _state.phase <= PHASE_PLAY) {
		ui_tracker_cache = tactical_build_deck_tracker(_state);
	} else {
		ui_tracker_cache = undefined;
	}

	anim_on_state_received(_prev_state, _state);
}
