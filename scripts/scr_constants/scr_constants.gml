/// @description Constants, enums/macros, and card/mode/variant display helpers (Spec v2)

#macro GAME_PORT_DEFAULT 6510
#macro TEAM_START_HP 10
#macro TEAM_START_HP_STAKE 25
#macro STAKE_MAX 8
#macro SURGE_LO -2
#macro SURGE_HI 3
#macro LIMIT_MIN 8
#macro LIMIT_MAX 20

// Phases (Spec v2)
#macro PHASE_MENU 0
#macro PHASE_LOBBY 1
#macro PHASE_BIDDING 2
#macro PHASE_SEMI_TRADE 3
#macro PHASE_SET_LIMIT 4
#macro PHASE_PLAY 5
#macro PHASE_REVEAL 6
#macro PHASE_GAME_OVER 7

// Game Modes
#macro MODE_COUNTING 0
#macro MODE_BLUFF 1
#macro MODE_COUNT 2

// Round Start Variants (v2.4: 2 Lobby variants)
#macro START_VAR_HP_STAKE 0
#macro START_VAR_ROTATING_CAPTAIN 1
#macro START_VAR_COUNT 2

// Card Types (77-card deck: 12 special types)
#macro CARD_NORMAL 0
#macro CARD_REVERSE 1
#macro CARD_MULTIPLIER 2
#macro CARD_RESET 3
#macro CARD_HEAVY 4
#macro CARD_REDUCE 5
#macro CARD_UNDO 6
#macro CARD_VIRTUAL_WEIGHT 7
#macro CARD_SKIP 8
#macro CARD_CLAMP 9
#macro CARD_EMP 10
#macro CARD_MIRROR 11
#macro CARD_SURGE 12
#macro CARD_NULL 13

// Environmental Modifiers (6 total)
#macro MOD_HOT_START 0
#macro MOD_HIGH_FLOOR 1
#macro MOD_HEAVY_ZEROS 2
#macro MOD_OVERLOAD 3
#macro MOD_SHORT_CIRCUIT 4
#macro MOD_SPECIAL_ECHO 5
#macro MOD_COUNT 6

// Network Packet Types
#macro PKT_HELLO "HELLO"
#macro PKT_WELCOME "WELCOME"
#macro PKT_REJECT "REJECT"
#macro PKT_STATE "STATE"
#macro PKT_ACTION "ACTION"
#macro PKT_TIMER "TIMER"
#macro PROTOCOL_VERSION 3

function mode_get_name(_mode_id) {
	switch (_mode_id) {
		case MODE_COUNTING: return "1. Gra z liczeniem";
		case MODE_BLUFF:    return "2. Gra z blefami";
	}
	return "Nieznany";
}

function mode_get_desc(_mode_id) {
	switch (_mode_id) {
		case MODE_COUNTING: return "Karty odkryte, trwala talia 77 (przetasowanie). Wymiana 3-etapowa (odrzut w ciemno), [Tab] Tracker.";
		case MODE_BLUFF:    return "Karty zakryte, SPRAWDZAM!, trwala talia 77. Bez wymiany kart; [Tab] anonimowa pula rundy.";
	}
	return "";
}

function start_variant_get_name(_var_id) {
	switch (_var_id) {
		case START_VAR_HP_STAKE:         return "Stawka HP (25 HP)";
		case START_VAR_ROTATING_CAPTAIN: return "Rotacyjny Kapitan (10 HP)";
	}
	return "Nieznany";
}

function start_variant_get_desc(_var_id) {
	switch (_var_id) {
		case START_VAR_HP_STAKE:         return "25 HP. Licytacja stawki +1..+8 HP dla przegranego rundy. Handel K-za-K.";
		case START_VAR_ROTATING_CAPTAIN: return "Bez licytacji. Kapitan sie rotuje: handel K-za-K, limit i starter.";
	}
	return "";
}

function card_get_title(_ctype) {
	switch (_ctype) {
		case CARD_NORMAL:         return "Wartosc";
		case CARD_REVERSE:        return "Odwrocenie";
		case CARD_MULTIPLIER:     return "Mnoznik x2";
		case CARD_RESET:          return "Pol-Reset";
		case CARD_HEAVY:          return "Ciezka +5";
		case CARD_REDUCE:         return "Redukcja";
		case CARD_UNDO:           return "Cofniecie";
		case CARD_VIRTUAL_WEIGHT: return "Waga Cofn.";
		case CARD_SKIP:           return "Przymus x2";
		case CARD_CLAMP:          return "Zacisk -2";
		case CARD_EMP:            return "Tlumik EMP";
		case CARD_MIRROR:         return "Lustro";
		case CARD_SURGE:          return "Przepiecie";
		case CARD_NULL:           return "NULL";
	}
	return "Karta";
}

function card_get_short_code(_ctype) {
	switch (_ctype) {
		case CARD_NORMAL:         return "BAZA";
		case CARD_REVERSE:        return "ODWR";
		case CARD_MULTIPLIER:     return "x2";
		case CARD_RESET:          return "1/2";
		case CARD_HEAVY:          return "CIEZ";
		case CARD_REDUCE:         return "-1";
		case CARD_UNDO:           return "UNDO";
		case CARD_VIRTUAL_WEIGHT: return "WAGA";
		case CARD_SKIP:           return "2xK";
		case CARD_CLAMP:          return "LIM-2";
		case CARD_EMP:            return "EMP";
		case CARD_MIRROR:         return "COPY";
		case CARD_SURGE:          return "-2/+3";
		case CARD_NULL:           return "NULL";
	}
	return "?";
}

function card_is_special(_ctype) {
	return (_ctype != CARD_NORMAL);
}

function card_get_effective_weight(_card, _mod_id, _rolled_weight = undefined) {
	var _mdef = modifier_get(_mod_id);
	var _ct = _card.card_type;
	var _w = _card.weight;
	if (_ct == CARD_NORMAL) {
		if (_w == 0 && _mdef.zero_override >= 0) return _mdef.zero_override;
		return _w + _mdef.base_add;
	}
	var _base = _w;
	if (_ct == CARD_SURGE && _rolled_weight != undefined) {
		_base = _rolled_weight;
	}
	if (_base < 0 && _mdef.short_circuit) {
		_base = abs(_base);
	}
	if (_mdef.special_echo_bonus > 0) {
		_base = mod_apply_special_echo(_base, _mdef.special_echo_bonus);
	}
	return _base;
}

function card_get_tooltip(_card, _mod_id, _rolled_weight = undefined) {
	var _eff = card_get_effective_weight(_card, _mod_id, _rolled_weight);
	var _wtxt = (_eff > 0) ? ("+" + string(_eff)) : string(_eff);
	switch (_card.card_type) {
		case CARD_NORMAL:
			if (_card.weight == 0 && modifier_get(_mod_id).zero_override < 0) {
				return "Zero (+2 Limit): dodaje 0 pkt i podnosi efektywny limit rundy o +2.";
			}
			return "Karta Bazowa (" + _wtxt + " pkt): dodaje swoja wartosc do banku.";
		case CARD_REVERSE:
			return "Odwrocenie kolejki (waga: " + _wtxt + "): zmienia kierunek dokladania kart w rundzie.";
		case CARD_MULTIPLIER:
			return "Mnoznik x2 (waga: " + _wtxt + "): podwaja wartosc punktowa kolejnej karty (kazdego typu).";
		case CARD_RESET:
			return "Pol-Reset (waga: " + _wtxt + "): dzieli bank na pol (floor(bank/2)) i dodaje swoja wage.";
		case CARD_HEAVY:
			return "Ciezka karta (baza: " + _wtxt + "): jesli po bazie <= limit, dodaje do +5 z soft-capem na limicie.";
		case CARD_REDUCE:
			return "Redukcja (" + _wtxt + " pkt): bezpiecznie zmniejsza bank (Zwarcie zmienia znak na +).";
		case CARD_UNDO:
			return "Cofniecie / Undo (waga: " + _wtxt + "): usuwa poprzednia aktywna karte ze stosu (nie cofa Przymusu x2).";
		case CARD_SKIP:
			return "Przymus x2 (waga: " + _wtxt + "): zmusza nastepnego gracza do zagrania 2 kart z rzedu (odbijalne drugim Przymusem).";
		case CARD_CLAMP:
			return "Zacisk (waga: " + _wtxt + "): obniza efektywny limit tej rundy o 2 (min. 1). Cofalne przez Undo.";
		case CARD_EMP:
			return "Tlumik / EMP (waga: " + _wtxt + "): gasi efekt specjalny bezposrednio nastepnej karty.";
		case CARD_MIRROR:
			return "Lustro (waga: " + _wtxt + "): kopiuje delte punktowa ostatniej aktywnej karty (pomija wage Cofniecia/Undo; 0 na starcie lub po Reset).";
		case CARD_SURGE:
			if (_rolled_weight != undefined) {
				return "Przepiecie (wynik rzutu: " + _wtxt + "): wylosowano przy zagraniu (deterministyczne dla Undo/Reveal).";
			}
			return "Przepiecie 50/50 (baza: " + _wtxt + "): przy zagraniu losuje -2 lub +3 (Zwarcie: -2 -> +2).";
		case CARD_NULL:
			return "NULL (" + _wtxt + " pkt): neutralna karta jak stare 0 -- praktycznie pomija Twoja ture bez zmiany limitu.";
	}
	return "";
}

function seat_get_team(_seat) {
	return _seat mod 2; // 0,2 -> Druzyna A (0); 1,3 -> Druzyna B (1)
}

function team_get_name(_team) {
	return (_team == 0) ? "Druzyna A" : "Druzyna B";
}
