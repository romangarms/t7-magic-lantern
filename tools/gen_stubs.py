import re, json, os
from rom import *

src = open(os.environ.get('ML_1300D_STUBS', os.path.expanduser('~/eos/magiclantern_simplified/platform/1300D.110/stubs.S'))).read()
m = json.load(open('match2.json'))

# independent evidence beyond the delta search
EVIDENCE = {
    "cstart": "branched to from firmware_entry; calls bzero32 and create_init_task",
    "init_task": "passed to create_init_task in cstart; references \"dmSetup\"",
    "dm_set_store_level": "\"dmstore\" eventproc tail-calls it",
    "dm_set_print_level": "same +0x9b0 run as dm_set_store_level, matching dmprint handler",
    "_AllocateMemory": "contains \"[MEM] NG AllocateMemory\"; 815 calls",
    "_FreeMemory": "1,218 calls, right after the allocator",
    "sounddev_task": "references \"[SND] _SoundDeviceTask\"",
    "_FIO_OpenFile": "drive-letter A/B/C dispatch wrapper",
    "_FIO_CreateFile": "drive-letter A/B/C dispatch wrapper",
    "_FIO_ReadFile": "file-handle > 0x64 dispatch wrapper",
    "FIO_CloseFile": "file-handle > 0x64 dispatch wrapper",
    "_alloc_dma_memory": "AllocateMemory(size+0x40), then aligns to 32 bytes",
    "_free_dma_memory": "clears the uncached bit, reads the header and tail-calls FreeMemory",
    "_malloc": "returns on size 0, takes the heap lock (0x4958), 71 calls",
    "_free": "returns on NULL, takes the heap lock, reads the block header at ptr-8",
    "gui_main_task": "task_create(\"GuiMainTask\", ..., entry) in QEMU-booted firmware",
    "GUI_Control": "QEMU log: prints \"GUI_Control:..\"",
    "GUI_ChangeMode": "QEMU log: prints \"GUI_ChangeMode:..\"",
    "SetGUIRequestMode": "QEMU log: prints \"SetGUIRequestMode(n)\"",
    "gui_change_mode": "QEMU log: prints \"GUI_ChangeMode_Post\"",
    "gui_change_shoot_type_post": "QEMU log: prints \"GUI_ChangeShootType_Post\"",
    "gui_init_event": "QEMU log: prints \"-> handleGuiInit\"",
    "DispSensorStart": "QEMU log: prints \"DispSensorStart -> start_disp_sensor\"",
    "StartEDmac": "QEMU log: prints \"StartEDmac(..)\"",
    "RegisterEDmacAbortCBR": "QEMU log: prints \"RegisterEDmacAbortCBR(n)\"",
    "UnregisterEDmacAbortCBR": "QEMU log: prints \"UnregisterEDmacAbortCBR(n)\"",
    "_EngDrvOut": "QEMU log: prints \"[ENGIO] .. EngDrvOut\"",
    "_engio_write": "QEMU log: prints \"[ENGIO](Addr, Data)[i]\" list writes",
    "LockEngineResources": "QEMU log: prints \"LockEng\"",
    "UnLockEngineResources": "QEMU log: prints \"UnLockEng\"",
    "CancelDateTimer": "QEMU log: prints \"CancelDateTimer\"",
    "LiveViewApp_handler": "QEMU log: DlgLiveView.c dialog events",
    "ShootOlcApp_handler": "QEMU log: DlgShootOlc.c dialog events",
    "vsnprintf": "DryosDebugMsg calls it as vsnprintf(buf, 0x4c, fmt, args)",
    "DryosDebugMsg": "most-called function (25,870 calls); QEMU -d debugmsg prints readable Canon logs with it",
}
# ROM-region data / *_end markers: delta matching doesn't apply
SKIP_ROM = {"SRM_FreeMemoryResourceFor1stJob", "TryPostEvent_end", "TryPostStageEvent_end", "LiveViewApp_handler_end",
            "camera_engine"}

# RAM addresses: DryOS kernel (0x1900-0x4E110, copied from ROM) has code at the
# same addresses as 1300D. Data in the main firmware's bss has shifted.
RAM_CODE_OK = True
RAM_DATA_OK = {"current_task", "task_max", "task_dispatch_hook", "pre_isr_hook", "post_isr_hook",
               "current_interrupt", "gui_main_struct"}

# data stubs found by reading the code that uses them
DATA = {
    "task_max": (0x358F0, "kernel task code compares task id against it (0x40A4); holds 0x88 at runtime = cstart task limit; 1300D +8"),
    "task_dispatch_hook": (0x3592C, "indirect call in task switch (0x1D04), via task_trampoline; 1300D +8"),
    "dm_names": (0x31BF8, "DryosDebugMsg copies class names from this table ([PRP], [PROPAD], [INTCOM]...)"),
    "pre_isr_hook": (0x310A0, "IRQ handler at 0x4B0 calls through it before dispatch"),
    "post_isr_hook": (0x310A4, "IRQ handler at 0x4B0 calls through it after dispatch"),
    "current_interrupt": (0x640, "IRQ handler stores MEM(0xC0201004) here"),
    "current_task": (0x31170, "task switch stores the new task here; qemu-eos task names are right"),
    "gui_main_struct": (0x3136C, "passed with task_create(\"GuiMainTask\")"),
    "sd_device": (0x490F4, "sdReadBlk (\"sdReadBlk\" strings) loads this base and uses entry [1], as bootflags.c expects"),
    "gui_task_list": (0x3D914, "+0x10/+0x14 point to \"CtrlMan\" / \"CtrlMan: Use RecursiveLock\"; +8 holds the current dialog at runtime"),
    "audio_thresholds": (0xFE8E3894, "exact match of the 41-value dB threshold table (0x7fff, 0x7213, ...)"),
    "LCD_Palette": (0x536A0, "InitializeBitmapDisplayDevice fills 2x256 {reg,0,0xFF0000} entries for 0xC0F14400/0xC0F14800"),
    "bmp_vram_info": (0x54EA0, "array of 12-byte {reg,0,value} display-buffer entries (0xC0F140D0...), right after the palette as on 1300D; at runtime [1].vram2 = 0x02007100"),
}


# found by hand: (address, evidence, level)
MANUAL = {
    "PlayMain_handler": (0xFE4A96E4, "VERIFIED", "contains \"DlgPlayMain.c DELETE_DIALOG_REQUEST\" (same pattern as the verified LiveView/ShootOlc handlers); +0xac0"),
    "PlayMovieGuideApp_handler": (0xFE5E9D74, "VERIFIED", "contains \"DlgPlayMovieGuide.c DELETE_DIALOG_REQUEST\""),
    "ErrForCamera_handler": (0xFE4561D8, "VERIFIED", "contains \"DlgErrForCamera.c DELETE_DIALOG_REQUEST\""),
    "LiveViewApp_handler_end": (0xFE48F8A8, "VERIFIED", "first function after LiveViewApp_handler (StartLiveViewApp); same 0x1CA8 length as on 1300D"),
    "SRM_AllocateMemoryResourceFor1stJob": (0xFE0D54F8, "VERIFIED", "callers wait on a semaphore and print \"SRM_AllocateMemoryResourceFor1stJob failed\""),
    "GetCFnData": (0xFE715334, "VERIFIED", "prints \"Illegal Data GetCFnData\" / \"GetCFnData CFN_D unknown\""),
    "SetCFnData": (0xFE715560, "VERIFIED", "prints \"Illegal Data SetCFnData\"; 0x22C after GetCFnData, same as 1300D"),
    "fsuDecodePartitionTable": (0xFE544F94, "VERIFIED", "decodes a 16-byte MBR entry (CHS, type at +4, LBA at +8, size at +0xC)"),
    "AllocateMemoryResource": (0xFE125A98, "likely", "inside the +0x9cc run (AllocateContinuousMemoryResource/FreeMemoryResource neighbours)"),
    "RegisterEDmacPopCBR": (0xFE29E5BC, "likely", "stores cbr/arg into the EDMAC channel table at +0x10/+0xC; inside the verified -0x4b8 EDMAC run"),
    "dialog_redraw": (0xFE3F10C8, "likely", "1-argument dialog function, 368 calls, same +0x684 shift as Mirror/Normal/ReverseDisplay"),
    "dialog_set_property_str": (0xFE2F8EF8, "likely", "3-argument dialog function, 2nd most called function in ROM (2638 calls)"),
    "LiveViewApp_handler_BL_JudgeBottomInfoDispTimerState": (0xFE48E26C, "VERIFIED", "BL inside LiveViewApp_handler to FE48ADC0, which references \"JudgeBottomInfoDispTimerState\""),
    "gui_init_end": (0xFE0CCF24, "likely", "+0x28 from 1300D, same shift as runtime-verified gui_main_task / GUI_Control / GUI_ChangeMode"),
}

stats = {"verified": 0, "likely": 0, "todo": 0}
out = []
for line in src.splitlines():
    mm = re.match(r'^(\s*)NSTUB\(\s*(0x[0-9A-Fa-f]+),(\s*)(\w+)\)(.*)$', line)
    if not mm:
        out.append(line); continue
    ind, a, sp, name, rest = mm.groups()
    a = int(a, 16)
    rest = rest.strip()
    old = f"1300D {a:#010x}"
    if name in MANUAL:
        b, lvl, why = MANUAL[name]
        tag = "VERIFIED" if lvl == "VERIFIED" else "likely"
        out.append(f"{ind}NSTUB(0x{b:08X},{sp}{name})  // {tag}: {why} ({old})")
        stats["verified" if lvl == "VERIFIED" else "likely"] += 1
        continue
    if name in DATA:
        b, why = DATA[name]
        out.append(f"{ind}NSTUB({b:#10x},{sp}{name})  // VERIFIED: {why} ({old})")
        stats["verified"] += 1
        continue
    if a < 0x100000:
        incode = RAM_BASE <= a < RAM_END and func_score(a) >= 1 and is_push_lr(a) or (RAM_BASE <= a < RAM_END and prev_is_end(a) and name in ("bzero32", "give_semaphore", "msg_queue_post"))
        if incode or name in RAM_DATA_OK:
            why = "kernel code, same address as 1300D" if incode else "same as 1300D (used by qemu-eos / gui_main_task)"
            out.append(f"{ind}NSTUB({a:#10x},{sp}{name})  // {why}")
            stats["verified"] += 1
        else:
            out.append(f"// TODO {ind}NSTUB(       ???,{sp}{name})  // {old} - firmware data moved, find it")
            stats["todo"] += 1
        continue
    if name in SKIP_ROM or name not in m or m[name][1] is None:
        out.append(f"// TODO {ind}NSTUB(       ???,{sp}{name})  // {old}  {rest}")
        stats["todo"] += 1; continue
    _, b, sup, d = m[name]
    if name in EVIDENCE:
        out.append(f"{ind}NSTUB(0x{b:08X},{sp}{name})  // VERIFIED: {EVIDENCE[name]} ({old}, {d:+#x})")
        stats["verified"] += 1
    elif sup >= 5:
        out.append(f"{ind}NSTUB(0x{b:08X},{sp}{name})  // likely: {sup} neighbours share {d:+#x} ({old})")
        stats["likely"] += 1
    else:
        out.append(f"// TODO {ind}NSTUB(0x{b:08X},{sp}{name})  // weak guess, support {sup}, {d:+#x} ({old})")
        stats["todo"] += 1

text = "\n".join(out) + "\n"
text = text.replace("in the Canon 1.1.0 firmware for the 1300d / Rebel T6.",
                    "in the Canon 1.3.0 firmware for the 2000D / Rebel T7.\n *\n * Ported from 1300D.110 by address matching; see PORTING_NOTES.md.\n * Lines marked TODO are not found yet and are commented out.")
text = text.replace("NSTUB(0xFE0C3A24,  cstart)", "NSTUB(0xFE0C3A34,  cstart)")
open("stubs.S", "w").write(text)
print(stats)
