# VAMPIRE – C64 port plan (Kick Assembler)

Source of reference: the Phaser game in `demo-scene/vampire` (`files/*.js`, `RULES.md`).
The C64 version follows its rules and AI as closely as 8 bits allow.

## Decisions

- Kick Assembler 5.25 (`..\russian-eggs\KickAss.jar`), like the other games here.
- The player chooses a side on the title screen: lead the hunters, or be the vampire.
- Both rulesets, chosen on the title screen: Classic (main branch) and New.
- Joystick in port 2 plus a few keys.

## Build

- `tools\make_assets.py` (Python 3.11 with numpy, Pillow, opencv) writes everything in `generated\`:
  the in-game map bitmap, the faces, the character set, sprites and all rule tables
  (city data, distances, move sets, fight matrices, AI value tables).
- `build.bat` assembles `vampire.asm` into `vampire.prg`.
- Run `vampire.prg` with `x64sc vampire.prg`; joystick in port 2, J shows the journal.

## Screens

Every screen is a raster split: a multicolour bitmap on top, multicolour text below.
Both halves share one screen matrix: bitmap rows hold colours, text rows hold characters.

| Screen | Bitmap rows | Text rows |
|---|---|---|
| Title | 0-8: the four faces | 9-24: title, rules, sides |
| Map | 0-19: 160×160 map | 20-24: status, hunters, city info, prompt, news |
| Fight | 0-8: faces of the fighters | 9-24: names, HP, slots, zombies, chip tray, story |
| News | none | 0-24: the journal |

- Text uses colours 0-7 (hires characters inside multicolour text mode).
- Chip icons are 2×2 multicolour characters: rim = $d022 (orange), fill = $d023 (dark blue),
  symbol = the character colour.
- City dots on the map own the colour-RAM colour of their cell, so a city is recoloured
  by writing one colour-RAM byte: white normal, flashing yellow reachable, black victim,
  purple zombie guard, cyan fresh trail, orange plot target.
- Sprites: cursor, three hunter tokens, vampire token.

## Memory

| Range | Use |
|---|---|
| $0810-$3fff | code: main, input, text, screens, map and fight UI, faces |
| $4000-$47ff | character set (ROM letters + icons) |
| $4800-$4bff | screen matrix |
| $4c00-$4d3f | sprites |
| $5000-$563f | map colours (loaded here, stored at $e000 at start) |
| $5640-$5fff | fight matrices |
| $6000-$78ff | map bitmap, loaded in place; rows 0-8 are redrawn for faces |
| $7900-$7fff | strings (bitmap rows 20-24 are never shown) |
| $8000-$c7ff | hunt rules, computer players, fight rules, tables |
| $c800-$cd9f | fight AI payoff tables (not in the file) |
| $e000-$fb7f | map rows 0-8, map colours, journal (Kernal banked out, $01 = $35) |

## Program flow

The JavaScript `Hunt` is event driven; here a dispatcher runs the current phase until the game is over:
lair → vampire → moving → (fighting → fleeing → retreating) → next turn.
Human phases call a screen routine that waits for the player; computer phases call the AI.

## Simplifications

- City-set and distance work is precomputed (40×40 tables, 5-byte bitsets).
- Fight AI: the same fictitious-play rehearsal as `VampireMind`/`HunterMind`,
  with fixed-point values (1.0 = 1024) and 48 rounds instead of 800.
- Hunter AI odds: 16-bit fixed point per city, renormalised after each step.
