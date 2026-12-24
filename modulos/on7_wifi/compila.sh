#!/bin/bash
# compila o radiocmd com o zig: ZIG="zig" ./compila.sh
set -e
cd "$(dirname "$0")"
${ZIG:-zig} cc -target arm-linux-musleabi -mcpu=cortex_a53 -Os -static -s -o radiocmd radiocmd.c
