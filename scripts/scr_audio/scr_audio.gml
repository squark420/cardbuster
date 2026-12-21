/// @description Playlist (6 tracks + ducking), stereo panning, 2-layer SFX with 0.05s queue, tension pitch, settings.ini

function audio_load_settings() {
	music_volume = 0.25;
	sfx_volume = 0.80;
	audio_muted = false;
	if (file_exists("settings.ini")) {
		ini_open("settings.ini");
		music_volume = clamp(ini_read_real("audio", "music_volume", 0.25), 0.0, 1.0);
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
		{ name: "snd_music_theme", label: "Motyw 2" },
		{ name: "snd_music_1",     label: "Motyw 1" },
		{ name: "snd_music_3",     label: "Motyw 3" },
		{ name: "snd_music_4",     label: "Motyw 4" },
		{ name: "snd_music_5",     label: "Motyw 5" },
		{ name: "snd_music_6",     label: "Motyw 6" }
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
	if (_n <= 0) return "Brak utworow";
	var _i = clamp(music_track_idx, 0, _n - 1);
	return music_track_names[_i] + " (" + string(_i + 1) + "/" + string(_n) + ")";
}

function audio_apply_music_gain(_fade_ms = 0) {
	if (music_inst >= 0 && audio_is_playing(music_inst)) {
		var _target = audio_muted ? 0.0 : (music_volume * music_duck_factor);
		audio_sound_gain(music_inst, _target, _fade_ms);
	}
}

function audio_set_music_duck(_factor) {
	music_duck_target = clamp(_factor, 0.25, 1.0);
}

function audio_start_music(_fade_ms = 600) {
	var _n = array_length(music_tracks);
	if (_n <= 0) return;
	if (music_inst >= 0 && audio_is_playing(music_inst)) {
		audio_apply_music_gain(_fade_ms);
		return;
	}
	music_track_idx = clamp(music_track_idx, 0, _n - 1);
	var _snd = music_tracks[music_track_idx];
	var _target = audio_muted ? 0.0 : (music_volume * music_duck_factor);
	music_inst = audio_play_sound(_snd, 1, false, 0.0, 0, 1.0);
	if (music_inst >= 0) {
		audio_sound_gain(music_inst, _target, _fade_ms);
	}
}

function audio_next_track() {
	var _n = array_length(music_tracks);
	if (_n <= 0) return;
	if (music_inst >= 0 && audio_is_playing(music_inst)) {
		audio_stop_sound(music_inst);
	}
	music_inst = -1;
	music_track_idx = (music_track_idx + 1) mod _n;
	audio_start_music(600);
}

function audio_sfx_init() {
	audio_load_settings();
	sfx_hover_cd = 0;
	sfx_queue = [];
	sfx_last_timer_tick = -1;

	music_inst = -1;
	music_track_idx = 0;
	music_duck_factor = 1.0;
	music_duck_target = 1.0;
	audio_build_playlist();

	audio_set_master_gain(0, 1.0);
	audio_falloff_set_model(audio_falloff_none);
	audio_listener_position(0, 0, 0);
	audio_listener_orientation(0, 0, 1, 0, 1, 0);

	sfx_em_left = audio_emitter_create();
	audio_emitter_position(sfx_em_left, -0.55, 0, 0.8);
	sfx_em_center = audio_emitter_create();
	audio_emitter_position(sfx_em_center, 0.0, 0, 1.0);
	sfx_em_right = audio_emitter_create();
	audio_emitter_position(sfx_em_right, 0.55, 0, 0.8);

	// Optional override slots for future SFX packs (Shapeforms / Kenney Impact / Qvantor)
	sfx_ext_slots = {
		skip:      asset_get_index("snd_fx_skip"),
		clamp_c:   asset_get_index("snd_fx_clamp"),
		emp:       asset_get_index("snd_fx_emp"),
		mirror:    asset_get_index("snd_fx_mirror"),
		surge_pos: asset_get_index("snd_fx_surge_pos"),
		surge_neg: asset_get_index("snd_fx_surge_neg"),
		null_c:    asset_get_index("snd_fx_null")
	};

	audio_start_music(600);
}

function audio_cleanup() {
	if (variable_instance_exists(id, "music_inst") && music_inst >= 0 && audio_is_playing(music_inst)) {
		audio_stop_sound(music_inst);
		music_inst = -1;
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
}

function audio_set_music_volume(_vol) {
	music_volume = clamp(_vol, 0.0, 1.0);
	audio_apply_music_gain(0);
	audio_save_settings();
}

function audio_set_sfx_volume(_vol) {
	sfx_volume = clamp(_vol, 0.0, 1.0);
	audio_save_settings();
}

function audio_toggle_mute() {
	audio_muted = !audio_muted;
	audio_apply_music_gain(0);
	audio_save_settings();
}

function audio_pan_for_seat(_seat, _viewer_seat) {
	if (_seat < 0 || _viewer_seat < 0) return 0;
	var _rel = (_seat - _viewer_seat + 4) mod 4;
	if (_rel == 1) return -1;
	if (_rel == 3) return 1;
	return 0;
}

function sfx_play(_snd, _gain, _pitch, _pan = 0) {
	if (audio_muted || sfx_volume <= 0.001 || _snd < 0 || !audio_exists(_snd)) return;
	var _em = sfx_em_center;
	if (_pan < 0 && sfx_em_left >= 0) _em = sfx_em_left;
	else if (_pan > 0 && sfx_em_right >= 0) _em = sfx_em_right;

	if (_em >= 0) {
		audio_play_sound_on(_em, _snd, false, 10, _gain * sfx_volume, 0, _pitch);
	} else {
		audio_play_sound(_snd, 10, false, _gain * sfx_volume, 0, _pitch);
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
	if (sfx_hover_cd > 0) sfx_hover_cd--;

	// Process delayed Layer-2 SFX queue
	for (var _i = array_length(sfx_queue) - 1; _i >= 0; _i--) {
		var _q = sfx_queue[_i];
		_q.frames--;
		if (_q.frames <= 0) {
			sfx_play(_q.snd, _q.gain, _q.pitch, _q.pan);
			array_delete(sfx_queue, _i, 1);
		}
	}

	// Smooth music ducking
	if (abs(music_duck_factor - music_duck_target) > 0.005) {
		music_duck_factor = lerp(music_duck_factor, music_duck_target, 0.08);
		audio_apply_music_gain(0);
	} else if (music_duck_factor != music_duck_target) {
		music_duck_factor = music_duck_target;
		audio_apply_music_gain(0);
	}

	// Auto-advance playlist when current track ends
	if (array_length(music_tracks) > 0) {
		if (music_inst < 0 || !audio_is_playing(music_inst)) {
			audio_next_track();
		}
	}
}

function sfx_hover_card() {
	if (sfx_hover_cd <= 0) {
		sfx_play(snd_ui_hover, 0.28, random_range(0.96, 1.06), 0);
		sfx_hover_cd = 4;
	}
}

function sfx_click_ui() {
	sfx_play(snd_ui_click, 0.45, random_range(0.97, 1.04), 0);
}

function sfx_select_card(_is_now_selected) {
	sfx_play(snd_card_select, 0.55, _is_now_selected ? 1.10 : 0.88, 0);
}

function sfx_turn_begin() {
	sfx_play(snd_turn_start, 0.50, 1.0, 0);
}

function sfx_round_deal() {
	sfx_play(snd_deck_shuffle, 0.65, 1.0, 0);
}

function sfx_card_fly(_is_topdeck, _pan = 0) {
	if (_is_topdeck) {
		sfx_play(snd_card_topdeck, 0.80, random_range(1.00, 1.08), _pan);
	} else {
		sfx_play(choose(snd_card_slide_1, snd_card_slide_2), 0.60, random_range(0.92, 1.08), _pan);
	}
}

function sfx_card_land(_is_topdeck, _tension = 0, _pan = 0) {
	var _t = clamp(_tension, 0.0, 1.0);
	var _base_p = _is_topdeck ? 0.86 : random_range(0.92, 1.08);
	var _pitch = _base_p + _t * 0.22;
	sfx_play(
		choose(snd_card_place_1, snd_card_place_2),
		_is_topdeck ? 0.90 : 0.72,
		_pitch,
		_pan
	);
}

function sfx_bid_confirm() {
	sfx_play(snd_bid_chip, 0.65, random_range(0.96, 1.05), 0);
}

function sfx_bid_pass() {
	if (audio_exists(snd_bid_pass)) {
		sfx_play(snd_bid_pass, 0.72, random_range(0.96, 1.04), 0);
	} else {
		sfx_play(snd_card_select, 0.42, random_range(0.68, 0.74), 0);
	}
}

function sfx_trade_whoosh() {
	sfx_play(snd_card_slide_1, 0.58, 0.96, -0.5);
	sfx_queue_sound(snd_card_slide_2, 0.58, 1.08, 0.5, 6);
}

function sfx_timer_tick(_sec_left) {
	var _p = lerp(1.35, 0.95, clamp((_sec_left - 1) / 4.0, 0.0, 1.0));
	sfx_play(snd_ui_click, 0.42, _p, 0);
}

function sfx_special_land(_ctype, _extra_val = 0, _pan = 0, _delay_frames = 3) {
	var _ext = variable_instance_exists(id, "sfx_ext_slots") ? sfx_ext_slots : undefined;
	switch (_ctype) {
		case CARD_HEAVY:
			sfx_queue_sound(snd_fx_heavy, 0.90, random_range(0.93, 1.02), _pan, _delay_frames);
			break;
		case CARD_MULTIPLIER:
			sfx_queue_sound(snd_fx_multiplier, 0.74, 1.02, _pan, _delay_frames);
			break;
		case CARD_REVERSE:
			sfx_queue_sound(snd_fx_reverse, 0.76, random_range(0.97, 1.04), _pan, _delay_frames);
			break;
		case CARD_RESET:
			sfx_queue_sound(snd_fx_reset, 0.80, 0.96, _pan, _delay_frames);
			break;
		case CARD_UNDO:
			sfx_queue_sound(snd_fx_undo, 0.80, 1.0, _pan, _delay_frames);
			break;
		case CARD_REDUCE:
			sfx_queue_sound(snd_fx_reduce, 0.74, 1.0, _pan, _delay_frames);
			break;
		case CARD_SKIP:
			if (_ext != undefined && _ext.skip >= 0) {
				sfx_queue_sound(_ext.skip, 0.82, random_range(0.96, 1.04), _pan, _delay_frames);
			} else {
				sfx_queue_sound(snd_ui_click, 0.65, 1.25, _pan, _delay_frames);
				sfx_queue_sound(snd_fx_reverse, 0.72, 1.42, _pan, _delay_frames + 5);
			}
			break;
		case CARD_CLAMP:
			if (_ext != undefined && _ext.clamp_c >= 0) {
				sfx_queue_sound(_ext.clamp_c, 0.86, random_range(0.96, 1.04), _pan, _delay_frames);
			} else {
				sfx_queue_sound(snd_bid_chip, 0.82, 0.62, _pan, _delay_frames);
				sfx_queue_sound(snd_fx_heavy, 0.45, 0.74, _pan, _delay_frames + 3);
			}
			break;
		case CARD_EMP:
			if (_ext != undefined && _ext.emp >= 0) {
				sfx_queue_sound(_ext.emp, 0.84, random_range(0.96, 1.04), _pan, _delay_frames);
			} else {
				sfx_queue_sound(snd_fx_reset, 0.78, 1.56, _pan, _delay_frames);
				sfx_queue_sound(snd_fx_reduce, 0.55, 0.58, _pan, _delay_frames + 5);
			}
			break;
		case CARD_MIRROR:
			if (_ext != undefined && _ext.mirror >= 0) {
				sfx_queue_sound(_ext.mirror, 0.80, random_range(0.96, 1.04), _pan, _delay_frames);
			} else {
				sfx_queue_sound(snd_fx_multiplier, 0.58, 1.32, _pan, _delay_frames);
				sfx_queue_sound(snd_fx_multiplier, 0.42, 1.66, _pan, _delay_frames + 4);
			}
			break;
		case CARD_SURGE:
			if (_extra_val >= 0) {
				if (_ext != undefined && _ext.surge_pos >= 0) {
					sfx_queue_sound(_ext.surge_pos, 0.82, random_range(0.96, 1.04), _pan, _delay_frames);
				} else {
					sfx_queue_sound(snd_bid_chip, 0.55, 1.38, _pan, _delay_frames);
					sfx_queue_sound(snd_fx_heavy, 0.78, 1.24, _pan, _delay_frames + 5);
				}
			} else {
				if (_ext != undefined && _ext.surge_neg >= 0) {
					sfx_queue_sound(_ext.surge_neg, 0.82, random_range(0.96, 1.04), _pan, _delay_frames);
				} else {
					sfx_queue_sound(snd_bid_chip, 0.55, 1.12, _pan, _delay_frames);
					sfx_queue_sound(snd_fx_reduce, 0.78, 0.86, _pan, _delay_frames + 5);
				}
			}
			break;
		case CARD_NULL:
			if (_ext != undefined && _ext.null_c >= 0) {
				sfx_queue_sound(_ext.null_c, 0.78, random_range(0.96, 1.04), _pan, _delay_frames);
			} else {
				sfx_queue_sound(snd_ui_hover, 0.50, 0.72, _pan, _delay_frames);
			}
			break;
	}
}

function sfx_sprawdzam() {
	sfx_play(snd_call_bluff, 0.88, 1.0, 0);
}

function sfx_bust_explosion() {
	sfx_play(snd_bust_explode, 0.95, 0.95, 0);
}

function sfx_match_result(_won) {
	if (_won) {
		if (audio_exists(snd_match_win)) {
			sfx_play(snd_match_win, 0.85, 1.0, 0);
		} else {
			sfx_play(snd_fx_multiplier, 0.78, 1.0, 0);
			sfx_queue_sound(snd_fx_multiplier, 0.68, 1.26, 0, 8);
			sfx_queue_sound(snd_turn_start, 0.75, 1.15, 0, 16);
		}
	} else {
		if (audio_exists(snd_match_lose)) {
			sfx_play(snd_match_lose, 0.85, 1.0, 0);
		} else {
			sfx_play(snd_fx_reset, 0.72, 0.72, 0);
			sfx_queue_sound(snd_fx_heavy, 0.85, 0.68, 0, 10);
		}
	}
}
