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

The mouse works only in the menu and is switched off while a game runs. Firmware pointer devices are used when present,
otherwise the PS/2 mouse is driven directly (`game/src/ps2_mouse.rs`). In VirtualBox click into the window to capture it.
The firmware's 5 minute boot watchdog is disabled at start.

Menu: Up/Down or the mouse select, Enter, Space or a left click starts, Esc exits to the firmware. Esc inside a program returns to the menu.
