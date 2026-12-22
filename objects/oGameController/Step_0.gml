/// @description Process UI input, host turn timer, bots, audio cooldowns, scaling, and procedural animations

ui_sync_display_scaling();
ui_step_input();

server_tick_timer();
server_tick_bots();
audio_sfx_step();
anim_step();
discord_rpc_controller_step();
