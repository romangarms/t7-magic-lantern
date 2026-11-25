MODEL = 2000D
FW_VERSION = 130

TOP_DIR = ../..

AUTOEXEC_BASE = 0x800000
FIR_BASE = 0x800120

CONFIG_LVAPP_HACK_RELOC = y

ML_MODULES_SYM_NAME = t7_$(FW_VERSION).sym

MAIN_FIRMWARE_ADDR = 0xFE0C0000
PLATFORM_ARCH = armv5te

# DryOSmemory map
# RESTARTSTART is selected to be just above the end of the bss
#
RESTARTSTART = 0xC80000   # TODO: copied from 1300D, check against the 2000D bss end
ML_BOOT_OBJ = boot-d45-ch.o

FIRMWARE_ID_2000D = 0x80000432   # model ID 0x432 from RESCUE.LOG
ML_SRC_EXTRA_OBJS += $(BUILD_DIR)/function_overrides.o

include ../Makefile
.DEFAULT_GOAL := $(BUILD_DIR)/cam_complete

# Diagnostics for porting work: make T7_DIAG=1 logs property callbacks and
# review-overlay timing to ML/LOGS (see docs/PORTING_NOTES.md)
ifeq ($(T7_DIAG),1)
CFLAGS += -DT7_DIAG
endif
