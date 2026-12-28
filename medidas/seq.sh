#!/system/bin/sh
# leitura de um arquivo grande do começo ao fim (como vídeo ou cópia), a frio, para cada tamanho de bloco
T=/data/local/tmp/on7-medidas; [ $# -gt 0 ] || { echo "uso: seq.sh <KB>..."; exit 1; }
[ "$(id -u)" = 0 ] || { echo "rode como root (su)"; exit 1; }
for b in solta; do [ -x $T/$b ] || { echo "falta $T/$b: sem ele, o arquivo já estaria na RAM e a leitura sairia rápida demais. Como compilar: docs/celular.md, em Medidas"; exit 1; }; done
Q=/sys/block/mmcblk0/queue/read_ahead_kb; V=$(cat $Q); trap "echo $V > $Q" EXIT
F=$(ls -S /data/app/*/base.apk | head -1); M=$(($(stat -c %s $F)/1048576))
for k in $*; do echo $k > $Q; [ "$(cat $Q)" = "$k" ] || { echo "não consegui mudar o bloco para $k KB"; exit 1; }; for i in 1 2; do $T/solta $F >/dev/null; read a r < /proc/uptime; cat $F > /dev/null; read b r < /proc/uptime; d=$(( ${b%.*}${b#*.} - ${a%.*}${a#*.} )); echo "bloco $k KB: $M MB em $((d*10)) ms = $((M*100/d)) MB/s"; done; done
