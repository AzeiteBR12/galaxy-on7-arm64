#!/bin/bash
# compila a biblioteca de 32 bits com o zig: ZIG="zig" ./compila.sh
set -e
cd "$(dirname "$0")"; Z="${ZIG:-zig} cc -target arm-linux-musleabi -mcpu=cortex_a53"
F="-Os -fPIC -shared -nostdlib -fvisibility=hidden -fno-stack-protector -fno-sanitize=undefined -fno-builtin"
for l in libc libdl liblog libcamera_metadata; do $Z -Os -fPIC -shared -nostdlib -Wl,-soname,$l.so -o stub/$l.so stub/$l.c; done
$Z $F -Wl,-soname,camera.msm8916.so -Wl,--hash-style=both -Wl,-z,max-page-size=4096 -o camera.msm8916.so camera.c stub/libc.so stub/libdl.so stub/liblog.so stub/libcamera_metadata.so
