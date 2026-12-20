# Cardbuster (Karcianka 2v2)

Taktyczna gra karciana 2v2 w 2D (GameMaker LTS 2026) oparta na blefie, zarządzaniu ryzykiem, talii **77 kart** (12 typów kart specjalnych) i wspólnej puli życia drużyny.

## Uruchomienie

- **Z kodu źródłowego (GameMaker LTS 2026):**
  1. Sklonuj repozytorium:
     ```powershell
     git clone https://github.com/squark420/cardbuster.git
     ```
  2. Otwórz `Karcianka.yyp` w GameMaker LTS 2026 i uruchom (`F5`).
  3. Przy kolejnych aktualizacjach wykonaj `git pull` w folderze projektu.
- **Gotowy `.exe`:** w tym commicie nie ma pliku wykonywalnego (wymaga ręcznego eksportu z GameMaker IDE: `Build -> Create Executable` na koncie z licencją eksportu Windows).

## Tryby i sterowanie

- **Menu:** `GRAJ SOLO` (sojusznik `Bot_Tactical` vs 2 Safe Boty), `HOSTUJ MECZ` (TCP `6510`), `DOLACZ DO HOSTA` (LAN / Hamachi).
- **W lobby:** wybór trybu (`Gra z liczeniem` / `Gra z blefami`), wariantu startu (`Stawka HP 25 HP` / `Rotacyjny Kapitan 10 HP`), timera oraz przycisk `DUO (vs 2 SAFE)` / `SOLO`.
- **Skróty:** `1–6` zagraj/wybierz kartę, `Spacja` gotowy (kolejna runda / rewanż), `Tab` Deck Tracker (`Gra z liczeniem`) / anonimowa pula `Karty w rundzie` (`Gra z blefami`), `H` ściąga zasad i obrażeń, `M` wyciszenie, `N` następny utwór, `F11` / `Alt+Enter` Borderless Fullscreen, `ESC` menu pauzy i audio.

## Mechaniki rozgrywki

- **Trwała talia 77 kart (Continuous Shoe) i przetasowanie:**
  - Talia 77 kart utrzymuje się między rundami (`Talia: X | Odrzucone: Y`). Na początku kolejnej rundy karty z rąk i ze stołu trafiają na stos odrzucony (`discard_pile`), a kolejne rozdania dobierane są z bieżącej talii (`draw_pile`).
  - Gdy `draw_pile` się wyczerpie, stos odrzucony zostaje automatycznie przetasowany z powrotem do talii (nowy cykl talii). Jeśli w skrajnym przypadku podczas `TOPDECK` zarówno `draw_pile`, jak i `discard_pile` są puste, runda kończy się bazową karą **2 HP** (plus aktywne modyfikatory i stawka rundy).
  - W trybie **Gra z liczeniem** (`MODE_COUNTING`) Deck Tracker oraz obliczenia `% na Bust` odejmują karty odrzucone w bieżącym cyklu aż do momentu przetasowania.
- **Tryb Blefu (`MODE_BLUFF`):**
  - Całkowicie pomija fazę wymiany kart (`PHASE_SEMI_TRADE`) — po licytacji (lub starcie z Rotacyjnym Kapitanem, z zachowaniem wylicytowanej stawki HP) gra przechodzi od razu do ustawiania limitu.
  - Pod klawiszem `Tab` (oraz przyciskiem `Karty w rundzie [Tab]` na górnym pasku HUD) dostępny jest anonimowy podgląd wszystkich kart rozdanych 4 graczom w bieżącej rundzie — posortowana i pogrupowana pula samych `{ card_type, weight }` bez właścicieli i `uid`.
- **3-etapowa wymiana K-za-K (`MODE_COUNTING`):**
  - **Etap 0 (Kapitan):** wybiera od `1` do `max_k` kart do wymiany (`TRADE_OFFER`) albo `0` kart, aby pominąć wymianę.
  - **Etap 1 (Partner — decyzja w ciemno):** partner widzi wyłącznie liczbę oferowanych kart (`trade_count`), bez podglądu ich treści (`trade_incoming_cards` pozostaje puste po stronie serwera). Może odrzucić ofertę w ciemno (`TRADE_REJECT`, karty wracają do kapitana) lub zaakceptować zobowiązanie (`TRADE_ACCEPT_OPEN`).
  - **Etap 2 (Partner — podgląd i zwrot):** dopiero po akceptacji partner ogląda odkryte karty z oferty i wybiera dokładnie `K` kart zwrotnych ze swojej ręki (`TRADE_ACCEPT`).
- **Spójność `Lustro` (`CARD_MIRROR`) po `Cofnięcie` (`CARD_UNDO`):**
  - `Lustro` kopiuje deltę punktową ostatniej faktycznej aktywnej karty na stosie, pomijając wirtualny węzeł wagi pozostawiony przez `Cofnięcie` (`CARD_VIRTUAL_WEIGHT`). Na starcie stosu lub bezpośrednio po `Pół-Reset` (`CARD_RESET`) `Lustro` kopiuje wartość `0`.

## Uwagi techniczne

- **Protokół sieciowy (`PROTOCOL_VERSION 3`):** klient wysyła wersję protokołu w `PKT_HELLO`, a serwer weryfikuje zgodność przed przydzieleniem miejsca (w razie niezgodności zwraca `PKT_REJECT`).
- **Synchronizacja timera (`PKT_TIMER`) i `delta_time`:** odliczanie timera tury oraz opóźnienia botów opierają się na `delta_time` (niezależnie od FPS), a co-sekundowe tyknięcia sieciowe korzystają z lekkiego pakietu `PKT_TIMER` zamiast ponownego rozsyłania pełnego stanu gry (`PKT_STATE`).

## Zapora Windows (Host przez Hamachi)

```powershell
New-NetFirewallRule -DisplayName "Karcianka 2v2 TCP 6510" -Direction Inbound -Protocol TCP -LocalPort 6510 -Action Allow -Profile Any
```

## Grafiki kart (opcjonalnie)

Własne PNG (`192×272` px) można wrzucać do `datafiles/cards/` — lista 14 nazw plików znajduje się w `datafiles/cards/README_KARTY.txt`.
