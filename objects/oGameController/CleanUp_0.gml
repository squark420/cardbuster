/// @description Clean up fonts, particle systems, and network sockets

net_close_all();
anim_cleanup();
card_visuals_cleanup();
audio_cleanup();

if (font_exists(ui_font_sm)) font_delete(ui_font_sm);
if (font_exists(ui_font_md)) font_delete(ui_font_md);
if (font_exists(ui_font_lg)) font_delete(ui_font_lg);
if (font_exists(ui_font_xl)) font_delete(ui_font_xl);
