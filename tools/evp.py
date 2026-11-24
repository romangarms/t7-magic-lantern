"""Recover eventproc names: calls like register(name=r0, ?, func=r2)."""
import struct, collections
from rom import *
from rom import _rot_imm

def regs_before(call, n=8):
    """very small backwards constant tracker for r0/r2 just before a BL."""
    vals = {}
    a = call - 4
    for _ in range(n):
        w = u32(a)
        rd = (w >> 12) & 0xF
        if rd not in vals:
            if (w & 0x0FFF0000) == 0x028F0000 and (w >> 28) == 0xE:          # add rd, pc, #imm
                vals[rd] = a + 8 + _rot_imm(w)
            elif (w & 0x0FFF0000) == 0x024F0000 and (w >> 28) == 0xE:        # sub rd, pc, #imm
                vals[rd] = a + 8 - _rot_imm(w)
            elif (w & 0x0FFF0000) == 0x059F0000 and (w >> 28) == 0xE:        # ldr rd, [pc, #imm]
                vals[rd] = u32(a + 8 + (w & 0xFFF))
            elif (w & 0x0FFF0000) == 0x051F0000 and (w >> 28) == 0xE:        # ldr rd, [pc, #-imm]
                vals[rd] = u32(a + 8 - (w & 0xFFF))
        if (w & 0x0F000000) == 0x0B000000:  # earlier call: stop
            break
        a -= 4
    return vals

def eventprocs():
    c = all_bl_targets()
    # registration function candidates: those called with r0=string, r2=code ptr many times
    res = {}
    regs = [0xFE2BE304]
    for o in range(0xC0000, ROM_SIZE, 4):
        w = struct.unpack_from("<I", ROM, o)[0]
        if (w & 0xFF000000) == 0xEB000000:
            a = 0xFE000000 + o
            if bl_target(a) in regs:
                v = regs_before(a)
                if 0 in v and 2 in v:
                    try:
                        name = cstr(v[0], 64)
                    except Exception:
                        continue
                    res.setdefault(name, set()).add(v[2])
    return res

if __name__ == "__main__":
    import json
    ev = eventprocs()
    json.dump({k: [hex(x) for x in v] for k, v in ev.items()}, open("eventprocs.json", "w"), indent=0)
    print(len(ev))
