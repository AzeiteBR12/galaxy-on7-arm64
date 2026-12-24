#!/system/bin/sh
while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done
swapoff /dev/block/zram0 2>/dev/null
echo 1 > /sys/block/zram0/reset
printf lzo > /sys/block/zram0/comp_algorithm
# usa os 4 nucleos; tem que vir antes do disksize
echo 4 > /sys/block/zram0/max_comp_streams
echo 419430400 > /sys/block/zram0/disksize
mkswap /dev/block/zram0
swapon /dev/block/zram0
echo 100 > /proc/sys/vm/swappiness
# le so a pagina pedida (o padrao e 8 por vez)
echo 0 > /proc/sys/vm/page-cluster
