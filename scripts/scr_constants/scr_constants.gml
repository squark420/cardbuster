/// @description Constants, enums/macros, and English card/mode/variant display helpers (v2.5 + M2.1 N-seat)

#macro GAME_PORT_DEFAULT 6510
#macro TEAM_START_HP 10
#macro TEAM_START_HP_STAKE 25
#macro STAKE_MAX 8
#macro SURGE_LO -2
#macro SURGE_HI 3
#macro LIMIT_MIN 8
#macro LIMIT_MAX 20

// Phases (v2.5: 0..6, M2 Roguelike: 7..10)
#macro PHASE_MENU 0
#macro PHASE_LOBBY 1
#macro PHASE_BIDDING 2
#macro PHASE_SET_LIMIT 3
#macro PHASE_PLAY 4
#macro PHASE_REVEAL 5
#macro PHASE_GAME_OVER 6
#macro PHASE_BLIND_BID 7
#macro PHASE_FLOOR_MAP 8
#macro PHASE_SHOP 9
#macro PHASE_RUN_END 10

// Game Modes
#macro MODE_COUNTING 0
#macro MODE_ROGUELIKE 1
#macro MODE_COUNT 2

// Solo Roguelike constants (M2)
#macro RG_START_CHIPS 14
#macro RG_HAND_SIZE 4
#macro RG_BOT_DELAY_SEC 0.28
#macro RG_BOOST_LIMIT 3
#macro RG_BOOST_LIMIT_1V1 2
#macro RG_BOOST_INTERVAL_1V1 5
#macro RG_BOOST_LIMIT_CAP 20
#macro RG_BOOST_STAKE 1

// Roguelike Relics (M2: 8 purely positive, build-defining relics)
#macro RELIC_ZERO_DAY_ENGINE 0
#macro RELIC_HEAVYWEIGHT_CROWN 1
#macro RELIC_OVERCLOCKED_MULT 2
#macro RELIC_ECHO_CHAMBER 3
#macro RELIC_DOUBLE_DOWN 4
#macro RELIC_PHOENIX_RESET 5
#macro RELIC_HIGH_ROLLER_EDGE 6
#macro RELIC_SAFETY_NET 7
#macro RELIC_COUNT 8

// Roguelike Act 1 Bosses (M2: 3 houses)
#macro BOSS_THE_BROKER 0
#macro BOSS_THE_JITTER 1
#macro BOSS_THE_AUDITOR 2
#macro BOSS_COUNT 3

// Roguelike Single-Currency Chips Shop Costs (1 free pick + 1 paid pick for Chips; no Restore Chips)
#macro RG_SHOP_COST_CARD 2
#macro RG_SHOP_COST_RELIC 3
#macro RG_SHOP_COST_REMOVE 2
#macro RG_SHOP_MIN_DECK_SIZE 8

// Round Start Variants (2 Lobby variants)
#macro START_VAR_HP_STAKE 0
#macro START_VAR_ROTATING_CAPTAIN 1
#macro START_VAR_COUNT 2

// Card Types — Active in Classic 2v2 (66-card deck: 45 base + 21 special, 7 active types)
#macro CARD_NORMAL 0
#macro CARD_MULTIPLIER 2
#macro CARD_RESET 3
#macro CARD_HEAVY 4
#macro CARD_REDUCE 5
#macro CARD_UNDO 6
#macro CARD_VIRTUAL_WEIGHT 7
#macro CARD_SKIP 8
#macro CARD_NULL 13

// Archived Specials (disabled in Classic 2v2 v2.5, reserved for M2 Roguelike)
#macro CARD_REVERSE 1
#macro CARD_CLAMP 9
#macro CARD_EMP 10
#macro CARD_MIRROR 11
#macro CARD_SURGE 12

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
#macro PROTOCOL_VERSION 4

function mode_get_name(_mode_id) {
	switch (_mode_id) {
		case MODE_COUNTING:  return "Classic 2v2 (Counting)";
		case MODE_ROGUELIKE: return "Solo Roguelike";
	}
	return "Classic 2v2 (Counting)";
}

function mode_get_desc(_mode_id) {
	switch (_mode_id) {
		case MODE_COUNTING:  return "Face-up cards, persistent 66-card deck (7 specials), Deck Tracker [Tab].";
		case MODE_ROGUELIKE: return "Solo Act 1 casino run: FFA tables, 1v1 Boss duel, Chips economy, Relics.";
	}
	return "";
}

function start_variant_get_name(_var_id) {
	switch (_var_id) {
		case START_VAR_HP_STAKE:         return "HP Stake (25 HP)";
		case START_VAR_ROTATING_CAPTAIN: return "Rotating Captain (10 HP)";
	}
	return "Unknown";
}

function start_variant_get_desc(_var_id) {
	switch (_var_id) {
		case START_VAR_HP_STAKE:         return "25 HP. Bid HP stake added to round loser. Winner sets Limit and starter.";
		case START_VAR_ROTATING_CAPTAIN: return "10 HP. No bidding. Captain rotates each round and sets Limit and starter.";
	}
	return "";
}

function card_get_title(_ctype) {
	switch (_ctype) {
		case CARD_NORMAL:         return "Value";
		case CARD_REVERSE:        return "Reverse";
		case CARD_MULTIPLIER:     return "Multiplier x2";
		case CARD_RESET:          return "Half-Reset";
		case CARD_HEAVY:          return "Heavy +5";
		case CARD_REDUCE:         return "Reduce";
		case CARD_UNDO:           return "Undo";
		case CARD_VIRTUAL_WEIGHT: return "Undo Weight";
		case CARD_SKIP:           return "Force x2";
		case CARD_CLAMP:          return "Clamp -2";
		case CARD_EMP:            return "EMP Jammer";
		case CARD_MIRROR:         return "Mirror";
		case CARD_SURGE:          return "Surge";
		case CARD_NULL:           return "NULL";
	}
	return "Card";
}

function card_get_plate_label(_card, _mod_id) {
	switch (_card.card_type) {
		case CARD_NORMAL:
			if (_card.weight == 0 && modifier_get(_mod_id).zero_override < 0) return "LIMIT +2";
			return "";
		case CARD_HEAVY:      return "HEAVY +5";
		case CARD_MULTIPLIER: return "MULT x2";
		case CARD_REDUCE:     return "REDUCE";
		case CARD_UNDO:       return "UNDO";
		case CARD_RESET:      return "HALF-RESET";
		case CARD_SKIP:       return "FORCE x2";
		case CARD_NULL:       return "NULL";
		case CARD_REVERSE:    return "REVERSE";
		case CARD_CLAMP:      return "CLAMP -2";
		case CARD_EMP:        return "EMP";
		case CARD_MIRROR:     return "MIRROR";
		case CARD_SURGE:      return "SURGE";
	}
	return "";
}

function card_get_short_code(_ctype) {
	switch (_ctype) {
		case CARD_NORMAL:         return "BASE";
		case CARD_REVERSE:        return "REV";
		case CARD_MULTIPLIER:     return "x2";
		case CARD_RESET:          return "1/2";
		case CARD_HEAVY:          return "HVY";
		case CARD_REDUCE:         return "-1";
		case CARD_UNDO:           return "UNDO";
		case CARD_VIRTUAL_WEIGHT: return "WGT";
		case CARD_SKIP:           return "2xP";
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
				return "Zero (+2 Limit): adds 0 pts and raises the effective round limit by +2.";
			}
			return "Base Card (" + _wtxt + " pts): adds its value to the bank.";
		case CARD_REVERSE:
			return "Reverse (weight: " + _wtxt + "): reverses turn direction for this round.";
		case CARD_MULTIPLIER:
			return "Multiplier x2 (weight: " + _wtxt + "): doubles the point value of the next card played.";
		case CARD_RESET:
			return "Half-Reset (weight: " + _wtxt + "): halves the bank (floor(bank/2)) and adds its weight.";
		case CARD_HEAVY:
			return "Heavy +5 (base: " + _wtxt + "): if bank <= limit after base weight, adds up to +5 (soft-capped at limit).";
		case CARD_REDUCE:
			return "Reduce (" + _wtxt + " pts): safely lowers the bank (Short Circuit flips sign to +).";
		case CARD_UNDO:
			return "Undo (weight: " + _wtxt + "): removes the previous active card from the stack (does not undo Force x2).";
		case CARD_SKIP:
			return "Force x2 (weight: " + _wtxt + "): forces the next player to play 2 cards in a row (reflectable by another Force x2).";
		case CARD_CLAMP:
			return "Clamp -2 (weight: " + _wtxt + "): lowers the effective round limit by 2 (min 1). Can be undone.";
		case CARD_EMP:
			return "EMP Jammer (weight: " + _wtxt + "): jams the special effect of the immediately following card.";
		case CARD_MIRROR:
			return "Mirror (weight: " + _wtxt + "): copies the point delta of the last active card (skips Undo weight; 0 at start or after Reset).";
		case CARD_SURGE:
			if (_rolled_weight != undefined) {
				return "Surge (rolled: " + _wtxt + "): rolled on play (deterministic for Undo/Summary).";
			}
			return "Surge 50/50 (base: " + _wtxt + "): rolls -2 or +3 on play (Short Circuit: -2 -> +2).";
		case CARD_NULL:
			return "NULL (" + _wtxt + " pts): neutral card -- safely passes your turn without changing the limit.";
	}
	return "";
}

function seat_get_team(_seat) {
	return _seat mod 2; // 0,2 -> Team A (0); 1,3 -> Team B (1)
}

function team_get_name(_team) {
	return (_team == 0) ? "Team A" : "Team B";
}
