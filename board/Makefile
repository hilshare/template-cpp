# A Tock app for the HILShare boards. Run ./fetch-dependencies.sh, then ./build-tab.sh.

TOCK_USERLAND_BASE_DIR ?= third-party/libtock-c
PACKAGE_NAME := my-app

# The board of this build. build-tab.sh runs make one time for each board, each in its own
# BUILDDIR, because the targets of one architecture share their object files.
HILSHARE_BOARD ?= nucleo-f411re
ifeq ($(HILSHARE_BOARD),nucleo-f411re)
  # A position-independent cortex-m4.tbf.
  TOCK_TARGETS := cortex-m4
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
  # Position-independent Cortex-M7 code, with soft-float calls as the other Arm builds.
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
# it. Thus, minimum_ram_size in the TBF must not be above 64408 bytes, and preflight refuses a
# larger app.
STACK_SIZE := 16384
APP_HEAP_SIZE := 8192

CXX_SRCS := main.cc
override CXXFLAGS += -fno-exceptions -fno-rtti -fno-threadsafe-statics
override CPPFLAGS += -DHILSHARE_STACK_SIZE=$(STACK_SIZE)
# newlib-nano leaves `%f` out of printf without this symbol. It costs about 8 KB of flash.
override WLFLAGS += -Wl,-u,_printf_float
# The code starts 128 bytes into the TBF for any app name, so a `pc` converts to an ELF address.
ELF2TAB_ARGS += --protected-region-size 128

include $(TOCK_USERLAND_BASE_DIR)/AppMakefile.mk

# libtock-c appends -Os to CPPFLAGS. The last -O flag wins.
override CPPFLAGS += -O2

# Each object file keeps the directory of its source, so two sources can have one file name.
$(shell mkdir -p $(addprefix $(BUILDDIR)/$(HILSHARE_ARCHITECTURE)/,$(sort $(dir $(C_SRCS) $(CXX_SRCS)))))

# One TAB with the TBF of each board. build-tab.sh builds the five ELFs first. elf2tab names each
# TBF from the stem of its ELF.
HILSHARE_ELFS := build/nucleo-f411re/cortex-m4/cortex-m4.elf \
    build/raspberry-pi-pico-2/cortex-m4/cortex-m4.0x10040080.0x20008000.elf \
    build/xiao-esp32c3/rv32imc/rv32imc.0x42100080.0x3FCA0000.elf \
    build/nrf52840-dk/cortex-m4/cortex-m4.0x00040080.0x20010000.elf \
    build/nucleo-h753zi/cortex-m7/cortex-m7.elf

.PHONY: tab
tab:
	$(ELF2TAB) $(ELF2TAB_ARGS) -o build/$(PACKAGE_NAME).tab $(HILSHARE_ELFS)
