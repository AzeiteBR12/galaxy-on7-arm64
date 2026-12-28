#!/system/bin/sh
# Instala ou atualiza o módulo e o põe no ar sem reiniciar o celular. O Wi-Fi desliga e liga uma vez;
# se ele não voltar com o limite novo, o instalador desfaz a troca e deixa o módulo desligado.
# Deixe na mesma pasta: radiocmd, module.prop, service.sh e uninstall.sh. Rode com: su -mm -c "sh /caminho/instala.sh"
T=$(cd "$(dirname "$0")" && pwd)
M=/data/adb/modules/on7_wifi
A=/system/etc/firmware/wlan/prima/WCNSS_qcom_cfg.ini    # arquivo que o driver lê
N=$M$A                                                  # cópia com o limite novo
LIMITE=90
morre() { echo "ERRO: $*"; exit 1; }
ligado() { [ "$(cat /sys/class/net/wlan0/carrier 2>/dev/null)" = 1 ]; }
# O driver relê o arquivo sempre que o Wi-Fi é ligado. Com a tela apagada o Android não procura redes, por isso ela é acesa.
religa() {
    svc wifi disable; for i in $(seq 15); do sleep 1; ligado || break; done; sleep 2
    input keyevent KEYCODE_WAKEUP
    svc wifi enable; for i in $(seq 20); do sleep 2; ligado && return 0; done; return 1
}

# o que dá para conferir vem antes de soltar o resto: o erro aparece na hora, e não 1 minuto depois num arquivo
[ "$(id -u)" = 0 ] || morre "rode como root (su)"
case "$(getprop ro.product.device)" in o7*) ;; *) morre "este módulo é só para o Galaxy On7 (o7prolte)";; esac
[ "$(readlink /proc/self/ns/mnt)" = "$(readlink /proc/1/ns/mnt)" ] || morre "rode com su -mm"
for f in radiocmd module.prop service.sh uninstall.sh; do [ -s "$T/$f" ] || morre "falta $f em $T"; done
[ "$(head -c 4 "$T/radiocmd" | od -An -tx1 | tr -d ' ')" = 7f454c46 ] || morre "o radiocmd está corrompido: baixe de novo"
[ "$(grep -cE '^gNeighbor(Lookup|Reassoc)Threshold=[0-9]+$' $A)" = 2 ] || morre "o arquivo do rádio desta ROM não é o esperado"
ligado || morre "ligue o Wi-Fi e conecte a uma rede antes"

# quem chama pode estar conectado por este mesmo Wi-Fi: o resto corre solto e deixa o resultado num arquivo
if [ "$1" != solto ]; then
    setsid sh "$T/instala.sh" solto > "$T/resultado.txt" 2>&1 < /dev/null &
    echo "O Wi-Fi vai desligar e ligar uma vez. Em 1 minuto, leia $T/resultado.txt"
    exit
fi

mkdir -p ${N%/*} && touch $M/disable || morre "não criei $M"    # só vale nos reinícios depois de dar certo aqui
sed -e "s/^gNeighborLookupThreshold=.*/gNeighborLookupThreshold=$LIMITE/" \
    -e "s/^gNeighborReassocThreshold=.*/gNeighborReassocThreshold=$((LIMITE + 5))/" $A > $N.novo
[ "$(wc -l < $N.novo)" = "$(wc -l < $A)" ] && grep -q "^gNeighborLookupThreshold=$LIMITE\$" $N.novo || morre "não preparei o arquivo do rádio"
umount -l $A 2>/dev/null; mv $N.novo $N
for f in radiocmd module.prop service.sh uninstall.sh; do cp "$T/$f" $M/$f.novo && mv $M/$f.novo $M/$f || morre "não gravei $f"; done
chown -R 0:0 $M; chmod -R 755 $M; chmod 644 $N $M/module.prop; chcon -R u:object_r:system_file:s0 $M/system; sync

$M/radiocmd "SETROAMTRIGGER -76" > /dev/null            # para a conferência valer: o limite novo só pode vir do arquivo
voltou=não; lido=
mount -o bind $N $A && cmp -s $N $A && { religa && voltou=sim; lido=$($M/radiocmd GETROAMTRIGGER); }
if [ $voltou = sim ] && [ "$lido" = "GETROAMTRIGGER -$LIMITE" ]; then
    rm -f $M/disable; sync; sh $M/service.sh
    echo "Pronto: módulo instalado e no ar. O rádio só procura outros roteadores abaixo de -$LIMITE dBm."
else
    umount -l $A; religa
    morre "desfiz a troca e deixei o módulo desligado (reconectou: $voltou; limite lido: ${lido:-nenhum})"
fi
