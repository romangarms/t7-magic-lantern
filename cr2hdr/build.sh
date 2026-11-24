#!/usr/bin/env bash
# Build cr2hdr (dual ISO converter) as a native 64-bit binary from the patched ML tree.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ML_DIR="${ML_DIR:-$HERE/../ml/work/magiclantern_simplified}"
OUT="${1:-$HERE/cr2hdr}"
[ -f "$ML_DIR/modules/dual_iso/cr2hdr.c" ] || ML_DIR="$ML_DIR" "$HERE/../ml/prepare.sh"
# cr2hdr.c includes build/module_strings.h, which the module build generates
[ -f "$ML_DIR/modules/dual_iso/build/module_strings.h" ] || make -C "$ML_DIR/modules/dual_iso" build/module_strings.h
cd "$ML_DIR/modules/dual_iso"
gcc -O2 -DCR2HDR_HOST64 -I../../src -D_FILE_OFFSET_BITS=64 -fno-strict-aliasing -msse2 -std=gnu99 -w \
    cr2hdr.c ../../src/chdk-dng.c dcraw-bridge.c exiftool-bridge.c adobedng-bridge.c \
    amaze_demosaic_RT.c dither.c timing.c kelvin.c -o "$OUT" -lm
echo "built: $OUT"
