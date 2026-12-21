/// @description Discord Rich Presence integration (CardBuster)

#macro DISCORD_APP_ID "1584688317587530011"
#macro DISCORD_ASSET_LOGO "karcianka_logo"
#macro DISCORD_ASSET_COUNTING "icon_counting"
#macro DISCORD_ASSET_BLUFF "icon_bluff"
#macro DISCORD_ASSET_LOBBY "icon_lobby"
#macro DISCORD_PARTY_MAX 4
#macro DISCORD_POLL_INTERVAL_FRAMES 15
#macro DISCORD_MIN_SEND_INTERVAL_MS 1000

function discord_unix_now() {
	var _prev_tz = date_get_timezone();
	date_set_timezone(timezone_utc);
	var _now = date_current_datetime();
	var _epoch = date_create_datetime(1970, 1, 1, 0, 0, 0);
	var _sec = int64(floor(date_second_span(_epoch, _now)));
	date_set_timezone(_prev_tz);
	return _sec;
}

function discord_mode_label(_mode_id) {
	switch (_mode_id) {
		case MODE_COUNTING: return "Liczenie";
		case MODE_BLUFF:    return "Blefy";
	}
	return "Liczenie";
}

function discord_phase_label(_phase) {
	switch (_phase) {
		case PHASE_BIDDING:    return "Licytacja";
		case PHASE_SEMI_TRADE: return "Wymiana";
		case PHASE_SET_LIMIT:  return "Ustalanie limitu";
		case PHASE_PLAY:       return "Zagrywanie";
		case PHASE_REVEAL:     return "Odsłonięcie";
	}
	return "";
}

function discord_modifier_name(_mod_id) {
	switch (_mod_id) {
		case MOD_HOT_START:     return "Gorący Start";
		case MOD_HIGH_FLOOR:    return "Wysoki Próg";
		case MOD_HEAVY_ZEROS:   return "Ciężkie Zera";
		case MOD_OVERLOAD:      return "Przeciążenie";
		case MOD_SHORT_CIRCUIT: return "Zwarcie";
		case MOD_SPECIAL_ECHO:  return "Echo Specjalek";
	}
	return modifier_get(_mod_id).name;
}

function discord_count_players(_st) {
	var _cnt = 0;
	if (variable_struct_exists(_st, "players") && is_array(_st.players)) {
		for (var _i = 0; _i < array_length(_st.players); _i++) {
			if (is_struct(_st.players[_i]) && variable_struct_exists(_st.players[_i], "connected") && _st.players[_i].connected) {
				_cnt++;
			}
		}
	}
	return clamp(_cnt, 1, DISCORD_PARTY_MAX);
}

function discord_build_activity(_now_unix) {
	var _bucket = 0;
	if (is_connected && client_state != undefined) {
		if (client_state.phase == PHASE_LOBBY) {
			_bucket = 1;
		} else if (client_state.phase >= PHASE_BIDDING && client_state.phase <= PHASE_REVEAL) {
			_bucket = 2;
		} else if (client_state.phase == PHASE_GAME_OVER) {
			_bucket = 3;
		}
	}

	if (_bucket != discord_last_bucket) {
		if (_bucket == 1) {
			discord_lobby_start = _now_unix;
			discord_match_start = int64(0);
		} else if (_bucket == 2) {
			discord_match_start = _now_unix;
			discord_lobby_start = int64(0);
		} else {
			discord_lobby_start = int64(0);
			discord_match_start = int64(0);
		}
		discord_last_bucket = _bucket;
	}

	if (_bucket == 0) {
		return {
			details: "W menu głównym",
			assets: {
				large_image: DISCORD_ASSET_LOGO,
				large_text: "CardBuster — Karcianka 2v2"
			},
			timestamps: {
				start: int64(discord_session_start)
			}
		};
	}

	var _st = client_state;
	var _mode_lbl = discord_mode_label(_st.mode_id);
	var _variant_lbl = start_variant_get_name(_st.start_variant);
	var _players = int64(discord_count_players(_st));
	var _mode_icon = (_st.mode_id == MODE_BLUFF) ? DISCORD_ASSET_BLUFF : DISCORD_ASSET_COUNTING;

	if (_bucket == 1) {
		return {
			details: "Lobby 2v2 — " + _mode_lbl,
			state: "Oczekiwanie na graczy",
			assets: {
				large_image: DISCORD_ASSET_LOGO,
				large_text: "CardBuster — Karcianka 2v2",
				small_image: DISCORD_ASSET_LOBBY,
				small_text: _variant_lbl
			},
			party: {
				id: "cardbuster_lobby",
				size: [_players, int64(DISCORD_PARTY_MAX)]
			},
			timestamps: {
				start: int64(discord_lobby_start)
			}
		};
	}

	var _hp0 = _st.team_hp[0];
	var _hp1 = _st.team_hp[1];

	if (_bucket == 2) {
		var _phase_lbl = discord_phase_label(_st.phase);
		var _mod_lbl = discord_modifier_name(_st.mod_id);
		return {
			details: _mode_lbl + " | Runda " + string(_st.round_number),
			state: _phase_lbl + " • HP " + string(_hp0) + "–" + string(_hp1),
			assets: {
				large_image: DISCORD_ASSET_LOGO,
				large_text: "Modyfikator: " + _mod_lbl,
				small_image: _mode_icon,
				small_text: _variant_lbl
			},
			party: {
				id: "cardbuster_match",
				size: [_players, int64(DISCORD_PARTY_MAX)]
			},
			timestamps: {
				start: int64(discord_match_start)
			}
		};
	}

	return {
		details: "Koniec meczu — " + _mode_lbl,
		state: "Wynik końcowy: HP " + string(_hp0) + "–" + string(_hp1),
		assets: {
			large_image: DISCORD_ASSET_LOGO,
			large_text: "CardBuster — Karcianka 2v2",
			small_image: _mode_icon,
			small_text: _variant_lbl
		},
		party: {
			id: "cardbuster_gameover",
			size: [_players, int64(DISCORD_PARTY_MAX)]
		}
	};
}

function discord_rpc_controller_init() {
	discord_session_start = discord_unix_now();
	discord_lobby_start = int64(0);
	discord_match_start = int64(0);
	discord_last_bucket = -1;
	discord_last_json = "";
	discord_last_sent_ms = -DISCORD_MIN_SEND_INTERVAL_MS;
	discord_poll_frame = 0;
	discord_was_ready = false;

	discord_rpc_init(DISCORD_APP_ID);
}

function discord_rpc_controller_step() {
	discord_poll_frame++;
	if (discord_poll_frame < DISCORD_POLL_INTERVAL_FRAMES) {
		return;
	}
	discord_poll_frame = 0;

	discord_rpc_poll();
	var _ready = (discord_rpc_is_ready() >= 0.5);
	if (_ready && !discord_was_ready) {
		discord_last_json = "";
	}
	discord_was_ready = _ready;

	var _activity = discord_build_activity(discord_unix_now());
	var _json = json_stringify(_activity);
	if (_json != discord_last_json) {
		if (!_ready) {
			discord_rpc_set_activity(_json);
			discord_last_json = _json;
		} else if (discord_last_json == "" || (current_time - discord_last_sent_ms >= DISCORD_MIN_SEND_INTERVAL_MS)) {
			discord_rpc_set_activity(_json);
			discord_last_json = _json;
			discord_last_sent_ms = current_time;
		}
	}
}

function discord_rpc_controller_cleanup() {
	discord_rpc_shutdown();
}
