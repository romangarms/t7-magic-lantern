# Rebel T7 (2000D) in Magic Lantern's QEMU

## What's in this folder

- `../local/rom-dump-fw130/` (not in git): your ROM dump from firmware 1.3.0. ROM1.BIN is verified good (MD5 `2f7d53ef61c511a4cdbbdf0b87a28637`). ROM0.BIN is unconnected address space, so it's expected to be junk. **Keep these private. Canon's code is copyrighted.**
- `setup.sh`: installs dependencies, clones `magiclantern_simplified` and `qemu-eos` (branch `qemu-eos-v4.2.1`), adds the 2000D model, builds, and copies in your ROMs.
- `add_2000d.py`: adds a `2000D` model to qemu-eos. It copies the 1300D's model entry, with one change found in your dump.

## What's different from the 1300D

- The 1300D's model entry starts the firmware at `0xFF0C0000`.
- In your dump, that address is empty (all `0xFF`).
- Your RESCUE.LOG reports `ROMBASEADDR 0xFE0C0000`, and ROM1.BIN has DryOS's boot marker `gaonisoy` at offset `0xC0000`. ROM1 is mapped at `0xF8000000` and mirrored every 32 MB, which puts it at `0xFE0C0000`.
- So the 2000D model uses `firmware_start = 0xFE0C0000`.
- Everything else, including the 1300D's special cases in `eos.c`, is copied over as a starting point.

## Steps

1. **Install WSL with Ubuntu 22.04** (once). Run this in an administrator PowerShell, then reboot:
   ```
   wsl --install -d Ubuntu-22.04
   ```
   Open "Ubuntu 22.04" from the Start menu and create a user.
2. **Run the setup script** inside Ubuntu:
   ```
   bash qemu/setup.sh        # from the repo folder, e.g. /mnt/c/Users/<you>/Documents/GitHub/t7-magic-lantern
   ```
3. **Boot the emulated camera**:
   ```
   cd ~/eos/qemu-eos/magiclantern
   ./run_qemu.py 2000D
   ```
   Windows 11 shows the QEMU window through WSLg.

## What to expect

This works: Canon's firmware and Magic Lantern both boot to their menus in the emulator. It has some limits:

- **Button and MPU replies are borrowed** from the 600D and 1200D, so image-quality changes don't reach ML in QEMU.
- **Canon asserts `KerSem.c ShootCapture` when you take a picture.** This happens without ML too, so it's an emulator issue, but ML reports it as a crash.
- **After QEMU is killed uncleanly**, ML's module lock file is left behind and the next boot skips modules. Regenerate the SD image to fix it.
- **The emulator skips ML's cache-locking code**, so bugs in that code only show up on the camera. That's how the Dual ISO cache-flush crash got through.

Test changes here before putting them on the camera.
