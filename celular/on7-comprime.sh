#!/system/bin/sh
# Manda para a ZRAM a memória dos apps que foram para segundo plano, para sobrar RAM para o app da tela.
# O kernel da Samsung tem peças para isso, com dois defeitos: a automática nunca dispara (mm/process_reclaim.c), e o
# comando /proc/PID/reclaim para depois de 128 KB (fs/proc/task_mmu.c). Aqui a memória é percorrida em pedaços de 128 KB.
# Olha a cada 20 s, com o celular acordado. Cada app vai no máximo uma vez a cada 10 minutos, e só se voltou a crescer.
# Desfazer: apagar este arquivo e reiniciar.
# o Magisk usa o busybox: troca para o shell do Android
[ -z "$KSH_VERSION" ] && exec /system/bin/sh "$0" "$@"
# estes só mudam no teste; memória em KB
INTERVALO=${INTERVALO:-20}; MINIMO=${MINIMO:-70000}; PAUSA=${PAUSA:-600}; FOLGA=${FOLGA:-120000}; REG=${REG:-/dev/on7-comprime.txt}; SECO=${SECO:-}
BB=/data/adb/magisk/busybox
[ -e /proc/self/reclaim ] && [ -d /acct/uid_0 ] || exit 0
renice -n 19 -p $$ >/dev/null 2>&1
# lê o smaps e lista os trechos com memória própria do app: "início tamanho"
PEDACOS='function hex(s, i,n) { n=0; for(i=1;i<=length(s);i++) n=n*16+index("0123456789abcdef",substr(s,i,1))-1; return n }
/^[0-9a-f]+-[0-9a-f]+ / { split($1,x,"-"); next }
/^Anonymous:/ && $2>=64 { f=hex(x[2]); for(i=hex(x[1]);i<f;i+=131072) printf "%.0f %.0f\n", i, (f-i<131072?f-i:131072) }'
memoria() { m=0; while read n v u; do [ "$n" = VmRSS: ] && { m=$v; break; }; done 2>/dev/null < $1/status; }
livre() { f=0; while read n v u; do [ "$n" = SwapFree: ] && { f=$v; break; }; done < /proc/meminfo; }
set -A fundo; set -A quando; set -A depois; : > $REG
while sleep $INTERVALO; do
    for q in /acct/uid_1????/pid_*; do      # só os processos de apps
        p=${q##*_}; q=/proc/$p; a=; read a 2>/dev/null < $q/oom_score_adj || continue
        [ "${a:-0}" -ge 500 ] || { fundo[$p]=0; continue; }
        fundo[$p]=$((${fundo[$p]:-0}+1)); [ ${fundo[$p]} -ge 3 ] || continue      # espera uns 40 s em segundo plano
        memoria $q; [ $m -gt $MINIMO ] || continue
        [ -n "${quando[$p]}" ] && { [ $((SECONDS-quando[$p])) -lt $PAUSA ] || [ $m -lt $((depois[$p]+60000)) ]; } && continue
        livre; [ $f -gt $FOLGA ] || continue
        r=$m; [ -n "$SECO" ] || $BB awk "$PEDACOS" $q/smaps 2>/dev/null | while read i t; do echo "$i $t" > $q/reclaim; done 2>/dev/null
        memoria $q; quando[$p]=$SECONDS; depois[$p]=$m
        echo "$(date '+%d/%m %T') $(tr '\0' ' ' 2>/dev/null < $q/cmdline | cut -d' ' -f1) (prioridade $a): $((r/1024)) -> $((m/1024)) MB${SECO:+ (só simulado)}" >> $REG
    done
done
