# 2000D (Rebel T7) fw 1.3.0 port notes

## Status (2026-11-24)

**ML runs on a real T7 (fw 1.3.0).** It boots from the card, its menu works, modules load, and Dual ISO produces real dual-ISO CR2s that cr2hdr merges.

Booting on hardware works like it did in qemu-eos (menu screenshot in `images/ml-menu-2000D-qemu.png`):
- It hooks Canon's startup (cstart / init_task) and reserves 512 KB at 0xC80000, as on the 1300D.
- It replaces GuiMainTask and passes events through to Canon, so the Canon menu still works.
- Its own tasks start, it draws on the screen with Canon's fonts, and the ML menu opens with the trash key.

### Known issues
- **ISO/shutter tracking (fixed, confirmed on the camera):** the property callbacks did fire (PROPS.LOG showed PROP_ISO 0x48/0x60/0x68 for 100/800/1600), but lens.c skips them while `CONTROL_BV` is non-zero. `LVAE_STRUCT` was the 1300D's 0x3B7A4. On the 2000D it's **0x3B770**: the literal that `EP_SetControlBv` (FE364880, `strh` at +0x1C) and `EP_SetControlParam` (FE364648, +0x1E…+0x24) use. On the camera, `raw_iso` now reads 72/96 for ISO 100/800, and `raw_shutter` follows the dial.
- **No crash logs on hardware.** Freezes and reboots don't write `CRASH*.LOG`. The crash and assert handlers have never been confirmed on the camera.
- **Raw video, silent pictures and other large-buffer features are off.** SRM buffers are disabled (`CONFIG_MEMORY_SRM_NOT_WORKING`), and raw is deliberately left alone because of reports of 1300D raw problems.
- **`prop_request_change` is disabled** (`CONFIG_PROP_REQUEST_CHANGE` undefined), so ML can't change Canon settings yet. That blocks features like restoring AEB at startup.
- **About 60 stubs are "likely" rather than verified**, and some `consts.h` values are still the 1300D's.

### Fixed in `consts.h` / `state-object.h` (checked in code and at runtime)

| Value | 2000D | How it was found |
|---|---|---|
| HIJACK_* (cstart) | 1300D + 0x10 | init_task literal 0xFE0C3B30 |
| HIJACK_CACHE_HACK_BSS_END_ADDR | 0xFE0C1B74 | `MOV R1, #0xD00000` |
| DRYOS_ASSERT_HANDLER | 0x35890 | read by DebugAssert |
| GMT_FUNCTABLE | 0xFE8728E4 | 7-entry table copied by gui_main_task |
| CURRENT_GUI_MODE | 0x364C4 | GUIMode struct 0x3647C + 0x48; changes 0 -> 2 when the menu opens |
| BFNT_* | 0xFF23EACC / 0xFF241A08 / 0xFF244944 | CanonGothic font header at 0xFF23EAA8 |
| DISPLAY_STATEOBJ | 0x318BC | points to "DisplayState" at runtime |
| EVF_STATE | 0x37890 | points to "EvfState" at runtime |
| MOVREC_STATE | 0x386B0 | points to "MovRecState" at runtime |
| SSS_STATE | commented out | no SSSState on the 2000D |


### Dual ISO (`modules/dual_iso`, patch `0002`)

Status: **works on the camera.** The test CR2s show alternating line pairs about 15.9× (4 stops) apart for 100/1600, and cr2hdr reports a 4.05 EV ISO difference and about 13.8 EV of dynamic range.

- **The table:** at startup the firmware DMA-copies ROM `0xF8D80000` to RAM `0x40584200`. The photo-mode CMOS lists are at ROM `0xF8D81286`, which lands at RAM `0x40585486`. Each ISO has 9 halfwords, ending in 0xFFFF. Register 0 holds two 3-bit ISO fields, at bits 0 and 3, with no flag bits. Values for ISO 100–6400: 0x00, 0x09, 0x12, 0x1B, 0x24, 0x2D, 0x36.
- **Confirmed on hardware:** a logging build polled the table about 20 times a second while shooting and switching modes. Nothing changed it except ML; it doesn't move at runtime.
- **Module settings:** `PHOTO_CMOS_ISO_START = 0x40585486`, `SIZE = 18`, `COUNT = 7`, `CMOS_ISO_BITS = 3`, `CMOS_FLAG_BITS = 0`.
- **Cache-flush crash:** patching the table as an "instruction" (`is_instruction = 1`, which runs `_sync_locked_caches` and flushes the I-cache) froze or rebooted the camera when it switched modes or took a picture. QEMU skips all of that cache code, which is why the emulator never showed it. The table is in uncached RAM (0x4xxxxxxx), so the 2000D now patches it as plain data. Logging was the only change in the run that didn't crash.
- **Relative recovery ISO works with Auto ISO.** With a relative setting (e.g. +3 EV), each table entry gets its own recovery ISO, set relative to that entry's ISO and capped at 1600. If Canon picks ISO 800 or higher, Dual ISO is skipped and you get a normal photo: from a base of 800 the best possible gain is about 0.35 EV, which isn't worth the aliasing. So it works whatever ISO Canon picks, and it doesn't depend on ML knowing the current ISO. Dark frames confirm the cap: from 1600 up, a higher recovery ISO gains little (see `DARK_FRAMES.md`).
- **Debug log:** Dual ISO submenu → "2000D: debug log" writes every step to `ML/LOGS/DISO.LOG`, up to 400 lines per boot.
- **Not done:** no LiveView (FRAME_*) table, so no dual ISO preview or movie. The playback fix is skipped, as on the 1100D.
- **Module build:** modules need `docutils` for `rst2html`.

### Raw photo access and raw histogram (stage 1 of Auto ETTR) — works on the camera

- **Photo raw buffer:** read from EDMAC channel 2 (`RAW_PHOTO_EDMAC` 0xC0F04208). Confirmed in ROM: the code that sets up `CCDWriteEDmacCompleteCBR` calls `RegisterEDmacCompleteCBR(2, cbr, 0)` at 0xFE3AB8D0, the same as the 5D2/600D family.
- **Geometry, measured on the camera:**
  - EDMAC reports 6096×4054 (the CR2 has 4051 rows).
  - The two equal green means sit at (0,1)/(1,0) of the unshifted buffer, so it's already RGGB on even rows. The CR2 visible area being GBRG at row 36 means the buffer has an odd number of extra rows on top.
  - skip_left 76, skip_top 40.
  - A one-line shift (500D/1100D style) was tried first, and the Bayer means showed it was wrong.
- **Measured levels:** black 2047, white about 13,500 at ISO 100 and about 15,200 at ISO 800.
- **Read-only:** this only reads hardware registers and the raw buffer. LiveView raw is off (`CONFIG_RAW_LIVEVIEW` and `CONFIG_EDMAC_RAW_SLURP` are commented out), because the LiveView raw buffer address is still a 1300D placeholder.
- **Raw histogram in image review:** `FEATURE_HISTOGRAM`, `FEATURE_RAW_HISTOGRAM` and `FEATURE_OVERLAYS_IN_PLAYBACK_MODE`.
  - On the 2000D the histogram is only built in QuickReview (`hist_build` returns otherwise), since the LiveView and playback YUV buffers aren't verified.
  - Global Draw defaults to "ON, all modes". The Play-mode overlay button is DISP (unverified).
  - `DIGIC_ZEBRA_REGISTER` (0xC0F140CC) appears in the 2000D ROM's display register tables.
- **Image review detection:** GUI_STATE 3, the standard DryOS value, confirmed on the camera.
- **Speed:**
  - The histogram appears about 0.8 s after the review screen (about 2.7 s on the first shot after boot), well within a 2 s review.
  - The histogram itself takes about 0.15 s. The raw→EV table (16384 soft-float `raw_to_ev` calls, about 0.3 s) is cached until the black or white level changes.
  - Most of the rest is ML's deliberate 300 ms wait plus waiting for the display.
  - An earlier build took 3+ s, almost all of it from per-shot diagnostics.
- **Diagnostics** (`make T7_DIAG=1`): PROPS.LOG records property callbacks and ML's view of gui_state, ISO and shutter; TIMING.LOG records review-overlay timing, buffered in RAM. `-DT7_RAW_DIAG` adds RAW.LOG (geometry/Bayer per image; slow). All of these are off in normal builds.

### Changing Canon settings (stage 2, branch `stage2-settings`)

- **`_prop_request_change` (FE10BE40) is VERIFIED.** It asserts `pRequestChange` in `./Multicast/PropertyMgr.c`, allocates len+8 bytes, copies the value, and posts message 6 to the property manager.
- **`CONFIG_PROP_REQUEST_CHANGE` is on, guarded by `is_prop_allowed_2000d()` in property.c:**
  - **Allowed:** PROP_SHUTTER, PROP_ISO and PROP_APERTURE only. Everything else is refused, both in `prop_request_change` and in `prop_request_change_wait` (so nothing waits on a refused change).
  - **Ranges:** shutter 0x10–0xA0 or BULB 0x0C; ISO 0 (Auto) or 0x48–0x80; aperture 0x08–0x70.
  - **Canon steps only:** raw % 8 must be in {0, 3, 4, 5}, i.e. whole, 1/3 or 1/2 stops. In QEMU, ML's 1/8-stop "fine-tune" shutter values (0x46/0x47) were accepted by Canon but left its shutter display blank, so they're refused here and the menu steps to the next standard value.
  - **Already refused in practice:** `lens.c` polls PROP_LV_LENS (0x80050000) to get lens data from the MPU outside LiveView. That's normal on DIGIC 4/5 but not needed yet.
- **Expo menu:** `FEATURE_EXPO_ISO`, `FEATURE_EXPO_SHUTTER` and `FEATURE_EXPO_APERTURE` are on for testing. `bv_auto` is a weak stub, since expo override is off.
- **QEMU:**
  - ISO Auto→100→160→200, shutter 0.3"→1/4→1/5 and aperture →f/4→f/4.5 all set from ML.
  - Canon's own screen showed each value, and the PROPS.LOG property echoes match the requests.
  - QEMU's MPU replies are borrowed from the 600D, and QEMU doesn't model saving settings to flash at power-off, so the camera test is the real check.

### cr2hdr (patch `0003`)
- Adds the 2000D / Rebel T7 / Kiss X90 color matrix to `dcraw-bridge.c`, from LibRaw.
- **64-bit host fix:** `chdk-dng.c` stored pointers in a 32-bit field. Upstream builds with `-m32`; this makes native 64-bit builds work. `compiler.h` skips the camera-only struct size checks when `CR2HDR_HOST64` is defined.
- **Bayer order fix (GBRG):** the T7's active area starts on a G/B row. cr2hdr detected this and handled it while processing, but always tagged the DNG as RGGB, which turned every DNG magenta. It now writes the order it detected (`cfa_is_rggb`).
- **dcraw replacement:** `cr2hdr/bin/dcraw` stands in for dcraw, using LibRaw via rawpy. The dcraw in Ubuntu may not know the T7.

### Other files

- `ml/patches/0001-2000D-core.patch` adds the 2000D to the ML sources: firmware signature `SIG_2000D_130 = 0x9f9fe4b3`, and a 1300D-style DIGIC 4+ code path wherever the source has `#ifdef CONFIG_1300D`.
- **Contributing upstream:** Magic Lantern's `LLM_POLICY.md` asks you to tell them which parts of a contribution were made with an LLM. It also says they won't accept large amounts of LLM-generated code. Most of this port is addresses and facts about the firmware, but the matching scripts and these notes were written by Claude, so say so if you submit any of it.


The starting point is `platform/1300D.110` from magiclantern_simplified. The T7 is the same DIGIC 4+ platform as the 1300D, and its firmware turns out to be laid out almost identically.

## Firmware layout (all checked against ROM1.BIN)

| | 2000D 1.3.0 |
|---|---|
| firmware_entry | `0xFE0C0000` (same as 1300D) |
| Boot stub (CPU starts at `0xFFFF0000`) | ROM1 offset `0x10000` |
| DryOS kernel in RAM | copied from `0xFEA1D4FC` to `0x1900`–`0x4E110`; bss zeroed to `0x844A8` |
| cstart | `0xFE0C3A34` (1300D: `0xFE0C3A24`) |
| Model ID | `0x432` (from RESCUE.LOG) |

The DryOS kernel in RAM matches the 1300D at the function level. Every 1300D kernel stub (task_create, msleep, semaphores, message queues, recursive locks, bzero32, create_init_task) lands on a function start at the same address, so the kernel code stubs are kept as-is.

The kernel's *data* has moved slightly, though. `dm_names` is +4 (0x31BF8), and `task_max` and `task_dispatch_hook` are +8 (0x358F0, 0x3592C). The IRQ hooks, `current_interrupt` and `current_task` haven't moved. Each of these was checked in the code that uses it, so don't assume 1300D kernel data addresses carry over.

Code in ROM has shifted, by a different amount in each region:

| 1300D range | Shift |
|---|---|
| `FE0CC4BC`–`FE0D48B4` | +0x28 |
| `FE105F7C`–`FE10FA70` | +0x2C |
| `FE11ABF0`–`FE1234E0` | +0x9B0 |
| `FE1244E0`–`FE12BBC8` | +0x9CC |
| `FE14EF88`–`FE15511C` | −0x1058 |
| `FE2817F0`–`FE2A53D0` | −0x4B8 |
| `FE2BC8A4`–`FE2C6C04` | +0x20 |
| `FE3F0A44`–`FE443964` | +0x684 (weaker) |
| `FE482FE0`–`FE49C300` | +0xAB8 (weaker) |

## How stubs were matched

There's no 1300D ROM to compare against, so `tools/match2.py` works like this:

1. For each 1300D ROM stub, it tries every shift from −0x3000 to +0x9000 and keeps the ones that land exactly on a function start (a `push` right after a return or branch).
2. It picks the shift that the most neighbouring stubs, up to 4 on each side, also land on.

A single stub landing on a function start by chance is common. Five or more neighbours sharing the same shift almost never happens by chance.

## Confidence levels in stubs.S

- **VERIFIED (69):** independent evidence beyond the shift: a string the function references, an eventproc that calls it, how many times it's called, reading the code itself, or the function printing its own name in the QEMU debug log (`run5.log`, booted with `-d debugmsg`). This includes the startup, debug-message, memory, FIO open/create/read/close, malloc/free, DMA-memory, GUI, EDMAC, engio and resource-lock stubs, plus the kernel stubs.
- **likely (60):** five or more neighbouring stubs share the same shift.
- **TODO (49):** weak or no match, the `*_end` markers, and firmware data addresses. Data such as `bmp_vram_info`, `LCD_Palette` and `dm_names` moved because the main firmware's bss is laid out differently. These are commented out.

## Next steps

1. **Done: dark frames.** See `DARK_FRAMES.md`. The recovery cap of 1600 is confirmed, and there are DR values for ML's table. Next, wire those values into the DR estimate, which also needs ISO tracking fixed.
2. **ISO tracking:** find out why `lens_info.raw_iso` stays 0. Check the PROP_ISO handler and `prop_register_slave`.
3. **Auto-convert pipeline:** watch for new CR2s, run cr2hdr, and drop the DNGs into a Lightroom auto-import folder.
4. **Verify the "likely" stubs** with QEMU `-d debugmsg`: if a stub's function prints its own name in the log, that confirms it. Also finish the rest of `consts.h`.
5. **`SRM_FreeMemoryResourceFor1stJob`:** find the correct address, which SRM buffers need.
6. **Restore AEB at startup:** needs `_prop_request_change` (0xFE10BE40, likely) verified, then `CONFIG_PROP_REQUEST_CHANGE` enabled with care.

## Tools

Run these from `tools/` (at the repo root). By default they read `../local/rom-dump-fw130/ROM1.BIN`; set `T7_ROM` to use a different path.

- `rom.py`: maps addresses, disassembles (capstone), finds string xrefs and callers.
- `evp.py`: recovers eventproc names and the functions they point to.
- `match2.py`, then `gen_stubs.py`: redo the matching and rewrite stubs.S. Both need `ML_1300D_STUBS` pointing at the 1300D stubs.S; it defaults to `~/eos/magiclantern_simplified/...`.

Needs `pip install capstone numpy`.
