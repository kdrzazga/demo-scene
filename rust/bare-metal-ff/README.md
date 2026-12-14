# bare-metal-ff

Final Fight tribute animation as a bare-metal UEFI application in Rust (`#![no_std]`, no OS).
Damnd walks the rooftop, Cody and Haggard come at him, he punches them away.

Sprites are read at build time from `../../../ts-playwright/games/fight-final`
(override with the `FF_SPRITES` environment variable) and baked into the `.efi`.

## Menu

The K&A+ logo and the selected entry's description are on the left, the list of programs on the right.
To add a program, append a `CatalogEntry` (title, description, launch function) to `game/src/catalog.rs`.

## Blackout

Original top-down wiring game. The rules and the five levels are in the `blackout` crate (no UEFI, tested with
`cargo test -p blackout`), drawing is in `game/src/blackout_view.rs`. Worker and interiors are taken from
`demo-scene/electrician/files` at build time.

- Orange feeder cable runs from the substation S to a transformer. Cable leaving the transformer supplies customers next to it.
- Feeder and supply cable must not touch, or the customers stay dark.
- Home = 1, office = 2, gym = 3 units. Above the transformer capacity the whole group trips.
- Lightning burns exposed cable after a 4 second warning. Walk over it with the reel on to repair it for free.
- Live cable (orange or cyan) kills rats and spiders; a new one appears after 30 seconds. Bats are immune. Dead and tripped cable is harmless.
- Rats run to the nearest street cable and, if it is not live, bite through it in 3 seconds. Step on a rat to chase it off for 15 seconds.
- Spiders kill on touch and give chase within 5 steps. Three lives per level, restart at the substation.
- Bats fly across rooftops and push the electrician up to 3 cells. Inside the substation he is safe from everything.
- Keep every customer lit until the STABLE bar is full, before dawn.

Keys: arrows walk, Space reel on/off, X pick up cable, Enter tunnel, R restart, Esc menu.

## Chicken Coop

Original egg-catching game. Rules are in the `chickencoop` crate (no UEFI, tested with `cargo test -p chickencoop`),
drawing is in `game/src/chicken_coop_view.rs`. The C64 version is in `demo-scene/commodore64/games/russian-eggs/chicken-coop.asm`.

- A hen flaps before it lays. Painted eggs are worth 1 point, golden 5. Green eggs are rotten: let them fall.
- Basket overhead doubles the points but meets the egg earlier. A broken good egg or a caught rotten one costs a life.
- 8 eggs fill the basket. Carry it to the cart for 10 points; every third full basket returns a life.
- Every 12 caught eggs start a faster wave.

Keys: Left/Right move, Up/Down basket overhead/low, Enter start, S switches HD audio / PC speaker, Esc menu.

## Fruit Monster

Original platform game, ported from `demo-scene/commodore64/games/fruit-moster`. Rules and the five levels are in the
`fruitmonster` crate (no UEFI, tested with `cargo test -p fruitmonster`, including a check that every fruit can be reached),
drawing is in `game/src/fruit_monster_view.rs`, pictures in `game/src/fruit_monster_art.rs`.

- Eat all the fruit to finish a level: banana 3 points, cherries 4, apple 5. Five levels: garden, cave, Egypt, Arctic, space.
- Creatures and pits cost one of three lives. The monster blinks and is safe for 2 seconds after a start.
- Hold jump to jump higher. Gravity is lower in space.

Keys: Left/Right or A/D walk, Up, W, Space or Shift jump, Down or S drop off a platform, Enter start,
M switches HD audio / PC speaker, Esc menu.

The firmware reports key presses but not releases, so `game/src/keyboard.rs` reads the PS/2 controller and USB boot keyboards
directly (decoding in the `heldkeys` crate, `cargo test -p heldkeys`). When neither answers, it guesses held keys from key repeat.

## Cold Boots

Original mouse-controlled squad game. Rules and the three missions are in the `coldboots` crate (no UEFI, tested with
`cargo test -p coldboots`, including a bot that plays every mission), drawing is in `game/src/cold_boots_view.rs`.

- Camp on the ridge: click volunteers to pick up to four, then DEPART. Losses are permanent and marked with a cross on the hill, every victory brings three more.
- Left click walks, hold right to shoot, middle button or Space throws a charge. The camera looks towards the pointer.
- Water more than halves walking speed and slows shooting. High ground is reached by ramps, adds 35 % range and shoots over trees.
- Huts keep sending robots and only charges destroy them. A mission is won when no hut and no robot is left.
- Rifle, robot and explosion sounds are generated in `game/src/synthesizer.rs`. The camp screen lets you choose where they
  play, and clicking a choice plays a test shot:
  - HD AUDIO: Intel HD Audio driver (`hd_audio.rs` controller, `hd_codec.rs` speaker and headphone routing, `pci.rs`
    firmware PCI access), falling back to an AC'97 card (`ac97.rs`, the VirtualBox default). The line under the buttons
    names the codec or says what went wrong. No HDMI, USB or SoundWire audio.
  - PC SPEAKER: beeps (`sound.rs`), also the default when no sound card works.

## Build

```
cargo xtask        # target/.../bare-metal-ff.efi, esp/EFI/BOOT/BOOTX64.EFI, ff.img, ff.iso
cargo xtask vdi    # the same plus ff.vdi for VirtualBox (fixed UUID, safe to rebuild)
```

## Run

QEMU:

```
qemu-system-x86_64 -bios <qemu>\share\edk2-x86_64-code.fd -drive format=raw,file=fat:rw:esp -m 256M
```

VirtualBox: Settings → System → Enable EFI, attach `ff.vdi` as the SATA disk.

CD/DVD: burn `ff.iso` (right-click → Burn disc image). It is UEFI-only: El Torito no-emulation entry, platform 0xEF,
pointing at `EFIBOOT.IMG`, a FAT image holding `EFI/BOOT/BOOTX64.EFI`. In VirtualBox, mount it in the optical drive with EFI enabled.

Real PC (64-bit UEFI, Secure Boot off): burn `ff.iso` to a disc, or write `ff.iso` or `ff.img` to a USB stick
(Rufus, DD mode). The ISO also carries an MBR with an EFI system partition over `EFIBOOT.IMG`, so it boots from both.

The mouse works in the menu and in Cold Boots, which needs it. It is switched off in the other programs. Firmware pointer devices are used when present,
otherwise the PS/2 mouse is driven directly (`game/src/ps2_mouse.rs`). In VirtualBox click into the window to capture it.
The firmware's 5 minute boot watchdog is disabled at start.

Menu: Up/Down or the mouse select, Enter, Space or a left click starts, Esc exits to the firmware. Esc inside a program returns to the menu.
