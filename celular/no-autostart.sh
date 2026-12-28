#!/system/bin/sh
# Desativa os receivers de boot de todos os apps (menos o framework "android" e o Relógio).
# Desfazer: su -c "sh /data/adb/service.d/no-autostart.sh desfazer", e depois apagar este script.
# Livres do bloqueio: ligam com o celular e não são fechados. Separe por espaço.
# MODELO: troque o primeiro pelo app que deve iniciar com o celular. Sem a troca, o script não faz nada.
LIVRES="com.exemplo.mensagens com.termux com.android.phone com.android.dialer com.android.server.telecom"
LISTA=${LISTA:-/data/adb/no-autostart.list}      # só muda no teste
if [ "$1" = desfazer ]; then
  [ -s $LISTA ] || { echo "nada para desfazer"; exit; }
  while read -r c; do pm enable "$c" </dev/null >/dev/null 2>&1; done < $LISTA
  echo "$(wc -l < $LISTA) itens devolvidos. Agora apague este script e reinicie."; rm -f $LISTA; exit
fi
case " $LIVRES" in *" com.exemplo."*) echo "antes, preencha LIVRES com os apps que devem iniciar com o celular"; exit 1;; esac
RE=$(echo "$LIVRES" | sed 's/\./\\./g; s/  */|/g')
run() {
  for a in BOOT_COMPLETED LOCKED_BOOT_COMPLETED QUICKBOOT_POWERON; do
    cmd package query-receivers --components -a android.intent.action.$a
  done 2>/dev/null | grep / | grep -vE "^(android|com\.android\.deskclock|$RE)/" | sort -u | while read -r c; do
    pm disable "$c" </dev/null >/dev/null 2>&1 && echo "$c" >> $LISTA
  done
  sort -u -o $LISTA $LISTA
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
