/// @description Solo Roguelike static data: 8 build-defining Relics, 3 Act 1 Bosses, asymmetric deck builders, and M1-active shop pool (English)

function relics_init() {
	global.rg_relic_defs = [
		{
			relic_id: RELIC_ZERO_DAY_ENGINE,
			name: "Zero-Day Engine",
			archetype: "Limit / Zero Control",
			short_tag: "0:+3L/-1B",
			desc: "Your 0 cards grant +3 Limit (instead of +2) and lower bank by -1.",
			accent_col: make_color_rgb(112, 248, 186)
		},
		{
			relic_id: RELIC_HEAVYWEIGHT_CROWN,
			name: "Heavyweight Crown",
			archetype: "Heavy / High-Risk",
			short_tag: "HVY:+2L",
			desc: "Your Heavy +5 raises effective limit by +2 first, then applies its +5 bonus.",
			accent_col: make_color_rgb(235, 118, 80)
		},
		{
			relic_id: RELIC_OVERCLOCKED_MULT,
			name: "Overclocked Multiplier",
			archetype: "Burst / Combo",
			short_tag: "MULT x3",
			desc: "Your Multiplier cards upgrade the next card multiplier from x2 to x3.",
			accent_col: make_color_rgb(203, 72, 183)
		},
		{
			relic_id: RELIC_ECHO_CHAMBER,
			name: "Echo Chamber",
			archetype: "Special Tempo",
			short_tag: "1ST:+2L",
			desc: "Your first special card each round grants +2 effective limit and reduces BOOST IN by 1.",
			accent_col: make_color_rgb(26, 200, 237)
		},
		{
			relic_id: RELIC_DOUBLE_DOWN,
			name: "Double Down Protocol",
			archetype: "Force x2 Aggro",
			short_tag: "2xP:-1B",
			desc: "Playing Force x2 lowers bank by -1 immediately; targets busting under your Force x2 lose +2 extra Chips.",
			accent_col: make_color_rgb(196, 40, 71)
		},
		{
			relic_id: RELIC_PHOENIX_RESET,
			name: "Phoenix Reset",
			archetype: "Stall / Bank Control",
			short_tag: "RST /3",
			desc: "Your Half-Reset divides bank by 3 instead of 2; first use per table restores +1 Chip.",
			accent_col: make_color_rgb(245, 194, 66)
		},
		{
			relic_id: RELIC_HIGH_ROLLER_EDGE,
			name: "High Roller's Edge",
			archetype: "Aggressive Bidding",
			short_tag: "BID +2C",
			desc: "Winning Blind Bid adds +2 bonus Chips on round win (no extra loss penalty); winning on +2/+3 bid heals +1 Chip.",
			accent_col: make_color_rgb(250, 214, 102)
		},
		{
			relic_id: RELIC_SAFETY_NET,
			name: "Safety Net",
			archetype: "Glass Cannon",
			short_tag: "1x SAVE",
			desc: "Once per table, when your play would bust, freeze bank at effective limit instead and draw an extra card.",
			accent_col: make_color_rgb(112, 248, 186)
		}
	];
}

function relic_get(_relic_id) {
	if (!variable_global_exists("rg_relic_defs")) {
		relics_init();
	}
	if (_relic_id < 0 || _relic_id >= array_length(global.rg_relic_defs)) {
		return global.rg_relic_defs[0];
	}
	return global.rg_relic_defs[_relic_id];
}

function relic_get_all() {
	if (!variable_global_exists("rg_relic_defs")) {
		relics_init();
	}
	return global.rg_relic_defs;
}

function relic_has(_relic_list, _relic_id) {
	if (!is_array(_relic_list)) return false;
	for (var _i = 0; _i < array_length(_relic_list); _i++) {
		if (_relic_list[_i] == _relic_id) return true;
	}
	return false;
}

function rg_build_stack_hooks(_relic_list, _owner_seat = 0) {
	if (!is_array(_relic_list) || array_length(_relic_list) == 0) {
		return undefined;
	}
	var _has_zero_day    = relic_has(_relic_list, RELIC_ZERO_DAY_ENGINE);
	var _has_heavy_crown = relic_has(_relic_list, RELIC_HEAVYWEIGHT_CROWN);
	var _has_overclock   = relic_has(_relic_list, RELIC_OVERCLOCKED_MULT);
	var _has_echo        = relic_has(_relic_list, RELIC_ECHO_CHAMBER);
	var _has_double_down = relic_has(_relic_list, RELIC_DOUBLE_DOWN);
	var _has_phoenix     = relic_has(_relic_list, RELIC_PHOENIX_RESET);
	var _has_high_roller = relic_has(_relic_list, RELIC_HIGH_ROLLER_EDGE);
	var _has_safety_net  = relic_has(_relic_list, RELIC_SAFETY_NET);

	return {
		owner_seat: _owner_seat,
		zero_limit_bonus: _has_zero_day ? 1 : 0,
		zero_bank_delta: _has_zero_day ? -1 : 0,
		heavy_limit_bonus: _has_heavy_crown ? 2 : 0,
		mult_value: _has_overclock ? 3 : 2,
		first_special_limit_bonus: _has_echo ? 2 : 0,
		first_special_boost_reduce: _has_echo ? 1 : 0,
		skip_bank_delta: _has_double_down ? -1 : 0,
		double_down_bust_chips: _has_double_down ? 2 : 0,
		reset_divisor: _has_phoenix ? 3 : 2,
		phoenix_first_use_chips: _has_phoenix ? 1 : 0,
		high_roller_win_bonus: _has_high_roller ? 2 : 0,
		high_roller_bid_heal: _has_high_roller ? 1 : 0,
		has_safety_net: _has_safety_net
	};
}

function bosses_init() {
	global.rg_boss_defs = [
		{
			boss_id: BOSS_THE_BROKER,
			name: "The Broker",
			house_name: "House of Iron Limits",
			start_chips: 24,
			forced_mod_id: -1,
			passive_title: "Iron Ceiling",
			passive_desc: "Every 2nd round lowers starting max limit by 2. Merges your deck with extra Heavy +5 and NULL."
		},
		{
			boss_id: BOSS_THE_JITTER,
			name: "The Jitter",
			house_name: "House of Volatility",
			start_chips: 24,
			forced_mod_id: MOD_SHORT_CIRCUIT,
			passive_title: "Short Circuit",
			passive_desc: "Enforces Short Circuit every round (negative weights flip +). Merges your deck with extra Multiplier x2 and Reduce."
		},
		{
			boss_id: BOSS_THE_AUDITOR,
			name: "The Auditor",
			house_name: "House of Order",
			start_chips: 24,
			forced_mod_id: -1,
			passive_title: "Tight Audit",
			passive_desc: "Leaving headroom <= 2 without a special for 2 turns lowers limit by 1 after the Boss's turn. Merges your deck with extra Undo, Force x2, and Half-Reset."
		}
	];
}

function boss_get(_boss_id) {
	if (!variable_global_exists("rg_boss_defs")) {
		bosses_init();
	}
	if (_boss_id < 0 || _boss_id >= array_length(global.rg_boss_defs)) {
		return global.rg_boss_defs[0];
	}
	return global.rg_boss_defs[_boss_id];
}

function boss_get_all() {
	if (!variable_global_exists("rg_boss_defs")) {
		bosses_init();
	}
	return global.rg_boss_defs;
}

function rg_deck_clone(_deck) {
	var _out = [];
	if (!is_array(_deck)) return _out;
	for (var _i = 0; _i < array_length(_deck); _i++) {
		var _c = _deck[_i];
		array_push(_out, deck_make_card(_c.uid, _c.card_type, _c.weight));
	}
	return _out;
}

// Player personal starter run_deck: 20 cards (12 base + 8 active M1 specials)
function rg_deck_build_starter(_uid_start = 1001) {
	var _deck = [];
	var _uid = _uid_start;
	var _base_counts = [2, 3, 3, 3, 1];
	for (var _val = 0; _val <= 4; _val++) {
		for (var _k = 0; _k < _base_counts[_val]; _k++) {
			array_push(_deck, deck_make_card(_uid, CARD_NORMAL, _val));
			_uid++;
		}
	}
	var _specs = [
		[CARD_HEAVY, 1],
		[CARD_HEAVY, 2],
		[CARD_MULTIPLIER, 1],
		[CARD_REDUCE, -1],
		[CARD_UNDO, 2],
		[CARD_RESET, 3],
		[CARD_SKIP, 2],
		[CARD_SKIP, 2]
	];
	for (var _i = 0; _i < array_length(_specs); _i++) {
		array_push(_deck, deck_make_card(_uid, _specs[_i][0], _specs[_i][1]));
		_uid++;
	}
	return _deck;
}

// FFA bot house_deck: 44 cards (30 base + 14 active M1 specials; archived specials gated)
function rg_deck_build_house(_uid_start = 5001) {
	var _deck = [];
	var _uid = _uid_start;
	var _base_counts = [4, 7, 7, 7, 5];
	for (var _val = 0; _val <= 4; _val++) {
		for (var _k = 0; _k < _base_counts[_val]; _k++) {
			array_push(_deck, deck_make_card(_uid, CARD_NORMAL, _val));
			_uid++;
		}
	}
	var _spec_defs = [
		{ ctype: CARD_HEAVY,      weights: [1, 2, 3] },
		{ ctype: CARD_MULTIPLIER, weights: [1, 2] },
		{ ctype: CARD_REDUCE,     weights: [-1, -1, -1] },
		{ ctype: CARD_UNDO,       weights: [2, 3] },
		{ ctype: CARD_RESET,      weights: [3] },
		{ ctype: CARD_SKIP,       weights: [2, 3] },
		{ ctype: CARD_NULL,       weights: [0] }
	];
	for (var _t = 0; _t < array_length(_spec_defs); _t++) {
		var _sd = _spec_defs[_t];
		for (var _wi = 0; _wi < array_length(_sd.weights); _wi++) {
			array_push(_deck, deck_make_card(_uid, _sd.ctype, _sd.weights[_wi]));
			_uid++;
		}
	}
	return _deck;
}

// Upgraded Boss house_deck (20 cards: 16 core + 4 house-specific active M1 upgrades)
function rg_deck_build_boss_house(_boss_id, _uid_start = 7001) {
	var _deck = [];
	var _uid = _uid_start;
	var _base_counts = [2, 3, 3, 3, 3];
	for (var _val = 0; _val <= 4; _val++) {
		for (var _k = 0; _k < _base_counts[_val]; _k++) {
			array_push(_deck, deck_make_card(_uid, CARD_NORMAL, _val));
			_uid++;
		}
	}
	array_push(_deck, deck_make_card(_uid++, CARD_REDUCE, -1));
	array_push(_deck, deck_make_card(_uid++, CARD_NULL, 0));

	var _upgrades = [];
	switch (_boss_id) {
		case BOSS_THE_BROKER:
			_upgrades = [[CARD_HEAVY, 1], [CARD_HEAVY, 2], [CARD_NULL, 0], [CARD_NULL, 0]];
			break;
		case BOSS_THE_JITTER:
			_upgrades = [[CARD_MULTIPLIER, 1], [CARD_MULTIPLIER, 2], [CARD_REDUCE, -1], [CARD_REDUCE, -1]];
			break;
		case BOSS_THE_AUDITOR:
		default:
			_upgrades = [[CARD_UNDO, 2], [CARD_SKIP, 2], [CARD_SKIP, 3], [CARD_RESET, 3]];
			break;
	}
	for (var _u = 0; _u < array_length(_upgrades); _u++) {
		array_push(_deck, deck_make_card(_uid++, _upgrades[_u][0], _upgrades[_u][1]));
	}
	return _deck;
}

// Reward/Shop card pool: ONLY active M1 cards (Zero + 7 active M1 specials; archived specials gated)
function rg_shop_get_card_pool() {
	return [
		{ card_type: CARD_NORMAL,     weight: 0,  tier: 1 },
		{ card_type: CARD_REDUCE,     weight: -1, tier: 1 },
		{ card_type: CARD_NULL,       weight: 0,  tier: 1 },
		{ card_type: CARD_HEAVY,      weight: 1,  tier: 2 },
		{ card_type: CARD_HEAVY,      weight: 2,  tier: 1 },
		{ card_type: CARD_MULTIPLIER, weight: 1,  tier: 2 },
		{ card_type: CARD_MULTIPLIER, weight: 2,  tier: 1 },
		{ card_type: CARD_UNDO,       weight: 2,  tier: 2 },
		{ card_type: CARD_RESET,      weight: 3,  tier: 2 },
		{ card_type: CARD_SKIP,       weight: 2,  tier: 2 }
	];
}

function rg_make_card_from_template(_tpl, _uid) {
	return deck_make_card(_uid, _tpl.card_type, _tpl.weight);
}

function rg_get_boost_interval(_alive_cnt) {
	return (_alive_cnt <= 2) ? RG_BOOST_INTERVAL_1V1 : (_alive_cnt + 1);
}
