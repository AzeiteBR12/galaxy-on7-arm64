#!/system/bin/sh
# Imita a partida do celular com uma peça da câmera atrasada, no mediaserver de verdade, e mostra se o Android acaba vendo o flash.
# Não abre app nem acende a luz; o som para por alguns segundos. Uso: su -mm -c "sh /caminho/partida.sh <biblioteca> <peça|nada|sempre:peça> ..."
# "sempre:" deixa a peça escondida o tempo todo: tem que desistir, e não reiniciar sem parar
L=$1; shift; H=/system/vendor/lib/hw/camera.msm8916.so; N=; M=
[ "$(dumpsys media.camera | grep -A1 'Active Camera Clients' | tail -1)" = "[]" ] || { echo "a câmera está em uso: não mexo"; exit 1; }
fim() { [ -n "$N" ] && [ -e "$N.guardado" ] && mv "$N.guardado" "$N"; [ -n "$M" ] && umount -l $H; }; trap fim EXIT INT TERM
if [ "$(sha256sum < $L)" != "$(sha256sum < $H)" ]; then chown 0:0 $L; chmod 644 $L; chcon u:object_r:vendor_file:s0 $L; mount --bind $L $H && M=1; fi
for nome in "$@"; do
    fica=; case $nome in sempre:*) fica=1; nome=${nome#sempre:};; esac; N=; for v in /sys/class/video4linux/*; do [ "$(cat $v/name)" = "$nome" ] && N=/dev/${v##*/}; done
    stop qcamerasvr; sleep 1; setprop debug.on7.camera ""; setprop debug.on7.cega ""; [ -n "$N" ] && mv $N $N.guardado
    start qcamerasvr; sleep 2; [ -n "$N" ] && [ -z "$fica" ] && mv $N.guardado $N
    a=$(pidof mediaserver); setprop ctl.restart media; t=0; igual=0; p=; troca=0
    while [ $t -lt 50 ] && [ $igual -lt 13 ]; do sleep 0.5; t=$((t+1)); q=$(pidof mediaserver); if [ -n "$q" ] && [ "$q" = "$p" ] && [ "$q" != "$a" ]; then service check media.camera | grep -q ': found' || continue; igual=$((igual+1)); else [ -n "$q" ] && [ "$q" != "$a" ] && troca=$((troca+1)); igual=0; fi; p=$q; done
    echo "${fica:+SEMPRE escondida, }$nome: $(dumpsys media.camera | grep -c 'Has a flash unit: true') câmera(s) com flash; mediaserver iniciado $troca vez(es) em $((t/2)) s; consertos [$(getprop debug.on7.camera)] cega [$(getprop debug.on7.cega)]"
    [ -n "$fica" ] && mv $N.guardado $N
done
