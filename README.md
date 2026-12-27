# Cardbuster (v2.6 — M2 Solo Roguelike Playtest + Classic 2v2)

Tactical push-your-luck card game powered by a deterministic stack engine (GameMaker LTS 2026). All in-game UI, card labels, logs, and Discord Rich Presence are localized to **English**.

## Game Modes

### 1. Solo Roguelike (Act 1 Vertical Slice — M2)
- **Casino Floor Map:** clear the **Standard Table** (4p FFA, Ante 1C) or **High-Roller Table** (4p FFA, Ante 2C, volatile modifiers) to unlock the **Act 1 Boss Table** (1v1 duel, 24 Chips).
- **Single-Currency `Chips` Economy:** Chips act as both your HP across tables (`0 Chips = Defeat`) and Shop currency.
- **Core FFA & 1v1 Rules:**
  - **1-Shot Blind Bid (`0..+3C`):** simultaneous secret bid; winner sets the starting round limit (`8–14`).
  - **Lock-In Fold:** fold for half stake (`max(1, floor(stake/2))`) before the bank hits `>= 50%` of the effective limit.
  - **Draw-to-4 & Capped Boost:** every `N+1` cards in 3p/4p (`+3 Limit, +1 Stake`) and every `5` cards in 1v1 (`+2 Limit, +1 Stake`), with a hard base limit cap at `20` (Stake-only afterwards).
  - **Asymmetric Deckbuilding:** personal 20-card starter `run_deck` vs shared 44-card House deck.
- **Reward Shop & 8 Build-Defining Relics:** after clearing an FFA table, claim **1 free pick + 1 optional paid pick** (cards, Relics, or Remove Card; anti-suicide guard requires `chips > cost`). Includes 8 purely positive Relics (*Zero-Day Engine*, *Heavyweight Crown*, *Overclocked Multiplier*, *Echo Chamber*, *Double Down Protocol*, *Phoenix Reset*, *High Roller's Edge*, *Safety Net*).
- **3 Act 1 Bosses (1v1 Duel):** *The Broker* (*Iron Ceiling*), *The Jitter* (*Short Circuit*), and *The Auditor* (*Tight Audit*). Every Boss triggers **House Cut** (merges a working copy of your Run Deck with the Boss's upgraded deck and splits it) and exposes **Boss Tell** (2 shuffled top candidate cards from the Boss's hand).

### 2. Classic 2v2 (Counting — v2.5 / M1)
- Frozen 2v2 mode for friends (LAN / Hamachi / Radmin VPN over TCP `6510`, or local solo with bots) using a **66-card continuous deck** (45 base + 21 special, **7 active types**), 2 start variants (`HP Stake 25 HP` / `Rotating Captain 10 HP`), turn timers (`Off / 5s / 10s`), and fair HP stake cap (`min(8, HP_A, HP_B)`).

## Running the Game

- **Playtest ZIP (`Releases`):** extract `Cardbuster_v2.6.zip` and run `Karcianka.exe`.
- **From source (GameMaker LTS 2026):**
  1. Clone the repository:
     ```powershell
     git clone https://github.com/squark420/cardbuster.git
     ```
  2. Open `Karcianka.yyp` in GameMaker LTS 2026 and press `F5`.
  3. Pull updates with `git pull` inside the project folder.

## Controls & Display

- **Hotkeys:** `1–4` (Roguelike) / `1–6` (2v2) play card, `Space` ready/continue, `Tab` Your Run Deck / Deck Tracker, `L` action history, `H` contextual rules guide, `M` mute, `N` next track, `F11` / `Alt+Enter` Borderless Fullscreen, `ESC` pause & settings.
- **Frame Rate & Polish (M2.6):** local `60 / 144 / 240 FPS` preset in Settings (persisted in `settings.ini`), `delta_time`-scaled animations with 60 Hz fixed accumulators for audio/particles, and animated deal/draw card flights.

## Technical Notes (v2.6)

- **Network protocol (`PROTOCOL_VERSION 4`):** authoritative TCP `6510` listen server, lightweight `PKT_TIMER` packets, and single-clone host optimization.
- **Modular 26-script architecture (zero monoliths, all files `< 700` lines, strict Pure Render separation):**
  - Core & data: `scr_constants`, `scr_modifiers`, `scr_deck_and_stack`, `scr_roguelike_data`
  - Server & AI: `scr_server_logic`, `scr_server_seats`, `scr_roguelike_run`, `scr_roguelike_shop`, `scr_roguelike_boss`, `scr_server_net_and_view`, `scr_bot_ai`, `scr_net_transport`
  - UI Input (`Step_0`): `scr_ui_input`
  - UI Pure Render (`Draw_64`): `scr_ui_theme_and_display`, `scr_ui_widgets`, `scr_ui_menus_and_modals`, `scr_ui_table`, `scr_ui_table_panels`, `scr_ui_roguelike`, `scr_ui_roguelike_shop`, `scr_ui_roguelike_boss`
  - Visuals, Audio & Integration: `scr_card_visuals`, `scr_vfx_and_anim`, `scr_vfx_particles`, `scr_audio`, `scr_discord_rpc`
- **Windows Firewall (Classic 2v2 Host over Hamachi):**
  ```powershell
  New-NetFirewallRule -DisplayName "Karcianka 2v2 TCP 6510" -Direction Inbound -Protocol TCP -LocalPort 6510 -Action Allow -Profile Any
  ```
