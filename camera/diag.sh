#!/bin/bash
# colhe o estado da câmera depois de ligar com o kernel novo: diag.sh <ip:porta ou serial> ; tudo só leitura
D=${1:?indique o ip:porta ou o serial do adb}
P=$(timeout 10 adb -s "$D" shell getprop ro.board.platform 2>/dev/null | tr -d '\r')
[ "$P" = msm8916 ] || { echo "$D não é o On7 (plataforma: ${P:-sem resposta}); nada foi executado"; exit 1; }
O=$(cd "$(dirname "$0")" && pwd)/log/$(date +%H%M%S); mkdir -p $O
s() { timeout 25 adb -s $D shell "su -c '$1'" 2>&1 | tr -d '\r'; }
s "uname -a; cat /proc/uptime; getprop sys.boot_completed; getprop init.svc.media; getprop init.svc.qcamerasvr; pidof mm-qcamera-daemon mediaserver" | tee $O/estado.txt
s "ls -la /dev/media* /dev/video* /dev/v4l-subdev* /dev/jpeg*" | tee $O/nos.txt
s "for i in /sys/class/video4linux/*; do echo \$(basename \$i) \$(cat \$i/name); done" | tee $O/nomes.txt
s "dmesg" > $O/dmesg.txt; wc -l $O/dmesg.txt
grep -iE 'cam_compat|msm_cam|cam_dummy|msm_sensor|sensor_sub|probe succ|csiphy|csid|ispif|vfe|isp|cpp|jpeg|eeprom|actuator|s5k|cci|WARNING|BUG|Oops|Unable to handle' $O/dmesg.txt | tail -90
s "dumpsys media.camera" > $O/dumpsys.txt; head -40 $O/dumpsys.txt; echo "salvo em $O"
