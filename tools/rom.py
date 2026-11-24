"""Tiny helper for poking at the 2000D ROM: address mapping, disassembly, xrefs."""
import struct
import re
from capstone import Cs, CS_ARCH_ARM, CS_MODE_ARM

import os
ROM_PATH = os.environ.get("T7_ROM", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "local", "rom-dump-fw130", "ROM1.BIN"))
ROM = open(ROM_PATH, "rb").read()
ROM_SIZE = len(ROM)

md = Cs(CS_ARCH_ARM, CS_MODE_ARM)
md.detail = False

# extra memory regions (e.g. code copied to RAM), list of (base, bytes)
EXTRA = []


def off(addr):
    """ROM file offset for a ROM address (any 32MB mirror in F8..FF)."""
    if addr >= 0xF8000000:
        return (addr - 0xF8000000) % ROM_SIZE
    return None


def read(addr, n):
    o = off(addr)
    if o is not None:
        return ROM[o:o + n]
    for base, blob in EXTRA:
        if base <= addr < base + len(blob):
            return blob[addr - base:addr - base + n]
    raise ValueError(f"unmapped {addr:#x}")


def u32(addr):
    return struct.unpack("<I", read(addr, 4))[0]


def dis(addr, count=20):
    code = read(addr, count * 4)
    out = []
    for i in md.disasm(code, addr):
        out.append(f"{i.address:08X}: {i.mnemonic:8s} {i.op_str}")
        if len(out) >= count:
            break
    return "\n".join(out)


def find_str(s, base=0xFE000000):
    """All ROM addresses (in the FE mirror) where bytes s occur."""
    if isinstance(s, str):
        s = s.encode()
    return [base + m.start() for m in re.finditer(re.escape(s), ROM)]


def cstr(addr, maxlen=200):
    b = read(addr, maxlen)
    return b.split(b"\0")[0].decode("latin-1")


def literal_refs(value, base=0xFE000000):
    """Addresses (FE mirror) of 32-bit words equal to value (literal pools)."""
    pat = struct.pack("<I", value)
    res = []
    i = ROM.find(pat)
    while i >= 0:
        if i % 4 == 0:
            res.append(base + i)
        i = ROM.find(pat, i + 1)
    return res


def ldr_users(pool_addr, window=4096):
    """Instructions that load the literal at pool_addr via LDR Rx,[PC,#imm]."""
    users = []
    start = max(pool_addr - window, 0xFE000000)
    code = read(start, pool_addr - start)
    for i in range(0, len(code), 4):
        w = struct.unpack_from("<I", code, i)[0]
        # LDR Rd, [PC, #+imm12]  : cond 0101 1001 1111 Rd imm12  (U=1)
        if (w & 0x0FFF0000) == 0x059F0000:
            a = start + i
            if a + 8 + (w & 0xFFF) == pool_addr:
                users.append(a)
    return users


def xrefs_to_string(s):
    """Code addresses that load a pointer to string s."""
    out = []
    for sa in find_str(s):
        for mirror in (sa, sa - 0x06000000):  # FE.. and F8.. aliases
            for p in literal_refs(mirror):
                out += ldr_users(p)
    return sorted(set(out))


def func_start(addr, limit=0x4000):
    """Walk back to the nearest STMFD SP!,{...LR} (push with lr)."""
    a = addr & ~3
    for _ in range(limit // 4):
        w = u32(a)
        if (w & 0xFFFF4000) == 0xE92D4000:  # STMFD SP!, {..., LR}
            return a
        a -= 4
    return None


def bl_target(a):
    w = u32(a)
    if (w & 0x0F000000) == 0x0B000000:
        imm = w & 0xFFFFFF
        if imm & 0x800000:
            imm -= 0x1000000
        return (a + 8 + imm * 4) & 0xFFFFFFFF
    return None


def callers(target, lo=0xFE0C0000, hi=None):
    """All BL/B instructions in the ROM (FE mirror) that branch to target."""
    hi = hi or 0xFE000000 + ROM_SIZE
    res = []
    for o in range(lo - 0xFE000000, hi - 0xFE000000, 4):
        w = struct.unpack_from("<I", ROM, o)[0]
        if (w & 0x0E000000) == 0x0A000000:
            a = 0xFE000000 + o
            imm = w & 0xFFFFFF
            if imm & 0x800000:
                imm -= 0x1000000
            if (a + 8 + imm * 4) & 0xFFFFFFFF == target:
                res.append(a)
    return res

# DryOS kernel copied to RAM by firmware_entry: ROM 0xFEA1D4FC -> 0x1900..0x4E110
RAM_SRC, RAM_BASE, RAM_END = 0xFEA1D4FC, 0x1900, 0x4E110
EXTRA.append((RAM_BASE, read(RAM_SRC, RAM_END - RAM_BASE)))


def all_bl_targets():
    import collections
    c = collections.Counter()
    for o in range(0xC0000, ROM_SIZE, 4):
        w = struct.unpack_from("<I", ROM, o)[0]
        if (w & 0x0F000000) == 0x0B000000 and (w >> 28) != 0xF:
            a = 0xFE000000 + o
            imm = w & 0xFFFFFF
            if imm & 0x800000:
                imm -= 0x1000000
            c[(a + 8 + imm * 4) & 0xFFFFFFFF] += 1
    return c


def is_push_lr(a):
    try:
        w = u32(a)
    except ValueError:
        return False
    return (w & 0xFFFF0000) == 0xE92D0000 or (w & 0xFFFF0FFF) == 0xE52DE004  # stmfd/ str lr,[sp,#-4]!


def prev_is_end(a):
    try:
        w = u32(a - 4)
    except ValueError:
        return False
    if (w & 0x0FFFFFF0) == 0x012FFF10 and (w >> 28) == 0xE:  # bx reg
        return True
    if (w & 0x0FFF8000) == 0x08BD8000 and (w >> 28) == 0xE:  # pop {..pc}
        return True
    if (w & 0x0FFF8000) == 0x08BD8000:       # ldmfd sp!, {..pc}
        return True
    if (w & 0x0F000000) == 0x0A000000 and (w >> 28) == 0xE:  # b always
        return True
    if (w & 0x0FFFFFFF) == 0x049DF004:       # ldr pc,[sp],#4
        return True
    # literal pool / data: not a valid ARM instruction we'd expect mid-function
    return (w >> 28) not in (0xE,)           # crude: non-AL condition word ~ data


def func_score(a):
    return (2 if is_push_lr(a) else 0) + (1 if prev_is_end(a) else 0)


_ADR = None
def _rot_imm(w):
    imm = w & 0xFF
    rot = ((w >> 8) & 0xF) * 2
    return ((imm >> rot) | (imm << (32 - rot))) & 0xFFFFFFFF if rot else imm


def adr_index():
    """map target -> [instruction addrs] for ADD/SUB Rd, PC, #imm in the main firmware."""
    global _ADR
    if _ADR is not None:
        return _ADR
    import os, pickle
    if os.path.exists("adr.pkl"):
        _ADR = pickle.load(open("adr.pkl", "rb")); return _ADR
    import numpy as np
    arr = np.frombuffer(ROM, dtype="<u4")
    idx = {}
    for kind, mask, val in (("add", 0x0FFF0000, 0x028F0000), ("sub", 0x0FFF0000, 0x024F0000)):
        hits = np.nonzero((arr & mask) == val)[0]
        for i in hits:
            w = int(arr[i]); a = 0xFE000000 + int(i) * 4
            imm = _rot_imm(w)
            t = (a + 8 + imm) if kind == "add" else (a + 8 - imm)
            idx.setdefault(t & 0xFFFFFFFF, []).append(a)
    _ADR = idx
    pickle.dump(idx, open("adr.pkl", "wb"))
    return idx


def xrefs_to_string(s):
    out = []
    idx = adr_index()
    for sa in find_str(s):
        out += idx.get(sa, [])
        for mirror in (sa, sa - 0x06000000):
            for p in literal_refs(mirror):
                out += ldr_users(p)
    return sorted(set(out))
