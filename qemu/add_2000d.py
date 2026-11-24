#!/usr/bin/env python3
"""
Add a "2000D" (EOS Rebel T7 / Kiss X90) model to qemu-eos (branch qemu-eos-v4.2.1).

The 2000D is a DIGIC 4+ camera, close to the 1300D. This clones the 1300D
model and changes what our own ROM dump shows is different:

  - firmware_start = 0xFE0C0000
      RESCUE.LOG reports ROMBASEADDR 0xFE0C0000, and ROM1.BIN has the DryOS
      boot marker "gaonisoy" at offset 0xC0000 (0xF8000000 + 0xC0000,
      mirrored at 0xFE0C0000). The 1300D entry uses 0xFF0C0000, which is
      all 0xFF in our dump.
  - every 1300D-only quirk in eos.c (flash model ID, "System check"
    bypass) is also applied to the 2000D, as a starting point.

Run from the directory that contains the qemu-eos checkout:
    python3 add_2000d.py qemu-eos

It can be run more than once; it skips edits already made.
"""
import re
import sys
from pathlib import Path


def edit(path, fn):
    text = path.read_text()
    new = fn(text)
    if new != text:
        path.write_text(new)
        print(f"patched {path}")
    else:
        print(f"unchanged {path}")


def model_list_h(t):
    if "MODEL_NAME_2000D" in t:
        return t
    line = '#define MODEL_NAME_1300D "1300D"\n'
    assert line in t, "1300D define not found in model_list.h"
    return t.replace(line, line + '#define MODEL_NAME_2000D "2000D"\n', 1)


def drop_rom0(t):
    # The 2000D has no ROM0 chip: the dump reads back a 4-byte pattern, which
    # trips qemu-eos's mirroring assert. Leave rom0_size unset (= no ROM0).
    m = re.search(r"\.name\s*=\s*MODEL_NAME_2000D\s*,.*?\n\s*\},", t, re.S)
    if not m:
        return t
    block = re.sub(r"\n[ \t]*\.rom0_size\s*=[^\n]*", "", m.group(0))
    # The 2000D firmware writes to 0x5540001C (uncached alias of 0x1540001C),
    # past the 1300D's 256 MB, so give it 512 MB of RAM.
    block = re.sub(r"\.ram_size(\s*)=\s*0x[0-9A-Fa-f]+,[^\n]*",
                   r".ram_size\1= 0x20000000, /* 512MB: 2000D writes past 256MB */", block)
    return t[:m.start()] + block + t[m.end():]


def model_list_c(t):
    if "MODEL_NAME_2000D" in t:
        return drop_rom0(t)
    name = re.search(r"\.name\s*=\s*MODEL_NAME_1300D\s*,", t)
    assert name, "1300D entry not found in model_list.c"
    # Walk back to the opening brace of this entry, then forward to its
    # matching closing brace, so indentation and line endings don't matter.
    start = t.rfind("{", 0, name.start())
    assert start >= 0, "opening brace of 1300D entry not found"
    depth = 0
    end = None
    for i in range(start, len(t)):
        if t[i] == "{":
            depth += 1
        elif t[i] == "}":
            depth -= 1
            if depth == 0:
                end = i + 1
                break
    assert end, "closing brace of 1300D entry not found"
    # include the trailing comma and the rest of that line
    m = re.compile(r"\s*,[^\n]*\n?").match(t, end)
    assert m, "comma after 1300D entry not found"
    end = m.end()
    line_start = t.rfind("\n", 0, start) + 1   # keep the entry's indentation
    block = t[line_start:end]
    if not block.endswith("\n"):
        block += "\n"

    new = block.replace("MODEL_NAME_1300D", "MODEL_NAME_2000D")
    new, n = re.subn(r"\.firmware_start\s*=\s*0x[0-9A-Fa-f]+\s*,[^\n]*",
                     ".firmware_start = 0xFE0C0000, /* 2000D: gaonisoy at ROM1+0xC0000 */",
                     new)
    assert n == 1, "firmware_start not found in 1300D entry"
    return drop_rom0(t[:end] + new + t[end:])


def eos_c(t):
    if "eos_2000D_machine_init" not in t:
        fn = re.search(r"static\s+void\s+eos_1300D_machine_init\s*\([^)]*\)\s*\{[^{}]*\}[^\n]*\n?", t)
        assert fn, "eos_1300D_machine_init not found in eos.c"
        new_fn = fn.group(0).replace("1300D", "2000D")
        if not new_fn.endswith("\n"):
            new_fn += "\n"
        t = t[:fn.end()] + "\n" + new_fn + t[fn.end():]

        d = re.search(r"DEFINE_MACHINE\s*\(\s*MODEL_NAME_1300D\s*,\s*eos_1300D_machine_init\s*\)[^\n]*\n?", t)
        assert d, "DEFINE_MACHINE for 1300D not found in eos.c"
        t = t[:d.end()] + "DEFINE_MACHINE(MODEL_NAME_2000D, eos_2000D_machine_init)\n" + t[d.end():]

    # Share the 1300D-only special cases with the 2000D.
    pat = re.compile(r"strcmp\(([^,()]+(?:->[^,()]+)*), MODEL_NAME_1300D\)\s*==\s*0(?!\s*\|\|\s*strcmp\(\1, MODEL_NAME_2000D\))")
    t = pat.sub(lambda m: f"(strcmp({m.group(1)}, MODEL_NAME_1300D) == 0 || strcmp({m.group(1)}, MODEL_NAME_2000D) == 0)", t)
    return t


def mpu_c(t):
    # Use the same MPU replies and button codes the 1300D borrows, so the
    # keyboard works and boot follows a known-good DIGIC 4 script.
    if "MPU_SPELL_SET_OTHER_CAM(2000D" not in t:
        line = "MPU_SPELL_SET_OTHER_CAM(1300D, 600D)"
        assert line in t, "1300D MPU spell line not found in mpu.c"
        t = t.replace(line, line + "\n    MPU_SPELL_SET_OTHER_CAM(2000D, 600D)", 1)
    if "MPU_BUTTON_CODES_OTHER_CAM(2000D" not in t:
        line = "MPU_BUTTON_CODES_OTHER_CAM(1300D, 1200D)"
        assert line in t, "1300D button code line not found in mpu.c"
        t = t.replace(line, line + "\n    MPU_BUTTON_CODES_OTHER_CAM(2000D, 1200D)", 1)
    return t


def run_qemu_py(t):
    if '"2000D"' in t:
        return t
    assert '"1300D",' in t, "1300D not found in run_qemu.py known_cams"
    return t.replace('"1300D",', '"1300D", "2000D",', 1)


def main():
    root = Path(sys.argv[1] if len(sys.argv) > 1 else "qemu-eos")
    edit(root / "hw/eos/model_list.h", model_list_h)
    edit(root / "hw/eos/model_list.c", model_list_c)
    edit(root / "hw/eos/eos.c", eos_c)
    edit(root / "hw/eos/mpu.c", mpu_c)
    edit(root / "magiclantern/run_qemu.py", run_qemu_py)


if __name__ == "__main__":
    main()
