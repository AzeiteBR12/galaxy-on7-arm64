#!/bin/bash
# compila o kernel arm64 do On7: mk.sh <alvos do make>
# GCC64 = pasta do aarch64-linux-android-4.9 (o GCC 4.9 do Android)
K=$(cd "$(dirname "$0")" && pwd); export PATH=${GCC64:?indique a pasta do GCC 4.9 em GCC64}/bin:$PATH
exec make -C "$K/src" O="$K/out" ARCH=arm64 CROSS_COMPILE=aarch64-linux-android- HOSTCFLAGS="-O2 -fcommon -std=gnu11 -w" KBUILD_BUILD_USER=on7 KBUILD_BUILD_HOST=camera "$@"
