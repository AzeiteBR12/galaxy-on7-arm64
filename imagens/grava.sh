#!/system/bin/sh
# Grava uma imagem na partição boot ou recovery do Galaxy On7 e só diz que deu certo depois de reler o chip.
# Uso, como root, no Android ou no TWRP: sh grava.sh <imagem> <boot|recovery> [soma sha256]
# Sem a soma, ela vem do SHA256SUMS publicado junto com as imagens: deixe os dois arquivos na mesma pasta.
# Antes de gravar, copia o que está na partição para a pasta da imagem. Se a gravação falhar, essa cópia volta sozinha.
morre() { echo "ERRO: $*"; exit 1; }
soma() { sha256sum < "$1" 2>/dev/null | cut -d' ' -f1; }
tamanho() { stat -c %s "$1" 2>/dev/null; }
magia() { dd if="$F" bs=1 skip=$1 count=8 2>/dev/null; }
LUGAR=${LUGAR:-/dev/block/bootdevice/by-name}      # só muda no teste
F=$1; P=$2; S=$3
[ -n "$F" ] && [ -n "$P" ] || morre "uso: sh grava.sh <imagem> <boot|recovery> [soma sha256]"
case $P in boot|recovery) ;; *) morre "só gravo em boot ou recovery, e você pediu $P. Nada foi gravado";; esac
[ "$(id -u)" = 0 ] || morre "rode como root (su)"
case "$(getprop ro.boot.bootloader)" in G600FY*) ;; *) morre "este aparelho não é o SM-G600FY. Nada foi gravado";; esac

# a imagem: tem que existir, conferir com a soma publicada e ser mesmo uma imagem de boot
[ -s "$F" ] || morre "não achei a imagem $F"
D=$(cd "$(dirname "$F")" && pwd); N=${F##*/}
[ -z "$S" ] && [ -r "$D/SHA256SUMS" ] && while read -r s n; do [ "${n#\*}" = "$N" ] && S=$s; done < "$D/SHA256SUMS"
[ -n "$S" ] || morre "falta a soma de $N: ponha o SHA256SUMS na mesma pasta, ou passe a soma no fim do comando"
case $S in *[!0-9a-f]*) morre "a soma só pode ter números e letras de a até f";; esac
[ ${#S} = 64 ] || morre "a soma tem ${#S} caracteres, e devia ter 64: ela foi cortada?"
[ "$(soma "$F")" = "$S" ] || morre "$N não confere com a soma: o arquivo está cortado ou corrompido. Baixe de novo. Nada foi gravado"
[ "$(magia 0)" = 'ANDROID!' ] || [ "$(magia 524288)" = 'ANDROID!' ] || morre "$N não é uma imagem de boot. Nada foi gravado"

# a partição: tem que existir e a imagem tem que caber
R=$LUGAR/$P; [ -b "$R" ] || morre "não achei a partição $P"
T=$(tamanho "$F"); C=$(blockdev --getsize64 "$R" 2>/dev/null)
[ "${T:-0}" -gt 0 ] && [ "${C:-0}" -gt 0 ] || morre "não consegui ler os tamanhos. Nada foi gravado"
[ "$T" -le "$C" ] || morre "a imagem tem $T bytes e não cabe em $P, que tem $C. Nada foi gravado"
le() { sync; echo 3 > /proc/sys/vm/drop_caches; head -c "$T" "$R" 2>/dev/null | sha256sum | cut -d' ' -f1; }      # relê do chip, não da RAM
[ "$(le)" = "$S" ] && { echo "$N já está em $P, e confere. Nada a fazer."; exit 0; }

B=$D/copia-$P-$(date +%Y%m%d-%H%M%S).img
echo "guardando o que está em $P: $B"
dd if="$R" of="$B" bs=65536 2>/dev/null && sync && [ "$(tamanho "$B")" = "$C" ] && A=$(soma "$B") && [ -n "$A" ] && [ "$A" = "$(soma "$R")" ] ||
    { rm -f "$B"; morre "não consegui guardar a cópia de $P: falta espaço em $D? Nada foi gravado"; }

echo "gravando $N em $P: não desligue o celular"
dd if="$F" of="$R" bs=65536 2>/dev/null && [ "$(le)" = "$S" ] && { echo "Pronto: $N gravado em $P e conferido no chip."; exit 0; }

echo "A GRAVAÇÃO NÃO CONFERIU. Devolvendo a cópia..."
dd if="$B" of="$R" bs=65536 2>/dev/null; sync; echo 3 > /proc/sys/vm/drop_caches
[ "$(soma "$R")" = "$A" ] && morre "$N não foi gravado, mas $P voltou a ser o que era. Pode desligar"
morre "$P NÃO ESTÁ BOA, e a cópia também não voltou. NÃO DESLIGUE O CELULAR: tente gravar de novo, com esta imagem ou com $B"
