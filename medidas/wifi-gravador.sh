#!/system/bin/sh
# Roda no celular, como root: wifi-gravador.sh <minutos>
# A cada 2 s anota em sinal.log: hora, sinal, ligado, rede em uso, resposta do roteador em ms (x = sem resposta), bateria e mV.
# Em motivos.log ficam os avisos do Android sobre as quedas. Esse arquivo tem o nome da sua rede: não o publique.
O=/data/local/tmp/on7-wifi; mkdir -p $O; rm -f $O/*.log $O/fim
R=$(ip route show table 0 2>/dev/null | grep -m1 'default via .* dev wlan0' | grep -oE 'via [0-9.]+' | cut -d' ' -f2); [ -n "$R" ] || { echo "conecte o Wi-Fi antes"; exit 1; }
# só estes assuntos entram no registro; o resto continua silenciado como estava
A="WifiClientModeImpl WifiConnectivityManager WifiScoreReport WifiNetworkSelector ConnectivityService IpReachabilityMonitor IpClient.wlan0 wpa_supplicant SupplicantStaIfaceHal"
F=; for t in $A; do setprop log.tag.$t V; F="$F $t:V"; done
logcat -c; logcat -v time -s $F > $O/motivos.log & L=$!
echo "on7wifi $((${1:-20}*60+60))000000000" > /sys/power/wake_lock     # mede mesmo com a tela apagada; se solta sozinho
trap 'kill $L; for t in $A; do setprop log.tag.$t ""; done; echo on7wifi > /sys/power/wake_unlock; touch $O/fim' EXIT
P=/sys/class/power_supply/battery; f=$(( $(cut -d. -f1 /proc/uptime) + ${1:-20}*60 ))
while [ $(cut -d. -f1 /proc/uptime) -lt $f ]; do
    s=$(grep wlan0 /proc/net/wireless 2>/dev/null | tr -s ' ' | cut -d' ' -f5 | tr -d .)
    [ -z "$s" ] && s=$(dumpsys wifi | grep -m1 '^mWifiInfo' | grep -oE 'RSSI: -?[0-9]+' | cut -d' ' -f2)
    r=$(ping -c1 -W1 -I wlan0 $R 2>/dev/null | grep -oE 'time=[0-9.]+' | cut -d= -f2)
    echo "$(date +%T) $s $(cat /sys/class/net/wlan0/carrier 2>/dev/null || echo 0) $(ip route get 1.1.1.1 2>/dev/null | grep -oE 'dev [a-z0-9]+' | head -1 | cut -d' ' -f2) ${r:-x} $(cat $P/capacity) $(($(cat $P/voltage_now)/1000))" >> $O/sinal.log
    sleep 1
done
