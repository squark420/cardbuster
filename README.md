# Cardbuster (Classic 2v2 — v2.5 / M1)

Taktyczna gra karciana na deterministycznym silniku stosu push-your-luck (GameMaker LTS 2026).

Po audycie i iteracji **v2.5 (Milestone 1)** projekt działa dwutorowo:
- **Classic 2v2 (Liczenie):** oczyszczony, zamrożony tryb 2v2 dla znajomych na talii **66 kart** (45 bazowych + 21 specjalnych, **7 aktywnych typów**), bez trybu blefu i bez handlu `K-za-K`, z krótkimi timerami blitz (`Wyłączony / 5s / 10s`), podpisami na dolnych banerach kart i naprawionym limitem stawki HP (`min(8, HP_A, HP_B)`).
- **Solo Roguelike Deckbuilder (planowany tor M2–M3):** stoły FFA z eliminacjami o żetony (*Chips*) -> pojedynki 1v1 z Bossami, budowanie talii i relikty modyfikujące stos.

## Uruchomienie

- **Z kodu źródłowego (GameMaker LTS 2026):**
  1. Sklonuj repozytorium:
     ```powershell
     git clone https://github.com/squark420/cardbuster.git
     ```
  2. Otwórz `Karcianka.yyp` w GameMaker LTS 2026 i uruchom (`F5`).
  3. Przy kolejnych aktualizacjach wykonaj `git pull` w folderze projektu.
- **Eksport standalone `.exe`:** świadomie odłożony do M3 (po aktywacji licencji eksportu/Steam).

## Tryby, talia i sterowanie

- **Menu:** `GRAJ SOLO` (sojusznik `Bot_Tactical` vs 2 Safe Boty), `MULTIPLAYER` (TCP `6510`, LAN / Hamachi / Radmin VPN), `USTAWIENIA`, `WYJSCIE`.
- **W lobby:** tryb **`Classic 2v2 (Liczenie)`**, 2 warianty startu (`Stawka HP 25 HP` / `Rotacyjny Kapitan 10 HP`), timer tury (**`Wyłączony / 5s / 10s`**), zarządzanie botami per slot (`+ BOT`, `BOT: SAFE` / `BOT: TAC`, `USUN`).
- **Talia 66 kart (Continuous Shoe):**
  - 45 bazowych (`[0×6, 1×10, 2×10, 3×10, 4×9]`, gdzie `0` daje `LIMIT +2` poza *Ciężkimi Zerami*),
  - 21 specjalnych (7 typów): `Ciezka +5`, `Mnoznik x2`, `Redukcja -1`, `Cofniecie`, `Pol-Reset`, `Przymus x2`, `NULL`.
  - *(5 kart: `Zacisk -2`, `Lustro`, `EMP`, `Odwrocenie`, `Przepiecie` wyłączono z Classic 2v2 i zachowano w archiwum pod M2 Roguelike.)*
- **Skróty:** `1–6` zagraj kartę, `Spacja` gotowy (następna runda / rewanż), `Tab` Deck Tracker, `L` historia akcji, `H` ściąga zasad, `M` wyciszenie, `N` następny utwór, `F11` / `Alt+Enter` Borderless Fullscreen, `ESC` pauza i audio.

## Uwagi techniczne (v2.5)

- **Protokół sieciowy (`PROTOCOL_VERSION 4`):** autorytatywny listen-server TCP `6510`, lekkie pakiety `PKT_TIMER` i optymalizacja `server_broadcast_state()` (pojedynczy `net_deep_clone` tylko dla hosta).
- **Rozdział Input / Render:** wejście i obsługa akcji działają w `scr_ui_input.gml` (`Step_0.gml`), natomiast `scr_ui_render_and_input.gml` (`Draw_64.gml`) odpowiada wyłącznie za renderowanie i rejestrowanie prostokątów aktywnej warstwy.
- **Zapora Windows (Host przez Hamachi):**
  ```powershell
  New-NetFirewallRule -DisplayName "Karcianka 2v2 TCP 6510" -Direction Inbound -Protocol TCP -LocalPort 6510 -Action Allow -Profile Any
  ```

## Grafiki kart (`datafiles/cards/`)

14 plików PNG (`384×544` RGBA) ładowanych automatycznie przy starcie gry, z dynamicznym podpisem rysowanym w dolnym banerze karty. W v2.5 poprawiono `card_skip.png` (2 czerwone karty + `>>` zamiast mylącego `×2`).
