# bare-metal-ff

Final Fight tribute animation as a bare-metal UEFI application in Rust (`#![no_std]`, no OS).
Damnd walks the rooftop, Cody and Haggard come at him, he punches them away.

Sprites are read at build time from `../../../ts-playwright/games/fight-final`
(override with the `FF_SPRITES` environment variable) and baked into the `.efi`.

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

Real PC: write `ff.img` to a USB stick (Rufus, DD mode), Secure Boot off.

Esc returns to the firmware.
