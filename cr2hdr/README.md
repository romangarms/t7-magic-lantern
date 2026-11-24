# cr2hdr: merging dual ISO CR2s

A dual ISO shot comes out of the camera as an interlaced CR2. [cr2hdr](https://github.com/reticulatedpines/magiclantern_simplified/tree/dev/modules/dual_iso) merges its two ISOs into a single DNG with more dynamic range. Lightroom, darktable and RawTherapee open the DNG like any other raw file.

## Setup (once, in WSL Ubuntu)
```
cd /mnt/c/Users/<you>/Documents/GitHub/t7-magic-lantern
bash cr2hdr/setup-wsl.sh
```
The script:
- Installs build tools and exiftool.
- Creates a Python environment with rawpy (LibRaw) in `~/cr2hdr/venv`.
- Fetches Magic Lantern at the pinned commit, applies `ml/patches`, and builds cr2hdr into `~/cr2hdr`.

## Use
- **Windows:** drag one or more `.CR2` files onto `cr2hdr\cr2hdr.bat`. Each one gets a `.DNG` next to it.
- **WSL:** run `cr2hdr IMG_0001.CR2` (the command is in `~/.local/bin`).

Files that aren't dual ISO are reported and skipped.

## What's different from upstream cr2hdr
- **T7 color matrix** (patch `0003`). Without it, cr2hdr falls back to the 5D Mark III matrix.
- **Correct colors on the T7.** Its sensor data starts with a G/B row. Upstream cr2hdr always tagged DNGs as RGGB, which made T7 conversions magenta.
- **Native 64-bit build.** Upstream needs `-m32`; this version doesn't.
- **`bin/dcraw`** is a small Python stand-in for dcraw, using LibRaw. cr2hdr only calls dcraw twice: once for the sensor size, once for a 16-bit PGM of the raw data.
