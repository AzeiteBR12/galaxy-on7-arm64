# Testa o grava.sh no celular, em partições de mentira na RAM: não toca em nenhuma partição de verdade.
# No computador, com o endereço do adb em ON7:
#   adb -s $ON7 push imagens/grava.sh /data/local/tmp/on7-grava.sh
#   adb -s $ON7 shell 'su -c /system/bin/sh' < imagens/testes/grava.sh
p() {
G=/data/local/tmp/on7-grava.sh; [ -f $G ] || { echo "falta $G"; return; }
T=/dev/on7-teste-grava; rm -rf $T; mkdir -p "$T/pasta com espaço" $T/part $T/bin; I="$T/pasta com espaço"; export LUGAR=$T/part
aleat() { dd if=/dev/urandom bs=1024 count=$1 2>/dev/null; }
for n in boot recovery; do aleat 1024 > $T/$n.disco; d=$(losetup -s -f $T/$n.disco) && [ -b "$d" ] && ln -s $d $T/part/$n || { echo "não criei a partição de mentira"; return; }; done
[ $(ls -l $T/part | grep -c '/dev/block/loop') = 2 ] || { echo "as partições de mentira não são de mentira"; return; }
{ printf 'ANDROID!'; aleat 700; } > "$I/boa.img"; { aleat 512; printf 'ANDROID!'; aleat 100; } > "$I/lk2nd.img"; aleat 300 > "$I/outra.img"; { printf 'ANDROID!'; aleat 1100; } > "$I/grande.img"
( cd "$I" && sha256sum boa.img lk2nd.img outra.img grande.img > SHA256SUMS && head -c 200000 boa.img > cortada && cp boa.img inteira.img )
sha() { sha256sum < "$1" | cut -d' ' -f1; }; antes=$(sha $T/boot.disco); antesr=$(sha $T/recovery.disco); erros=0
certo() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "ERRO $1 ($2 | $3)"; erros=$((erros+1)); fi; }
roda() { s=$(sh $G "$@" 2>&1); r=$?; }
recusa() { t=$1; q=$2; shift 2; roda "$@"; case $s in *"$q"*) q=;; esac; certo "$t" "$r$q $(sha $T/boot.disco)" "1 $antes"; }
recusa "sem nada" "uso:"
recusa "outra partição (aboot)" "só gravo em boot ou recovery" "$I/boa.img" aboot
recusa "partição com caminho" "só gravo em boot ou recovery" "$I/boa.img" ../boot
recusa "imagem que não existe, sem a soma" "não achei a imagem" "$I/nada.img" boot
recusa "imagem que não está na lista" "falta a soma" "$I/inteira.img" boot
recusa "soma cortada" "foi cortada" "$I/boa.img" boot 0123abcd
recusa "soma com outra coisa" "só pode ter números" "$I/boa.img" boot "$(sha "$I/boa.img" | tr a-f A-F)"
mv "$I/boa.img" $T/guardada; mv "$I/cortada" "$I/boa.img"; recusa "download cortado" "cortado ou corrompido" "$I/boa.img" boot; mv $T/guardada "$I/boa.img"
recusa "arquivo que não é imagem de boot" "não é uma imagem de boot" "$I/outra.img" boot
recusa "imagem maior que a partição" "não cabe" "$I/grande.img" boot
certo "nenhuma sobra nas recusas" "$(ls "$I" | grep -c copia-)" 0
roda "$I/boa.img" boot; certo "grava com a lista de somas" "$r $(head -c $(stat -c %s "$I/boa.img") $T/part/boot | sha256sum | cut -d' ' -f1)" "0 $(sha "$I/boa.img")"
certo "guardou o que havia antes" "$(sha "$I"/copia-boot-*.img)" $antes
roda "$I/boa.img" boot; certo "de novo: já está lá, e não grava" "$r $(echo "$s" | grep -c 'já está em boot') $(ls "$I" | grep -c copia-)" "0 1 1"
roda "$I/lk2nd.img" recovery "$(sha "$I/lk2nd.img")"; certo "imagem com lk2nd e soma no comando" "$r $(ls "$I" | grep -c copia-recovery)" "0 1"
certo "a outra partição ficou como estava" "$(sha $T/boot.disco | cut -c1-9)" "$(sha $T/part/boot | cut -c1-9)"; rm -f "$I"/copia-*
# gravação que estraga um pedaço: um dd de mentira erra só na primeira vez que grava na partição
printf '#!/system/bin/sh\n/system/bin/dd "$@"; r=$?\ncase "$*" in *"of=%s/part/"*) [ -e %s/errou ] || { : > %s/errou; echo estrago | /system/bin/dd of=%s/part/boot bs=1 seek=5000 conv=notrunc; };; esac\nexit $r\n' $T $T $T $T > $T/bin/dd; chmod 755 $T/bin/dd
antes=$(sha $T/part/boot); V=$PATH; export PATH=$T/bin:$PATH; roda "$I/lk2nd.img" boot; certo "gravação estragada: avisa, falha e devolve a cópia" "$r $(echo "$s" | grep -c 'voltou a ser o que era') $(sha $T/part/boot)" "1 1 $antes"
# chip que parou de aceitar gravação
export PATH=$V; rm -f "$I"/copia-*; blockdev --setro $(readlink $T/part/boot); roda "$I/lk2nd.img" boot; blockdev --setrw $(readlink $T/part/boot); certo "partição que não aceita gravação" "$r $(sha $T/part/boot)" "1 $antes"
for n in boot recovery; do losetup -d $(readlink $T/part/$n); done; rm -rf $T $G; echo "--- fim: $erros erro(s)"
}
p < /dev/null
