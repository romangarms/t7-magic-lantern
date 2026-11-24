# Boot flags

Magic Lantern loads from the SD card. Two flags have to be set before the camera will run it, and neither one changes Canon's firmware.

1. **The camera's boot flag**, which tells the camera to look for `autoexec.bin` on bootable cards.
2. **The card's boot flags**: the strings `EOS_DEVELOP` and `BOOTDISK` in the card's boot sector.

## Camera flag: MLinstall (what worked)

[MLinstall](https://github.com/petabyt/mlinstall/releases), USB tab → **Enable Custom Boot**.

- **Turn Wi-Fi off on the camera first** (Wireless communication settings → Wi-Fi/NFC → Disable). While Wi-Fi is on, the T7 switches its USB port off. The camera then doesn't show up at all, and MLinstall either crashes or says no Canon device was found.
- Also disable auto power off, take the SD card out, and use a USB cable that carries data.
- Check that MLinstall reports **Canon EOS Rebel T7, firmware 1.3.0** before you click.

`canon_bootdisk.py` is a fallback that sends the same command (PTP opcode 0x9052, `EnableBootDisk`) from Linux/WSL. It was written while MLinstall was crashing, but it was never needed: the crash turned out to be the Wi-Fi problem. **It has not been run against a camera.**
```
sudo apt-get install -y python3-usb
sudo python3 canon_bootdisk.py info      # read-only: model, firmware, opcode support
sudo python3 canon_bootdisk.py enable    # expect 0x2001 (OK), then pull the battery
sudo python3 canon_bootdisk.py disable
```
In WSL, the camera has to be passed through with [usbipd-win](https://github.com/dorssel/usbipd-win): `usbipd bind --busid X-Y`, then `usbipd attach --wsl --busid X-Y`.

## Card flags: `set_card_bootflags.ps1` (what worked)

On Windows, MLinstall's Card tab fails with "Error opening drive". This script writes the same 19 bytes instead. It locks the volume, and dismounts it if another program has the card open. Run it from an **administrator** PowerShell:
```
powershell -ExecutionPolicy Bypass -File .\set_card_bootflags.ps1 -Drive F -Check   # read-only
powershell -ExecutionPolicy Bypass -File .\set_card_bootflags.ps1 -Drive F          # set
powershell -ExecutionPolicy Bypass -File .\set_card_bootflags.ps1 -Drive F -Disable # clear
```
Safety checks:
- It only touches the drive letter you give it, and refuses drives that aren't removable or are larger than 128 GB.
- It accepts FAT16/FAT32 only. exFAT is refused, so format the card in the camera first; 32 GB and smaller cards come out as FAT32.
- It saves a backup of the original boot sector next to the script (`bootsector-*.bin`, gitignored) and verifies the write by reading it back.
