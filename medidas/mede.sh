#!/system/bin/sh
# abre um app a frio e mede tempo, leitura do chip, faltas de página e CPU, para cada tamanho de bloco de leitura
# mede.sh <vezes> <bloco em KB>... ; devolve o bloco que estava valendo
# por padrão mede o microG; para outro: APP=com.exemplo.app PROVEDOR=com.exemplo.app.provedor
# para achar o provedor: dumpsys package <pacote> | grep -A20 "ContentProvider Authorities"
P=${APP:-app.revanced.android.gms}; V0=${PROVEDOR:-$P.microg.profile}; T=/data/local/tmp/on7-medidas; N=${1:-2}; [ $# -gt 0 ] && shift
Q=/sys/block/mmcblk0/queue/read_ahead_kb; V=$(cat $Q); trap "echo $V > $Q" EXIT
[ "$(id -u)" = 0 ] || { echo "rode como root (su)"; exit 1; }
for b in solta; do [ -x $T/$b ] || { echo "falta $T/$b: sem ele, o app já estaria na RAM e a medida sairia rápida demais. Como compilar: docs/celular.md, em Medidas"; exit 1; }; done
A=$(pm path $P | head -1 | cut -d: -f2); A=${A%/base.apk}; [ -n "$A" ] || { echo "o app $P não está instalado"; exit 1; }
# tempo em centésimos de segundo: a conta do shell é de 32 bits e não aguenta nanossegundos
le() { set -- $(cat /sys/block/mmcblk0/stat); s=$3; o=$1; f=$(grep '^pgmajfault' /proc/vmstat | cut -d' ' -f2); read t resto < /proc/uptime; t=${t%.*}${t#*.}; }
le; content query --uri content://settings/global --where "name='x'" >/dev/null 2>&1; t0=$t; le; echo "comando vazio: $(((t-t0)*10)) ms"
for k in ${*:-$V}; do
    echo $k > $Q; [ "$(cat $Q)" = "$k" ] || { echo "não consegui mudar o bloco para $k KB"; exit 1; }; i=1
    while [ $i -le $N ]; do
        am force-stop $P; sleep 1; sync
        $T/solta $(find $A /data/data/$P /data/user_de/0/$P -type f 2>/dev/null) >/dev/null
        x=; [ -n "$(pidof $P)" ] && x=" (reaberto por outro app antes da medida)"
        le; t0=$t s0=$s f0=$f o0=$o
        content query --uri content://$V0 >/dev/null 2>&1
        le; ta=$(((t-t0)*10)) sa=$(((s-s0)/2048)) oa=$((o-o0)) fa=$((f-f0))
        sleep 3; le; p=$(pidof $P | cut -d' ' -f1); set -- $(cat /proc/$p/stat 2>/dev/null)
        echo "bloco $k KB: abriu em $ta ms, leu $sa MB em $oa leituras, $fa faltas | com mais 3 s: $(((s-s0)/2048)) MB, CPU $(( (${14:-0}+${15:-0})*10/3 )) ms, RAM $(( ${24:-0}*4/1024 )) MB$x"
        i=$((i+1))
    done
done
