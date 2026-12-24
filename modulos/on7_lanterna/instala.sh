#!/system/bin/sh
# Instala ou atualiza o módulo e o põe no ar sem reiniciar o celular. Desfaz se o serviço de câmera ficar instável.
# Deixe na mesma pasta: camera.msm8916.so, module.prop e service.sh. Rode com: su -mm -c "sh /caminho/instala.sh"
T=$(cd "$(dirname "$0")" && pwd)
M=${M:-/data/adb/modules/on7_lanterna}; H=$M/system/vendor/lib/hw
A=${A:-/vendor/lib/hw/camera.msm8916.so}; O=$H/camera.on7original.so
morre() { echo "ERRO: $*"; exit 1; }

case "$(getprop ro.product.device)" in o7*) ;; *) morre "este módulo é só para o Galaxy On7 (o7prolte)";; esac
for f in camera.msm8916.so module.prop service.sh; do [ -s $T/$f ] || morre "falta $f em $T"; done
ls -l /proc/$(/system/bin/pidof mediaserver)/fd | grep -qE '/dev/video[23]$' && morre "a câmera está em uso, feche o app"

mkdir -p $H || morre "não criei $M"
if [ ! -s $O ]; then        # guarda a biblioteca da ROM só na primeira vez
    grep -q On7 $A && morre "a biblioteca no lugar já é deste projeto e falta a original"
    cp $A $O || morre "não copiei a biblioteca original"
fi
rm -f $M/anterior.so; [ -s $H/camera.msm8916.so ] && cp $H/camera.msm8916.so $M/anterior.so
# troca por nome: gravar por cima corromperia a biblioteca que está em uso
poe() { cp $1 $2.novo && chmod $3 $2.novo && mv $2.novo $2 || morre "não gravei $2"; }
poe $T/camera.msm8916.so $H/camera.msm8916.so 644; poe $T/module.prop $M/module.prop 644; poe $T/service.sh $M/service.sh 755
rm -f $M/post-fs-data.sh    # versão 1
chmod 755 $M $M/system $M/system/vendor $M/system/vendor/lib $H; chmod 644 $O; chcon -R u:object_r:vendor_file:s0 $M/system
chown 1000:1006 /sys/class/camera/flash/rear_flash

troca() { umount -l $A 2>/dev/null; mount -o bind $1 $A && [ "$(stat -c %s $A)" = "$(stat -c %s $1)" ]; }
reinicia() { setprop ctl.restart media; sleep 8; p=$(/system/bin/pidof mediaserver); sleep 3; [ -n "$p" ] && [ "$p" = "$(/system/bin/pidof mediaserver)" ]; }
if troca $H/camera.msm8916.so && reinicia && dumpsys media.camera 2>/dev/null | grep -q "Has a flash unit: true"; then
    rm -f $M/anterior.so; echo "Pronto: módulo instalado e no ar, flash reconhecido."
elif [ -s $M/anterior.so ]; then
    mv $M/anterior.so $H/camera.msm8916.so; troca $H/camera.msm8916.so; reinicia; morre "ficou instável; voltei à versão anterior"
else
    umount -l $A; touch $M/disable; reinicia; morre "ficou instável; desliguei o módulo"
fi
