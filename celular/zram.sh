#!/system/bin/sh
# ZRAM de 640 MB com lzo e 4 fluxos. Com 1,4 GB de RAM, é ela que segura os apps em segundo plano.
# A comparação com 400 MB está em docs/memoria.md. Desfazer: apagar este arquivo e reiniciar.
while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done
swapoff /dev/block/zram0 2>/dev/null
echo 1 > /sys/block/zram0/reset
printf lzo > /sys/block/zram0/comp_algorithm
# usa os 4 núcleos; tem que vir antes do disksize
echo 4 > /sys/block/zram0/max_comp_streams
echo 671088640 > /sys/block/zram0/disksize
mkswap /dev/block/zram0
swapon /dev/block/zram0
echo 100 > /proc/sys/vm/swappiness
# lê só a página pedida (o padrão é 8 por vez)
echo 0 > /proc/sys/vm/page-cluster
