#!/bin/sh
# Builds this app one time for each board, and packages the five TBFs as build/my-app.tab:
# cortex-m4 for the Nucleo-F411RE, cortex-m4.0x10040080.0x20008000 for the Raspberry Pi Pico 2,
# rv32imc.0x42100080.0x3FCA0000 for the XIAO ESP32-C3, cortex-m4.0x00040080.0x20010000 for the
# nRF52840-DK and cortex-m7 for the Nucleo-H753ZI. Run ./fetch-dependencies.sh first.
set -eu
cd "$(dirname "$0")"
for board in nucleo-f411re raspberry-pi-pico-2 xiao-esp32c3 nrf52840-dk nucleo-h753zi; do
    make HILSHARE_BOARD="$board"
done
make tab
