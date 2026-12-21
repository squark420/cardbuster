/// @description Clean up fonts, particle systems, and network sockets

discord_rpc_controller_cleanup();
net_close_all();
anim_cleanup();
card_visuals_cleanup();
audio_cleanup();

if (font_exists(ui_font_xs)) font_delete(ui_font_xs);
if (font_exists(ui_font_sm)) font_delete(ui_font_sm);
if (font_exists(ui_font_md)) font_delete(ui_font_md);
if (font_exists(ui_font_lg)) font_delete(ui_font_lg);
if (font_exists(ui_font_xl)) font_delete(ui_font_xl);
if (font_exists(ui_font_hero)) font_delete(ui_font_hero);
if (font_exists(ui_font_card_num)) font_delete(ui_font_card_num);

if (variable_instance_exists(id, "ui_render_surf") && surface_exists(ui_render_surf)) {
	surface_free(ui_render_surf);
	ui_render_surf = -1;
}
