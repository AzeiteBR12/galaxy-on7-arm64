#!/system/bin/sh
# o init.qcom.rc entrega o LED ao grupo radio; o serviço de câmera precisa dele no grupo camera
# (números em vez de nomes: o Magisk roda isto com o busybox)
L=/sys/class/camera/flash/rear_flash
libera() { [ -e $L ] && chown 1000:1006 $L && chmod 0220 $L; }
libera
until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 3; done
libera
# sem driver de câmera no kernel, o qcamerasvr só fica caindo e voltando
[ -e /dev/media0 ] || [ -e /dev/media1 ] || stop qcamerasvr
