#!/system/bin/sh
# Avisa por notificação quando a tensão da bateria cai demais fora da tomada, mesmo com carga sobrando na tela.
# Com a bateria gasta, a tensão despenca em uso pesado, e o celular pode apagar ou perder gravações.
# Olha a cada 20 s, só com o celular acordado. Durante a queda não grava nada: anota quando volta para a tomada.
# Desfazer: apagar este arquivo e reiniciar.
# o Magisk usa o busybox: troca para o shell do Android
[ -z "$KSH_VERSION" ] && exec /system/bin/sh "$0" "$@"
# caminhos e tempos só mudam no teste
TENSAO=${TENSAO:-/sys/class/power_supply/sm5703-fuelgauge/voltage_now}   # em mV
B=${B:-/sys/class/power_supply/battery}; LOG=${LOG:-/data/adb/on7-saude/tensao.txt}
LIMITE=${LIMITE:-3300}; INTERVALO=${INTERVALO:-20}; PAUSA=${PAUSA:-600}
[ -r $TENSAO ] || exit 0

avisa() {  # o Android só aceita notificação vinda do usuário shell (2000), não do root
    su 2000 -c "cmd notification post -S bigtext -t \"Bateria no limite\" on7-tensao \"$1\"" >/dev/null 2>&1
}
menor=9999; ultimo=
while sleep $INTERVALO; do
    s=; read s < $B/status
    if [ "$s" != Discharging ]; then
        [ $menor -lt 9999 ] && mkdir -p ${LOG%/*} && echo "$(date '+%F %T') voltou para a tomada; menor tensão: $menor mV com $nivel%, em $hora" >> $LOG
        menor=9999; ultimo=; continue
    fi
    v=; read v < $TENSAO; case "$v" in ''|*[!0-9]*) continue;; esac
    [ $v -gt 2000 ] && [ $v -lt $LIMITE ] || continue       # abaixo de 2 V é erro de leitura
    read c < $B/capacity
    [ $v -lt $menor ] && { menor=$v; nivel=$c; hora=$(date '+%d/%m às %T'); }
    [ -n "$ultimo" ] && [ $((SECONDS-ultimo)) -lt $PAUSA ] && continue
    ultimo=$SECONDS; x=$((v/10))
    avisa "A tensão caiu para ${x%??},${x#?} V, com $c% na tela. Ligue o celular na tomada: nessa faixa ele pode apagar ou perder gravações."
done
