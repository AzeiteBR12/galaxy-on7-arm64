#!/system/bin/sh
# Ao ligar, o Bluetooth abre todo app que oferece lista de músicas, e isso causava ANR.
# Este script esconde a lista do app escolhido só enquanto o celular liga e a devolve depois:
# o botão "play" dos fones, com o app fechado, depende desse serviço.
# Desfazer: apagar este arquivo e rodar "pm enable" no serviço abaixo.
# o Magisk usa o busybox, cujo pidof encontra a si mesmo: troca para o shell do Android
[ -z "$KSH_VERSION" ] && exec /system/bin/sh "$0" "$@"
# MODELO: troque pelo pacote/serviço do seu app de música. Para achar:
#   cmd package query-services --brief -a android.media.browse.MediaBrowserService
S=com.exemplo.musica/com.exemplo.musica.ServicoDeMidia
case $S in com.exemplo.*) echo "preencha o serviço em S"; exit 1;; esac
until cmd package list packages >/dev/null 2>&1; do sleep 1; done
pm disable $S >/dev/null 2>&1
until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 2; done
sleep ${ESPERA:-75}
# devolver fecha o app se ele estiver aberto: espera ele sair
while pidof ${S%%/*} >/dev/null; do sleep 60; done
pm enable $S >/dev/null 2>&1
