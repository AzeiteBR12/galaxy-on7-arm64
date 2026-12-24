#!/system/bin/sh
# sem driver de camera no kernel, o qcamerasvr so fica caindo e voltando
until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 3; done
[ -e /dev/media0 ] || [ -e /dev/media1 ] || stop qcamerasvr
