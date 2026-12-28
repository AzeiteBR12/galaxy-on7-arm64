#!/system/bin/sh
# No fim do desligamento, pede ao kernel que feche o armazenamento.
# Esta ROM não espera para desmontar /data (ro.build.shutdown_timeout=0), e os módulos do Magisk a mantêm em uso.
# Sem isto, /data fica aberta em todo desligamento, e a partida seguinte refaz o diário do ext4.
# O "u" grava o que falta, limpa o diário e deixa tudo só para leitura.
# Quem usa o on7-pasta-ram.sh não precisa deste: ele faz o mesmo, depois de guardar a pasta.
# Desfazer: apagar este arquivo e reiniciar.
# o Magisk usa o busybox: troca para o shell do Android
[ -z "$KSH_VERSION" ] && exec /system/bin/sh "$0" "$@"
# estes dois só mudam no teste
FINAL=${FINAL:-sys.powerctl}; KERNEL=${KERNEL:-/proc/sysrq-trigger}
resetprop -w "$FINAL" "" >/dev/null 2>&1
# confere o valor: sem isso, uma falha do resetprop fecharia tudo com o celular em uso
[ -n "$(getprop "$FINAL")" ] && echo u > "$KERNEL"
