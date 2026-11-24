# T7 / 2000D sensor noise: dark frames (2026-11-24)

These are lens-cap frames at 1/4000 s, one per ISO, from fw 1.3.0. Read noise is the standard deviation of differences between same-colour neighbouring pixels in the active area, divided by √2. The left optical-black border agrees. The black level is 2047 at every ISO. The usable range above black at ISO 100 is about 11400 DN (white level about 13450, as cr2hdr measured).

| ISO | Read noise (DN) | In ISO-100 units | Own DR (EV) | Dual 100/ISO DR (EV) | Gap (EV) | Overlap (EV) |
|---:|---:|---:|---:|---:|---:|---:|
| 100 | 6.04 | 6.04 | 10.88 | 10.88 | 0 | 10.88 |
| 200 | 6.28 | 3.14 | 10.83 | 11.83 | 1 | 9.83 |
| 400 | 7.28 | 1.82 | 10.61 | 12.61 | 2 | 8.61 |
| 800 | 9.66 | 1.21 | 10.20 | 13.20 | 3 | 7.20 |
| 1600 | 15.15 | 0.95 | 9.56 | 13.56 | 4 | 5.56 |
| 3200 | 24.84 | 0.78 | 8.84 | 13.84 | 5 | 3.84 |
| 6400 | 42.83 | 0.67 | 8.06 | 14.06 | 6 | 2.06 |
| 12800 | 83.38 | 0.65 | 7.10 | 14.10 | 7 | 0.10 |

## What it means for Dual ISO
- **Below ISO 800, a higher recovery ISO pays off a lot.** Each stop of extra recovery ISO cuts input-referred read noise by roughly half.
- **From ISO 1600 up, it stops paying off.**
  - 1600 → 3200 gains only **+0.28 EV** and costs 1.7 EV of overlap, the midtones where both sets of lines have good data.
  - 3200 → 6400 gains **+0.22 EV** and costs another 1.8 EV.
  - Less overlap means more of the image is reconstructed at half resolution, with aliasing in the transitions.
- **ISO 12800 is a digital push of 6400** (input-referred noise 0.65 vs 0.67), so it adds nothing.
- **100/1600 gives about 13.6 EV**, a gain of +2.7 EV over a single ISO 100 shot. That matches cr2hdr's estimate of 13.3–13.8 EV from a real dual ISO shot.

The Dual ISO module's relative mode caps the recovery ISO at 1600 by default. 3200 is a defensible choice if you'd rather have every last bit of shadow range and don't mind more aliasing.

## For ML's DR table
"Own DR" × 100 by ISO (100…6400), for the 2000D entry ML uses for DR estimates: `1088, 1083, 1061, 1020, 956, 884, 806`. This is an engineering DR with ML's raw white level. It isn't DxO's normalised figure, so treat it as relative.
