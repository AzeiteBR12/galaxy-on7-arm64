#!/system/bin/sh
# Mantém na RAM uma pasta que um app regrava sem parar, para poupar o armazenamento.
# Caso medido: um app de música regravava a fila inteira (~1,7 MB) a cada 3 s, ou 2 GB por hora.
# MODELO: indique em FILA a pasta do app. Use só para dados que podem voltar 30 minutos no tempo.
# Copia para o chip o que mudou a cada 30 minutos e quando o celular é desligado ou reiniciado.
# No fim do desligamento, também pede ao kernel que feche o armazenamento, como o on7-fecha.sh; use só um dos dois.
# Desfazer: apagar este arquivo e reiniciar (a última cópia fica na pasta normal do app).
# o Magisk usa o busybox: troca para o shell do Android
[ -z "$KSH_VERSION" ] && exec /system/bin/sh "$0" "$@"
FILA=${FILA:-/data/data/com.exemplo.musica/files/fila}
case $FILA in */com.exemplo.*) echo "indique a pasta do app em FILA"; exit 1;; esac
B=${B:-/data/adb/on7-pasta-ram}; RAM=$B/ram; CHIP=$B/chip; LOG=$B/registro.txt
# estes três só mudam no teste
PEDIDO=${PEDIDO:-sys.shutdown.requested}; FINAL=${FINAL:-sys.powerctl}; KERNEL=${KERNEL:-/proc/sysrq-trigger}
diz() { echo "$(date '+%F %T') $*" >> $LOG; }
desiste() { diz "ERRO: $*; a fila continua no chip"; umount $CHIP 2>/dev/null; umount $RAM 2>/dev/null; return 1; }

prepara() {  # põe a fila na RAM; se algo falhar, o app continua usando o chip
    [ -d "$FILA" ] || { diz "pasta da fila não existe"; return 1; }
    D=$(stat -c %u:%g "$FILA"); M=$(stat -c %a "$FILA"); C=$(ls -dZ "$FILA" | cut -d' ' -f1)
    mount -t tmpfs -o size=24m,mode=0$M,uid=${D%:*},gid=${D#*:} tmpfs $RAM || desiste "não criei a área na RAM" || return 1
    cp -a "$FILA/." $RAM/ || desiste "não copiei a fila para a RAM" || return 1
    find $RAM -name '*.on7' -exec rm -f {} +; chcon -R "$C" $RAM; chown $D $RAM
    mount -o bind "$FILA" $CHIP || desiste "não alcancei a pasta do chip" || return 1
    # sem isto, a RAM posta sobre a pasta cobriria também o acesso ao chip
    /data/adb/magisk/busybox mount --make-private $CHIP || desiste "não isolei o acesso ao chip" || return 1
    mount -o bind $RAM "$FILA" || desiste "não pus a RAM no lugar da pasta" || return 1
    [ $(stat -c %d $CHIP) != $(stat -c %d $RAM) ] || { umount "$FILA"; desiste "o acesso ao chip ficou coberto pela RAM"; } || return 1
    [ $(stat -c %d "$FILA") = $(stat -c %d $RAM) ] || desiste "a pasta do app não está na RAM" || return 1
}

guarda() {  # copia para o chip só o que mudou; grava ao lado e troca de nome, para nunca deixar pela metade
    # um de cada vez: o relógio e os dois avisos de desligar podem coincidir
    i=0; until mkdir $B/trava 2>/dev/null || [ $((i+=1)) -gt 20 ]; do sleep 0.1; done
    n=0; L=/dev/on7-lista.$$      # a lista passa por um arquivo na RAM para aguentar nomes com espaço
    ( cd $RAM && find . -type f ! -name '*.tmp' ! -name '*.on7' ) > $L
    while read -r f; do
        [ -f "$CHIP/$f" ] && cmp -s "$RAM/$f" "$CHIP/$f" && continue
        mkdir -p "$(dirname "$CHIP/$f")"
        cp -p "$RAM/$f" "$CHIP/$f.on7" 2>/dev/null && chcon "$C" "$CHIP/$f.on7" && mv "$CHIP/$f.on7" "$CHIP/$f" && n=$((n+1)) || { rm -f "$CHIP/$f.on7"; diz "não consegui guardar $f"; }
    done < $L; rm -f $L
    rmdir $B/trava 2>/dev/null
}

# Espera um aviso de desligar. Confere o valor: sem isso, uma falha do resetprop passaria por aviso.
avisado() { resetprop -w "$1" "" >/dev/null 2>&1; [ -n "$(getprop "$1")" ]; }

# A explicação está em on7-fecha.sh. Aqui o pedido vem depois de guardar a pasta: depois dele, nada mais é gravado.
fecha() { echo u > $KERNEL; }

mkdir -p $RAM $CHIP; [ $(stat -c %s $LOG 2>/dev/null || echo 0) -gt 65536 ] && rm -f $LOG
grep -q " $FILA " /proc/mounts && { diz "já estava na RAM"; exit 0; }
rmdir $B/trava 2>/dev/null; NA_RAM=
prepara && NA_RAM=sim && diz "fila na RAM ($(du -sk $RAM | cut -f1) KB)"

# primeiro aviso: alguém mandou desligar pelo menu; o sistema ainda trabalha por alguns segundos
( avisado $PEDIDO && [ "$NA_RAM" ] && { guarda; sync; diz "desligando: $n arquivo(s) guardado(s)"; } ) &
# segundo aviso: o Android vai encerrar tudo agora; o comando reboot direto só dá este
( avisado $FINAL && { n=0; [ "$NA_RAM" ] && guarda; diz "fechando o armazenamento; antes, $n arquivo(s) guardado(s)"; fecha; } ) &
[ "$NA_RAM" ] || exit 0
while sleep ${INTERVALO:-1800}; do guarda; sync; [ $n -gt 0 ] && diz "$n arquivo(s) guardado(s)"; done
