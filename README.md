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
- **Skróty:** `1–6` zagraj/wybierz kartę, `Spacja` gotowy (kolejna runda / rewanż), `Tab` Deck Tracker (`Counting`), `H` ściąga zasad i obrażeń, `M` wyciszenie, `N` następny utwór, `F11` / `Alt+Enter` Borderless Fullscreen, `ESC` menu pauzy i audio.

## Zapora Windows (Host przez Hamachi)

```powershell
New-NetFirewallRule -DisplayName "Karcianka 2v2 TCP 6510" -Direction Inbound -Protocol TCP -LocalPort 6510 -Action Allow -Profile Any
```

## Grafiki kart (opcjonalnie)

Własne PNG (`192×272` px) można wrzucać do `datafiles/cards/` — lista 14 nazw plików znajduje się w `datafiles/cards/README_KARTY.txt`.
