# Testa on7-pasta-ram.sh e on7-fecha.sh no celular, com pastas e avisos falsos: não toca em app nenhum nem no kernel.
# No computador, com o endereço do adb em ON7:
#   adb -s $ON7 shell mkdir -p /data/local/tmp/on7-teste
#   adb -s $ON7 push celular/on7-pasta-ram.sh celular/on7-fecha.sh /data/local/tmp/on7-teste/
#   adb -s $ON7 shell 'su -mm -c "/data/adb/magisk/busybox unshare -m /system/bin/sh"' < celular/testes/desligamento.sh
p() {
# separa as montagens do teste das do resto do sistema
/data/adb/magisk/busybox mount --make-rprivate / || { echo "não isolei o teste"; return; }
T=/data/local/tmp/on7-teste; S=$T/on7-pasta-ram.sh; export PEDIDO=debug.on7.desliga FINAL=debug.on7.fim
[ -f $S ] || { echo "falta o script em $T"; return; }
sha() { sha256sum < "$1" | cut -c1-16; }
ok() { [ "$2" = "$3" ] && echo "ok   $1" || echo "ERRO $1 ($2 | $3)"; }
agora() { read u r < /proc/uptime; echo "$u"; }
muda() { cp $FILA/shared/queue.pb $FILA/shared/q.tmp; echo $1 >> $FILA/shared/q.tmp; mv $FILA/shared/q.tmp $FILA/shared/queue.pb; }
inicia() {  # cenário, intervalo
    export FILA=$T/$1/app/queuemodule B=$T/$1/base INTERVALO=$2 KERNEL=$T/$1/kernel; Q=$FILA/shared/queue.pb; X=$B/chip/shared/queue.pb; O=$T/$1/ordem
    setprop $PEDIDO ""; setprop $FINAL ""; mkdir -p $B; mkfifo $KERNEL
    [ "$3" = sem ] || { mkdir -p $FILA/shared; for a in queue outra "com espaço"; do dd if=/dev/urandom of="$FILA/shared/$a.pb" bs=1024 count=1700 2>/dev/null; done; chown -R 10127:10127 $FILA; chmod 700 $FILA $FILA/shared; chcon -R u:object_r:app_data_file:s0:c127,c256,c512,c768 $FILA; }
    ( read x < $KERNEL; echo "$x $(agora) $([ -f $X ] && sha $X)" > $O ) & LEITOR=$!
    ASH_STANDALONE=1 setsid /data/adb/magisk/busybox sh $S >/dev/null 2>&1 &
    k=0; until [ $(pgrep -f 'resetprop -w debug.on7' | wc -l) -ge 2 ] || [ $((k+=1)) -gt 25 ]; do sleep 0.2; done
}
espera() { k=0; until eval "$1" || [ $((k+=1)) -gt 40 ]; do sleep 0.1; done; }
limpa() { for q in $(pgrep -f "$S") $(pgrep -f 'resetprop -w debug.on7'); do kill -9 $q; done 2>/dev/null; kill -9 $LEITOR 2>/dev/null; sleep 0.3; for m in $FILA $B/chip $B/ram; do umount $m 2>/dev/null || umount -l $m 2>/dev/null; done; }
c1() {
echo "--- 1. relógio"; mkdir -p $T/a; inicia a 2; A=$(ls -dZ $FILA $FILA/shared/queue.pb | cut -d' ' -f1 | sort -u); ok "contexto do app mantido" "$A" u:object_r:app_data_file:s0:c127,c256,c512,c768; ok "fila na RAM" "$(stat -f -c %T $FILA)" tmpfs; ok "dono e modo" "$(stat -c %u:%a $FILA)" 10127:700
echo mudou >> "$FILA/shared/com espaço.pb"; muda x; N=$(sha $Q); espera '[ "$(sha $X)" = "$N" ]'; ok "o relógio guardou a fila nova" "$(sha $X)" "$N"; sleep 1; ok "e o arquivo com espaço no nome" "$(sha "$B/chip/shared/com espaço.pb")" "$(sha "$FILA/shared/com espaço.pb")"; setsid /system/bin/sh $S >/dev/null 2>&1; ok "segunda cópia do script sai sozinha" "$(grep -c 'já estava' $B/registro.txt)" 1; ok "nada foi fechado" "$(ls $O 2>/dev/null)" ""; limpa; ok "sem a RAM, a pasta do app tem a última fila" "$(sha $Q)" "$N"
}
c2() {
echo "--- 2. desligar pelo menu"; mkdir -p $T/b; inicia b 600; muda y; N=$(sha $Q); a=$(agora); setprop $PEDIDO 1; espera 'grep -q desligando $B/registro.txt'; echo "     primeiro aviso: $a -> $(agora)"; ok "guardou no primeiro aviso" "$(sha $X)" "$N"; ok "ainda não fechou" "$(ls $O 2>/dev/null)" ""
muda z; N=$(sha $Q); a=$(agora); setprop $FINAL reboot; espera '[ -s $O ]'; set -- $(cat $O); echo "     segundo aviso: $a -> $2"; ok "pediu ao kernel para fechar" "$1" u; ok "a última fila já estava no chip ao fechar" "$3" "$N"; ok "sem sobras" "$(find $B/chip/ -name '*.on7' | wc -l)$(ls -d $B/trava 2>/dev/null)" 0; limpa
}
c3() {
echo "--- 3. reboot direto"; mkdir -p $T/c; inicia c 600; muda w; N=$(sha $Q); a=$(agora); setprop $FINAL reboot,adb; espera '[ -s $O ]'; set -- $(cat $O); echo "     aviso único: $a -> $2"; ok "guardou e fechou" "$1 $3" "u $N"; limpa
}
c4() {
echo "--- 4. os dois avisos juntos"; mkdir -p $T/d; inicia d 600; muda v; N=$(sha $Q); setprop $PEDIDO 1; setprop $FINAL shutdown; espera '[ -s $O ]'; set -- $(cat $O); ok "guardou inteiro e fechou" "$1 $3" "u $N"; limpa
}
c5() {
echo "--- 5. sem a pasta da fila"; mkdir -p $T/e; inicia e 600 sem; setprop $FINAL reboot; espera '[ -s $O ]'; ok "fecha mesmo assim" "$(cut -c1 $O)" u; limpa
}
c6() {
echo "--- 6. aviso falso"; mkdir -p $T/f $T/falso; printf '#!/system/bin/sh\nexit 1\n' > $T/falso/resetprop; chmod 755 $T/falso/resetprop; V=$PATH; export PATH=$T/falso:$PATH; inicia f 600; ok "o aviso falso chegou" "$(resetprop; echo $?)" 1; ok "a fila foi para a RAM" "$(stat -f -c %T $FILA)" tmpfs; ok "não fecha nada" "$(ls $O 2>/dev/null)$(grep -c fechando $B/registro.txt)" 0; limpa; export PATH=$V
}
c7() {
echo "--- 7. on7-fecha.sh sozinho"; mkdir -p $T/g; export KERNEL=$T/g/kernel; O=$T/g/ordem; F=$T/on7-fecha.sh; setprop $FINAL ""; : > $KERNEL
V=$PATH; PATH=$T/falso:$PATH; mkdir -p $T/falso; printf '#!/system/bin/sh\nexit 1\n' > $T/falso/resetprop; chmod 755 $T/falso/resetprop; /data/adb/magisk/busybox sh $F; ok "aviso falso não fecha" "$(cat $KERNEL)" ""; PATH=$V
setsid /data/adb/magisk/busybox sh $F >/dev/null 2>&1 & sleep 1; ok "espera sem fechar" "$(cat $KERNEL)" ""; setprop $FINAL reboot; espera '[ -s $KERNEL ]'; ok "fecha no aviso" "$(cat $KERNEL)" u
}
for c in ${SO:-1 2 3 4 5 6 7}; do c$c; done
sleep 0.5; echo "--- fim: montagens de teste $(grep -c on7-teste /proc/mounts), processos $(pgrep -f on7-teste | wc -l)"; for x in $PEDIDO $FINAL; do resetprop --delete $x; done
[ $(grep -c on7-teste /proc/mounts) = 0 ] && rm -r $T
}
p < /dev/null
