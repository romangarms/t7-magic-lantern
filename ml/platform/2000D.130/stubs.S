/** \file
 * Entry points into the firmware image.
 *
 * These are the functions that we can call from our tasks
 * in the Canon 1.3.0 firmware for the 2000D / Rebel T7.
 *
 * Ported from 1300D.110 by address matching; see PORTING_NOTES.md.
 * Lines marked TODO are not found yet and are commented out.
 *
 */
/*
 * Copyright (C) 2017 Magic Lantern Team
 *
 * This program is free software; you can redistribute it and/or
 * modify it under the terms of the GNU General Public License
 * as published by the Free Software Foundation; either version 2
 * of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program; if not, write to the
 * Free Software Foundation, Inc.,
 * 51 Franklin Street, Fifth Floor,
 * Boston, MA  02110-1301, USA.
 */

#include <stub.h>

.text

// for task information

/** Startup **/
NSTUB(MAIN_FIRMWARE_ADDR, firmware_entry)
NSTUB(0xFE0C3A34,  cstart)  // VERIFIED: branched to from firmware_entry; calls bzero32 and create_init_task (1300D 0xfe0c3a24, +0x10)
NSTUB(   0x29898,  bzero32)  // kernel code, same address as 1300D
NSTUB(    0x5254,  create_init_task)  // kernel code, same address as 1300D
NSTUB(0xFE12A094,  init_task)  // VERIFIED: passed to create_init_task in cstart; references "dmSetup" (1300D 0xfe1296c8, +0x9cc)
// TODO NSTUB(       ???,  additional_version)  // 1300D 0x00067430 - firmware data moved, find it

/** File I/O **/
NSTUB(0xFE2A3F44,  FIO_CloseFile)  // VERIFIED: file-handle > 0x64 dispatch wrapper (1300D 0xfe2a43fc, -0x4b8)
NSTUB(0xFE2A4F18,  FIO_FindClose)  // likely: 5 neighbours share -0x4b8 (1300D 0xfe2a53d0)
NSTUB(0xFE2A4E38,  FIO_FindNextEx)  // likely: 6 neighbours share -0x4b8 (1300D 0xfe2a52f0)
NSTUB(0xFE2A3CF4, _FIO_ReadFile)  // VERIFIED: file-handle > 0x64 dispatch wrapper (1300D 0xfe2a41ac, -0x4b8)
NSTUB(0xFE2A3DA4,  FIO_SeekSkipFile)  // likely: 9 neighbours share -0x4b8 (1300D 0xfe2a425c)
NSTUB(0xFE2A3E94, _FIO_WriteFile)  // likely: 9 neighbours share -0x4b8 (1300D 0xfe2a434c)
NSTUB(0xFE2A4784, _FIO_CreateDirectory)  // likely: 8 neighbours share -0x4b8 (1300D 0xfe2a4c3c)
NSTUB(0xFE2A3BA0, _FIO_CreateFile)  // VERIFIED: drive-letter A/B/C dispatch wrapper (1300D 0xfe2a4058, -0x4b8)
NSTUB(0xFE2A4D44, _FIO_FindFirstEx)  // likely: 7 neighbours share -0x4b8 (1300D 0xfe2a51fc)
NSTUB(0xFE2A40C0, _FIO_GetFileSize)  // likely: 9 neighbours share -0x4b8 (1300D 0xfe2a4578)
NSTUB(0xFE2A3AE4, _FIO_OpenFile)  // VERIFIED: drive-letter A/B/C dispatch wrapper (1300D 0xfe2a3f9c, -0x4b8)
NSTUB(0xFE2A3C4C, _FIO_RemoveFile)  // likely: 9 neighbours share -0x4b8 (1300D 0xfe2a4104)
NSTUB(0xFE2A45BC, _FIO_RenameFile)  // likely: 9 neighbours share -0x4b8 (1300D 0xfe2a4a74)

/** GUI **/
NSTUB(   0x3136c,  gui_main_struct)  // VERIFIED: passed with task_create("GuiMainTask") (1300D 0x0003136c)
NSTUB(   0x3d914,  gui_task_list)  // VERIFIED: +0x10/+0x14 point to "CtrlMan" / "CtrlMan: Use RecursiveLock"; +8 holds the current dialog at runtime (1300D 0x0003da5c)
NSTUB(0xFE0CCA70,  GUI_ChangeMode)  // VERIFIED: QEMU log: prints "GUI_ChangeMode:.." (1300D 0xfe0cca48, +0x28)
NSTUB(0xFE0CC8B4,  GUI_Control)  // VERIFIED: QEMU log: prints "GUI_Control:.." (1300D 0xfe0cc88c, +0x28)
NSTUB(0xFE14DF30,  SetGUIRequestMode)  // VERIFIED: QEMU log: prints "SetGUIRequestMode(n)" (1300D 0xfe14ef88, -0x1058)
NSTUB(0xFE0CCF24,  gui_init_end)  // likely: +0x28 from 1300D, same shift as runtime-verified gui_main_task / GUI_Control / GUI_ChangeMode (1300D 0xfe0ccefc)
NSTUB(0xFE0CC4E4,  gui_main_task)  // VERIFIED: task_create("GuiMainTask", ..., entry) in QEMU-booted firmware (1300D 0xfe0cc4bc, +0x28)
// TODO NSTUB(0xFE1507A8,  gui_massive_event_loop)  // weak guess, support 4, -0x1058 (1300D 0xfe151800)
// TODO NSTUB(0xFE2EB764,  GUI_SetLvMode)  // weak guess, support 2, -0x94 (1300D 0xfe2eb7f8)
// NSTUB(    ???,  GUI_SetMovieSize_a)                      /* present on 50D.109 */
// NSTUB(    ???,  GUI_SetMovieSize_b)                      /* present on 50D.109 */
// TODO NSTUB(0xFE2EB998,  Gui_SetSoundRecord)  // weak guess, support 2, -0x94 (1300D 0xfe2eba2c)

/** ASIF **/
// TODO:
NSTUB(0xFE11DB7C,  PowerAudioOutput)  // likely: 9 neighbours share +0x9b0 (1300D 0xfe11d1cc)
NSTUB(0xFE11C2E8,  SetAudioVolumeOut)  // likely: 6 neighbours share +0x9b0 (1300D 0xfe11b938)
NSTUB(0xFE106AC4,  SetNextASIFADCBuffer)  // likely: 9 neighbours share +0x2c (1300D 0xfe106a98)
NSTUB(0xFE106CAC,  SetNextASIFDACBuffer)  // likely: 9 neighbours share +0x2c (1300D 0xfe106c80)
NSTUB(0xFE11D040,  SetSamplingRate)  // likely: 7 neighbours share +0x9b0 (1300D 0xfe11c690)
NSTUB(0xFE105FA8,  StartASIFDMAADC)  // likely: 5 neighbours share +0x2c (1300D 0xfe105f7c)
NSTUB(0xFE10637C,  StartASIFDMADAC)  // likely: 7 neighbours share +0x2c (1300D 0xfe106350)
NSTUB(0xFE1065FC,  StopASIFDMADAC)  // likely: 8 neighbours share +0x2c (1300D 0xfe1065d0)
NSTUB(0xFE11D6B4,  PowerMicAmp)  // likely: 8 neighbours share +0x9b0 (1300D 0xfe11cd04)
NSTUB(0xFE106724,  SetASIFMode)  // likely: 9 neighbours share +0x2c (1300D 0xfe1066f8)
//NSTUB(0xFE108E10,  SetAudioVolumeIn) //?                       /* present on 6D.113 */
NSTUB(0xFE108A9C,  SoundDevActiveIn)  // likely: 9 neighbours share +0x2c (1300D 0xfe108a70)
NSTUB(0xFE108CF4,  SoundDevShutDownIn)  // likely: 9 neighbours share +0x2c (1300D 0xfe108cc8)
NSTUB(0xFE106254,  StopASIFDMAADC)  // likely: 6 neighbours share +0x2c (1300D 0xfe106228)


/** Audio **/
// TODO NSTUB(       ???,  sounddev)  // 1300D 0x00031604 - firmware data moved, find it
// TODO: Not found direct write it looks like its some kind of serial connection now
// TODO NSTUB(0xFE2B3584, _audio_ic_read)  // weak guess, support 3, -0x4b8 (1300D 0xfe2b3a3c)
// TODO NSTUB(0xFE2B321C, _audio_ic_write)  // weak guess, support 4, -0x4b8 (1300D 0xfe2b36d4)
NSTUB(0xfe8e3894,  audio_thresholds)  // VERIFIED: exact match of the 41-value dB threshold table (0x7fff, 0x7213, ...) (1300D 0xfe8c32cc)
NSTUB(0xFE108A9C,  sounddev_active_in)  // likely: 9 neighbours share +0x2c (1300D 0xfe108a70)
NSTUB(0xFE10868C,  sounddev_task)  // VERIFIED: references "[SND] _SoundDeviceTask" (1300D 0xfe108660, +0x2c)
// NSTUB(    ???, _audio_ic_write_bulk)                     /* present on 6D.116 */

/** Bitmap **/
NSTUB(   0x536a0,  LCD_Palette)  // VERIFIED: InitializeBitmapDisplayDevice fills 2x256 {reg,0,0xFF0000} entries for 0xC0F14400/0xC0F14800 (1300D 0x00054a40)
NSTUB(   0x54ea0,  bmp_vram_info)  // VERIFIED: array of 12-byte {reg,0,value} display-buffer entries (0xC0F140D0...), right after the palette as on 1300D; at runtime [1].vram2 = 0x02007100 (1300D 0x00056240)

/** CFN **/
NSTUB(0xFE715334,  GetCFnData)  // VERIFIED: prints "Illegal Data GetCFnData" / "GetCFnData CFN_D unknown" (1300D 0xfe71c2a4)
NSTUB(0xFE715560,  SetCFnData)  // VERIFIED: prints "Illegal Data SetCFnData"; 0x22C after GetCFnData, same as 1300D (1300D 0xfe71c4d0)
// NSTUB(    ???,  GUI_GetCFnForTab4)                       /* present on 7D.203 */
// NSTUB(0xFE4716F0,  GUI_SetCFnForTab4)                    /* present on 7D.203 */

/** Camera interface? **/
// TODO:
// TODO NSTUB(       ???,  camera_engine)  // 1300D 0xc0220000  

/** MPU communication **/
NSTUB(0xFE298EFC, _mpu_send)  // likely: 7 neighbours share -0x4b8 (1300D 0xfe2993b4)
NSTUB(0xFE10FA9C, _mpu_recv)  // likely: 5 neighbours share +0x2c (1300D 0xfe10fa70)

/** DMA **/
// TODO NSTUB(0xFE124EAC,  dma_memcpy)  // weak guess, support 4, +0x9cc (1300D 0xfe1244e0)

/** Debug messages **/
NSTUB(   0x31bf8,  dm_names)  // VERIFIED: DryosDebugMsg copies class names from this table ([PRP], [PROPAD], [INTCOM]...) (1300D 0x00031bf4)
NSTUB(0xFE11FD44,  DryosDebugMsg)  // VERIFIED: most-called function (25,870 calls); QEMU -d debugmsg prints readable Canon logs with it (1300D 0xfe11f394, +0x9b0)
NSTUB(0xFE1200AC,  dm_set_store_level)  // VERIFIED: "dmstore" eventproc tail-calls it (1300D 0xfe11f6fc, +0x9b0)
NSTUB(0xFE120044,  dm_set_print_level)  // VERIFIED: same +0x9b0 run as dm_set_store_level, matching dmprint handler (1300D 0xfe11f694, +0x9b0)

/** Dialog API **/
NSTUB(0xFE3F10C8,  dialog_redraw)  // likely: 1-argument dialog function, 368 calls, same +0x684 shift as Mirror/Normal/ReverseDisplay (1300D 0xfe3f0a44)
NSTUB(0xFE2F8EF8,  dialog_set_property_str)  // likely: 3-argument dialog function, 2nd most called function in ROM (2638 calls) (1300D 0xfe2f8bf8)

/** Dialog handlers **/
// TODO NSTUB(0xFE5AC294,  ErrCardForLVApp_handler)  // weak guess, support 1, -0xe4 (1300D 0xfe5ac378)
NSTUB(0xFE4561D8,  ErrForCamera_handler)  // VERIFIED: contains "DlgErrForCamera.c DELETE_DIALOG_REQUEST" (1300D 0xfe45573c)
// TODO NSTUB(0xFE489048,  HideUnaviFeedBack_maybe)  // weak guess, support 4, +0xab8 (1300D 0xfe488590)
NSTUB(0xFE48DC00,  LiveViewApp_handler)  // VERIFIED: QEMU log: DlgLiveView.c dialog events (1300D 0xfe48d148, +0xab8)
NSTUB(0xFE48E26C,  LiveViewApp_handler_BL_JudgeBottomInfoDispTimerState)  // VERIFIED: BL inside LiveViewApp_handler to FE48ADC0, which references "JudgeBottomInfoDispTimerState" (1300D 0xfe48d7b4)
NSTUB(0xFE48F8A8,  LiveViewApp_handler_end)  // VERIFIED: first function after LiveViewApp_handler (StartLiveViewApp); same 0x1CA8 length as on 1300D (1300D 0xfe48edf0)
NSTUB(0xFE4A96E4,  PlayMain_handler)  // VERIFIED: contains "DlgPlayMain.c DELETE_DIALOG_REQUEST" (same pattern as the verified LiveView/ShootOlc handlers); +0xac0 (1300D 0xfe4a8c24)
NSTUB(0xFE5E9D74,  PlayMovieGuideApp_handler)  // VERIFIED: contains "DlgPlayMovieGuide.c DELETE_DIALOG_REQUEST" (1300D 0xfe5e7bdc)
NSTUB(0xFE49CDB8,  ShootOlcApp_handler)  // VERIFIED: QEMU log: DlgShootOlc.c dialog events (1300D 0xfe49c300, +0xab8)
// NSTUB(    ???,  LiveViewLevelApp_handler)                /* present on 5D3.113 */
// NSTUB(    ???,  LiveViewShutterApp_handler)              /* present on 6D.113, 650D.104, EOSM.202, 700D.113 */
// NSTUB(0xFE49AA14,  LiveViewWbApp_handler)                /* present on 7D.203, 5D3.113, 5D2.212 */
// NSTUB(    ???,  LiveViewWifiApp_handler)                 /* present on 6D.113 */
// NSTUB(    ???,  StartPlayProtectGuideApp)                /* present on 7D.203, 5D2.212 */
// NSTUB(    ???,  StopPlayProtectGuideApp)                 /* present on 7D.203, 5D2.212 */

/** Display **/
// TODO NSTUB(0xFE40F068,  MirrorDisplay)  // weak guess, support 4, +0x684 (1300D 0xfe40e9e4)
// TODO NSTUB(0xFE40F0C8,  NormalDisplay)  // weak guess, support 4, +0x684 (1300D 0xfe40ea44)
// TODO NSTUB(0xFE40F098,  ReverseDisplay)  // weak guess, support 4, +0x684 (1300D 0xfe40ea14)

/** EDMAC **/
NSTUB(0xFE29E3F0,  AbortEDmac)  // likely: 7 neighbours share -0x4b8 (1300D 0xfe29e8a8)
NSTUB(0xFE29E0FC,  ConnectReadEDmac)  // likely: 6 neighbours share -0x4b8 (1300D 0xfe29e5b4)
NSTUB(0xFE29E038,  ConnectWriteEDmac)  // likely: 7 neighbours share -0x4b8 (1300D 0xfe29e4f0)
NSTUB(0xFE29E4B8,  RegisterEDmacAbortCBR)  // VERIFIED: QEMU log: prints "RegisterEDmacAbortCBR(n)" (1300D 0xfe29e970, -0x4b8)
NSTUB(0xFE29E490,  RegisterEDmacCompleteCBR)  // likely: 6 neighbours share -0x4b8 (1300D 0xfe29e948)
NSTUB(0xFE29E5BC,  RegisterEDmacPopCBR)  // likely: stores cbr/arg into the EDMAC channel table at +0x10/+0xC; inside the verified -0x4b8 EDMAC run (1300D 0xfe29ea74)
NSTUB(0xFE29DF80,  SetEDmac)  // likely: 8 neighbours share -0x4b8 (1300D 0xfe29e438)
NSTUB(0xFE29E29C,  StartEDmac)  // VERIFIED: QEMU log: prints "StartEDmac(..)" (1300D 0xfe29e754, -0x4b8)
NSTUB(0xFE29E4F8,  UnregisterEDmacAbortCBR)  // VERIFIED: QEMU log: prints "UnregisterEDmacAbortCBR(n)" (1300D 0xfe29e9b0, -0x4b8)
NSTUB(0xFE29E4A4,  UnregisterEDmacCompleteCBR)  // likely: 5 neighbours share -0x4b8 (1300D 0xfe29e95c)
NSTUB(0xFE29E5D0,  UnregisterEDmacPopCBR)  // likely: 5 neighbours share -0x4b8 (1300D 0xfe29ea88)

/** Electronic Level **/
// TODO NSTUB(0xFE2EAFA4,  GUI_SetRollingPitchingLevelStatus)  // weak guess, support 2, -0x94 (1300D 0xfe2eb038)

/** Engio **/
NSTUB(0xFE29F38C, _EngDrvOut)  // VERIFIED: QEMU log: prints "[ENGIO] .. EngDrvOut" (1300D 0xfe29f844, -0x4b8)
NSTUB(0xFE29F738, _engio_write)  // VERIFIED: QEMU log: prints "[ENGIO](Addr, Data)[i]" list writes (1300D 0xfe29fbf0, -0x4b8)
//NSTUB(0xFE29FC98,  shamem_read) //0xfe29f838
NSTUB(0xFE29F27C,  shamem_read)  // likely: 6 neighbours share -0x4b8 (1300D 0xfe29f734)

/** Eventprocs (call by name) **/
NSTUB(0xFE120C38,  call)  // likely: 9 neighbours share +0x9b0 (1300D 0xfe120288)

/** Events **/
NSTUB(0xFE2C2328,  TryPostEvent)  // likely: 5 neighbours share +0x20 (1300D 0xfe2c2308)
// TODO NSTUB(       ???,  TryPostEvent_end)  // 1300D 0xfe2c2364  /* present on 6D.113, 650D.104, EOSM.202, 700D.113 */
// TODO NSTUB(0xFE2BE750,  TryPostStageEvent)  // weak guess, support 4, +0x20 (1300D 0xfe2be730)
// TODO NSTUB(       ???,  TryPostStageEvent_end)  // 1300D 0xfe2be78c  /* present on 6D.113, 650D.104, EOSM.202, 700D.113 */

/** ExMem **/
NSTUB(0xFE123634,  AddMemoryChunk)  // likely: 7 neighbours share +0x9b0 (1300D 0xfe122c84)
NSTUB(0xFE125AE4,  AllocateContinuousMemoryResource)  // likely: 5 neighbours share +0x9cc (1300D 0xfe125118)
NSTUB(0xFE125A98,  AllocateMemoryResource)  // likely: inside the +0x9cc run (AllocateContinuousMemoryResource/FreeMemoryResource neighbours) (1300D 0xfe1250cc)
NSTUB(0xFE122BB0,  CreateMemoryChunk)  // likely: 9 neighbours share +0x9b0 (1300D 0xfe122200)
NSTUB(0xFE123394,  CreateMemorySuite)  // likely: 8 neighbours share +0x9b0 (1300D 0xfe1229e4)
NSTUB(0xFE1231C8,  DeleteMemorySuite)  // likely: 9 neighbours share +0x9b0 (1300D 0xfe122818)
NSTUB(0xFE125BFC,  FreeMemoryResource)  // likely: 5 neighbours share +0x9cc (1300D 0xfe125230)
NSTUB(0xFE123704,  GetFirstChunkFromSuite)  // likely: 6 neighbours share +0x9b0 (1300D 0xfe122d54)
NSTUB(0xFE123154,  GetMemoryAddressOfMemoryChunk)  // likely: 9 neighbours share +0x9b0 (1300D 0xfe1227a4)
NSTUB(0xFE123E90,  GetNextMemoryChunk)  // likely: 5 neighbours share +0x9b0 (1300D 0xfe1234e0)
NSTUB(0xFE0D54F8,  SRM_AllocateMemoryResourceFor1stJob)  // VERIFIED: callers wait on a semaphore and print "SRM_AllocateMemoryResourceFor1stJob failed" (1300D 0xfe0d5554)
// TODO NSTUB(       ???,  SRM_FreeMemoryResourceFor1stJob)  // NOT 0xFE0D7E38: that one takes a memory suite (asserts hSuite). SRM disabled via CONFIG_MEMORY_SRM_NOT_WORKING.  // 1300D 0xfe0d7e54  

/** GUI for old cameras **/
// TODO NSTUB(       ???,  gui_timer_struct)  // 1300D 0x00036cac - firmware data moved, find it
NSTUB(0xFE152648,  gui_change_mode)  // VERIFIED: QEMU log: prints "GUI_ChangeMode_Post" (1300D 0xfe1536a0, -0x1058)
NSTUB(0xFE152E28,  gui_local_post)  // likely: 5 neighbours share -0x1058 (1300D 0xfe153e80)
NSTUB(0xFE153450,  gui_other_post)  // likely: 5 neighbours share -0x1058 (1300D 0xfe1544a8)
// NSTUB(    ???,  gui_change_lcd_state_post)               /* present on 7D.203, 500D.111, 50D.109, 5D2.212 */

NSTUB(0xFE153838,  gui_change_shoot_type_post)  // VERIFIED: QEMU log: prints "GUI_ChangeShootType_Post" (1300D 0xfe154890, -0x1058)
NSTUB(0xFE1540C4,  gui_init_event)  // VERIFIED: QEMU log: prints "-> handleGuiInit" (1300D 0xfe15511c, -0x1058)
//NSTUB(0xFE154808,  gui_post_10000085)                       /* present on 500D.111, 50D.109, 5D2.212 */
// NSTUB(    ???,  gui_timer_something)                     /* present on 7D.203, 500D.111, 50D.109, 5D2.212 */

/** GUI timers **/
NSTUB(0xFE483A98,  CancelDateTimer)  // VERIFIED: QEMU log: prints "CancelDateTimer" (1300D 0xfe482fe0, +0xab8)
NSTUB(0xFE129A44,  CancelTimer)  // likely: 5 neighbours share +0x9cc (1300D 0xfe129078)
NSTUB(0xFE12169C,  SetHPTimerAfterNow)  // likely: 9 neighbours share +0x9b0 (1300D 0xfe120cec)
NSTUB(0xFE12178C,  SetHPTimerNextTick)  // likely: 9 neighbours share +0x9b0 (1300D 0xfe120ddc)
NSTUB(0xFE129974,  SetTimerAfter)  // likely: 5 neighbours share +0x9cc (1300D 0xfe128fa8)

/** H264 Encoder **/
// TODO NSTUB(       ???,  mvr_config)  // 1300D 0x00038ac8 - firmware data moved, find it
NSTUB(0xFE281874,  mvrFixQScale)  // likely: 6 neighbours share -0x4b8 (1300D 0xfe281d2c)
// TODO NSTUB(0xFE281338,  mvrSetDefQScale)  // weak guess, support 3, -0x4b8 (1300D 0xfe2817f0)
// TODO NSTUB(0xFE281380,  mvrSetFullHDOptSize)  // weak guess, support 4, -0x4b8 (1300D 0xfe281838)
NSTUB(0xFE281564,  mvrSetGopOptSizeFULLHD)  // likely: 5 neighbours share -0x4b8 (1300D 0xfe281a1c)

/** Interrupts **/
// NSTUB(    ???,  isr_table_handler)                       /* present on 7D_MASTER.203 */
// NSTUB(    ???,  isr_table_param)                         /* present on 7D_MASTER.203 */
NSTUB(   0x310a4,  post_isr_hook)  // VERIFIED: IRQ handler at 0x4B0 calls through it after dispatch (1300D 0x000310a4)
NSTUB(   0x310a0,  pre_isr_hook)  // VERIFIED: IRQ handler at 0x4B0 calls through it before dispatch (1300D 0x000310a0)

/** LCD Sensor **/
NSTUB(0xFE12C594,  DispSensorStart)  // VERIFIED: QEMU log: prints "DispSensorStart -> start_disp_sensor" (1300D 0xfe12bbc8, +0x9cc)

/** Making the card bootable **/
// TODO NSTUB(       ???,  cf_device)  // 1300D 0x000499a0 - firmware data moved, find it
NSTUB(   0x490f4,  sd_device)  // VERIFIED: sdReadBlk ("sdReadBlk" strings) loads this base and uses entry [1], as bootflags.c expects (1300D 0x000499c4)
NSTUB(0xFE544F94,  fsuDecodePartitionTable)  // VERIFIED: decodes a 16-byte MBR entry (CHS, type at +4, LBA at +8, size at +0xC) (1300D 0xfe543bd0)

/** Memory allocation **/
NSTUB(0xFE128294,  GetMemoryInformation)  // likely: 6 neighbours share +0x9cc (1300D 0xfe1278c8)
NSTUB(0xFE128240,  GetSizeOfMaxRegion)  // likely: 6 neighbours share +0x9cc (1300D 0xfe127874)
NSTUB(0xFE1284F4, _AllocateMemory)  // VERIFIED: contains "[MEM] NG AllocateMemory"; 815 calls (1300D 0xfe127b28, +0x9cc)
NSTUB(0xFE128890, _FreeMemory)  // VERIFIED: 1,218 calls, right after the allocator (1300D 0xfe127ec4, +0x9cc)
NSTUB(0xFE2C2548, _alloc_dma_memory)  // VERIFIED: AllocateMemory(size+0x40), then aligns to 32 bytes (1300D 0xfe2c2528, +0x20)
NSTUB(0xFE2C6C24, _free)  // VERIFIED: returns on NULL, takes the heap lock, reads the block header at ptr-8 (1300D 0xfe2c6c04, +0x20)
NSTUB(0xFE2C2584, _free_dma_memory)  // VERIFIED: clears the uncached bit, reads the header and tail-calls FreeMemory (1300D 0xfe2c2564, +0x20)
NSTUB(0xFE2C6BCC, _malloc)  // VERIFIED: returns on size 0, takes the heap lock (0x4958), 71 calls (1300D 0xfe2c6bac, +0x20)
// NSTUB(    ???,  free_dma_memory)                         /* present on 7D_MASTER.203 */

/** Message queues **/
NSTUB(    0x7868,  msg_queue_count)  // kernel code, same address as 1300D
NSTUB(    0x7480,  msg_queue_create)  // kernel code, same address as 1300D
NSTUB(    0x7814,  msg_queue_post)  // kernel code, same address as 1300D
NSTUB(    0x75d0,  msg_queue_receive)  // kernel code, same address as 1300D

/** PTP **/
// TODO NSTUB(0xFE36ED54,  ptp_register_handler)  // weak guess, support 1, +0x0 (1300D 0xfe36ed54)
// TODO NSTUB(0xFE1FDBC4,  ptpPropSetUILock)  // weak guess, support 1, -0x24 (1300D 0xfe1fdbe8)

/** Properties **/
NSTUB(0xFE10C5DC, _prop_cleanup)  // likely: 6 neighbours share +0x2c (1300D 0xfe10c5b0)
NSTUB(0xFE10BE40, _prop_request_change)  // VERIFIED: ./Multicast/PropertyMgr.c assert "pRequestChange"; allocs len+8, copies value, posts msg 6 to PropMgr (1300D 0xfe10be14, +0x2c)
NSTUB(0xFE10C434,  prop_deliver)  // likely: 8 neighbours share +0x2c (1300D 0xfe10c408)
NSTUB(0xFE10C4BC,  prop_register_slave)  // likely: 7 neighbours share +0x2c (1300D 0xfe10c490)
// NSTUB(    ???,  prop_unregister_slave)                   /* present on 7D.203 */

/** Recursive locks **/
NSTUB(    0xbcb8,  AcquireRecursiveLock)  // kernel code, same address as 1300D
NSTUB(    0xbbf8,  CreateRecursiveLock)  // kernel code, same address as 1300D
NSTUB(    0xbe28,  ReleaseRecursiveLock)  // kernel code, same address as 1300D

/** ResLock **/
NSTUB(0xFE2A21B0,  CreateResLockEntry)  // likely: 7 neighbours share -0x4b8 (1300D 0xfe2a2668)
NSTUB(0xFE2A26F0,  LockEngineResources)  // VERIFIED: QEMU log: prints "LockEng" (1300D 0xfe2a2ba8, -0x4b8)
NSTUB(0xFE2A2828,  UnLockEngineResources)  // VERIFIED: QEMU log: prints "UnLockEng" (1300D 0xfe2a2ce0, -0x4b8)

/** Semaphores **/
NSTUB(    0x30c8,  create_named_semaphore)  // kernel code, same address as 1300D
NSTUB(    0x3358,  give_semaphore)  // kernel code, same address as 1300D
NSTUB(    0x3270,  take_semaphore)  // kernel code, same address as 1300D

/** Task info **/
NSTUB(   0x358f0,  task_max)  // VERIFIED: kernel task code compares task id against it (0x40A4); holds 0x88 at runtime = cstart task limit; 1300D +8 (1300D 0x000358e8)

NSTUB(    0x24c4,  _get_task_info_by_id)  // kernel code, same address as 1300D
NSTUB(   0x31170,  current_task)  // VERIFIED: task switch stores the new task here; qemu-eos task names are right (1300D 0x00031170)
NSTUB(     0x640,  current_interrupt)  // VERIFIED: IRQ handler stores MEM(0xC0201004) here (1300D 0x00000640)

/* wifi  */
/*
// TODO NSTUB(0xFE4306E0, nif_setup)  // weak guess, support 3, +0x684 (1300D 0xfe43005c)
// TODO NSTUB(0xFE4303C8, rt_edit)  // weak guess, support 3, +0x684 (1300D 0xfe42fd44)
// TODO NSTUB(0xFE443FE8, wlanconnect)  // weak guess, support 3, +0x684 (1300D 0xfe443964)

NSTUB(   0x140cc, _socket_create)  // kernel code, same address as 1300D
NSTUB(   0x142bc, _socket_bind)  // kernel code, same address as 1300D
NSTUB(   0x143b0, _socket_connect)  // kernel code, same address as 1300D
NSTUB(   0x14334, _socket_listen)  // kernel code, same address as 1300D
NSTUB(   0x14468, _socket_accept)  // kernel code, same address as 1300D
NSTUB(   0x14670, _socket_recv)  // kernel code, same address as 1300D
NSTUB(   0x14920, _socket_send)  // kernel code, same address as 1300D
NSTUB(   0x14de4, _socket_setsockopt)  // kernel code, same address as 1300D
*/

/** Task sleep **/
NSTUB(    0x3780,  msleep)  // kernel code, same address as 1300D

/** Tasks **/
NSTUB(   0x3592c,  task_dispatch_hook)  // VERIFIED: indirect call in task switch (0x1D04), via task_trampoline; 1300D +8 (1300D 0x00035924)
NSTUB(    0x38fc,  task_create)  // kernel code, same address as 1300D
NSTUB(    0x41dc,  task_trampoline)  // kernel code, same address as 1300D
// NSTUB(    ???,  current_task_ctx)                        /* present on 7D.203 */
// NSTUB(    ???,  next_task_ctx)                           /* present on 7D.203 */

/** Misc **/
// TODO NSTUB(       ???,  lv_path_struct)  // 1300D 0x0006d418 - firmware data moved, find it
NSTUB(0xFE11B5A0,  LoadCalendarFromRTC)  // likely: 5 neighbours share +0x9b0 (1300D 0xfe11abf0)
NSTUB(0xFE2BC8C4,  vsnprintf)  // VERIFIED: DryosDebugMsg calls it as vsnprintf(buf, 0x4c, fmt, args) (1300D 0xfe2bc8a4, +0x20)
//NSTUB(0xFE0180A8,  _print_serial)
//NSTUB( 0xff37aee4, ChangeHDMIOutputSizeToFULLHD)
//NSTUB( 0xff37b174, ChangeHDMIOutputSizeToVGA)
// TODO NSTUB(0xFE11CF88,  EnableImagePhysicalScreenParameter)  // weak guess, support 4, +0x8468 (1300D 0xfe114b20)
// NSTUB(    ???,  FSUunMountDevice)                        /* present on 5D3.113 */
// NSTUB(    ???,  PtpDps_remote_release_SW1_SW2_worker)    /* present on 7D.203, 5D2.212 */
// NSTUB(    ???,  memcpy)                                  /* present on 7D_MASTER.203 */

// TODO NSTUB(0xFE0D48DC,  TryReceiveMessageQueue)  // weak guess, support 4, +0x28 (1300D 0xfe0d48b4)
