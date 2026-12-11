# A Tock app for the HILShare boards. Run ./fetch-dependencies.sh, then ./build-tab.sh.

TOCK_USERLAND_BASE_DIR ?= third-party/libtock-c
PACKAGE_NAME := my-app
# The version of the app, in the HILSHARE_FIRMWARE line.
APP_VERSION := 0.1.0
# The boards of this app. To remove a board, remove it from this list.
HILSHARE_BOARDS := nucleo-f411re raspberry-pi-pico-2 xiao-esp32c3 nrf52840-dk nucleo-h753zi

# The board of this build. build-tab.sh runs make one time for each board, each in its own
# BUILDDIR, because the targets of one architecture share their object files.
HILSHARE_BOARD ?= nucleo-f411re
ifeq ($(HILSHARE_BOARD),nucleo-f411re)
  # Position-independent code, with the first TBF name that the Nucleo-F411RE takes.
  TOCK_TARGETS := cortex-m4|cortex-m4.0x08040080.0x20008000
  override CPPFLAGS += -DHILSHARE_BOARD_NUCLEO_F411RE
else ifeq ($(HILSHARE_BOARD),raspberry-pi-pico-2)
  # Position-independent code, with the first TBF name that the Pico 2 takes.
  TOCK_TARGETS := cortex-m4|cortex-m4.0x10040080.0x20008000
  override CPPFLAGS += -DHILSHARE_BOARD_RASPBERRY_PI_PICO_2
else ifeq ($(HILSHARE_BOARD),xiao-esp32c3)
  # RV32IMC code at 0x42100080 and RAM at 0x3FCA0000, the fixed addresses of the XIAO kernel.
  TOCK_TARGETS := rv32imc|rv32imc.0x42100080.0x3FCA0000|0x42100080|0x3FCA0000
  override CPPFLAGS += -DHILSHARE_BOARD_XIAO_ESP32C3
else ifeq ($(HILSHARE_BOARD),nrf52840-dk)
  # Position-independent code, with the first TBF name that the nRF52840-DK takes.
  TOCK_TARGETS := cortex-m4|cortex-m4.0x00040080.0x20010000
  override CPPFLAGS += -DHILSHARE_BOARD_NRF52840_DK
else ifeq ($(HILSHARE_BOARD),nucleo-h753zi)
  # Position-independent Cortex-M7 code, with its double-precision FPU.
  TOCK_TARGETS := cortex-m7
  override CPPFLAGS += -DHILSHARE_BOARD_NUCLEO_H753ZI
else
  $(error HILSHARE_BOARD=$(HILSHARE_BOARD) is not a board of this app)
endif
BUILDDIR := build/$(HILSHARE_BOARD)
HILSHARE_ARCHITECTURE := $(firstword $(subst |, ,$(TOCK_TARGETS)))

# The Tock release-2.3.0 kernel crate reports version 2.3, and its loader skips an app that
# requires a later version with no message.
KERNEL_MINOR_VERSION := 3
# On the Nucleo-F411RE, the MPU block of a process is a power of two and starts at a multiple of
# half its size, so 64 KB is the largest block above the kernel. The kernel takes 1128 bytes of
# it. So minimum_ram_size in the TBF can't go above 64408 bytes, and preflight refuses a larger
# app.
STACK_SIZE := 16384
APP_HEAP_SIZE := 8192

CXX_SRCS := main.cc
override CXXFLAGS += -fno-exceptions -fno-rtti -fno-threadsafe-statics
# C++20 for the designated initializers of Options and Budget. GCC 13 defaults to gnu++17.
override CXXFLAGS += -std=gnu++20
override CPPFLAGS += -DHILSHARE_STACK_SIZE=$(STACK_SIZE)
override CPPFLAGS += -DHILSHARE_APP_VERSION=$(APP_VERSION) -Ithird-party/run/cpp/include
# newlib-nano leaves `%f` out of printf without this symbol. It costs about 8 KB of flash.
override WLFLAGS += -Wl,-u,_printf_float
# The code starts 128 bytes into the TBF for any app name, so a `pc` converts to an ELF address.
ELF2TAB_ARGS += --protected-region-size 128

include $(TOCK_USERLAND_BASE_DIR)/AppMakefile.mk

# libtock-c appends -Os to CPPFLAGS. The last -O flag wins.
override CPPFLAGS += -O3

# With no errno from math functions, sqrtf() compiles to one FPU instruction on the Arm boards,
# with no library call for a negative input. Your code can't read errno after a math call.
override CPPFLAGS += -fno-math-errno

# libtock-c turns on _FORTIFY_SOURCE, which sends a small memcpy through the checked
# __memcpy_chk. Your timed code shouldn't pay for that. The last -D or -U of a macro wins.
override CPPFLAGS += -U_FORTIFY_SOURCE

# Use the FPU inside each function, but keep the soft-float calling convention, so the libc++ and
# libgcc of libtock-c, which have no FPU builds, still link. The Cortex-M4 builds (the F411 and
# the nRF52840-DK) get the single-precision FPv4-SP-D16, and the block below moves the Pico 2 to
# its Cortex-M33. The Cortex-M7 build of the Nucleo-H753ZI gets its FPv5-D16, so `double` math
# runs on the FPU too. CPPFLAGS_<architecture> comes after the -mfloat-abi=soft of libtock-c on
# each compile and link line, so these flags win.
override CPPFLAGS_cortex-m4 += -mfloat-abi=softfp -mfpu=fpv4-sp-d16
override CPPFLAGS_cortex-m7 += -mfloat-abi=softfp -mfpu=fpv5-d16

# libtock-c links the newlib build with no FPU on each Arm board. Its newlib download also has
# position-independent builds for the FPU, so link those: then `sinf`, `atan2f` and the other math
# calls run on the FPU too, and so does `double` math in the library on the Nucleo-H753ZI. libc++
# and libgcc have no FPU builds, so they stay as they are; the softfp calling convention links
# with them.
HILSHARE_NEWLIB_DIRECTORY := $(NEWLIB_BASE_DIR_cortex-m)/arm/arm-none-eabi/lib/thumb
ifeq ($(HILSHARE_BOARD),raspberry-pi-pico-2)
  # The Pico 2 has a Cortex-M33, so its build gets ARMv8-M code and the newlib for it. The TBF
  # keeps the name cortex-m4.0x10040080.0x20008000, which is the name the Pico 2 takes.
  override CPPFLAGS_cortex-m4 += -mcpu=cortex-m33 -mfpu=fpv5-sp-d16
  override SYSTEM_LIBS_cortex-m4 := $(HILSHARE_NEWLIB_DIRECTORY)/v8-m.main+fp/softfp/libc.a $(HILSHARE_NEWLIB_DIRECTORY)/v8-m.main+fp/softfp/libm.a
else
  override SYSTEM_LIBS_cortex-m4 := $(HILSHARE_NEWLIB_DIRECTORY)/v7e-m+fp/softfp/libc.a $(HILSHARE_NEWLIB_DIRECTORY)/v7e-m+fp/softfp/libm.a
endif
override SYSTEM_LIBS_cortex-m7 := $(HILSHARE_NEWLIB_DIRECTORY)/v7e-m+dp/softfp/libc.a $(HILSHARE_NEWLIB_DIRECTORY)/v7e-m+dp/softfp/libm.a

# Each object file keeps the directory of its source, so two sources can have one file name.
$(shell mkdir -p $(addprefix $(BUILDDIR)/$(HILSHARE_ARCHITECTURE)/,$(sort $(dir $(C_SRCS) $(CXX_SRCS)))))

# One TAB with the TBF of each board of HILSHARE_BOARDS. build-tab.sh builds the ELFs first.
# elf2tab names each TBF from the stem of its ELF.
HILSHARE_ELF_nucleo-f411re := build/nucleo-f411re/cortex-m4/cortex-m4.0x08040080.0x20008000.elf
HILSHARE_ELF_raspberry-pi-pico-2 := build/raspberry-pi-pico-2/cortex-m4/cortex-m4.0x10040080.0x20008000.elf
HILSHARE_ELF_xiao-esp32c3 := build/xiao-esp32c3/rv32imc/rv32imc.0x42100080.0x3FCA0000.elf
HILSHARE_ELF_nrf52840-dk := build/nrf52840-dk/cortex-m4/cortex-m4.0x00040080.0x20010000.elf
HILSHARE_ELF_nucleo-h753zi := build/nucleo-h753zi/cortex-m7/cortex-m7.elf
HILSHARE_ELFS := $(foreach board,$(HILSHARE_BOARDS),$(HILSHARE_ELF_$(board)))

.PHONY: tab hilshare-boards
tab:
	$(ELF2TAB) $(ELF2TAB_ARGS) -o build/$(PACKAGE_NAME).tab $(HILSHARE_ELFS)

# The board list, for build-tab.sh.
hilshare-boards:
	@echo $(HILSHARE_BOARDS)
