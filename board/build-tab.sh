#!/bin/sh
# Builds this app one time for each board of HILSHARE_BOARDS in Makefile, and packages the TBFs
# as build/<PACKAGE_NAME>.tab. Run ./fetch-dependencies.sh first. The boards build in sequence,
# because the boards of one architecture share the libtock-c libraries; each build compiles in
# parallel.
set -eu
cd "$(dirname "$0")"
for board in $(make --no-print-directory -s hilshare-boards); do
    make -j "$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)" HILSHARE_BOARD="$board"
done
make tab
