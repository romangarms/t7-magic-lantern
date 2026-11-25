# Magic Lantern for the Canon EOS Rebel T7 / 2000D / Kiss X90

An unofficial port of [Magic Lantern](https://github.com/reticulatedpines/magiclantern_simplified) to the Rebel T7 (EOS 2000D) on firmware **1.3.0**. The camera has the same DIGIC 4+ platform as the 1300D, and the port is based on ML's 1300D support.

> **Experimental.** ML boots from the SD card and doesn't change Canon's firmware, so a normal card always boots the camera normally. But this port is young: about 60 firmware addresses are matched with high confidence but not yet verified. Use it at your own risk.

## What works
- **Boots on the real camera.** The ML menu opens with the trash key, and modules load.
- **Dual ISO** in photo mode, confirmed on hardware. It works with a fixed ISO or with Auto ISO (relative recovery ISO, capped at 1600).
- **Raw histogram in image review**, read from the actual raw data. It's the first step towards Auto ETTR.
- **ISO and shutter tracking** in ML (it was broken by a 1300D address).
- **cr2hdr** merges dual ISO CR2s into DNGs. It's patched for the T7 color matrix and native 64-bit builds, and runs on Windows through WSL by drag-and-drop.
- **qemu-eos emulation** of the 2000D, booted from your own ROM dump.

## Not yet
Raw video, LiveView raw overlays, silent pictures and LiveView dual ISO are off. So is anything that changes Canon settings, such as Auto ETTR and restoring AEB at startup (stage 2). Details are in [`docs/PORTING_NOTES.md`](docs/PORTING_NOTES.md).

## Layout
| Path | What |
|---|---|
| `ml/platform/2000D.130/` | the camera port: stubs, constants, features |
| `ml/patches/` | changes to upstream ML: core 2000D support, Dual ISO, cr2hdr |
| `ml/UPSTREAM` | the pinned upstream commit the patches apply to |
| `ml/prepare.sh`, `ml/build.sh` | fetch upstream, apply the patches, build `build/card/` |
| `bootflag/` | tools to set the camera and card boot flags |
| `cr2hdr/` | WSL setup and drag-and-drop converter for dual ISO CR2s |
| `qemu/` | adds the 2000D to qemu-eos |
| `tools/` | ROM analysis scripts used to find stubs and the CMOS ISO table |
| `docs/` | porting notes, install guide |
| `local/` | **gitignored.** ROM dumps, built cards, test photos, logs |

## Quick start
- **Build:** `./ml/build.sh` (Linux/WSL). The output is in `build/card/`.
- **Install:** [`docs/INSTALL.md`](docs/INSTALL.md).
- **Convert dual ISO shots:** [`cr2hdr/README.md`](cr2hdr/README.md).

## Canon firmware
Nothing from Canon's ROM is in this repo. It's copyrighted. The emulator and the analysis tools need your own dump of your own camera, which goes in `local/rom-dump-fw130/`. `.gitignore` keeps it out of git.

## Credits and disclosure
Built on the work of the Magic Lantern developers, especially the 1300D port and qemu-eos. Most of the porting work here was done with heavy help from an AI assistant (Anthropic's Claude), including:
- stub matching
- scripts
- the Dual ISO changes
- these docs

Magic Lantern's `LLM_POLICY.md` asks contributors to disclose LLM involvement and won't accept large amounts of LLM-generated code. Keep that in mind before you send any of this upstream.

## License
GPL-2.0, the same as Magic Lantern. See `LICENSE`.
