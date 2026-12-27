/// @description Audio Engine v3: AudioBuses + LPF2 DSP, crossfade playlist (6 OGG tracks), perceptual curves, tension loop, stereo panning, 2-layer SFX queue, anti-spam cooldowns

function audio_music_gain_curve(_vol) {
	// Perceptual curve + bus trim so 50% slider ~= previous 10-15% level on -20 LUFS tracks
	var _v = clamp(_vol, 0.0, 1.0);
	return power(_v, 2.0) * 0.55;
}

function audio_sfx_gain_curve(_vol) {
	var _v = clamp(_vol, 0.0, 1.0);
	return power(_v, 1.8);
}

function audio_load_settings() {
	music_volume = 0.50;
	sfx_volume = 0.80;
	audio_muted = false;
	if (file_exists("settings.ini")) {
		ini_open("settings.ini");
		music_volume = clamp(ini_read_real("audio", "music_volume", 0.50), 0.0, 1.0);
		sfx_volume = clamp(ini_read_real("audio", "sfx_volume", 0.80), 0.0, 1.0);
		audio_muted = (ini_read_real("audio", "muted", 0) >= 0.5);
		ini_close();
	}
}

function audio_save_settings() {
	ini_open("settings.ini");
	ini_write_real("audio", "music_volume", music_volume);
	ini_write_real("audio", "sfx_volume", sfx_volume);
	ini_write_real("audio", "muted", audio_muted ? 1 : 0);
	ini_close();
}

function audio_build_playlist() {
	music_tracks = [];
	music_track_names = [];
	var _candidates = [
		{ name: "snd_music_theme", label: "Track 2" },
		{ name: "snd_music_1",     label: "Track 1" },
		{ name: "snd_music_3",     label: "Track 3" },
		{ name: "snd_music_4",     label: "Track 4" },
		{ name: "snd_music_5",     label: "Track 5" },
		{ name: "snd_music_6",     label: "Track 6" }
	];
	for (var _i = 0; _i < array_length(_candidates); _i++) {
		var _idx = asset_get_index(_candidates[_i].name);
		if (_idx >= 0 && audio_exists(_idx)) {
			array_push(music_tracks, _idx);
			array_push(music_track_names, _candidates[_i].label);
		}
	}
	// Shuffle playlist order (Fisher-Yates)
	for (var _k = array_length(music_tracks) - 1; _k > 0; _k--) {
		var _j = irandom(_k);
		var _tmp_t = music_tracks[_k];
		music_tracks[_k] = music_tracks[_j];
		music_tracks[_j] = _tmp_t;
		var _tmp_n = music_track_names[_k];
		music_track_names[_k] = music_track_names[_j];
		music_track_names[_j] = _tmp_n;
	}
}

function audio_get_track_label() {
	var _n = array_length(music_tracks);
	if (_n <= 0) return "No tracks";
	var _i = clamp(music_track_idx, 0, _n - 1);
	return music_track_names[_i] + " (" + string(_i + 1) + "/" + string(_n) + ")";
}

function audio_apply_music_gain(_fade_ms = 0) {
	if (music_inst >= 0 && audio_is_playing(music_inst)) {
		var _target = audio_muted ? 0.0 : (audio_music_gain_curve(music_volume) * music_duck_factor);
		audio_sound_gain(music_inst, _target, _fade_ms);
	}
}

function audio_set_music_duck(_factor) {
	music_duck_target = clamp(_factor, 0.25, 1.0);
}

function audio_set_music_lpf(_target_hz) {
	music_lpf_target = clamp(_target_hz, 350.0, 20000.0);
}

function audio_set_music_state(_state) {
	music_state = _state;
}

function audio_set_tension(_level) {
	tension_target = clamp(_level, 0.0, 1.0);
}

function audio_start_music(_fade_ms = 650) {
	var _n = array_length(music_tracks);
	if (_n <= 0) return;
	if (music_inst >= 0 && audio_is_playing(music_inst)) {
		audio_apply_music_gain(_fade_ms);
		return;
	}
	music_track_idx = clamp(music_track_idx, 0, _n - 1);
	var _snd = music_tracks[music_track_idx];
	var _target = audio_muted ? 0.0 : (audio_music_gain_curve(music_volume) * music_duck_factor);
	if (music_em >= 0) {
		music_inst = audio_play_sound_on(music_em, _snd, false, 1, 0.0, 0, 1.0);
	} else {
		music_inst = audio_play_sound(_snd, 1, false, 0.0, 0, 1.0);
	}
	if (music_inst >= 0) {
		audio_sound_gain(music_inst, _target, _fade_ms);
	}
}

function audio_next_track(_fade_ms = 650) {
	var _n = array_length(music_tracks);
	if (_n <= 0) return;

	// Clean up any previously fading-out instance first
	if (music_fadeout_inst >= 0 && audio_is_playing(music_fadeout_inst)) {
		audio_stop_sound(music_fadeout_inst);
	}
	music_fadeout_inst = -1;
	music_fadeout_timer = 0;

	// Smooth crossfade out current track
	if (music_inst >= 0 && audio_is_playing(music_inst)) {
		music_fadeout_inst = music_inst;
		audio_sound_gain(music_fadeout_inst, 0.0, _fade_ms);
		music_fadeout_timer = ceil((_fade_ms / 1000.0) * 60.0) + 4;
	}
	music_inst = -1;
	music_track_idx = (music_track_idx + 1) mod _n;
	audio_start_music(_fade_ms);
}

function audio_sfx_init() {
	audio_load_settings();
	sfx_hover_cd = 0;
	sfx_ui_hover_cd = 0;
	sfx_card_land_cd = 0;
	sfx_queue = [];
	sfx_last_timer_tick = -1;
	audio_fixed_accum = 0.0;

	music_inst = -1;
	music_fadeout_inst = -1;
	music_fadeout_timer = 0;
	music_track_idx = 0;
	music_duck_factor = 1.0;
	music_duck_target = 1.0;
	music_lpf_freq = 20000.0;
	music_lpf_target = 20000.0;
	music_state = "MENU";

	tension_inst = -1;
	tension_target = 0.0;
	tension_gain_lerp = 0.0;

	audio_build_playlist();

	audio_set_master_gain(0, 1.0);
	audio_falloff_set_model(audio_falloff_none);
	audio_listener_position(0, 0, 0);
	audio_listener_orientation(0, 0, 1, 0, 1, 0);

	// Native GM LTS 2026 Audio Buses + Dynamic LPF2 on Music Bus
	bus_music = audio_bus_create();
	music_lpf_fx = audio_effect_create(AudioEffectType.LPF2, {
		cutoff: 20000,
		q: 0.8,
		bypass: false
	});
	bus_music.effects[0] = music_lpf_fx;

	bus_sfx_table = audio_bus_create();
	bus_sfx_table.gain = 0.85;

	bus_sfx_ui = audio_bus_create();
	bus_sfx_ui.gain = 0.90;

	// Emitters routed through their respective buses
	music_em = audio_emitter_create();
	audio_emitter_bus(music_em, bus_music);
	audio_emitter_position(music_em, 0.0, 0, 1.0);

	sfx_em_left = audio_emitter_create();
	audio_emitter_bus(sfx_em_left, bus_sfx_table);
	audio_emitter_position(sfx_em_left, -0.55, 0, 0.8);

	sfx_em_center = audio_emitter_create();
	audio_emitter_bus(sfx_em_center, bus_sfx_table);
	audio_emitter_position(sfx_em_center, 0.0, 0, 1.0);

	sfx_em_right = audio_emitter_create();
	audio_emitter_bus(sfx_em_right, bus_sfx_table);
	audio_emitter_position(sfx_em_right, 0.55, 0, 0.8);

	sfx_em_ui = audio_emitter_create();
	audio_emitter_bus(sfx_em_ui, bus_sfx_ui);
	audio_emitter_position(sfx_em_ui, 0.0, 0, 1.0);

	// Build 4-variant arrays for tactile card slides & placements
	sfx_card_place_pool = [];
	sfx_card_slide_pool = [];
	var _place_names = ["snd_card_place_1", "snd_card_place_2", "snd_card_place_3", "snd_card_place_4"];
	var _slide_names = ["snd_card_slide_1", "snd_card_slide_2", "snd_card_slide_3", "snd_card_slide_4"];
	for (var _i = 0; _i < 4; _i++) {
		var _pi = asset_get_index(_place_names[_i]);
		if (_pi >= 0 && audio_exists(_pi)) array_push(sfx_card_place_pool, _pi);
		var _si = asset_get_index(_slide_names[_i]);
		if (_si >= 0 && audio_exists(_si)) array_push(sfx_card_slide_pool, _si);
	}

	// Optional override slots for future SFX packs
	sfx_ext_slots = {
		skip:      asset_get_index("snd_fx_skip"),
		clamp_c:   asset_get_index("snd_fx_clamp"),
		emp:       asset_get_index("snd_fx_emp"),
		mirror:    asset_get_index("snd_fx_mirror"),
		surge_pos: asset_get_index("snd_fx_surge_pos"),
		surge_neg: asset_get_index("snd_fx_surge_neg"),
		null_c:    asset_get_index("snd_fx_null")
	};

	audio_start_music(650);
}

function audio_cleanup() {
	if (variable_instance_exists(id, "music_inst") && music_inst >= 0 && audio_is_playing(music_inst)) {
		audio_stop_sound(music_inst);
		music_inst = -1;
	}
	if (variable_instance_exists(id, "music_fadeout_inst") && music_fadeout_inst >= 0 && audio_is_playing(music_fadeout_inst)) {
		audio_stop_sound(music_fadeout_inst);
		music_fadeout_inst = -1;
	}
	if (variable_instance_exists(id, "tension_inst") && tension_inst >= 0 && audio_is_playing(tension_inst)) {
		audio_stop_sound(tension_inst);
		tension_inst = -1;
	}
	if (variable_instance_exists(id, "music_em") && music_em >= 0) {
		audio_emitter_free(music_em);
		music_em = -1;
	}
	if (variable_instance_exists(id, "sfx_em_left") && sfx_em_left >= 0) {
		audio_emitter_free(sfx_em_left);
		sfx_em_left = -1;
	}
	if (variable_instance_exists(id, "sfx_em_center") && sfx_em_center >= 0) {
		audio_emitter_free(sfx_em_center);
		sfx_em_center = -1;
	}
	if (variable_instance_exists(id, "sfx_em_right") && sfx_em_right >= 0) {
		audio_emitter_free(sfx_em_right);
		sfx_em_right = -1;
	}
	if (variable_instance_exists(id, "sfx_em_ui") && sfx_em_ui >= 0) {
		audio_emitter_free(sfx_em_ui);
		sfx_em_ui = -1;
	}
}

function audio_set_music_volume(_vol, _save = true) {
	music_volume = clamp(_vol, 0.0, 1.0);
	audio_apply_music_gain(0);
	if (_save) audio_save_settings();
}

function audio_set_sfx_volume(_vol, _save = true) {
	sfx_volume = clamp(_vol, 0.0, 1.0);
	if (_save) audio_save_settings();
}

function audio_toggle_mute() {
	audio_muted = !audio_muted;
	audio_apply_music_gain(0);
	if (audio_muted && tension_inst >= 0 && audio_is_playing(tension_inst)) {
		audio_sound_gain(tension_inst, 0.0, 40);
	}
	audio_save_settings();
}

function audio_pan_for_seat(_seat, _viewer_seat, _seat_count = 4) {
	if (_seat < 0 || _viewer_seat < 0) return 0;
	var _sc = clamp(floor(_seat_count), 2, 4);
	var _rel = ((_seat - _viewer_seat) mod _sc + _sc) mod _sc;
	if (_sc == 2) return 0;
	if (_sc == 3) {
		if (_rel == 1) return -1;
		if (_rel == 2) return 1;
		return 0;
	}
	if (_rel == 1) return -1;
	if (_rel == 3) return 1;
	return 0;
}

function sfx_play(_snd, _gain, _pitch, _pan = 0) {
	var _vol = audio_sfx_gain_curve(sfx_volume);
	if (audio_muted || _vol <= 0.001 || _snd < 0 || !audio_exists(_snd)) return;
	var _em = sfx_em_center;
	if (_pan < 0 && sfx_em_left >= 0) _em = sfx_em_left;
	else if (_pan > 0 && sfx_em_right >= 0) _em = sfx_em_right;

	if (_em >= 0) {
		audio_play_sound_on(_em, _snd, false, 10, _gain * _vol, 0, _pitch);
	} else {
		audio_play_sound(_snd, 10, false, _gain * _vol, 0, _pitch);
	}
}

function sfx_play_ui(_snd, _gain, _pitch = 1.0) {
	var _vol = audio_sfx_gain_curve(sfx_volume);
	if (audio_muted || _vol <= 0.001 || _snd < 0 || !audio_exists(_snd)) return;
	if (variable_instance_exists(id, "sfx_em_ui") && sfx_em_ui >= 0) {
		audio_play_sound_on(sfx_em_ui, _snd, false, 12, _gain * _vol, 0, _pitch);
	} else {
		audio_play_sound(_snd, 12, false, _gain * _vol, 0, _pitch);
	}
}

function sfx_queue_sound(_snd, _gain, _pitch, _pan = 0, _delay_frames = 3) {
	if (_snd < 0 || !audio_exists(_snd)) return;
	if (_delay_frames <= 0) {
		sfx_play(_snd, _gain, _pitch, _pan);
		return;
	}
	array_push(sfx_queue, {
		snd: _snd,
		gain: _gain,
		pitch: _pitch,
		pan: _pan,
		frames: _delay_frames
	});
}

function audio_sfx_step() {
	var _dt = min(delta_time / 1000000.0, 0.1);
	audio_fixed_accum = min(audio_fixed_accum + _dt, 0.1);
	var _step_sec = 1.0 / 60.0;
	var _ticks = 0;
	while (audio_fixed_accum >= _step_sec && _ticks < 4) {
		audio_fixed_accum -= _step_sec;
		_ticks++;

		if (sfx_hover_cd > 0) sfx_hover_cd--;
		if (sfx_ui_hover_cd > 0) sfx_ui_hover_cd--;
		if (sfx_card_land_cd > 0) sfx_card_land_cd--;

		for (var _i = array_length(sfx_queue) - 1; _i >= 0; _i--) {
			var _q = sfx_queue[_i];
			_q.frames--;
			if (_q.frames <= 0) {
				sfx_play(_q.snd, _q.gain, _q.pitch, _q.pan);
				array_delete(sfx_queue, _i, 1);
			}
		}

		if (music_fadeout_timer > 0) {
			music_fadeout_timer--;
			if (music_fadeout_timer <= 0) {
				if (music_fadeout_inst >= 0 && audio_is_playing(music_fadeout_inst)) {
					audio_stop_sound(music_fadeout_inst);
				}
				music_fadeout_inst = -1;
			}
		}

		if (abs(music_duck_factor - music_duck_target) > 0.005) {
			music_duck_factor = lerp(music_duck_factor, music_duck_target, 0.08);
			audio_apply_music_gain(0);
		} else if (music_duck_factor != music_duck_target) {
			music_duck_factor = music_duck_target;
			audio_apply_music_gain(0);
		}

		if (abs(music_lpf_freq - music_lpf_target) > 4.0) {
			music_lpf_freq = exp(lerp(ln(max(music_lpf_freq, 350.0)), ln(max(music_lpf_target, 350.0)), 0.14));
			if (variable_instance_exists(id, "music_lpf_fx")) {
				music_lpf_fx.cutoff = clamp(music_lpf_freq, 350.0, 20000.0);
			}
		} else if (music_lpf_freq != music_lpf_target) {
			music_lpf_freq = music_lpf_target;
			if (variable_instance_exists(id, "music_lpf_fx")) {
				music_lpf_fx.cutoff = clamp(music_lpf_freq, 350.0, 20000.0);
			}
		}

		var _t_goal = audio_muted ? 0.0 : (tension_target * 0.35 * audio_sfx_gain_curve(sfx_volume));
		tension_gain_lerp = lerp(tension_gain_lerp, _t_goal, 0.08);
		var _t_snd = asset_get_index("snd_amb_tension_loop");
		if (tension_gain_lerp > 0.005 && _t_snd >= 0 && audio_exists(_t_snd)) {
			if (tension_inst < 0 || !audio_is_playing(tension_inst)) {
				if (sfx_em_center >= 0) {
					tension_inst = audio_play_sound_on(sfx_em_center, _t_snd, true, 5, tension_gain_lerp, 0, 1.0);
				} else {
					tension_inst = audio_play_sound(_t_snd, 5, true, tension_gain_lerp, 0, 1.0);
				}
			} else {
				audio_sound_gain(tension_inst, tension_gain_lerp, 0);
			}
		} else if (tension_gain_lerp <= 0.002 && tension_inst >= 0) {
			if (audio_is_playing(tension_inst)) audio_stop_sound(tension_inst);
			tension_inst = -1;
		}

		if (array_length(music_tracks) > 0) {
			if (music_inst < 0 || !audio_is_playing(music_inst)) {
				audio_next_track(650);
			}
		}
	}
}

// ============================================================
// UI & SYSTEM SFX
// ============================================================
function sfx_hover_card() {
	if (sfx_hover_cd <= 0) {
		sfx_play_ui(snd_ui_hover, 0.34, random_range(0.96, 1.06));
		sfx_hover_cd = 4;
	}
}

function sfx_hover_ui_btn() {
	if (sfx_ui_hover_cd <= 0) {
		var _s = asset_get_index("snd_ui_btn_hover");
		if (_s >= 0 && audio_exists(_s)) {
			sfx_play_ui(_s, 0.32, random_range(0.97, 1.04));
		}
		sfx_ui_hover_cd = 4;
	}
}

function sfx_click_ui() {
	sfx_play_ui(snd_ui_click, 0.50, random_range(0.97, 1.04));
}

function sfx_modal_open() {
	var _s = asset_get_index("snd_ui_modal_open");
	if (_s >= 0 && audio_exists(_s)) sfx_play_ui(_s, 0.45, 1.0);
}

function sfx_modal_close() {
	var _s = asset_get_index("snd_ui_modal_close");
	if (_s >= 0 && audio_exists(_s)) sfx_play_ui(_s, 0.42, 1.0);
}

function sfx_turn_begin() {
	sfx_play_ui(snd_turn_start, 0.62, 1.0);
}

function sfx_timer_tick(_sec_left) {
	var _p = lerp(1.28, 0.96, clamp((_sec_left - 1) / 4.0, 0.0, 1.0));
	var _s = asset_get_index("snd_timer_tick");
	if (_s >= 0 && audio_exists(_s)) {
		sfx_play_ui(_s, 0.52, _p);
	} else {
		sfx_play_ui(snd_ui_click, 0.45, _p);
	}
}

function sfx_lobby_join() {
	var _s = asset_get_index("snd_lobby_join");
	if (_s >= 0 && audio_exists(_s)) sfx_play_ui(_s, 0.58, 1.0);
}

function sfx_match_pause() {
	var _s = asset_get_index("snd_match_pause");
	if (_s >= 0 && audio_exists(_s)) sfx_play_ui(_s, 0.60, 1.0);
}

function sfx_match_resume() {
	var _s = asset_get_index("snd_match_resume");
	if (_s >= 0 && audio_exists(_s)) sfx_play_ui(_s, 0.60, 1.0);
}

function sfx_rematch_vote() {
	var _s = asset_get_index("snd_rematch_vote");
	if (_s >= 0 && audio_exists(_s)) sfx_play_ui(_s, 0.52, 1.0);
}

// ============================================================
// TABLETOP CARD, BID & SHUFFLE SFX
// ============================================================
function sfx_select_card(_is_now_selected) {
	sfx_play(snd_card_select, 0.62, _is_now_selected ? 1.08 : 0.90, 0);
}

function sfx_round_deal() {
	sfx_play(snd_deck_shuffle, 0.68, random_range(0.98, 1.03), 0);
}

function sfx_card_draw(_is_deal = false, _idx = 0, _pan = 0, _is_opp = false) {
	var _pool_n = array_length(sfx_card_slide_pool);
	var _snd = (_pool_n > 0) ? sfx_card_slide_pool[_idx mod _pool_n] : snd_card_slide_1;
	var _gain = _is_opp ? 0.24 : (_is_deal ? 0.34 : 0.48);
	var _pitch = _is_deal ? clamp(0.95 + _idx * 0.03, 0.92, 1.18) : random_range(1.02, 1.12);
	sfx_play(_snd, _gain, _pitch, _pan);
}

function sfx_deck_reshuffle() {
	var _s = asset_get_index("snd_deck_reshuffle");
	if (_s >= 0 && audio_exists(_s)) {
		sfx_play(_s, 0.70, random_range(0.97, 1.04), 0);
	} else {
		sfx_round_deal();
	}
}

function sfx_limit_set() {
	var _s = asset_get_index("snd_limit_set");
	if (_s >= 0 && audio_exists(_s)) {
		sfx_play(_s, 0.68, 1.0, 0);
	} else {
		sfx_bid_confirm();
	}
}

function sfx_card_fly(_is_topdeck, _pan = 0) {
	if (_is_topdeck) {
		sfx_play(snd_card_topdeck, 0.80, random_range(0.98, 1.06), _pan);
	} else if (array_length(sfx_card_slide_pool) > 0) {
		var _snd = sfx_card_slide_pool[irandom(array_length(sfx_card_slide_pool) - 1)];
		sfx_play(_snd, 0.62, random_range(0.93, 1.07), _pan);
	} else {
		sfx_play(choose(snd_card_slide_1, snd_card_slide_2), 0.62, random_range(0.93, 1.07), _pan);
	}
}

function sfx_card_land(_is_topdeck, _tension = 0, _pan = 0) {
	if (sfx_card_land_cd > 0) return;
	sfx_card_land_cd = 2;

	var _t = clamp(_tension, 0.0, 1.0);
	var _base_p = _is_topdeck ? 0.88 : random_range(0.93, 1.07);
	var _pitch = _base_p + _t * 0.20;
	if (array_length(sfx_card_place_pool) > 0) {
		var _snd = sfx_card_place_pool[irandom(array_length(sfx_card_place_pool) - 1)];
		sfx_play(_snd, _is_topdeck ? 0.88 : 0.74, _pitch, _pan);
	} else {
		sfx_play(choose(snd_card_place_1, snd_card_place_2), _is_topdeck ? 0.88 : 0.74, _pitch, _pan);
	}
}

function sfx_bid_confirm() {
	sfx_play(snd_bid_chip, 0.68, random_range(0.96, 1.05), 0);
}

function sfx_bid_pass() {
	if (audio_exists(snd_bid_pass)) {
		sfx_play(snd_bid_pass, 0.68, random_range(0.96, 1.04), 0);
	} else {
		sfx_play(snd_card_select, 0.45, random_range(0.68, 0.74), 0);
	}
}

function sfx_trade_whoosh() {
	var _s1 = (array_length(sfx_card_slide_pool) > 0) ? sfx_card_slide_pool[0] : snd_card_slide_1;
	var _s2 = (array_length(sfx_card_slide_pool) > 1) ? sfx_card_slide_pool[1] : snd_card_slide_2;
	sfx_play(_s1, 0.60, 0.96, -0.5);
	sfx_queue_sound(_s2, 0.60, 1.08, 0.5, 6);
}

// ============================================================
// SPECIAL CARD, ZERO BOOST & FINALE SFX
// ============================================================
function sfx_zero_boost(_pan = 0) {
	var _s = asset_get_index("snd_fx_zero_boost");
	if (_s >= 0 && audio_exists(_s)) {
		sfx_queue_sound(_s, 0.72, random_range(0.98, 1.04), _pan, 2);
	}
}

function sfx_special_land(_ctype, _extra_val = 0, _pan = 0, _delay_frames = 3) {
	var _ext = variable_instance_exists(id, "sfx_ext_slots") ? sfx_ext_slots : undefined;
	switch (_ctype) {
		case CARD_HEAVY:
			sfx_queue_sound(snd_fx_heavy, 0.86, random_range(0.94, 1.03), _pan, _delay_frames);
			break;
		case CARD_MULTIPLIER:
			sfx_queue_sound(snd_fx_multiplier, 0.78, 1.0, _pan, _delay_frames);
			break;
		case CARD_REVERSE:
			sfx_queue_sound(snd_fx_reverse, 0.76, random_range(0.97, 1.04), _pan, _delay_frames);
			break;
		case CARD_RESET:
			sfx_queue_sound(snd_fx_reset, 0.80, 0.98, _pan, _delay_frames);
			break;
		case CARD_UNDO:
			sfx_queue_sound(snd_fx_undo, 0.80, 1.0, _pan, _delay_frames);
			break;
		case CARD_REDUCE:
			sfx_queue_sound(snd_fx_reduce, 0.74, 1.0, _pan, _delay_frames);
			break;
		case CARD_SKIP:
			if (_ext != undefined && _ext.skip >= 0) {
				sfx_queue_sound(_ext.skip, 0.80, random_range(0.96, 1.04), _pan, _delay_frames);
			}
			break;
		case CARD_CLAMP:
			if (_ext != undefined && _ext.clamp_c >= 0) {
				sfx_queue_sound(_ext.clamp_c, 0.84, random_range(0.96, 1.04), _pan, _delay_frames);
			}
			break;
		case CARD_EMP:
			if (_ext != undefined && _ext.emp >= 0) {
				sfx_queue_sound(_ext.emp, 0.82, random_range(0.96, 1.04), _pan, _delay_frames);
			}
			break;
		case CARD_MIRROR:
			if (_ext != undefined && _ext.mirror >= 0) {
				sfx_queue_sound(_ext.mirror, 0.78, random_range(0.96, 1.04), _pan, _delay_frames);
			}
			break;
		case CARD_SURGE:
			if (_extra_val >= 0) {
				if (_ext != undefined && _ext.surge_pos >= 0) {
					sfx_queue_sound(_ext.surge_pos, 0.80, random_range(0.96, 1.04), _pan, _delay_frames);
				}
			} else {
				if (_ext != undefined && _ext.surge_neg >= 0) {
					sfx_queue_sound(_ext.surge_neg, 0.80, random_range(0.96, 1.04), _pan, _delay_frames);
				}
			}
			break;
		case CARD_NULL:
			if (_ext != undefined && _ext.null_c >= 0) {
				sfx_queue_sound(_ext.null_c, 0.76, random_range(0.96, 1.04), _pan, _delay_frames);
			}
			break;
	}
}

function sfx_sprawdzam() {
	sfx_play(snd_call_bluff, 0.88, 1.0, 0);
}

function sfx_bust_explosion() {
	sfx_play(snd_bust_explode, 0.92, 0.98, 0);
}

function sfx_round_result(_won, _is_false_check = false) {
	if (_is_false_check) {
		var _fc = asset_get_index("snd_false_check");
		if (_fc >= 0 && audio_exists(_fc)) sfx_play(_fc, 0.80, 1.0, 0);
	}
	var _s = asset_get_index(_won ? "snd_round_win" : "snd_round_lose");
	if (_s >= 0 && audio_exists(_s)) {
		if (_is_false_check) {
			sfx_queue_sound(_s, 0.70, 1.0, 0, 12);
		} else {
			sfx_play(_s, 0.76, 1.0, 0);
		}
	} else {
		sfx_play(snd_fx_heavy, 0.72, _won ? 1.12 : 0.88, 0);
	}
}

function sfx_hp_damage(_dmg, _delay_frames = 0) {
	var _s = asset_get_index("snd_hp_damage");
	if (_s >= 0 && audio_exists(_s)) {
		var _gain = clamp(0.60 + _dmg * 0.08, 0.60, 0.92);
		var _pitch = clamp(1.06 - _dmg * 0.04, 0.84, 1.08);
		if (_delay_frames > 0) {
			sfx_queue_sound(_s, _gain, _pitch, 0, _delay_frames);
		} else {
			sfx_play(_s, _gain, _pitch, 0);
		}
	}
}

function sfx_match_result(_won) {
	if (_won) {
		if (audio_exists(snd_match_win)) {
			sfx_play(snd_match_win, 0.84, 1.0, 0);
		}
	} else {
		if (audio_exists(snd_match_lose)) {
			sfx_play(snd_match_lose, 0.84, 1.0, 0);
		}
	}
}
