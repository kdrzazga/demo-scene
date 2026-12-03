# Electrician – C64 port plan (Kick Assembler)

Source of reference: Atari 800 "Electrician" running in Altirra 4.30.

## What the original shows

- HUD band on top (brown): `KWH` row of 6 dials, `BATTERY LEVEL` row of 4 dials, lives (`06`), keys (`01`), building/level (`01`).
- Play field (dark grey): a tall building made of floor slabs (light grey frames, black interior).
- Both outer edges: green ladders/rails; inside them grey notched poles (climbable).
- Two red vertical power lines (left and right). The right one has short green stubs (not used in the port).
- Connectors: red ticks under a slab (ceiling socket), green ticks on top of a slab (floor socket).
- Electrician (blue overalls, cap) walks, climbs, jumps, and pulls a green wire: horizontal from the power line, then down/up to a socket.
- Bugs: green caterpillars crawling along slabs and the ground.
- `ZAP` pickup lying on the ground.
- Building is taller than the screen: the view scrolls vertically.

## Game rules for the port

- Goal: power every socket of the building. Each powered socket lights its floor (black interior turns to lit windows) and moves a KWH dial.
- Each floor gap has one wire row: the cells between the left and right power line, 8 px each = wire slots. No wires between floors.
- FIRE on a slot fills it with a horizontal section; walking with FIRE held fills every slot passed.
- FIRE + UP under a ceiling socket: slot becomes ┴ plus a vertical line up to the socket; sprite raises a hand.
- FIRE + DOWN over a floor socket: slot becomes ┬ plus a vertical line down to the socket; sprite ducks.
- A wire row is **live** when every slot from the left to the right power line is filled. Live rows turn yellow, and so do their ┴/┬ branches and sockets.
- A floor lights up (windows) when all of its sockets are live; its KWH dial: needle left = none, up = some, right = all.
- All sockets live → "POWER ON!", the building restarts after 3 s (only one building so far).
- Bug on a dead wire cell: stops, bites (short animation), the cell is removed, the circuit re-checked.
- Bug on a live wire cell: electrocuted (spark frames, score).
- `ZAP`: a 2-second sign where a bug was electrocuted (not a pickup).
- Score: 1 per wire section, 2 per junction (┴/┬ to a socket), 10 per electrocuted bug, 100 when a wire row becomes complete (once per row per building), 100 when a room (apartment) lights up, 250 when the whole building is powered (also the last one).
- Bug touches player: life lost. Battery drains while carrying wire; empty battery = life lost.
- Level done when all sockets are live → next building with more floors and bugs.

## Step 6 additions

- Battery: 4 dials × 4 units, one unit lost every 225 frames (~72 s per life). Empty → life lost; refilled on respawn and on a new building. Needle right = full, up, left, down, gone = empty.
- ZAP sign (hi-res sprite 7) appears at the electrocuted bug for 2 s, flashing yellow/white. It is only a message, not a pickup.
- Sound (SID, 3 voices): wire tick, socket connect, bite, fry, death, ZAP, POWER ON, start.
- Title screen with controls and rules; FIRE starts. Title music: "Warrior of Ras II – Kaiv" (Steven Baumrucker), PSID embedded with `LoadSid` at `$C000–$C348` (init `$C000`, play `$C010` once per frame from the title loop, zero page `$39–$3C`, `$FB–$FC`). Music runs only on the title screen; the SID is reset when FIRE starts the game. Game over returns to the title (last score stays in the HUD).

## Screen and memory map

| Area | Address | Notes |
|---|---|---|
| BASIC upstart | `$0801` | `BasicUpstart2(start)` |
| Code | `$0810–$27FF` | |
| Screen RAM | `$0400` | VIC bank 0 |
| Sprite data | `$2800–$37FF` | 64 frames × 64 bytes, pointers `$A0+` |
| Charset | `$3800–$3FFF` | `$D018 = $1E` |
| Building map | `$4000–` | full building, 40 × 43 rows |
| Colour map | `$4800–` | colour of every building cell |
| Wire map | `$5000–` | same size, one byte per cell |
| Tables / BFS queue | `$6000–` | |

- Text mode, multicolor characters (`$D016` bit 4) for slabs/ladders; hi-res chars (color < 8) for thin wires so they stay sharp.
- Raster IRQ split: line ~50 HUD (brown `$D021`, no scroll), line ~74 play field (dark grey, `$D011` YSCROLL set).

## Sprites

8 hardware sprites, multicolor, shared colors `$D025` (black outline) / `$D026` (skin):

| Sprite | Use | Frames |
|---|---|---|
| 0 | electrician | walk L ×3, walk R ×3, climb ×2, jump L/R, hold-wire, electrocuted ×2, death |
| 1–5 | bugs | crawl L ×2, crawl R ×2, bite ×2, fry ×3 |
| 6 | spark / current pulse travelling a wire | ×3 |
| 7 | ZAP sign | ×1 |

- Authoring: sprites written as ASCII art in `sprites.asm` and converted at assembly time by a KickAss function:
  ```
  .function spriteRow(s) { ... }   // "..AABB.." -> 3 bytes, multicolor pairs . A B C
  ```
  Readable in the editor, no external tools, easy to tweak.
- Sprite position: 9-bit X via `$D010`. A sprite-to-screen helper converts sprite coords ↔ char cell (`col = (x-24)/8`, `row = (y-50)/8` + scroll offset).
- More than 5 bugs on a building: only bugs inside the visible window get sprites (simple assignment each frame), no multiplexer needed in v1.

## Graphics (charset)

Charset authored the same way (ASCII art → bytes via KickAss function) in `charset.asm`:

- slab: top edge, bottom edge, left/right ends, corners, black interior, lit interior (windows)
- ladder: ROM PETSCII screen codes 79 + 80 side by side (two shafts, rung on top); ROM chars 0–127 are copied, custom chars start at 128
- power line (red vertical)
- sockets: ceiling socket, floor socket (dead / live variants)
- **wire chars: 16 chars `WIRE_BASE + mask`**, mask = N(1) E(2) S(4) W(8) → straight, corners, T, cross, ends
- HUD: digits, dial faces (needle in 4 positions), key, house, `KWH` / `BATTERY LEVEL` lettering

Wire char is never stored by hand: it is always `WIRE_BASE + (wireMap & $0F)`. Wire color in color RAM: green = dead, yellow/white cycling = live (cycling done by updating color RAM for live cells every few frames, or by flipping `$D022` if wires use the multicolor slot).

## Wire map and connection check

One byte per building cell in the wire map:

| bit | meaning |
|---|---|
| 0–3 | links N E S W |
| 4 | socket |
| 5 | unused |
| 6 | live |
| 7 | solid (slab/wall – wire cannot go here) |

Laying wire: FIRE / FIRE+UP / FIRE+DOWN OR link bits into the slot (and the vertical cells up/down to the socket), redraw, set `wiresDirty`.

**Check (`checkCircuits`, circuits.asm)**, run only when `wiresDirty` is set:

1. For each row: complete = every slot column 6..33 has E+W links.
2. Every slot with E+W links gets the row's live bit and colour; its N/S branch and socket too.
3. Count live sockets per floor → lit interiors, KWH dials, level complete.

Collision with chars (player feet, ladders, bug on wire) uses the building map + wire map lookup at the cell under the sprite's hotspot.

## Player

States: `WALK`, `CLIMB`, `JUMP` (parabola table), `FALL`, `CARRY` (flag on top of walk/climb), `DEAD`.
Left/right walk, up/down on ladder or pole climbs, up on floor = jump, fire = grab/attach/drop wire.

### Input (`input.asm`)

Joystick port 2 and keyboard work at the same time; both are merged into one `inputState` byte
(joystick layout, active high: bit0 up, bit1 down, bit2 left, bit3 right, bit4 fire).

| Action | Joystick | Keys | Matrix ($DC00 column → $DC01 row) |
|---|---|---|---|
| up | up | W | col 1 `$FD`, row bit 1 |
| left | left | A | col 1 `$FD`, row bit 2 |
| down | down | S | col 1 `$FD`, row bit 5 |
| right | right | D | col 2 `$FB`, row bit 2 |
| fire | fire | SPACE | col 7 `$7F`, row bit 4 |
| fire | | LEFT SHIFT / SHIFT LOCK | col 1 `$FD`, row bit 7 |
| fire | | RIGHT SHIFT | col 6 `$BF`, row bit 4 |

SHIFT works because the KERNAL keyboard IRQ is switched off; the matrix is scanned directly, so shifts are plain keys.
Joystick 2 shares port A with the keyboard columns: holding the joystick while pressing keys can ghost, which only ever merges into the same movement bits.

## Bugs

Each bug (sprites 1–5, at most 3 at once): cell, heading, progress 0–7 px, state (`CRAWL`, `BITE`, `FRY`), timer.
- Bug track = empty cells in columns 6..33 next to something solid (floor top, slab underside = ceiling, slab side, power line). Precomputed as bit 5 of the wire map.
- A new bug every 180 frames comes down from the top at the left or right power line. At every cell it picks a track neighbour (no U-turn unless stuck, ~2/3 keeps going straight), so it walks floors, ceilings (upside down) and climbs walls to other floors.
- Wire rows are not track except their end slots beside the power lines; bugs touch wires at ┬/┴ branches on floors/ceilings and at the end slots while climbing.
- Dead wire → `BITE` 50 frames, then the slot it belongs to (with its branch) is cut.
- Live wire → `FRY` (+10) and a 2-second ZAP sign at the bug.
- Bugs are harmless to the electrician: they only bite wires.

### Future: harmful monsters

Bugs do not hurt the electrician. Spiders are the first harmful monster; they call `killPlayer` from their own check. The bug check is still kept:
- `checkBugTouchesPlayer` (bugs.asm): cell-based overlap of a crawler with the electrician's body → `killPlayer`. It is no longer called from `updateBugs`; a harmful monster's update loop should call it (or a copy generalised to that monster's tables).
- `killPlayer` / `playerDyingTimer` / `playerSafeTimer` (player.asm) and `loseLife` (hud.asm) stay in use: the battery running out still kills the electrician.

## Scrolling (smooth)

- Map up to 36 rows (`MAX_MAP_ROWS`); each level's first byte is its ground row. Rows below the ground are filled with ground.
- `viewPixel` = top of the view in map pixels (0..`maxViewPixel`). Split into `viewTopRow` R = ceil(P/8) and `fineScrollDown` d = 8R − P.
- The play IRQ runs at raster 74 (last HUD line): it writes `$D011` with YSCROLL = (3 + d) & 7, so the first play badline is 75 + d. Lines 75..74+d are idle (byte `$3FFF` = 0 → blank).
- d = 7 would need YSCROLL 2, which makes line 74 a badline and breaks the HUD; the camera skips that pixel position (one 2-px step every 8 px).
- When R changes, the view is redrawn row by row, chars + colours, **behind the beam**: the copy starts between raster 92 and 200, after row 0 has been displayed, and stays slower than the beam, so every row is replaced after it was shown this frame and before it is shown next frame. The new d is set right before the copy.
- Camera keeps the electrician's hand 48..112 px below the view top, moving 2 px per frame.
- Sprites use map pixel − `viewPixel` (player) or (row − R)·8 + d (bugs, rats).

## Levels

| Level | Floors (slabs) | Ground row | Wire rows | Sockets | Rats |
|---|---|---|---|---|---|
| 1 | 4 | 28 | 5, 12, 19, 26 | 13 | – |
| 2 | 5 | 35 | 5, 12, 19, 26, 33 | 16 | rats: floor 1, floor 3, 2 on floor 4 (one per apartment) |
| 3 | 4 | 28 | 5, 12, 19, 26 | 13 | spider: floor 3 |
| 4 | 5 | 35 | 5, 12, 19, 26, 33 | 16 | spiders: floor 2, floor 4 |

Floors are counted from the bottom: floor 1 = ground, floor 2 = top of the lowest slab, … The top slab is the roof. HUD `BLDG` shows the level.

Two-apartment floors: a floor can be two slabs with a 2-column gap in the middle (columns 19–20). Each slab is its own apartment: own sockets, own lighting, own KWH dial. The gap is a hole the electrician (and bugs) can drop through; rats and spiders stay in their apartment.
- Level 2: floor 4 (slab top row 14) = apartments 7–18 and 21–32.
- Level 3: the slab right above the spider's corridor (slab top row 7) = apartments 7–18 and 21–32.

Lives: the game starts with 12 (two-digit display).

Top score: one value (no table), shown as `TOP` in the HUD top row, starts at 2027 and is raised whenever the score passes it (checked on every score redraw). Kept only while the program runs. "POWER ON!" is shown on the second HUD row.

After the last building's "POWER ON!" the CONGRATULATIONS screen shows lives spared, the life bonus (750 per life left, BCD) and the final score (bonus already added); FIRE returns to the title screen.

## Rats

- Level data `LEVEL_RAT, standing row, column, heading`. Each rat walks back and forth over its own floor (ends found from the floor surface), half a pixel per frame. Sprites 6, 5, 4, 3.
- Rats never kill. When a rat touches the electrician standing on its floor, it shoves him 6 px in its walking direction. If his centre is then past the floor edge, he slides on (up to 16 px) until no foot is on the floor and drops straight down (no sideways drift, so he cannot catch a ladder).
- Sprites 1..6 are shared: bugs get `6 − rats` sprites, at most 3 (level 2: 2 bugs at once).

## Spiders

- Level data `LEVEL_SPIDER, standing row, column, heading` (spiders.asm). Big: the sprite is X-expanded (48 px wide), 21 px tall.
- Walks its floor like a rat; when it reaches the left or right end of the floor it stops for 5 s (250 frames), then turns.
- Does not touch wires. Deadly: if the electrician's feet are on its row (or one row above) and the centres are less than 22 px apart → `killPlayer`. Jumping over it is possible.
- Monster sprites are handed out from sprite 6 downwards: rats first, then spiders; bugs get the rest (max 3).
- `findFloorEnds` (spiders.asm) is shared by rats and spiders.

## Cheats

- During play (not on the title screen) typing `level` followed by a digit jumps to that building, if it exists (`level1`, `level2`). Score and lives are kept.
- cheats.asm scans only L, E, V and 1–9 in the keyboard matrix (none of them is a game control); one new key per frame, progress resets on a wrong key (an `L` restarts the word).

Memory: main code `$0810–$220B`, sprites `$2800–$303F`, charset `$3800`, maps `$4000–$55A0`, second code block `$5800` (level data, title, cheats, spiders), title music `$C000`.

## Sound (SID)

Voice 1 footsteps / climbing ticks, voice 2 wire unspooling tick, voice 3 noise for zap/fry and bite crunch. Optional SID tune on title screen.

## Files

```
electrician/
  electrician.asm   main, upstart, init, main loop
  consts.asm        zero page, addresses, chars, colors
  irq.asm           raster split HUD / play field, frame counter
  input.asm         joystick 2 + WSAD / SPACE / SHIFT merged into inputState
  charset.asm       chars as ASCII art + conversion function
  sprites.asm       sprites as ASCII art + conversion function
  level.asm         building layouts (floors, sockets, ladders), builder
  player.asm        input, states, map collision
  wires.asm         wire map, slots, socket branches, wire drawing
  circuits.asm      live rows, lit floors, KWH dials, level complete
  bugs.asm          bug spawning, crawling, biting, frying
  hud.asm           dials, lives, keys, level, score
  sound.asm         SID effects
```

Build: `java -jar ..\..\..\xmaskna27\KickAss.jar electrician.asm` → `electrician.prg`.

## Milestones

1. Charset + building drawn from level data, raster split HUD.
2. Electrician sprite: walk, climb, jump, gravity, map collision.
3. Wire slots between power lines, FIRE / FIRE+UP / FIRE+DOWN, reach-up and duck poses.
4. `checkCircuits`, live coloring, lit floors, KWH dials, level complete.
5. Bugs: crawl, bite dead wire, fry on live wire, kill player.
6. HUD, lives, battery, ZAP sign, scoring, sound, title screen.
7. Tall building with vertical scrolling.
