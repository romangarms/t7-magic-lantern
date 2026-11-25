#!/usr/bin/env bash
# Build cr2hdr (dual ISO converter) as a native 64-bit binary from the patched ML tree.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ML_DIR="${ML_DIR:-$HERE/../ml/work/magiclantern_simplified}"
OUT="${1:-$HERE/cr2hdr}"
# always re-prepare: resets the tree to upstream and applies the current patches
# (an existing checkout is reused, nothing is re-downloaded)
ML_DIR="$ML_DIR" "$HERE/../ml/prepare.sh"
# cr2hdr.c includes build/module_strings.h, which the module build generates
make -C "$ML_DIR/modules/dual_iso" build/module_strings.h
mkdir -p "$(dirname "$OUT")"
cd "$ML_DIR/modules/dual_iso"
gcc -O2 -DCR2HDR_HOST64 -I../../src -D_FILE_OFFSET_BITS=64 -fno-strict-aliasing -msse2 -std=gnu99 -w \
    cr2hdr.c ../../src/chdk-dng.c dcraw-bridge.c exiftool-bridge.c adobedng-bridge.c \
    amaze_demosaic_RT.c dither.c timing.c kelvin.c -o "$OUT" -lm
# version stamp, printed by cr2hdr.sh on every run
REV="$(git -C "$HERE/.." describe --always --dirty 2>/dev/null || echo unknown)"
echo "t7-magic-lantern $REV, built $(date '+%Y-%m-%d %H:%M')" > "$(dirname "$OUT")/VERSION"
echo "built: $OUT ($REV)"
