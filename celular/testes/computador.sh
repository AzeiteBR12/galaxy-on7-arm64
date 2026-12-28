#!/bin/bash
# Testa no computador, com os comandos do Android imitados, os scripts que não precisam do celular. Uso: celular/testes/computador.sh
C=$(cd "$(dirname "$0")/.." && pwd); X=$(mktemp -d); trap 'rm -rf "$X"' EXIT; mkdir $X/bin; export PATH=$X/bin:$PATH KSH_VERSION=teste
imita() { printf '#!/bin/bash\n%s\n' "$2" > $X/bin/$1; chmod 755 $X/bin/$1; }; erros=0
certo() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "ERRO $1 ($2 | $3)"; erros=$((erros+1)); fi; }
echo "--- on7-saude.sh"; export P=$X/saude CSD=$X/csd MONTADOS=$X/mounts BLOCOS=$X/b USO=$X/uso; echo "1 2 3 4 5 6 4096 8 9 10 11" > $USO; echo "/dev/x /data ext4 rw,noatime 0 0" > $MONTADOS
chip() { printf "%0534d$1%0488d" 0 0 > $CSD; }; imita dmesg 'exit 0'; imita su "echo \"\$*\" >> $X/avisos; echo posting notification"
imita tune2fs "f=$X/fs-\$(basename \$2); [ -e \$f ] && { echo 'Filesystem UUID:          abc'; cat \$f; }"; saude() { for n in persist system cache userdata; do : > $X/fs-$n; done; echo "FS Error count:           ${1:-0}" > $X/fs-system; }
dia() { : > $X/avisos; s=$(bash $C/on7-saude.sh agora); }; novos() { grep -c 'Novos erros' $X/avisos; }
chip 01; saude 6; dia; certo "primeira leitura: erros antigos são só o ponto de partida" "$s $(novos)" "reserva=normal erros=6 0"
rm $X/fs-system; dia; certo "partição que não pôde ser lida: não vira zero" "$s $(novos) $(cat $P/estado)" "reserva=normal erros=não lidos 0 antes_erros=6"
saude 6; dia; certo "leitura de volta: sem alarme falso" "$(novos)" 0; saude 7; dia; certo "erro novo de verdade: avisa" "$(novos) $(cat $P/estado)" "1 antes_erros=7"; dia; certo "o mesmo erro não avisa de novo" "$(novos)" 0
saude 0; dia; saude 2; dia; certo "depois de um conserto, conta a partir do zero" "$(novos)" 1; chip 02; dia; certo "reserva em atenção" "$(grep -c ATENÇÃO $X/avisos)" 1; : > $CSD; dia; certo "chip sem leitura: diz que não leu" "$(grep -c 'sem leitura' $X/avisos)" 1
chip 01; echo "/dev/x /data ext4 ro,noatime 0 0" > $MONTADOS; dia; certo "/data travado: avisa" "$(grep -c 'Armazenamento travado' $X/avisos)" 1
echo "--- no-autostart.sh"; export LISTA=$X/lista; N=$X/no.sh; imita getprop 'echo 1'; imita sleep 'exit 0'; imita am "echo \"am \$*\" >> $X/fez"; imita pm "echo \"pm \$*\" >> $X/fez"
imita cmd 'case "$*" in *query-receivers*) printf "com.mensagem/.Boot\ncom.loja/.Boot\nandroid/.X\ncom.android.phone/.Y\n";; *"list packages -3") printf "package:com.mensagem\npackage:com.loja\n";; esac'
: > $X/fez; s=$(sh $C/no-autostart.sh); certo "sem preencher: não faz nada" "$? $(wc -l < $X/fez)" "1 0"; sed 's/com\.exemplo\.mensagens/com.mensagem/' $C/no-autostart.sh > $N
sh $N; certo "bloqueia só o que não está livre" "$(cat $LISTA)" "com.loja/.Boot"; certo "não fecha o app livre" "$(grep -c 'am force-stop com.mensagem' $X/fez) $(grep -c 'am force-stop com.loja' $X/fez)" "0 1"
: > $X/fez; s=$(sh $N desfazer); certo "desfazer devolve tudo" "$(cat $X/fez) $([ -e $LISTA ] && echo sobrou)" "pm enable com.loja/.Boot "; certo "desfazer duas vezes" "$(sh $N desfazer)" "nada para desfazer"
echo "--- fim: $erros erro(s)"; exit $((erros>0))
