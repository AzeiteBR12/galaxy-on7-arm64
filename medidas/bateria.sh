# Mede a resistência interna da bateria do On7, fora da tomada. No computador, com o endereço do adb em ON7:
#   adb -s $ON7 shell 'su -mm -c "setsid /system/bin/sh"' < medidas/bateria.sh
#   tire o celular da tomada, sem mexer nele, e espere a notificação (cerca de 1 minuto)
#   adb -s $ON7 shell "su -c 'cat /dev/on7-bateria.txt'" > bateria.txt; python3 medidas/bateria-resume.py bateria.txt
# Espera até 20 min o celular sair do carregador e ocupa o processador por uns 45 s. O resultado fica na RAM.
# Para sozinho se a tensão cair abaixo de 3,5 V, e nem começa com menos de 62% de carga.
p() {
F=/sys/class/power_supply/sm5703-fuelgauge; B=/sys/class/power_supply/battery; O=/dev/on7-bateria.txt; PIDS=; echo "# esperando sair da tomada, nível $(cat $B/capacity)" > $O
avisa() { su 2000 -c "cmd notification post -S bigtext -t \"Teste da bateria\" on7-bateria \"$1\"" >/dev/null 2>&1; }
carga() { k=0; while [ $k -lt $1 ]; do nice -n 19 /system/bin/sh -c 'while [ $SECONDS -lt 25 ]; do :; done' & PIDS="$PIDS $!"; k=$((k+1)); done; }
solta() { [ -n "$PIDS" ] && kill -9 $PIDS 2>/dev/null; PIDS=; }
amostra() { read u r < /proc/uptime; fim=$((${u%.*}+$1)); while read u r < /proc/uptime; [ ${u%.*} -lt $fim ]; do read v < $F/voltage_now; read i < $F/current_now; read iv < $B/batt_inbat_voltage; read o < $B/batt_vfocv; read ib < $B/current_now; echo "$u $2 $v $i $iv $o $ib" >> $O; [ $iv -lt 3500 ] && { solta; echo "# PAREI em $iv mV" >> $O; return 1; }; sleep 0.2; done; }
trap solta EXIT HUP TERM
k=0; until [ "$(cat $B/status)" = Discharging ]; do sleep 1; k=$((k+1)); [ $k -gt 1200 ] && { echo "# fim: não saiu da tomada em 20 min" >> $O; return; }; done
echo "# fora da tomada às $(date +%T), nível $(cat $B/capacity) temp $(cat $B/temp)" >> $O
[ $(cat $B/capacity) -ge 62 ] || { echo "# fim: nível baixo demais para testar com segurança" >> $O; avisa "A carga está baixa demais para o teste. Pode ligar na tomada."; return; }
sync; sleep 8
amostra 8 livre && carga 2 && amostra 8 dois && carga 2 && amostra 9 quatro && solta && amostra 8 livre2 && carga 4 && amostra 9 quatro2 && solta && amostra 6 livre3
solta; echo "# fim às $(date +%T), nível $(cat $B/capacity) temp $(cat $B/temp)" >> $O; avisa "Pronto! Pode ligar o celular na tomada de novo."
}
p </dev/null >/dev/null 2>&1 &
