#!/system/bin/sh
# abre um app a frio enquanto dois "apps" disputam o chip, para cada tamanho de bloco: disputa.sh <vezes> <KB>...
# por padrão mede o microG; para outro: APP=com.exemplo.app PROVEDOR=com.exemplo.app.provedor
# para achar o provedor: dumpsys package <pacote> | grep -A20 "ContentProvider Authorities"
P=${APP:-app.revanced.android.gms}; V0=${PROVEDOR:-$P.microg.profile}; T=/data/local/tmp/on7-medidas
[ $# -ge 2 ] || { echo "uso: disputa.sh <vezes> <KB>..."; exit 1; }; N=$1; shift
[ "$(id -u)" = 0 ] || { echo "rode como root (su)"; exit 1; }
for b in solta carga; do [ -x $T/$b ] || { echo "falta $T/$b: sem ele, a medida sairia errada. Como compilar: docs/celular.md, em Medidas"; exit 1; }; done
Q=/sys/block/mmcblk0/queue/read_ahead_kb; V=$(cat $Q); trap "echo $V > $Q" EXIT
A=$(pm path $P | head -1 | cut -d: -f2); A=${A%/base.apk}; [ -n "$A" ] || { echo "o app $P não está instalado"; exit 1; }
set -- $* -- $(ls -S /data/app/*/base.apk | head -2); L=; while [ "$1" != -- ]; do L="$L $1"; shift; done; F1=$2; F2=$3; set -- $L  # os dois maiores apps fazem a disputa
le() { set -- $(cat /sys/block/mmcblk0/stat); s=$3; o=$1; read t resto < /proc/uptime; t=${t%.*}${t#*.}; }
for k in $*; do
    echo $k > $Q; [ "$(cat $Q)" = "$k" ] || { echo "não consegui mudar o bloco para $k KB"; exit 1; }; i=1
    while [ $i -le $N ]; do
        am force-stop $P; sleep 1
        $T/solta $(find $A /data/data/$P /data/user_de/0/$P -type f 2>/dev/null) $F1 $F2 >/dev/null
        $T/carga $F1 8 > $T/c1 & $T/carga $F2 8 > $T/c2 &
        sleep 1; le; t0=$t s0=$s o0=$o
        content query --uri content://$V0 >/dev/null 2>&1
        le; echo "bloco $k KB: abriu em $(((t-t0)*10)) ms, chip leu $(((s-s0)/2048)) MB em $((o-o0)) pedidos"
        wait; echo "   $(cat $T/c1) | $(cat $T/c2)"; i=$((i+1))
    done
done
