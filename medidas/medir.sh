#!/bin/bash
# mede o uso do armazenamento entre dois momentos
# campos do vmstat, na ordem do arquivo: 15 pgpgout, 16 pswpin, 17 pswpout, 18 pgmajfault
# medir.sh marca <nome>  -> guarda o ponto de partida ; medir.sh le <nome> -> mostra o que mudou desde a marca
D=${ON7:?indique em ON7 o ip:porta ou o serial do adb}
[ "$(timeout 10 adb -s $D shell getprop ro.board.platform | tr -d '\r')" = msm8916 ] || { echo "o On7 não está no adb"; exit 1; }
f() { timeout 20 adb -s $D shell 'cat /proc/sys/kernel/random/boot_id; cut -d" " -f1 /proc/uptime; grep -m1 "^cpu " /proc/stat | cut -d" " -f7; cat /sys/block/mmcblk0/stat; grep -E "^(pgmajfault|pgpgout|pswpin|pswpout) " /proc/vmstat | cut -d" " -f2; cat /sys/block/mmcblk0/queue/read_ahead_kb; cat /sys/block/mmcblk0/mmcblk0p27/stat' | tr -d '\r' | tr -s ' \n' ' '; echo; }
uso() { echo "uso: medir.sh marca|le <nome>"; exit 1; }; [ -n "$2" ] || uso; M=marca-$2.txt
pega() { x=$(f); [ $(wc -w <<< "$x") -ge ${1:-28} ] || { echo "o On7 respondeu pela metade; tente de novo" >&2; exit 1; }; }      # guarda em x
case $1 in
marca) pega; echo "$x" | tee "$M";;
le) [ -s "$M" ] || { echo "não achei $M em $PWD: rode antes, nesta pasta, medir.sh marca $2"; exit 1; }
	pega $(wc -w < "$M"); paste -d' ' "$M" <(echo "$x") | awk '{n=NF/2; if($1!=$(1+n)){print "o celular reiniciou depois da marca: marque de novo"; exit}
 h=($(2+n)-$2)/3600; r=$(4+n)-$4; s=$(6+n)-$6; w=$(10+n)-$10; ar=(r>0)?s/2/r:0; sec=h*3600
 printf "%.2f h com %s KB | leu %.1f GB/h (%.0f leituras/s, média %.0f KB) | gravou %.2f GB/h | faltas de página %.0f mil/h | espera por disco %.1f%% | swap: %.0f trazidas/s\n",h,$(19+n),s/2097152/h,r/sec,ar,w/2097152/h,($(18+n)-$18)/h/1000,($(3+n)-$3)/sec/4,($(16+n)-$16)/sec}';;
*) uso;;
esac
