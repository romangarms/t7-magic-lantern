import re, json, os
from rom import *

stubs = re.findall(r'^\s*NSTUB\(\s*(0x[0-9A-Fa-f]+),\s*(\w+)\)', open(os.environ.get('ML_1300D_STUBS', os.path.expanduser('~/eos/magiclantern_simplified/platform/1300D.110/stubs.S'))).read(), re.M)
rs = sorted({(int(a, 16), n) for a, n in stubs if int(a, 16) >= 0xFE000000})

def boundary(a):
    return is_push_lr(a) and prev_is_end(a)
def weak(a):
    return prev_is_end(a)

DR = range(-0x3000, 0x9000, 4)
D = {a: {d for d in DR if boundary(a + d)} for a, n in rs}
W = {a: {d for d in DR if weak(a + d)} for a, n in rs}
anchors = {0xFE0C3A24: 0x10, 0xFE1296C8: 0x9cc, 0xFE11F394: 0x9b0}  # proven by code flow / call counts

out = {}
for i, (a, n) in enumerate(rs):
    if a in anchors:
        out[n] = (a, a + anchors[a], 99, anchors[a]); continue
    win = [rs[j][0] for j in range(max(0, i - 4), min(len(rs), i + 5)) if j != i and abs(rs[j][0] - a) < 0x20000]
    best = (0, None)
    for d in W[a]:
        sup = sum(1 for b in win if d in D[b] or (b in anchors and anchors[b] == d)) + (1 if d in D[a] else 0)
        if sup > best[0] or (sup == best[0] and best[1] is not None and abs(d) < abs(best[1])):
            best = (sup, d)
    sup, d = best
    out[n] = (a, a + d if d is not None else None, sup, d)

json.dump(out, open("match2.json", "w"), indent=1)
for n, (a, b, sup, d) in sorted(out.items(), key=lambda x: x[1][0]):
    print(f"{n:38s} {a:08X} -> {b and format(b,'08X') or '????????'}  support={sup:2d} {d is not None and format(d,'+#x') or ''}")
