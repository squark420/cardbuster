Karcianka 2v2 — Folder na grafiki kart (PNG)
===========================================

Wrzucaj tutaj gotowe obrazy PNG kart (np. z Carbona / Nano Banana 3).
Gra automatycznie wczyta je przy uruchomieniu z tego folderu
(`datafiles/cards/` w projekcie lub `cards/` obok pliku `.exe`).
Brakujace pliki automatycznie uzywaja sprite'ow z IDE (`spr_card_*`)
albo wbudowanego renderera proceduralnego.

Wymagane nazwy plikow (14 sztuk):
- card_back.png        (rewers karty)
- card_normal.png      (karta bazowa 0-4)
- card_reverse.png     (Odwrocenie kolejki)
- card_multiplier.png  (Mnoznik x2)
- card_reset.png       (Pol-Reset)
- card_heavy.png       (Ciezka +5)
- card_reduce.png      (Redukcja -1)
- card_undo.png        (Cofniecie / Undo)
- card_skip.png        (Przymus x2)
- card_clamp.png       (Zacisk -2)
- card_emp.png         (Tlumik EMP)
- card_mirror.png      (Lustro)
- card_surge.png       (Przepiecie -2/+3)
- card_null.png        (NULL 0)

Zalecany format i strefy bezpieczne:
- Rozdzielczosc: 192 x 272 px (skala 2x dla karty 96 x 136 px w GUI).
- Format: PNG (32-bit RGBA, opcjonalnie zaokraglone przezroczyste rogi).
- Lewy gorny rog 72 x 72 px (w skali 2x): zostaw czysty / kontrastowy
  pod dynamiczna odznake wagi karty (+w / -w).
- Prawy gorny rog 56 x 44 px (w skali 2x): zostaw miejsce pod mala
  odznake "TY" widoczna na wlasnych kartach w trybie blefu.
