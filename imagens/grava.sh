#!/system/bin/sh
# uso: grava.sh <arquivo> <particao> <sha256>
F=$1; R=/dev/block/bootdevice/by-name/$2
[ "$(sha256sum $F | cut -d' ' -f1)" = "$3" ] || { echo "arquivo errado, nada gravado"; exit 1; }
N=$(stat -c %s $F)
[ $N -le $(blockdev --getsize64 $R) ] || { echo "nao cabe, nada gravado"; exit 1; }
dd if=$F of=$R bs=65536 2>/dev/null || { echo "FALHA GRAVANDO $2"; exit 1; }
sync; echo 3 > /proc/sys/vm/drop_caches
[ "$(head -c $N $R | sha256sum | cut -d' ' -f1)" = "$3" ] && echo "$2 gravado e conferido" || echo "LEITURA DE $2 NAO CONFERE"
