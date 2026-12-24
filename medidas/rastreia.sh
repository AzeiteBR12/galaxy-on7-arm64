#!/bin/bash
# mostra quais arquivos cada programa grava no chip durante N segundos (padrão 40); desliga o rastreio ao sair
D=${ON7:?indique em ON7 o ip:porta ou o serial do adb}; N=${1:-40}; O=$PWD/rastro-$(date +%H%M%S); T=/sys/kernel/debug/tracing
[ "$(timeout 10 adb -s $D shell getprop ro.board.platform | tr -d '\r')" = msm8916 ] || { echo "o On7 não está no adb"; exit 1; }
su_() { timeout 25 adb -s $D shell "su -c '$1'" 2>&1 | tr -d '\r'; }
limpa() { su_ "for e in ext4/ext4_da_write_end ext4/ext4_write_end ext4/ext4_sync_file_enter; do echo 0 > $T/events/\$e/enable; done; echo > $T/trace"; }
trap limpa EXIT; trap 'exit 1' INT TERM
su_ "for e in ext4/ext4_da_write_end ext4/ext4_write_end ext4/ext4_sync_file_enter; do echo 1 > $T/events/\$e/enable || echo sem \$e; done; echo 1 > $T/tracing_on; cat /proc/uptime /sys/block/mmcblk0/stat; grep pgpgout /proc/vmstat" > $O.antes; cat $O.antes | grep sem
timeout $N adb -s $D shell "su -c 'cat $T/trace_pipe'" 2>/dev/null | tr -d '\r' > $O.txt
su_ "cat /proc/uptime /sys/block/mmcblk0/stat; grep pgpgout /proc/vmstat" > $O.depois
wc -l < $O.txt; echo "$O"
