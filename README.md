# Cardbuster (Classic 2v2 — v2.5 / M1)

Tactical push-your-luck card game powered by a deterministic stack engine (GameMaker LTS 2026). All in-game UI, card labels, logs, and Discord Rich Presence are localized to **English**.

After the audit and **v2.5 (Milestone 1)** pass, the project runs on two tracks:
- **Classic 2v2 (Counting):** cleaned, frozen 2v2 mode for friends using a **66-card deck** (45 base + 21 special, **7 active types**), with no bluff mode and no `K-for-K` trade, blitz turn timers (`Off / 5s / 10s`), dynamic bottom card nameplates, and a fair HP stake cap (`min(8, HP_A, HP_B)`).
- **Solo Roguelike Deckbuilder (planned M2–M3):** FFA elimination tables for *Chips* leading into 1v1 Boss duels, deckbuilding, and stack-modifying relics.

## Running the Game

- **From source (GameMaker LTS 2026):**
  1. Clone the repository:
     ```powershell
     git clone https://github.com/squark420/cardbuster.git
     ```
  2. Open `Karcianka.yyp` in GameMaker LTS 2026 and press `F5`.
  3. Pull updates with `git pull` inside the project folder.
- **Standalone `.exe` export:** deferred to M3 (after activating export/Steam license).

## Modes, Deck & Controls

- **Menu:** `PLAY SOLO` (ally `Bot_Tactical` vs 2 Safe Bots), `MULTIPLAYER` (TCP `6510`, LAN / Hamachi / Radmin VPN), `SETTINGS`, `EXIT`.
- **Lobby:** **`Classic 2v2 (Counting)`**, 2 start variants (`HP Stake 25 HP` / `Rotating Captain 10 HP`), turn timer (**`Off / 5s / 10s`**), per-slot bot controls (`+ BOT`, `BOT: SAFE` / `BOT: TAC`, `REMOVE`).
- **66-Card Deck (Continuous Shoe):**
  - 45 base (`[0×6, 1×10, 2×10, 3×10, 4×9]`, where `0` grants `LIMIT +2` outside *Heavy Zeros*),
  - 21 special (7 types): `Heavy +5`, `Mult x2`, `Reduce -1`, `Undo`, `Half-Reset`, `Force x2`, `NULL`.
  - *(5 archived cards: `Clamp -2`, `Mirror`, `EMP`, `Reverse`, `Surge` are excluded from Classic 2v2 and preserved on disk for M2 Roguelike.)*
- **Hotkeys:** `1–6` play card, `Space` ready (next round / rematch), `Tab` Deck Tracker, `L` action history, `H` rules guide, `M` mute, `N` next track, `F11` / `Alt+Enter` Borderless Fullscreen, `ESC` pause & audio.

## Technical Notes (v2.5)

- **Network protocol (`PROTOCOL_VERSION 4`):** authoritative TCP `6510` listen server, lightweight `PKT_TIMER` packets, and single-clone host optimization in `server_broadcast_state()`.
- **Modular 18-script architecture (zero monoliths, max 675 lines/file):**
  - Core & data: `scr_constants`, `scr_modifiers`, `scr_deck_and_stack`
  - Server & AI: `scr_server_logic`, `scr_server_net_and_view`, `scr_bot_ai`, `scr_net_transport`
  - UI Input (in `Step_0`): `scr_ui_input`
  - UI Pure Render (in `Draw_64`, zero input/network/mutation calls): `scr_ui_theme_and_display`, `scr_ui_widgets`, `scr_ui_menus_and_modals`, `scr_ui_table`, `scr_ui_table_panels`
  - Visuals, Audio & Integration: `scr_card_visuals`, `scr_vfx_and_anim`, `scr_vfx_particles`, `scr_audio`, `scr_discord_rpc`
- **Windows Firewall (Host over Hamachi):**
  ```powershell
  New-NetFirewallRule -DisplayName "Karcianka 2v2 TCP 6510" -Direction Inbound -Protocol TCP -LocalPort 6510 -Action Allow -Profile Any
  ```

## Card Art (`datafiles/cards/`)

14 PNG files (`384×544` RGBA) auto-loaded on startup with dynamic bottom nameplate labels. In v2.5, `card_skip.png` was updated to show two crimson card silhouettes + `>>` (replacing the misleading `×2`).
