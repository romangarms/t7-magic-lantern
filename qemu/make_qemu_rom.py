#!/usr/bin/env python3
"""
Make a QEMU-ready copy of the 2000D ROM1.BIN.

DIGIC 4 CPUs start executing at 0xFFFF0000. qemu-eos maps ROM1 (32 MB at
0xF8000000) mirrored every 32 MB, so 0xFFFF0000 lands on ROM1 offset
0x1FF0000, which is empty (all 0xFF) in the 2000D dump. The 2000D's boot
stub is at offset 0x10000 instead: its vector table there points to
0xFFFF0040..0xFFFF0798, so the real hardware must map it to 0xFFFF0000.

This copies those 64 KB to offset 0x1FF0000 so the emulated CPU finds the
boot stub where it starts. The original dump is not modified.

    python3 make_qemu_rom.py <original ROM1.BIN> <output ROM1.BIN>
"""
import hashlib
import sys

src, dst = sys.argv[1], sys.argv[2]
d = bytearray(open(src, "rb").read())
assert len(d) == 0x2000000, "expected a 32 MB ROM1.BIN"
assert hashlib.md5(d).hexdigest() == "2f7d53ef61c511a4cdbbdf0b87a28637", "not the verified fw 1.3.0 dump"
assert d[0x10000:0x10004] == bytes.fromhex("18f09fe5"), "no vector table at 0x10000"
assert d[0x1FF0000:0x2000000] == b"\xff" * 0x10000, "target area is not empty"
d[0x1FF0000:0x2000000] = d[0x10000:0x20000]
open(dst, "wb").write(d)
print(f"wrote {dst} (boot stub copied to 0xFFFF0000)")
