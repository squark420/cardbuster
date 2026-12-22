/// @description Server networking packets, connection/disconnect lifecycle, view builder, and state broadcast

function server_count_connected() {
	var _cnt = 0;
	for (var _s = 0; _s < 4; _s++) {
		if (srv.seats[_s].connected) _cnt++;
	}
	return _cnt;
}

function server_find_seat_by_socket(_sock_id) {
	for (var _s = 0; _s < 4; _s++) {
		if (srv.seats[_s].connected && !srv.seats[_s].is_host_seat && !srv.seats[_s].is_bot && srv.seats[_s].sock_id == _sock_id) {
			return _s;
		}
	}
	return -1;
}

function server_make_unique_nick(_base_nick) {
	var _clean = string_trim(_base_nick);
	if (_clean == "") _clean = "Player";
	var _candidate = _clean;
	var _suffix = 2;
	while (true) {
		var _exists = false;
		for (var _s = 0; _s < 4; _s++) {
			if (srv.seats[_s].nick != "" && string_lower(srv.seats[_s].nick) == string_lower(_candidate)) {
				_exists = true;
				break;
			}
		}
		if (!_exists) return _candidate;
		_candidate = _clean + "_" + string(_suffix);
		_suffix++;
	}
}

function server_handle_network_packet(_sock_id, _pkt) {
	if (!is_struct(_pkt) || !variable_struct_exists(_pkt, "pkt_type")) return;

	if (_pkt.pkt_type == PKT_HELLO) {
		for (var _p = array_length(net_pending_sockets) - 1; _p >= 0; _p--) {
			if (net_pending_sockets[_p] == _sock_id) {
				array_delete(net_pending_sockets, _p, 1);
			}
		}

		if (!variable_struct_exists(_pkt, "protocol_version") || !is_numeric(_pkt.protocol_version) || is_bool(_pkt.protocol_version) || _pkt.protocol_version != PROTOCOL_VERSION) {
			net_send_packet(_sock_id, {
				pkt_type: PKT_REJECT,
				reason: "Incompatible game version (protocol v" + string(PROTOCOL_VERSION) + " required). Please update."
			});
			return;
		}

		var _nick_in = variable_struct_exists(_pkt, "nick") ? string_trim(string(_pkt.nick)) : "Player";
		if (_nick_in == "") _nick_in = "Player";

		if (srv.phase == PHASE_LOBBY) {
			var _free_seat = -1;
			for (var _s = 0; _s < 4; _s++) {
				if (!srv.seats[_s].connected) {
					_free_seat = _s;
					break;
				}
			}
			if (_free_seat < 0) {
				net_send_packet(_sock_id, { pkt_type: PKT_REJECT, reason: "Lobby is already full (4/4)." });
				return;
			}
			var _uniq = server_make_unique_nick(_nick_in);
			srv.seats[_free_seat].connected = true;
			srv.seats[_free_seat].sock_id = _sock_id;
			srv.seats[_free_seat].is_host_seat = false;
			srv.seats[_free_seat].is_bot = false;
			srv.seats[_free_seat].bot_style = "";
			srv.seats[_free_seat].nick = _uniq;
			srv.log_msg = _uniq + " joined the lobby.";
			net_send_packet(_sock_id, { pkt_type: PKT_WELCOME, seat: _free_seat, nick: _uniq, reconnected: false });
			server_broadcast_state();
			return;
		} else {
			var _re_seat = -1;
			for (var _s = 0; _s < 4; _s++) {
				if (!srv.seats[_s].connected && !srv.seats[_s].is_bot && string_lower(srv.seats[_s].nick) == string_lower(_nick_in)) {
					_re_seat = _s;
					break;
				}
			}
			if (_re_seat < 0) {
				net_send_packet(_sock_id, { pkt_type: PKT_REJECT, reason: "Match in progress - no disconnected slot for " + _nick_in });
				return;
			}
			srv.seats[_re_seat].connected = true;
			srv.seats[_re_seat].sock_id = _sock_id;
			srv.seats[_re_seat].is_host_seat = false;
			if (server_count_connected() == 4) {
				srv.match_paused = false;
				srv.pause_reason = "";
				srv.log_msg = srv.seats[_re_seat].nick + " reconnected! Match resumed.";
			} else {
				srv.pause_reason = "Waiting for remaining disconnected players...";
			}
			net_send_packet(_sock_id, { pkt_type: PKT_WELCOME, seat: _re_seat, nick: srv.seats[_re_seat].nick, reconnected: true });
			server_broadcast_state();
			return;
		}
	}

	if (_pkt.pkt_type == PKT_ACTION) {
		var _seat = server_find_seat_by_socket(_sock_id);
		if (_seat >= 0 && variable_struct_exists(_pkt, "action")) {
			server_handle_action(_seat, _pkt.action);
		}
	}
}

function server_on_socket_disconnect(_sock_id) {
	var _seat = server_find_seat_by_socket(_sock_id);
	if (_seat < 0) return;

	if (srv.phase == PHASE_LOBBY) {
		var _old_nick = srv.seats[_seat].nick;
		srv.seats[_seat].connected = false;
		srv.seats[_seat].sock_id = -1;
		srv.seats[_seat].nick = "";
		srv.log_msg = _old_nick + " left the lobby.";
	} else {
		srv.seats[_seat].connected = false;
		srv.seats[_seat].sock_id = -2;
		srv.match_paused = true;
		srv.pause_reason = "Player " + srv.seats[_seat].nick + " disconnected. Match paused - waiting for reconnect.";
		srv.log_msg = "PAUSED: disconnected " + srv.seats[_seat].nick;
	}
	server_broadcast_state();
}

function server_build_view_for_seat(_viewer_seat) {
	var _players_view = [];
	for (var _s = 0; _s < 4; _s++) {
		var _st = srv.seats[_s];
		array_push(_players_view, {
			seat: _s,
			team: seat_get_team(_s),
			connected: _st.connected,
			is_host_seat: _st.is_host_seat,
			is_bot: _st.is_bot,
			bot_style: _st.bot_style,
			nick: _st.nick,
			hand_count: array_length(_st.hand),
			passed: srv.bid_passed[_s],
			ready_next: _st.ready_next
		});
	}

	var _eval = stack_evaluate(srv.table_plays, srv.mod_id, srv.round_limit);
	var _table_view = [];
	for (var _i = 0; _i < array_length(srv.table_plays); _i++) {
		var _tp = srv.table_plays[_i];
		array_push(_table_view, {
			seat: _tp.seat,
			hidden: false,
			card: _tp.card,
			rolled_weight: _tp.rolled_weight,
			is_topdeck: _tp.is_topdeck,
			undone: _eval.undone_flags[_i],
			suppressed: _eval.suppressed_flags[_i]
		});
	}

	return {
		your_seat: _viewer_seat,
		host_seat: srv.host_seat,
		phase: srv.phase,
		mode_id: srv.mode_id,
		start_variant: srv.start_variant,
		start_hp: srv.start_hp,
		hp_stake: srv.hp_stake,
		max_stake: server_get_max_stake(),
		turn_timer_sec: srv.turn_timer_sec,
		timer_sec_left: ceil(max(0, srv.timer_sec_rem)),
		match_paused: srv.match_paused,
		pause_reason: srv.pause_reason,
		round_number: srv.round_number,
		round_starter: srv.round_starter,
		play_starter: srv.play_starter,
		forced_plays_left: srv.forced_plays_left,
		mod_id: srv.mod_id,
		team_hp: [srv.team_hp[0], srv.team_hp[1]],
		players: _players_view,
		my_hand: srv.seats[_viewer_seat].hand,
		draw_pile_count: array_length(srv.draw_pile),
		discard_pile_count: array_length(srv.discard_pile),
		deck_reshuffle_count: srv.deck_reshuffle_count,
		discard_pile_cards: srv.discard_pile,
		table_plays: _table_view,
		bank_visible: true,
		bank_value: _eval.bank,
		effective_limit: _eval.effective_limit,
		emp_active: _eval.emp_active,
		next_mult: _eval.next_mult,
		turn_dir: _eval.turn_dir,
		active_seat: srv.active_seat,
		current_bid: srv.current_bid,
		bid_winner: srv.bid_winner,
		round_limit: srv.round_limit,
		last_reveal: srv.last_reveal,
		winner_team: srv.winner_team,
		log_msg: srv.log_msg,
		log_history: variable_struct_exists(srv, "log_history") ? srv.log_history : [srv.log_msg],
		match_stats: variable_struct_exists(srv, "match_stats") ? srv.match_stats : undefined
	};
}

function server_broadcast_state() {
	for (var _s = 0; _s < 4; _s++) {
		var _st = srv.seats[_s];
		if (!_st.connected || _st.is_bot) continue;
		var _view = server_build_view_for_seat(_s);
		if (_st.is_host_seat) {
			client_apply_state(net_deep_clone(_view));
		} else if (_st.sock_id >= 0) {
			net_send_packet(_st.sock_id, {
				pkt_type: PKT_STATE,
				state: _view
			});
		}
	}
}
