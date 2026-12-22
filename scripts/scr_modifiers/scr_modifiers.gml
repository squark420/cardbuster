/// @description Modular environmental modifier registry (English)

function mod_apply_special_echo(_w, _bonus) {
	if (_bonus <= 0) return _w;
	return (_w < 0) ? (_w - _bonus) : (_w + _bonus);
}

function modifiers_init() {
	global.modifier_defs = [
		{
			mod_id: MOD_HOT_START,
			name: "Hot Start",
			desc: "Bank starts at 5 pts, hand size = 4 cards, min limit = 10.",
			start_bank: 5,
			start_hand_size: 4,
			base_add: 0,
			zero_override: -1,
			bonus_damage: 0,
			short_circuit: false,
			special_echo_bonus: 0,
			min_limit: 10,
			max_limit: 20,
			overload_heavy_only: false
		},
		{
			mod_id: MOD_HIGH_FLOOR,
			name: "High Floor",
			desc: "Minimum round limit is 14 pts (allowed range: 14-20).",
			start_bank: 0,
			start_hand_size: 6,
			base_add: 0,
			zero_override: -1,
			bonus_damage: 0,
			short_circuit: false,
			special_echo_bonus: 0,
			min_limit: 14,
			max_limit: 20,
			overload_heavy_only: false
		},
		{
			mod_id: MOD_HEAVY_ZEROS,
			name: "Heavy Zeros",
			desc: "Base 0 cards count as +2 pts this round (no +2 Limit).",
			start_bank: 0,
			start_hand_size: 6,
			base_add: 0,
			zero_override: 2,
			bonus_damage: 0,
			short_circuit: false,
			special_echo_bonus: 0,
			min_limit: 8,
			max_limit: 20,
			overload_heavy_only: false
		},
		{
			mod_id: MOD_OVERLOAD,
			name: "Overload",
			desc: "Heavy limit breach (base dmg >= 2 HP) deals +1 bonus HP.",
			start_bank: 0,
			start_hand_size: 6,
			base_add: 0,
			zero_override: -1,
			bonus_damage: 1,
			short_circuit: false,
			special_echo_bonus: 0,
			min_limit: 8,
			max_limit: 20,
			overload_heavy_only: true
		},
		{
			mod_id: MOD_SHORT_CIRCUIT,
			name: "Short Circuit",
			desc: "All negative card weights flip to positive (e.g. Reduce -1 -> +1).",
			start_bank: 0,
			start_hand_size: 6,
			base_add: 0,
			zero_override: -1,
			bonus_damage: 0,
			short_circuit: true,
			special_echo_bonus: 0,
			min_limit: 8,
			max_limit: 20,
			overload_heavy_only: false
		},
		{
			mod_id: MOD_SPECIAL_ECHO,
			name: "Special Echo",
			desc: "All special cards increase absolute weight by 1 (|w|+1, e.g. -1->-2, 0->+1).",
			start_bank: 0,
			start_hand_size: 6,
			base_add: 0,
			zero_override: -1,
			bonus_damage: 0,
			short_circuit: false,
			special_echo_bonus: 1,
			min_limit: 8,
			max_limit: 20,
			overload_heavy_only: false
		}
	];
}

function modifier_get(_mod_id) {
	if (!variable_global_exists("modifier_defs")) {
		modifiers_init();
	}
	if (_mod_id < 0 || _mod_id >= array_length(global.modifier_defs)) {
		return global.modifier_defs[0];
	}
	return global.modifier_defs[_mod_id];
}

function modifier_get_min_limit(_mod_id) {
	var _mdef = modifier_get(_mod_id);
	return max(LIMIT_MIN, _mdef.start_bank, _mdef.min_limit);
}

function modifier_get_max_limit(_mod_id) {
	var _mdef = modifier_get(_mod_id);
	return min(LIMIT_MAX, _mdef.max_limit);
}

function modifier_roll_random() {
	if (!variable_global_exists("modifier_defs")) {
		modifiers_init();
	}
	return irandom(array_length(global.modifier_defs) - 1);
}

function modifier_get_accent_color(_mod_id) {
	switch (_mod_id) {
		case MOD_HOT_START:     return make_color_rgb(235, 118, 80);
		case MOD_HIGH_FLOOR:    return make_color_rgb(203, 72, 183);
		case MOD_HEAVY_ZEROS:   return make_color_rgb(112, 248, 186);
		case MOD_OVERLOAD:      return make_color_rgb(196, 40, 71);
		case MOD_SHORT_CIRCUIT: return make_color_rgb(26, 200, 237);
		case MOD_SPECIAL_ECHO:  return make_color_rgb(203, 72, 183);
	}
	return make_color_rgb(203, 72, 183);
}
