#!/bin/bash
# compila a biblioteca de 32 bits e o programa de teste com o zig: ZIG="zig" ./compila.sh
set -e
cd "$(dirname "$0")"; Z="${ZIG:-zig} cc -target arm-linux-musleabi -mcpu=cortex_a53"
F="-Os -nostdlib -fno-stack-protector -fno-sanitize=undefined -fno-builtin -Wl,--hash-style=both -Wl,-z,max-page-size=4096"
# bibliotecas vazias: só dizem ao ligador quais nomes o Android oferece
for f in stub/*.c testes/stub/*.c; do $Z -w -Os -fPIC -shared -nostdlib -fno-builtin -Wl,-soname,$(basename ${f%.c}).so -o ${f%.c}.so $f; done
$Z $F -fPIC -shared -fvisibility=hidden -Wl,-soname,camera.msm8916.so -o camera.msm8916.so camera.c stub/libc.so stub/libdl.so stub/liblog.so stub/libcamera_metadata.so
$Z $F -fPIE -pie -Wl,-e,_start -Wl,-dynamic-linker,/system/bin/linker -o testes/prova testes/prova.c testes/stub/libc.so testes/stub/libdl.so
