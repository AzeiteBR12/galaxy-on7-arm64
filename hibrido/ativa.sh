#!/system/bin/sh
# Android hibrido do On7 (instalado por hibrido.sh). So age no kernel arm64.
case "$(uname -r)" in *-on7-arm64*) ;; *) exit 0 ;; esac
[ -x /system/bin/app_process64 ] || exit 0
resetprop -n ro.product.cpu.abilist armeabi-v7a,armeabi,arm64-v8a
resetprop -n ro.product.cpu.abilist64 arm64-v8a
resetprop -n dalvik.vm.isa.arm64.variant cortex-a53
resetprop -n dalvik.vm.isa.arm64.features default
# Compilador com arm64: entra por cima do dex2oat so depois do boot
if [ -x /system/on7-dex2oat/escolhe ]; then
    ( while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 5; done
      mount -o bind /system/on7-dex2oat/escolhe /apex/com.android.runtime/bin/dex2oat ) >/dev/null 2>&1 &
fi
setprop sys.on7.arm64 1
