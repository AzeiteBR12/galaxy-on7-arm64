#!/system/bin/sh
# Android hibrido no Galaxy On7: o sistema continua em 32 bits e so os apps
# que existem apenas em arm64 abrem em 64 bits.
#
#   su
#   sh hibrido.sh instalar   soma as pecas de 64 bits em /system
#   sh hibrido.sh estado     mostra se esta valendo e quanta RAM gasta
#   sh hibrido.sh tirar      apaga so o que foi somado
#
# Nao troca nenhum arquivo da ROM, so adiciona. E so passa a valer quando o
# celular liga pelo kernel arm64 (on7.sh testar); no kernel normal fica parado.
set -u

DIR=$(cd "$(dirname "$0")" && pwd)
H="$DIR/hibrido"
LIGA=/data/adb/post-fs-data.d/on7-arm64.sh
TERMUX=/data/data/com.termux/files/usr/bin
RAIZ=/data/local/tmp/on7-raiz

die() { echo "ERRO: $*" >&2; exit 1; }
sha() { sha256sum "$1" 2>/dev/null | cut -d' ' -f1; }

preparo() {
    [ "$(id -u)" = 0 ] || die "rode como root (su)"
    case "$(getprop ro.boot.bootloader)" in
        G600FY*) ;;
        *) die "este pacote e so para SM-G600FY" ;;
    esac
    [ -f "$H/lista.txt" ] && [ -f "$H/ativa.sh" ] && [ -f "$H/rotulos.txt" ] || die "nao achei a pasta hibrido ao lado do script"
}

# Modulo do Magisk que poe arquivo em /system cobre a pasta com uma copia
# temporaria, e o que for gravado nela some ao reiniciar. Este bind mostra a
# particao de verdade, por baixo dessas copias.
abre() {
    trap fecha EXIT
    trap 'exit 1' HUP INT TERM
    umount $RAIZ 2>/dev/null
    mount -o rw,remount / 2>/dev/null
    mkdir -p $RAIZ && mount -o bind / $RAIZ || die "nao consegui abrir a particao de sistema"
    touch $RAIZ/system/.on7 2>/dev/null && rm -f $RAIZ/system/.on7 || die "nao consegui liberar escrita em /system"
}
fecha() {
    trap - EXIT
    sync
    umount $RAIZ 2>/dev/null && rmdir $RAIZ
    mount -o ro,remount / 2>/dev/null
}

# O driver de video de 64 bits e da Qualcomm: baixa do repositorio publico
# TheMuppets em vez de ir junto no pacote.
baixa_gpu() {
    base=$(head -n 1 "$H/gpu.txt")
    c=$(command -v curl) || c=$TERMUX/curl
    mkdir -p "$H/gpu64/egl" || die "sem espaco em $H"
    sed 1d "$H/gpu.txt" | while read -r s f; do
        [ "$(sha "$H/gpu64/$f")" = "$s" ] && continue
        echo "  baixando $f"
        "$c" -fsSL --retry 3 -o "$H/gpu64/$f" "$base/$f" </dev/null || exit 1
        [ "$(sha "$H/gpu64/$f")" = "$s" ] || exit 1
    done || die "nao consegui baixar o driver de video de 64 bits (internet?)"
}

instalar() {
    preparo
    [ -d /data/adb/magisk ] || die "preciso do Magisk instalado"
    echo "1/5 Conferindo se a ROM e a mesma (lineage-17.1-20261019-UNOFFICIAL-o7prolte)"
    sha256sum -c "$H/rom.txt" >/dev/null 2>&1 ||
        die "os arquivos Java da sua ROM sao de outra versao. Me mande: getprop ro.lineage.version"
    echo "2/5 Conferindo o pacote"
    ( cd "$H/arquivos" && sed 's#  /#  #' "$H/somas.txt" | sha256sum -c - >/dev/null 2>&1 ) ||
        die "arquivos do pacote corrompidos, baixe de novo"
    echo "3/5 Driver de video de 64 bits"
    baixa_gpu
    echo "4/5 Copiando para /system"
    set -- $(df -k /system | tail -n 1)
    [ "$4" -gt 280000 ] || die "falta espaco em /system (livre: $(($4 / 1024)) MB, preciso de 274)"
    abre
    while read -r s f; do       # nao passa por cima de nada que ja exista
        [ -e "$RAIZ$f" ] && [ "$(sha "$RAIZ$f")" != "$s" ] && die "$f ja existe e e diferente, nao vou mexer"
    done < "$H/somas.txt"
    ok=1
    while read -r t a b; do
        case $t in
            D) [ -d "$RAIZ$b" ] || { mkdir "$RAIZ$b" && chmod "$a" "$RAIZ$b"; } ;;
            L) [ -L "$RAIZ$b" ] || ln -s "$a" "$RAIZ$b" ;;
            F) cp "$H/arquivos$b" "$RAIZ$b" && chmod "$a" "$RAIZ$b" ;;
        esac || { ok=0; break; }
    done < "$H/lista.txt"
    if [ $ok = 1 ]; then
        V=$RAIZ/system/vendor/lib64
        mkdir -p $V/egl
        sed 1d "$H/gpu.txt" | while read -r s f; do
            cp "$H/gpu64/$f" "$V/$f" && chmod 0644 "$V/$f" || exit 1
        done || ok=0
    fi
    [ $ok = 1 ] || { apaga; die "falha copiando, desfiz tudo"; }
    while read -r c f; do chcon -h "$c" "$RAIZ$f" 2>/dev/null || ok=0; done < "$H/rotulos.txt"
    [ $ok = 1 ] || echo "  aviso: nao consegui por o rotulo do SELinux em todos os arquivos"
    sync; echo 3 > /proc/sys/vm/drop_caches     # le de volta da memoria flash, nao da RAM
    sed "s#  /#  $RAIZ/#" "$H/somas.txt" | sha256sum -c - >/dev/null 2>&1 ||
        die "a copia em /system nao confere. Rode: sh hibrido.sh tirar"
    fecha
    echo "5/5 Ligando pelo Magisk, so no kernel arm64"
    mkdir -p /data/adb/post-fs-data.d && cp "$H/ativa.sh" $LIGA && chmod 0755 $LIGA &&
        [ "$(sha $LIGA)" = "$(sha "$H/ativa.sh")" ] || die "nao consegui gravar $LIGA. Rode: sh hibrido.sh tirar"
    echo
    echo "Pronto. Ligue pelo kernel arm64 (Volume+ e Home e Power) e confira:"
    echo "  sh hibrido.sh estado"
}

# apaga so o que e nosso: confere o conteudo antes de apagar
apaga() {
    sed 1d "$H/gpu.txt" | while read -r s f; do
        f=$RAIZ/system/vendor/lib64/$f
        [ "$(sha "$f")" = "$s" ] && rm -f "$f"
    done
    while read -r s f; do
        [ -f "$RAIZ$f" ] && [ "$(sha "$RAIZ$f")" = "$s" ] && rm -f "$RAIZ$f"
    done < "$H/somas.txt"
    while read -r t a b; do
        [ "$t" = L ] && [ "$(readlink "$RAIZ$b" 2>/dev/null)" = "$a" ] && rm -f "$RAIZ$b"
    done < "$H/lista.txt"
    sed -n 's/^D [0-7]* //p' "$H/lista.txt" | sort -r | while read -r d; do rmdir "$RAIZ$d" 2>/dev/null; done
}

tirar() {
    preparo
    rm -f $LIGA
    setprop sys.on7.arm64 0     # para o zygote de 64 bits antes de apagar
    sleep 1
    abre
    apaga
    sobrou=$(sed -n 's/^F [0-7]* //p' "$H/lista.txt" | while read -r f; do [ -e "$RAIZ$f" ] && echo "$f"; done | wc -l)
    fecha
    echo "Pecas de 64 bits apagadas (sobraram: $((sobrou)))."
    echo "Reinicie para terminar. Os apps so-arm64 deixam de abrir: desinstale pelo Android."
}

estado() {
    [ "$(id -u)" = 0 ] || die "rode como root (su)"
    p=$(pidof zygote64)
    echo "kernel      : $(uname -r)"
    echo "tipos de app: $(getprop ro.product.cpu.abilist)"
    echo "pecas       : $([ -e /system/lib64/libandroid_runtime.so ] && echo instaladas || echo nao instaladas)"
    if [ -n "$p" ]; then
        echo "64 bits     : ligado (usa $(sed -n 's/^VmRSS:[^0-9]*//p' /proc/$p/status) na RAM, $(sed -n 's/^VmSwap:[^0-9]*//p' /proc/$p/status) no ZRAM)"
    else
        echo "64 bits     : desligado"
    fi
    echo "travado     : $(sed -n 's/^Mlocked:[^0-9]*//p' /proc/meminfo)"
    echo "swap        : page-cluster=$(cat /proc/sys/vm/page-cluster) algoritmo=$(cat /sys/block/zram0/comp_algorithm 2>/dev/null)"
}

case "${1:-}" in
    instalar|tirar|estado) "$1" ;;
    *) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
