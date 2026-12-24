#!/system/bin/sh
# o servico de camera (grupo camera) precisa poder escrever no LED
L=/sys/class/camera/flash/rear_flash
[ -e $L ] && chown system:camera $L && chmod 0220 $L
