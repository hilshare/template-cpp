#!/bin/sh
# Builds this app one time for each board, and packages the three TBFs as build/my-app.tab:
# cortex-m4 for the Nucleo-F411RE, cortex-m4.0x10040080.0x20008000 for the Raspberry Pi Pico 2 and
# rv32imc.0x42100080.0x3FCA0000 for the XIAO ESP32-C3. Run ./fetch-dependencies.sh first.
set -eu
cd "$(dirname "$0")"
for board in nucleo-f411re raspberry-pi-pico-2 xiao-esp32c3; do
    make HILSHARE_BOARD="$board"
done
make tab
