#!/bin/bash
# Testa o prepara.sh e o mk.sh com um kernel de mentira de um arquivo só: não baixa nada. Uso: kernel/testes/prepara.sh
K=$(cd "$(dirname "$0")/.." && pwd); X=$(mktemp -d); trap 'rm -rf "$X"' EXIT; mkdir -p $X/k $X/p; cp $K/prepara.sh $K/mk.sh $X/k/; export HOME=$X GIT_CONFIG_NOSYSTEM=1
g() { git -C $X/base -c user.name=t -c user.email=t@t "$@"; }; git init -q $X/base 2>/dev/null; echo linha 1 > $X/base/Makefile; g add .; g commit -qm base; export BASE=$(g rev-parse HEAD) PATCHES=$X/p
echo linha 2 >> $X/base/Makefile; g commit -qam "um: acentuação"; echo 3 > $X/base/novo; g add .; g commit -qm dois; g format-patch -q -o $X/p $BASE; export ARVORE=$(g rev-parse 'HEAD^{tree}'); g config uploadpack.allowAnySHA1InWant true
erros=0; certo() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "ERRO $1 ($2 | $3)"; echo "$s" | tail -3; erros=$((erros+1)); fi; }
roda() { s=$(cd / && bash $X/k/"$@" 2>&1); r=$?; }; tem() { echo "$s" | grep -c "$1"; }; pastas() { ls $X/k | grep -c src; }
export ORIGEM=file://$X/nada; roda prepara.sh; certo "sem internet: avisa e não deixa resto" "$r $(tem 'não consegui baixar') $(pastas)" "1 1 0"; export ORIGEM=file://$X/base
mv $X/p/0002* $X/g; head -c 300 $X/g > $X/p/0002-dois.patch; roda prepara.sh; certo "patch cortado: recusa e não deixa resto" "$r $(pastas)" "1 0"
rm $X/p/0002*; roda prepara.sh; certo "patch faltando: percebe pelo código final" "$r $(tem 'não é o esperado') $(pastas)" "1 1 0"; cp $X/g $X/p/0002-dois.patch
roda prepara.sh; certo "sem o git configurado: funciona" "$r $(tem Pronto) $(cat $X/k/src/novo)" "0 1 3"; roda prepara.sh; certo "de novo: não mexe no que existe" "$r $(tem 'já existe') $(cat $X/k/src/novo)" "1 1 3"
roda mk.sh Image.gz; certo "mk.sh sem GCC64" "$r $(tem GCC64)" "1 1"; export GCC64=$X/gcc; mkdir -p $X/gcc/bin; roda mk.sh Image.gz; certo "mk.sh com a pasta errada" "$r $(tem 'não achei')" "1 1"
printf '#!/bin/sh\n' > $X/gcc/bin/aarch64-linux-android-gcc; chmod 755 $X/gcc/bin/*; printf 'oi:\n\t@command -v aarch64-linux-android-gcc\n' > $X/k/src/Makefile
s=$(cd $X && GCC64=gcc bash k/mk.sh oi 2>&1); certo "mk.sh com caminho relativo" "$(tem "$X/gcc/bin/aarch64")" 1; roda mk.sh; certo "mk.sh sem alvo" "$r $(tem 'indique o que')" "1 1"
echo "--- fim: $erros erro(s)"; exit $((erros>0))
