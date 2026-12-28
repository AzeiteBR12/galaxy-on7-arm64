#!/system/bin/sh
# Vigia do armazenamento (eMMC) do On7: avisa por notificação se a saúde do chip piorar.
# Roda sozinho ao ligar (confere os erros a cada hora e o chip uma vez por dia).
# Conferir na hora: su -c "sh /data/adb/service.d/on7-saude.sh agora"
# Desfazer: apagar este arquivo e a pasta /data/adb/on7-saude
# o Magisk roda este arquivo com o busybox, cujo tune2fs não mostra os erros: troca para o shell do Android
[ -z "$KSH_VERSION" ] && exec /system/bin/sh "$0" "$@"
P=${P:-/data/adb/on7-saude}
CSD=${CSD:-/sys/kernel/debug/mmc0/mmc0:0001/ext_csd}
MONTADOS=${MONTADOS:-/proc/mounts}
BLOCOS=${BLOCOS:-/dev/block/bootdevice/by-name}
USO=${USO:-/sys/block/mmcblk0/stat}
ERRO_IO='end_request: .*error, dev mmcblk0|Buffer I/O error on device mmcblk0|mmcblk0: (error|unknown error|r/w command failed|(cmd|data) error)|EXT4-fs error'

avisa() {  # título, texto, assunto (o mesmo assunto substitui o aviso anterior)
    # o Android só aceita notificação vinda do usuário shell (2000), não do root
    envio=$(su 2000 -c "cmd notification post -S bigtext -t \"$1\" on7-saude-$3 \"$2\"" 2>&1)
    case $envio in *posting*) envio=enviado;; *) envio="NÃO ENVIADO: $envio";; esac
    echo "$(date '+%F %T') [$envio] $1: $2" >> $P/avisos.txt
}
# reserva: 1 normal, 2 atenção, 3 urgente, 0 não consegui ler. erros fica vazio se alguma partição não pôde ser lida:
# contar como zero faria os erros antigos parecerem novos na leitura seguinte.
le_chip() {
    h=$(cat $CSD 2>/dev/null); reserva=0
    [ ${#h} -ge 1024 ] && reserva=$((0x${h:534:2}))
    erros=0; lidas=0
    for n in persist system cache userdata; do
        t=$(tune2fs -l $BLOCOS/$n 2>/dev/null)
        case $t in *"Filesystem UUID"*) lidas=$((lidas + 1));; esac
        e=$(echo "$t" | sed -n 's/^FS Error count: *//p')
        erros=$((erros + ${e:-0}))
    done
    [ $lidas = 4 ] || erros=
}
confere_dia() {
    le_chip
    antes_erros=$erros  # na primeira vez, os erros antigos são só o ponto de partida
    [ -f $P/estado ] && . $P/estado
    case $reserva in
    1) ;;
    2) avisa "Armazenamento em ATENÇÃO" "O chip já usou mais de 80% dos blocos de reserva. Copie hoje suas fotos e o backup das suas conversas para fora do celular." reserva;;
    3) avisa "Armazenamento no FIM" "O chip está quase sem blocos de reserva e pode parar a qualquer momento. Copie tudo agora." reserva;;
    *) avisa "Vigia do armazenamento sem leitura" "Não consegui ler a saúde do chip. O aviso automático não está funcionando." leitura;;
    esac
    if [ -n "$erros" ]; then
        [ $erros -gt ${antes_erros:-$erros} ] && avisa "Novos erros no armazenamento" "O celular registrou $((erros - antes_erros)) erro(s) novo(s) no sistema de arquivos. Copie seus arquivos importantes hoje." erros
        [ "$erros" != "$antes_erros" ] || [ ! -f $P/estado ] && echo "antes_erros=$erros" > $P/estado
    fi
    set -- $(cat $USO)
    echo "$(date '+%F %T');$reserva;${erros:-?};$(($7 / 2048));$(cut -d. -f1 /proc/uptime)" >> $P/historico.csv
}
confere_hora() {
    l=$(dmesg | grep -E "$ERRO_IO" | tail -1)
    if [ -n "$l" ] && [ "$l" != "$ultimo" ]; then
        ultimo=$l
        avisa "Erro ao ler ou gravar no armazenamento" "O chip falhou em uma operação. Se isso se repetir, ele está no fim. Copie seus arquivos importantes hoje." io
    fi
    if grep -qE '^[^ ]+ /data [^ ]+ ro[, ]' $MONTADOS; then
        avisa "Armazenamento travado" "O celular parou de aceitar gravações: o que você salvar agora vai se perder. Copie seus arquivos antes de desligar." travado
    fi
}
[ "$1" = funcoes ] && return 0
mkdir -p $P
[ -f $P/historico.csv ] || echo "data;reserva;erros;MB gravados desde que ligou;segundos ligado" > $P/historico.csv
if [ "$1" = agora ]; then
    confere_hora; confere_dia
    case $reserva in 1) r=normal;; 2) r=atenção;; 3) r=urgente;; *) r="não lida";; esac
    avisa "Vigia do armazenamento ligado" "Reserva do chip: $r. Erros antigos registrados: ${erros:-não consegui ler}. Você só verá outro aviso se algo piorar." situacao
    echo "reserva=$r erros=${erros:-não lidos}"; exit
fi
until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 10; done
sleep 180
while :; do
    confere_hora
    hoje=$(date +%F)
    [ "$hoje" != "$dia" ] && { confere_dia; dia=$hoje; }
    sleep 3600
done
