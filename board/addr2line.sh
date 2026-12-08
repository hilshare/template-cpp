#!/bin/sh
# Prints the function and the source line of a fault: ./addr2line.sh <board> <pc> [directory]
# A Cortex-M app links at 0x80000000 and runs 128 bytes after the start of its app flash, so
# the ELF address is pc − (flash start + 0x80) + 0x80000000. The XIAO app runs at its link
# address. The directory holds <board>/<architecture>/<TBF name>.elf: build/ after
# ./build-tab.sh, or the unzipped artifact my-app-elf.
set -eu
if [ $# -lt 2 ]; then
    echo "usage: ./addr2line.sh <board> <pc> [directory]" >&2
    exit 2
fi
board=$1
pc=$2
# pc goes into $((...)), so it must be a plain hexadecimal number.
case "$pc" in
0x*) digits=${pc#0x} ;;
*) digits= ;;
esac
case "$digits" in
'' | *[!0-9a-fA-F]*)
    echo "addr2line.sh: pc must be 0x and 1 to 8 hexadecimal digits" >&2
    exit 2 ;;
esac
if [ "${#digits}" -gt 8 ]; then
    echo "addr2line.sh: pc must be 0x and 1 to 8 hexadecimal digits" >&2
    exit 2
fi
directory=${3:-$(dirname "$0")/build}
tool=arm-none-eabi-addr2line
start=
case "$board" in
nucleo-f411re) elf=cortex-m4/cortex-m4.0x08040080.0x20008000.elf start=0x08040080 ;;
raspberry-pi-pico-2) elf=cortex-m4/cortex-m4.0x10040080.0x20008000.elf start=0x10040080 ;;
xiao-esp32c3) elf=rv32imc/rv32imc.0x42100080.0x3FCA0000.elf tool=riscv64-unknown-elf-addr2line ;;
nrf52840-dk) elf=cortex-m4/cortex-m4.0x00040080.0x20010000.elf start=0x00040080 ;;
nucleo-h753zi) elf=cortex-m7/cortex-m7.elf start=0x08100080 ;;
*)
    echo "addr2line.sh: unknown board $board" >&2
    exit 2 ;;
esac
address=$pc
if [ -n "$start" ]; then
    address=$(printf '0x%x' $((pc - start + 0x80000000)))
fi
exec "$tool" -f -i -C -e "$directory/$board/$elf" "$address"
