#!/system/bin/sh
# bloco de leitura do armazenamento em 512 KB (o padrão deste kernel é 2048)
# desfazer: apagar este arquivo e reiniciar
Q=/sys/block/mmcblk0/queue/read_ahead_kb
echo 512 > $Q
until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 5; done
sleep 30
echo 512 > $Q
