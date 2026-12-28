#!/system/bin/sh
# Android híbrido no Galaxy On7: o sistema continua em 32 bits, e só os apps
# que existem apenas em arm64 abrem em 64 bits.
#
#   su
#   sh hibrido.sh instalar   soma as peças de 64 bits em /system
#   sh hibrido.sh estado     mostra se está valendo e quanta RAM gasta
#   sh hibrido.sh tirar      apaga só o que foi somado
#
# Não troca nenhum arquivo da ROM, só adiciona. E só vale quando o celular
# liga pelo kernel arm64; com outro kernel, fica parado.
#
# Somas das listas do pacote. Uma lista cortada no fim de uma linha pareceria boa e instalaria só uma parte.
#lista 4b4209aca232fb6ba6920a2617e45bb73398b4d89ec414f542e205d0aada095b  ativa.sh
#lista 8dea71188bd157f37255072d9ef0cfb4b74a033bf1ac8bd1eec38918e0929a79  gpu.txt
#lista 7d7c071e25ad4d618714d2e75dd0683610cbc1c8beeabe4a6b8a310865702bc4  lista.txt
#lista 23f17f2be62dc77f27d7ee910cc19ef66880034aab1275c012843b73c1e58a97  rom.txt
#lista ab87dfdbe2821f1e144c08838e6d3eb5ef84f430b5a21fc31355cf767b171bd8  rotulos.txt
#lista 704d74dfdba53478df9913df7a939bec66189f2afa96dec7566a6df1513c8e8d  somas.txt
set -u

DIR=$(cd "$(dirname "$0")" && pwd)
EU="$DIR/${0##*/}"
H="$DIR/hibrido"
TERMUX=/data/data/com.termux/files/usr/bin
# estes só mudam no teste
TESTE=${TESTE:-}
LIGA=${LIGA:-/data/adb/post-fs-data.d/on7-arm64.sh}
RAIZ=${RAIZ:-/data/local/tmp/on7-raiz}
GPU=/system/vendor/lib64
MARCA=/system/.on7-instalando      # existe só durante a cópia: se sobrou, a instalação foi interrompida
COPIANDO=

die() { echo "ERRO: $*" >&2; exit 1; }
sha() { sha256sum "$1" 2>/dev/null | cut -d' ' -f1; }
gpu() { sed 1d "$H/gpu.txt"; }
sem_cache() { sync; echo 3 > /proc/sys/vm/drop_caches; }      # para ler de volta da memória flash, não da RAM

preparo() {
    [ "$(id -u)" = 0 ] || die "rode como root (su)"
    case "$(getprop ro.boot.bootloader)" in
        G600FY*) ;;
        *) die "este pacote é só para o SM-G600FY" ;;
    esac
    [ "$(getprop sys.boot_completed)" = 1 ] || die "rode com o Android ligado, não pelo recovery"
    [ -d "$H" ] || die "não achei a pasta hibrido ao lado do script"
    sed -n 's/^#lista //p' "$EU" | ( cd "$H" && sha256sum -c - ) >/dev/null 2>&1 ||
        die "as listas do pacote estão cortadas ou são de outra versão: baixe e descompacte de novo"
}

# Módulo do Magisk que põe arquivo em /system cobre a pasta com uma cópia
# temporária, e o que for gravado nela some ao reiniciar. Este bind mostra a
# partição de verdade, por baixo dessas cópias.
abre() {
    trap fecha EXIT
    trap 'exit 1' HUP INT TERM
    [ -n "$TESTE" ] && return
    umount $RAIZ 2>/dev/null
    mount -o rw,remount / 2>/dev/null
    mkdir -p $RAIZ && mount -o bind / $RAIZ || die "não consegui abrir a partição de sistema"
    touch $RAIZ/system/.on7 2>/dev/null && rm -f $RAIZ/system/.on7 || die "não consegui liberar a escrita em /system"
}
fecha() {
    trap - EXIT
    [ -n "$COPIANDO" ] && { echo "interrompido: desfazendo o que foi copiado" >&2; apaga tudo; }
    sync
    [ -n "$TESTE" ] && return
    umount $RAIZ 2>/dev/null && rmdir $RAIZ
    mount -o ro,remount / 2>/dev/null
}

# O driver de vídeo de 64 bits é da Qualcomm: baixa do repositório público
# TheMuppets em vez de ir junto no pacote.
baixa_gpu() {
    base=$(head -n 1 "$H/gpu.txt")
    c=$(command -v curl) || c=$TERMUX/curl
    mkdir -p "$H/gpu64/egl" || die "sem espaço em $H"
    gpu | while read -r s f; do
        [ "$(sha "$H/gpu64/$f")" = "$s" ] && continue
        [ -x "$c" ] || { echo "  falta o curl: instale o Termux, ou baixe os arquivos de $base para $H/gpu64" >&2; exit 1; }
        echo "  baixando $f"
        "$c" -fsSL --retry 3 -o "$H/gpu64/$f" "$base/$f" </dev/null && [ "$(sha "$H/gpu64/$f")" = "$s" ] || { rm -f "$H/gpu64/$f"; exit 1; }
    done || die "não consegui baixar o driver de vídeo de 64 bits. Confira a internet e rode de novo: o que já veio não se perde"
}

# KB que ainda faltam copiar para a pasta $1; o que já está lá e confere não conta
falta() {
    k=0
    while read -r s f; do [ "$(sha "$1$f")" = "$s" ] || k=$((k + $(stat -c %s "$H/arquivos$f") / 1024 + 4)); done < "$H/somas.txt"
    for f in $(gpu | cut -d' ' -f3); do cmp -s "$H/gpu64/$f" "$1$GPU/$f" || k=$((k + $(stat -c %s "$H/gpu64/$f") / 1024 + 4)); done
    echo $k
}

instalar() {
    preparo
    [ -n "$TESTE" ] || [ -d /data/adb/magisk ] || die "preciso do Magisk instalado"
    echo "1/5 Conferindo se a ROM é a mesma (lineage-17.1-20261019-UNOFFICIAL-o7prolte)"
    sha256sum -c "$H/rom.txt" >/dev/null 2>&1 ||
        die "os arquivos Java da sua ROM são de outra versão, e este pacote só serve para aquela. A sua: $(getprop ro.lineage.version)"
    echo "2/5 Conferindo o pacote"
    ( cd "$H/arquivos" && sed 's#  /#  #' "$H/somas.txt" | sha256sum -c - >/dev/null 2>&1 ) ||
        die "arquivos do pacote corrompidos ou faltando: baixe e descompacte de novo"
    echo "3/5 Driver de vídeo de 64 bits"
    baixa_gpu
    echo "4/5 Copiando para /system"
    abre
    [ -e $RAIZ$MARCA ] && { echo "  uma instalação anterior foi interrompida: limpando antes"; apaga tudo; }
    preciso=$(falta $RAIZ)
    if [ "$preciso" = 0 ]; then
        echo "  já está tudo lá, e confere"
    else
        # não passa por cima de nada que já exista
        { cat "$H/somas.txt"; gpu | sed "s#  #  $GPU/#"; } | while read -r s f; do
            [ -e "$RAIZ$f" ] && [ "$(sha "$RAIZ$f")" != "$s" ] && { echo "ERRO: $f já existe e é diferente, não vou mexer" >&2; exit 1; }
            true
        done || exit 1
        set -- $(df -k $RAIZ/system | tail -n 1)
        [ "$4" -gt $((preciso + 6000)) ] || die "falta espaço em /system: há $(($4 / 1024)) MB livres, e preciso de $((preciso / 1024 + 6))"
        : > $RAIZ$MARCA || die "não consegui gravar em /system"
        COPIANDO=sim
        ok=1
        while read -r t a b; do
            case $t in
                D) [ -d "$RAIZ$b" ] || { mkdir "$RAIZ$b" && chmod "$a" "$RAIZ$b"; } ;;
                L) [ -L "$RAIZ$b" ] || ln -s "$a" "$RAIZ$b" ;;
                F) cp "$H/arquivos$b" "$RAIZ$b" && chmod "$a" "$RAIZ$b" ;;
                *) false ;;
            esac || { ok=0; break; }
        done < "$H/lista.txt"
        if [ $ok = 1 ]; then
            mkdir -p $RAIZ$GPU/egl
            gpu | while read -r s f; do
                cp "$H/gpu64/$f" "$RAIZ$GPU/$f" && chmod 0644 "$RAIZ$GPU/$f" || exit 1
            done || ok=0
        fi
        [ $ok = 1 ] || die "falha copiando"
        while read -r c f; do chcon -h "$c" "$RAIZ$f" 2>/dev/null || ok=0; done < "$H/rotulos.txt"
        [ $ok = 1 ] || echo "  aviso: não consegui pôr o rótulo do SELinux em todos os arquivos"
        sem_cache
        { sed "s#  /#  $RAIZ/#" "$H/somas.txt"; gpu | sed "s#  #  $RAIZ$GPU/#"; } | sha256sum -c - >/dev/null 2>&1 ||
            die "a cópia em /system não confere"
        COPIANDO=; rm -f $RAIZ$MARCA
    fi
    fecha
    echo "5/5 Ligando pelo Magisk, só no kernel arm64"
    mkdir -p ${LIGA%/*} && cp "$H/ativa.sh" $LIGA && chmod 0755 $LIGA &&
        [ "$(sha $LIGA)" = "$(sha "$H/ativa.sh")" ] || die "não consegui gravar $LIGA. Rode: sh hibrido.sh tirar"
    echo
    case "$(uname -r)" in
        *-on7-arm64*) echo "Pronto. Reinicie e confira com: sh hibrido.sh estado" ;;
        *) echo "Pronto, mas este kernel não é o arm64 do projeto: até trocá-lo, isto fica parado." ;;
    esac
}

# Apaga só o que é nosso: confere o conteúdo antes. Com "tudo", apaga também arquivos pela metade; é seguro porque,
# antes de copiar, nada diferente existia nesses lugares.
apaga() {
    nosso() { [ -f "$2" ] && { [ "$3" = tudo ] || [ "$(sha "$2")" = "$1" ]; } && rm -f "$2"; }
    gpu | while read -r s f; do nosso "$s" "$RAIZ$GPU/$f" "${1:-}"; done
    while read -r s f; do nosso "$s" "$RAIZ$f" "${1:-}"; done < "$H/somas.txt"
    while read -r t a b; do
        [ "$t" = L ] && [ "$(readlink "$RAIZ$b" 2>/dev/null)" = "$a" ] && rm -f "$RAIZ$b"
    done < "$H/lista.txt"
    { echo $GPU/egl; echo $GPU; sed -n 's/^D [0-7]* //p' "$H/lista.txt"; } | sort -ru | while read -r d; do rmdir "$RAIZ$d" 2>/dev/null; done
    rm -f $RAIZ$MARCA; COPIANDO=
}

tirar() {
    preparo
    rm -f $LIGA
    setprop sys.on7.arm64 0     # para o zygote de 64 bits antes de apagar
    sleep 1
    abre
    if [ -e $RAIZ$MARCA ]; then apaga tudo; else apaga; fi
    sobrou=$({ sed -n 's/^F [0-7]* //p' "$H/lista.txt"; gpu | sed "s#.*  #$GPU/#"; } | while read -r f; do [ -e "$RAIZ$f" ] && echo "$f"; done | wc -l)
    fecha
    echo "Peças de 64 bits apagadas (sobraram: $((sobrou)))."
    echo "Reinicie para terminar. Os apps só de arm64 deixam de abrir: desinstale pelo Android."
}

estado() {
    [ "$(id -u)" = 0 ] || die "rode como root (su)"
    p=$(pidof zygote64)
    echo "kernel      : $(uname -r)"
    echo "tipos de app: $(getprop ro.product.cpu.abilist)"
    echo "peças       : $([ -e $MARCA ] && echo "instalação interrompida: rode de novo" || { [ -e /system/lib64/libandroid_runtime.so ] && echo instaladas || echo "não instaladas"; })"
    if [ -n "$p" ]; then
        echo "64 bits     : ligado (usa $(sed -n 's/^VmRSS:[^0-9]*//p' /proc/$p/status) na RAM, $(sed -n 's/^VmSwap:[^0-9]*//p' /proc/$p/status) na ZRAM)"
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
