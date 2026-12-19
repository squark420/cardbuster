/// @description Modular environmental modifier registry (Spec v2)

function mod_apply_special_echo(_w, _bonus) {
	if (_bonus <= 0) return _w;
	return (_w < 0) ? (_w - _bonus) : (_w + _bonus);
}

function modifiers_init() {
	global.modifier_defs = [
		{
			mod_id: MOD_HOT_START,
			name: "Goracy Start",
			desc: "Bank startuje od 5 pkt, reka = 4 karty, min. limit = 10.",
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
			name: "Wysoki Prog",
			desc: "Minimalny limit rundy wynosi 14 pkt (dozwolony wybor: 14-20).",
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
			name: "Ciezkie Zera",
			desc: "Karty bazowe o wartosci 0 licza sie w tej rundzie jako +2 pkt.",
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
			name: "Przeciazenie",
			desc: "Przy ciezkim przekroczeniu limitu (2 HP bazy) obrazenia rosna o +1 HP.",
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
			name: "Zwarcie",
			desc: "Wszystkie ujemne wagi kart zmieniaja znak na dodatni (Redukcja -1->+1, Przepiecie -2->+2).",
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
			name: "Echo Specjalek",
			desc: "Wszystkie 12 typow specjalek zwieksza wartosc bezwzgledna wagi o 1 (|w|+1, np. -1->-2, 0->+1).",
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
		case MOD_HOT_START:     return make_color_rgb(245, 115, 55);
		case MOD_HIGH_FLOOR:    return make_color_rgb(240, 200, 75);
		case MOD_HEAVY_ZEROS:   return make_color_rgb(65, 220, 195);
		case MOD_OVERLOAD:      return make_color_rgb(235, 65, 85);
		case MOD_SHORT_CIRCUIT: return make_color_rgb(80, 210, 255);
		case MOD_SPECIAL_ECHO:  return make_color_rgb(185, 120, 250);
	}
	return make_color_rgb(110, 150, 200);
}
