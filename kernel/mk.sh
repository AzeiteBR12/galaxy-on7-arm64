#!/bin/bash
# Compila o kernel arm64 do On7: mk.sh <alvos do make>. Pode ser chamado de qualquer pasta.
# GCC64 = pasta do aarch64-linux-android-4.9 (o GCC 4.9 do Android)
K=$(cd "$(dirname "$0")" && pwd)
G=$(realpath "${GCC64:?indique a pasta do GCC 4.9 em GCC64}")/bin
[ -x "$G/aarch64-linux-android-gcc" ] || { echo "ERRO: não achei o aarch64-linux-android-gcc em $G" >&2; exit 1; }
[ -f "$K/src/Makefile" ] || { echo "ERRO: falta o código do kernel. Rode antes: kernel/prepara.sh" >&2; exit 1; }
[ $# -gt 0 ] || { echo "ERRO: indique o que compilar; os comandos estão no README" >&2; exit 1; }
export PATH=$G:$PATH
exec make -C "$K/src" O="$K/out" ARCH=arm64 CROSS_COMPILE=aarch64-linux-android- HOSTCFLAGS="-O2 -fcommon -std=gnu11 -w" KBUILD_BUILD_USER=on7 KBUILD_BUILD_HOST=camera "$@"
