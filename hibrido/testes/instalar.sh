#!/bin/bash
# Testa o hibrido.sh no computador, com um pacote pequeno, um /system de mentira e os comandos do Android imitados.
# Não usa celular nenhum. Uso: hibrido/testes/instalar.sh ; SHELLS="dash|mksh" escolhe os shells (o busybox não serve: ignora os comandos imitados).
S=$(cd "$(dirname "$0")/.." && pwd)/hibrido.sh; X=$(mktemp -d); trap 'rm -rf "$X"' EXIT; P=$X/pac/hibrido
mkdir -p $P/arquivos/system/lib64 $X/servidor/egl $X/bin $X/estraga; export TESTE=sim RAIZ=$X/raiz LIGA=$X/liga/on7.sh
imita() { printf '#!/bin/sh\n%s\n' "$2" > $X/$1; chmod 755 $X/$1; }
imita bin/id 'echo 0'; imita bin/chcon 'exit 0'; imita bin/uname 'echo 3.10.108-on7-arm64'
imita bin/getprop 'case $1 in ro.boot.bootloader) echo G600FYVJU1BPL3;; sys.boot_completed) echo 1;; *) echo teste;; esac'
imita bin/setprop "echo \"\$*\" >> $X/setprop"; imita bin/mount "echo montou >> $X/montou"; imita bin/umount "echo montou >> $X/montou"
imita bin/df "echo cabecalho; echo \"/dev/x 9 9 \$(cat $X/livre) 9% /system\""; export PATH=$X/bin:$PATH
sha() { sha256sum < "$1" | cut -d' ' -f1; }; aleat() { head -c $(($1*1024)) /dev/urandom; }

# o pacote: dois arquivos, um atalho e dois drivers
aleat 100 > $P/arquivos/system/lib64/a.so; aleat 200 > $P/arquivos/system/lib64/b.so; aleat 60 > $X/servidor/egl/g.so; aleat 40 > $X/servidor/h.so
echo rom > $X/rom.jar; echo '#!/system/bin/sh' > $P/ativa.sh
printf 'D 0755 /system/lib64\nD 0755 /system/vendor/lib64\nD 0755 /system/vendor/lib64/egl\nL a.so /system/lib64/c.so\nF 0644 /system/lib64/a.so\nF 0755 /system/lib64/b.so\n' > $P/lista.txt
for f in a b; do echo "$(sha $P/arquivos/system/lib64/$f.so)  /system/lib64/$f.so"; done > $P/somas.txt
echo 'u:object_r:system_lib_file:s0 /system/lib64' > $P/rotulos.txt; echo "$(sha $X/rom.jar)  $X/rom.jar" > $P/rom.txt
{ echo "file://$X/servidor"; echo "$(sha $X/servidor/egl/g.so)  egl/g.so"; echo "$(sha $X/servidor/h.so)  h.so"; } > $P/gpu.txt
{ sed -n '1,/^# Somas das listas/p' "$S"; ( cd $P && sha256sum ativa.sh gpu.txt lista.txt rom.txt rotulos.txt somas.txt ) | sed 's/^/#lista /'
  sed '1,/^# Somas das listas/d' "$S" | grep -v '^#lista '; } > $X/pac/hibrido.sh

limpo() { rm -rf $RAIZ $X/liga $P/gpu64; mkdir -p $RAIZ/system/vendor $RAIZ/system/lib; echo original > $RAIZ/system/lib/rom.so; echo 900000 > $X/livre; }
certo() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "ERRO $1 ($2 | $3)"; echo "$s" | tail -3; erros=$((erros+1)); fi; }
roda() { s=$($SH $X/pac/hibrido.sh "$@" 2>&1); r=$?; }; tem() { echo "$s" | grep -c "$1"; }; n() { find $RAIZ -type f -o -type l | wc -l; }
estraga() { imita estraga/cp "case \"\$2\" in *$1) $2;; esac; exec /bin/cp \"\$@\""; }      # um cp que falha num arquivo escolhido
meio() { k=0; until [ -s $RAIZ/system/lib64/b.so ] || [ $((k+=1)) -gt 80 ]; do sleep 0.05; done; }

bateria() {
    erros=0; echo "=== com $SH"; V=$PATH; B=$RAIZ/system/lib64/b.so
    limpo; roda; certo "sem comando: só mostra a ajuda" "$r $(tem 'sh hibrido.sh')" "1 3"
    roda instalar; certo "instala tudo e liga" "$r $(n) $(tem Pronto) $([ -x $LIGA ] && echo sim)" "0 6 1 sim"
    certo "driver copiado inteiro" "$(sha $RAIZ/system/vendor/lib64/egl/g.so)" "$(sha $X/servidor/egl/g.so)"
    certo "sem marca de interrupção" "$(ls -a $RAIZ/system | grep -c instalando)" 0
    roda instalar; certo "de novo: já está tudo lá" "$r $(tem 'já está tudo lá') $(n)" "0 1 6"
    rm $RAIZ/system/lib64/c.so $B; roda instalar; certo "faltando peças: completa" "$r $(n)" "0 6"
    : > $X/setprop; roda tirar; certo "tira tudo e deixa a ROM" "$r $(n) $(cat $RAIZ/system/lib/rom.so) $(ls -d $RAIZ/system/vendor $RAIZ/system/lib64 2>/dev/null | wc -l) $([ -e $LIGA ] && echo sobrou)" "0 1 original 1 "
    certo "avisa o Android para parar os 64 bits" "$(cat $X/setprop)" "sys.on7.arm64 0"

    limpo; cp $P/somas.txt $X/g; head -1 $X/g > $P/somas.txt; roda instalar; certo "lista cortada no fim de uma linha: recusa" "$r $(tem cortadas) $(n)" "1 1 1"; cp $X/g $P/somas.txt
    cp $P/arquivos/system/lib64/b.so $X/g; aleat 200 > $P/arquivos/system/lib64/b.so; roda instalar; certo "arquivo do pacote corrompido: recusa" "$r $(tem corrompidos) $(n)" "1 1 1"; cp $X/g $P/arquivos/system/lib64/b.so
    echo outra > $X/rom.jar; roda instalar; certo "outra ROM: recusa" "$r $(tem 'outra versão') $(n)" "1 1 1"; echo rom > $X/rom.jar
    mv $X/servidor/h.so $X/g; roda instalar; certo "driver que não baixa: recusa e guarda o que já veio" "$r $(tem 'não consegui baixar') $(n) $(ls $P/gpu64/egl | wc -l)" "1 1 1 1"
    aleat 40 > $X/servidor/h.so; roda instalar; certo "driver corrompido na internet: recusa e apaga" "$r $(ls $P/gpu64 | grep -c h.so) $(n)" "1 0 1"; mv $X/g $X/servidor/h.so
    mkdir -p $RAIZ/system/vendor/lib64; echo da-rom > $RAIZ/system/vendor/lib64/h.so; roda instalar; certo "arquivo da ROM no lugar: não passa por cima" "$r $(tem 'já existe e é diferente') $(cat $RAIZ/system/vendor/lib64/h.so) $(n)" "1 1 da-rom 2"
    limpo; echo 300 > $X/livre; roda instalar; certo "sem espaço: recusa antes de copiar" "$r $(tem 'falta espaço') $(n)" "1 1 1"

    limpo; export PATH=$X/estraga:$PATH
    estraga raiz/system/lib64/b.so 'exit 1'; roda instalar; certo "falha no meio da cópia: desfaz tudo" "$r $(tem desfazendo) $(n) $([ -e $LIGA ] && echo ligou)" "1 1 1 "
    estraga lib64/h.so 'case "$2" in */raiz/*) echo estragado > "$2"; exit 0;; esac'; roda instalar; certo "driver estragado na cópia: percebe e desfaz" "$r $(tem 'não confere') $(n)" "1 1 1"
    estraga raiz/system/lib64/b.so 'echo metade > "$2"; sleep 1; exit 0'
    $SH $X/pac/hibrido.sh instalar > $X/s 2>&1 & q=$!; meio; kill -TERM $q; wait $q 2>/dev/null; s=$(cat $X/s); certo "interrompida: desfaz tudo" "$(tem desfazendo) $(n)" "1 1"
    $SH $X/pac/hibrido.sh instalar > $X/s 2>&1 & q=$!; meio; kill -9 $q; wait $q 2>/dev/null; sleep 1.2; export PATH=$V
    certo "celular desligou no meio: ficou pela metade" "$(cat $B) $(ls -a $RAIZ/system | grep -c instalando)" "metade 1"
    roda instalar; certo "rodando de novo: limpa e instala" "$r $(tem interrompida) $(n) $(sha $B)" "0 1 6 $(sha $P/arquivos/system/lib64/b.so)"
    certo "não montou nada de verdade" "$(cat $X/montou 2>/dev/null)" ""
    echo "--- fim: $erros erro(s)"; total=$((total+erros))
}
total=0; IFS='|' read -ra L <<< "${SHELLS:-dash|bash --posix}"
for SH in "${L[@]}"; do command -v ${SH%% *} >/dev/null && bateria; done
exit $((total>0))
