#!/system/bin/sh
S=/data/local/tmp/on7-sel; D=$S/raiz
[ "$(id -u)" = 0 ] && [ -x $S/seletor ] && [ -x $S/falso ] || { echo "rode como root, com seletor e falso compilados em $S"; exit 1; }
roda() {
    mkdir -p $D && mount -t tmpfs tmpfs $D || return 1
    mkdir $D/a $D/t && cp $S/seletor $D/init && cp $S/falso $D/a/init && cp $S/falso $D/t/init && : > $D/t/sou_twrp
    chmod 755 $D/init $D/a/init $D/t/init
    chroot $D /init
    umount $D/sys 2>/dev/null; umount $D
}
r=$(roda 2>&1); echo "$r"
n=0
while [ $n -lt 25 ]; do
    case "$r" in *"lado=twrp"*) break ;; esac
    sleep 2; r=$(roda 2>&1); n=$((n+1))
done
echo "--- com Volume+:"; echo "$r"
