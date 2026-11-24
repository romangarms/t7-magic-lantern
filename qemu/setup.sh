#!/usr/bin/env bash
# Build Magic Lantern's qemu-eos with an experimental 2000D (Rebel T7) model,
# and load your own ROM dump into it.
#
# Run inside WSL (Ubuntu 22.04 recommended):
#   bash qemu/setup.sh   (from the repo folder)
#
# Everything is built under ~/eos (inside WSL, which is much faster than
# building on /mnt/c). Safe to re-run.
set -euo pipefail

LOG="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/setup.log"
exec > >(tee "$LOG") 2>&1
echo "Logging to $LOG"

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROM_SRC="${T7_ROM_DIR:-$HERE/../local/rom-dump-fw130}"
WORK="$HOME/eos"

echo "== 1/5 Installing build dependencies (asks for your WSL password) =="
sudo apt-get update
sudo apt-get install -y build-essential git python3 pkg-config \
    libglib2.0-dev libpixman-1-dev libgtk-3-dev zlib1g-dev libfdt-dev \
    gdb-multiarch python3-pil xz-utils

echo "== 2/5 Cloning Magic Lantern and qemu-eos =="
mkdir -p "$WORK" && cd "$WORK"
[ -d magiclantern_simplified ] || git clone https://github.com/reticulatedpines/magiclantern_simplified
[ -d qemu-eos ] || git clone https://github.com/reticulatedpines/qemu-eos
(cd qemu-eos && git switch qemu-eos-v4.2.1)

echo "== 3/5 Adding the 2000D model =="
python3 "$HERE/add_2000d.py" qemu-eos

echo "== 4/5 Building qemu-eos (takes a while) =="
mkdir -p qemu-eos-build && cd qemu-eos-build
if [ ! -f config.status ]; then
    ../qemu-eos/configure --target-list=arm-softmmu --enable-plugins \
        --disable-docs --enable-vnc --enable-gtk --disable-vte \
        --disable-werror \
        || { echo; echo '!! configure failed. Last 40 lines of config.log:'; tail -n 40 config.log; exit 1; }
fi
make -j"$(nproc)" || { echo; echo "!! build failed. First errors:"; grep -n -m 20 "error:" "$LOG" || true; exit 1; }
make plugins
cp tests/plugin/libmagiclantern.so arm-softmmu/plugins/

echo "== 5/5 Copying your ROM dump =="
mkdir -p "$WORK/roms/2000D"
rm -f "$WORK/roms/2000D/ROM0.BIN"   # 2000D has no ROM0 chip
python3 "$HERE/make_qemu_rom.py" "$ROM_SRC/ROM1.BIN" "$WORK/roms/2000D/ROM1.BIN"

cat <<EOF

Done. To start the emulated camera:
    cd ~/eos/qemu-eos/magiclantern
    ./run_qemu.py 2000D

Compare with a known-good DIGIC 4+ setup by reading:
    ./run_qemu.py --help
EOF
