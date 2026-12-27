/// @description Initialize fonts, subsystems, audio, VFX/anim, networking, and 1080p/1440p Borderless scaling

randomize();

prev_win_w = -1;
prev_win_h = -1;
prev_res_preset = -1;

display_res_preset = 0; // 0 = 1920x1080 (default), 1 = 2560x1440 (1440p)
display_fps_preset = 0; // 0 = 60 FPS (default), 1 = 144 FPS, 2 = 240 FPS
is_borderless_fs = true; // Default: Borderless Fullscreen (safe against DXGI 0x80070005)
ui_load_display_settings();

var _dw = display_get_width();
var _dh = display_get_height();
var _dim = ui_get_res_preset_dims(display_res_preset);
saved_win_w = min(_dim.w, max(960, _dw - 80));
saved_win_h = round(saved_win_w * 9 / 16);
saved_win_x = max(0, floor((_dw - saved_win_w) * 0.5));
saved_win_y = max(0, floor((_dh - saved_win_h) * 0.5));

ui_apply_display_settings();
ui_sync_display_scaling();

ui_load_fonts();

modifiers_init();
card_visuals_init();
audio_sfx_init();
anim_init();
net_init();
ui_init();
discord_rpc_controller_init();

window_set_caption("Karcianka 2v2");
