#!/system/bin/sh
# Mantém na RAM uma pasta que um app regrava sem parar, para poupar o armazenamento.
# Caso medido: um app de música regravava a fila inteira (~1,7 MB) a cada 3 s, ou 2 GB por hora.
# MODELO: indique em FILA a pasta do app. Use só para dados que podem voltar 30 minutos no tempo.
# Copia para o chip o que mudou a cada 30 minutos e quando o celular é desligado normalmente.
# Desfazer: apagar este arquivo e reiniciar (a última cópia fica na pasta normal do app).
# o Magisk usa o busybox: troca para o shell do Android
[ -z "$KSH_VERSION" ] && exec /system/bin/sh "$0" "$@"
FILA=${FILA:-/data/data/com.exemplo.musica/files/fila}
case $FILA in */com.exemplo.*) echo "indique a pasta do app em FILA"; exit 1;; esac
B=${B:-/data/adb/on7-pasta-ram}; RAM=$B/ram; CHIP=$B/chip; LOG=$B/registro.txt
diz() { echo "$(date '+%F %T') $*" >> $LOG; }
desiste() { diz "ERRO: $*; a fila continua no chip"; umount $CHIP 2>/dev/null; umount $RAM 2>/dev/null; exit 1; }

guarda() {  # copia para o chip só o que mudou; grava ao lado e troca de nome, para nunca deixar pela metade
    n=0
    for f in $(cd $RAM && find . -type f ! -name '*.tmp' ! -name '*.on7'); do
        [ -f "$CHIP/$f" ] && cmp -s "$RAM/$f" "$CHIP/$f" && continue
        mkdir -p "$(dirname "$CHIP/$f")"
        cp -p "$RAM/$f" "$CHIP/$f.on7" 2>/dev/null && chcon "$C" "$CHIP/$f.on7" && mv "$CHIP/$f.on7" "$CHIP/$f" && n=$((n+1)) || { rm -f "$CHIP/$f.on7"; diz "não consegui guardar $f"; }
    done
    sync
}

mkdir -p $RAM $CHIP; [ $(stat -c %s $LOG 2>/dev/null || echo 0) -gt 65536 ] && rm -f $LOG
[ -d "$FILA" ] || { diz "pasta da fila não existe, nada a fazer"; exit 0; }
grep -q " $FILA " /proc/mounts && { diz "já estava na RAM"; exit 0; }
D=$(stat -c %u:%g "$FILA"); M=$(stat -c %a "$FILA"); C=$(ls -dZ "$FILA" | cut -d' ' -f1)
mount -t tmpfs -o size=24m,mode=0$M,uid=${D%:*},gid=${D#*:} tmpfs $RAM || desiste "não criei a área na RAM"
cp -a "$FILA/." $RAM/ || desiste "não copiei a fila para a RAM"
rm -f $(find $RAM -name '*.on7'); chcon -R "$C" $RAM; chown $D $RAM
mount -o bind "$FILA" $CHIP || desiste "não alcancei a pasta do chip"
# sem isto, a RAM posta sobre a pasta cobriria também o acesso ao chip
/data/adb/magisk/busybox mount --make-private $CHIP || desiste "não isolei o acesso ao chip"
mount -o bind $RAM "$FILA" || desiste "não pus a RAM no lugar da pasta"
[ $(stat -c %d $CHIP) != $(stat -c %d $RAM) ] || { umount "$FILA"; desiste "o acesso ao chip ficou coberto pela RAM"; }
[ $(stat -c %d "$FILA") = $(stat -c %d $RAM) ] || desiste "a pasta do app não está na RAM"
diz "fila na RAM ($(du -sk $RAM | cut -f1) KB)"

# desligamento normal: o Android avisa por esta propriedade antes de fechar tudo
( resetprop -w ${AVISO:-sys.shutdown.requested} "" >/dev/null 2>&1; guarda; diz "desligando: $n arquivo(s) guardado(s)" ) &
while sleep ${INTERVALO:-1800}; do guarda; [ $n -gt 0 ] && diz "$n arquivo(s) guardado(s)"; done
