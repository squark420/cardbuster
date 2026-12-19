/// @description Initialize fonts, subsystems, audio, VFX/anim, networking, and 1080p/2K/4K GUI scaling

randomize();

prev_win_w = -1;
prev_win_h = -1;

var _dw = display_get_width();
var _dh = display_get_height();
var _init_w = 1920;
var _init_h = 1080;
if (_dw < _init_w || _dh < _init_h) {
	var _fit = min((_dw - 80) / 16, (_dh - 80) / 9);
	_init_w = max(960, floor(_fit) * 16);
	_init_h = round(_init_w * 9 / 16);
}
window_set_size(_init_w, _init_h);
window_center();

is_borderless_fs = false;
saved_win_x = window_get_x();
saved_win_y = window_get_y();
saved_win_w = _init_w;
saved_win_h = _init_h;

ui_sync_display_scaling();

ui_font_sm = font_add("Segoe UI", 10, false, false, 32, 383);
ui_font_md = font_add("Segoe UI", 12, false, false, 32, 383);
ui_font_lg = font_add("Segoe UI", 15, true, false, 32, 383);
ui_font_xl = font_add("Segoe UI", 22, true, false, 32, 383);

modifiers_init();
card_visuals_init();
audio_sfx_init();
anim_init();
net_init();
ui_init();

window_set_caption("Karcianka 2v2");
