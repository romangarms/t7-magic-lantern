# Installing on a Rebel T7 / 2000D (firmware 1.3.0)

**This is an experimental, unofficial port. Use it at your own risk.**

Magic Lantern runs from the SD card and doesn't change Canon's firmware. To boot the camera normally, use a card without the boot flags, or hold **SET** while you power on.

## 1. Build the card files
On Linux/WSL, with `arm-none-eabi-gcc`, `make`, `python3`, `python3-docutils` and `git` installed:
```
./ml/build.sh
```
The files end up in `build/card/`.

## 2. Prepare the camera
- Check that it's on **firmware 1.3.0** (Setup menu → Firmware Ver.).
- Turn **Wi-Fi/NFC off**. While Wi-Fi is on, the USB port is disabled.
- Turn auto power off off while you install.

## 3. Set the boot flags
See [`bootflag/README.md`](../bootflag/README.md).
1. **Camera:** MLinstall, USB tab → **Enable Custom Boot**, with the SD card out of the camera.
2. **Card:** format it **in the camera**, then run `bootflag/set_card_bootflags.ps1 -Drive <letter>` as administrator.

## 4. Copy and boot
1. Copy the contents of `build/card/` to the top level of the card, so `autoexec.bin` and `ML/` sit at the root.
2. Insert the card and power on.
3. Press **trash** to open the ML menu.

If the camera locks up, pull the battery. It isn't harmed: take the card out and it boots normally.

## 5. Dual ISO
1. ML menu → **Modules** → `dual_iso` → load on startup, then restart the camera.
2. Canon: image quality **RAW**.
3. ML menu → **Expo** → **Dual ISO ON**, and pick the recovery ISO:
   - **Fixed ISO** (e.g. 100) with an absolute recovery ISO (e.g. 1600).
   - **Auto ISO** with a relative recovery ISO (e.g. +3 EV). The recovery ISO follows whatever ISO Canon picks, capped at 1600. When Canon picks ISO 800 or higher (dim light), you get a normal photo, because Dual ISO would only add about 0.35 EV there. −1 EV of exposure compensation protects the highlights.
4. Convert the CR2s with [cr2hdr](../cr2hdr/README.md).

## Raw histogram
ML menu → **Overlay**: set **Global Draw** to "ON, all modes" (the default) or "QuickReview", and turn **Histogram** on (RAW).
With RAW image quality, a raw histogram appears during image review about a second after each shot. It shows the real sensor data: the clipping warning means the raw data really clipped, unlike Canon's JPEG-based histogram.

## Undo
- MLinstall → **Disable Custom Boot**, and/or `set_card_bootflags.ps1 -Disable`.
- Formatting the card removes ML.
