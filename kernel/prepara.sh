#!/bin/bash
# baixa a base pública do kernel no commit exato e aplica as mudanças do On7
set -e
cd "$(dirname "$0")"
BASE=2c1ef8b1a50c7a67403a786b9056d3cd60bb5c7d
[ -e src ] && { echo "a pasta src já existe"; exit 1; }
git init -q src; cd src
git fetch --depth 1 https://github.com/Galaxy-MSM8916/android_kernel_samsung_msm8916 $BASE
git checkout -q -b on7-arm64 FETCH_HEAD
git am ../patches/*.patch
