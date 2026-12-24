#!/system/bin/sh
# Reproduz o defeito da câmera que não abre e confere se a biblioteca o conserta.
# Deixe prova e camera.msm8916.so nesta pasta e rode com: su -mm -c "sh /caminho/defeito.sh"
T=$(cd "$(dirname "$0")" && pwd); chmod 755 $T/prova
for v in /sys/class/video4linux/v4l-subdev*; do [ "$(cat $v/name)" = s5k3l2xx ] && N=/dev/$(basename $v); done
[ -n "$N" ] || { echo "não achei o sensor traseiro"; exit 1; }
trap '[ -e $N.guardado ] && mv $N.guardado $N' EXIT INT TERM
# o serviço desiste do sensor se o arquivo dele não aparecer em 500 ms
stop qcamerasvr; sleep 1; mv $N $N.guardado; start qcamerasvr; sleep 3; mv $N.guardado $N
( exec 3<>/dev/video2 ) 2>/dev/null && echo "a traseira abre: não reproduziu" || echo "a traseira é recusada: defeito reproduzido"
setprop debug.on7.camera ""; chown 1000:1006 /sys/class/camera/flash/rear_flash
timeout 60 runcon u:r:mediaserver:s0 $T/prova $T/camera.msm8916.so
echo "consertos: $(getprop debug.on7.camera)"
