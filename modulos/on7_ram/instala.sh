M=/data/adb/modules/on7_ram
[ -e $M ] && { echo "modulo ja existe"; exit 1; }
mkdir -p $M/system/product/overlay/on7sempin || exit 1
cp /sdcard/Download/module.prop $M/ && cp /sdcard/Download/on7sempin.apk $M/system/product/overlay/on7sempin/ || exit 1
chmod -R 755 $M; chmod 644 $M/module.prop $M/system/product/overlay/on7sempin/on7sempin.apk
chcon -R u:object_r:system_file:s0 $M/system
setprop persist.log.tag V
echo ok; find $M -type f
