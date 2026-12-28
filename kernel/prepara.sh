#!/bin/bash
# Baixa a base pública do kernel no commit exato, aplica as mudanças do On7 e confere o resultado.
# Pode ser chamado de qualquer pasta. Se algo falhar no meio, apaga o que começou: é só rodar de novo. Ocupa perto de 1 GB.
set -e
cd "$(dirname "$0")"
# estes só mudam no teste
ORIGEM=${ORIGEM:-https://github.com/Galaxy-MSM8916/android_kernel_samsung_msm8916}
BASE=${BASE:-2c1ef8b1a50c7a67403a786b9056d3cd60bb5c7d}
ARVORE=${ARVORE:-0931d848e854ca1db4b2c2e3680b3629ebb1ad81}      # o código que os patches têm que dar, conferido pelo git
PATCHES=$(realpath "${PATCHES:-patches}")
morre() { echo "ERRO: $*" >&2; exit 1; }
[ -e src ] && morre "a pasta kernel/src já existe. Para refazer, apague-a antes"
rm -rf src.parcial; trap 'rm -rf src.parcial' EXIT; trap 'exit 1' HUP INT TERM
g() { git -C src.parcial -c user.name=on7 -c user.email=on7@localhost -c commit.gpgsign=false "$@"; }      # funciona mesmo sem o git configurado
git init -q src.parcial
g fetch --depth 1 "$ORIGEM" $BASE || morre "não consegui baixar a base do kernel. Confira a internet e rode de novo"
g checkout -q -b on7-arm64 FETCH_HEAD || morre "não consegui extrair o código: falta espaço?"
g am "$PATCHES"/*.patch || morre "os patches não foram aplicados"
[ "$(g rev-parse 'HEAD^{tree}')" = $ARVORE ] || morre "o código final não é o esperado: os patches estão cortados ou mudados?"
mv src.parcial src
echo "Pronto: o código está em kernel/src, e confere."
