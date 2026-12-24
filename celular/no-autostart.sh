#!/system/bin/sh
# Desativa os receivers de boot de todos os apps (menos o framework "android" e o Relogio).
# Desfazer: apagar este script e dar "pm enable" em cada linha de /data/adb/no-autostart.list
# Livres do bloqueio: ligam com o celular e nao sao fechados. Separe por espaco.
# MODELO: troque o primeiro pelo app que deve iniciar com o celular.
LIVRES="com.exemplo.mensagens com.termux com.android.phone com.android.dialer com.android.server.telecom"
RE=$(echo "$LIVRES" | sed 's/\./\\./g; s/  */|/g')
run() {
  for a in BOOT_COMPLETED LOCKED_BOOT_COMPLETED QUICKBOOT_POWERON; do
    cmd package query-receivers --components -a android.intent.action.$a
  done 2>/dev/null | grep / | grep -vE "^(android|com\.android\.deskclock|$RE)/" | sort -u | while read -r c; do
    pm disable "$c" </dev/null >/dev/null 2>&1 && echo "$c" >> /data/adb/no-autostart.list
  done
  sort -u -o /data/adb/no-autostart.list /data/adb/no-autostart.list
}
until cmd package list packages >/dev/null 2>&1; do sleep 1; done
run
# apps podem reativar o proprio receiver durante o uso; repete apos o boot
[ "$1" = now ] && exit
until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 5; done
sleep 60
for p in $(cmd package list packages -3 | cut -d: -f2); do
  case " $LIVRES " in *" $p "*) continue ;; esac
  am force-stop "$p" </dev/null
done
run
