"""Search a ROM/RAM dump for CMOS ISO tables (two equal ISO bit-fields stepping by one per entry).
    python3 cmos_search.py ROM1.BIN F8000000"""
import struct, sys, numpy as np
def search(buf, base, label, min_count=6):
    a = np.frombuffer(buf[:len(buf)//2*2], dtype='<u2').astype(np.int32)
    hits=[]
    for fb, ib in [(2,3),(5,3),(3,3),(0,3),(1,3),(4,3),(2,4),(4,4),(0,4)]:
        delta=(1<<fb)|(1<<(fb+ib))
        for stride_words in range(1, 40):   # stride in 16-bit units
            s=stride_words
            n=len(a)-s*min_count
            if n<=0: continue
            ok=np.ones(n,dtype=bool)
            for k in range(1,min_count):
                ok &= (a[k*s:k*s+n]-a[(k-1)*s:(k-1)*s+n])==delta
            ok &= (a[:n] >> 12)==0
            # iso fields equal and == 0 at the start (ISO 100)
            iso1=(a[:n]>>fb)&((1<<ib)-1); iso2=(a[:n]>>(fb+ib))&((1<<ib)-1)
            ok &= (iso1==0)&(iso2==0)
            for i in np.nonzero(ok)[0]:
                hits.append((base+2*int(i), fb, ib, 2*s, [hex(int(a[i+k*s])) for k in range(min_count)]))
    return hits
if __name__=='__main__':
    path, base = sys.argv[1], int(sys.argv[2],16)
    buf=open(path,'rb').read()
    h=search(buf, base, path)
    print(len(h))
    for x in h[:60]: print(hex(x[0]), 'flag',x[1],'iso',x[2],'stride',x[3], x[4])
