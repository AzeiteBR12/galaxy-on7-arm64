T=/data/local/tmp/on7-lant; M=/data/adb/modules/on7_lanterna; A=/system/vendor/lib/hw/camera.msm8916.so
[ -e $M ] && { echo "modulo ja existe"; exit 1; }
mkdir -p $M/system/vendor/lib/hw && cp $T/module.prop $T/post-fs-data.sh $T/service.sh $M/ && cp $T/camera.msm8916.so $M/system/vendor/lib/hw/ && cp $A $M/system/vendor/lib/hw/camera.on7original.so || exit 1
chmod 755 $M $M/system $M/system/vendor $M/system/vendor/lib $M/system/vendor/lib/hw $M/*.sh; chmod 644 $M/module.prop $M/system/vendor/lib/hw/*
chcon -R u:object_r:vendor_file:s0 $M/system
echo "modulo instalado"; ls -lZ $M/system/vendor/lib/hw
sh $M/post-fs-data.sh; ls -l /sys/class/camera/flash/rear_flash
stop qcamerasvr
mount -o bind $M/system/vendor/lib/hw/camera.msm8916.so $A && echo "teste ao vivo montado"
setprop ctl.restart media
