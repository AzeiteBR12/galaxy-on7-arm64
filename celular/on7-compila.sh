#!/system/bin/sh
# Não compila os apps que estão na lista (escopo) do LSPosed. Com o SELinux permissivo, o LSPosed apaga o código
# compilado deles assim que abrem, e o Android compilava tudo de novo toda noite: 890 MB gravados só com um deles.
# Os outros apps continuam sendo compilados. A lista é lida a cada partida; tirou um app do LSPosed, ele volta a compilar.
# Desfazer: apagar este arquivo e reiniciar.
# o Magisk usa o busybox: troca para o shell do Android
[ -z "$KSH_VERSION" ] && exec /system/bin/sh "$0" "$@"
# estes só mudam no teste
BANCO=${BANCO:-/data/adb/lspd/config/modules_config.db}; NOVO=${NOVO:-/dev/on7-escolhe}; ALVO=${ALVO:-/apex/com.android.runtime/bin/dex2oat}
D=/system/on7-dex2oat; [ -x $D/dex2oat.rom ] && [ -f $BANCO ] || exit 0
until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 5; done
# espera o seletor do Android híbrido entrar no lugar, para ficar por cima dele
k=0; until cmp -s $D/escolhe $ALVO || [ $((k+=1)) -gt 60 ]; do sleep 3; done; cmp -s $D/escolhe $ALVO || exit 0
L=$(sqlite3 "file:$BANCO?mode=ro" "select distinct s.app_pkg_name from scope s join modules_state m on m.module_pkg_name=s.module_pkg_name where m.enabled=1" 2>/dev/null)
F=; for p in $L; do case $p in *[!A-Za-z0-9._]*|system|android) continue;; esac; F="$F|--oat-location=/data/app/$p-*"; done; [ -n "$F" ] || exit 0
{
    echo '#!/system/bin/sh'; echo '# gerado por on7-compila.sh a cada partida'
    echo 'for a in "$@"; do case $a in'; echo "${F#?}) exit 1 ;;"; echo 'esac; done'; tail -n +2 $D/escolhe
} > $NOVO; chmod 755 $NOVO; chcon u:object_r:dex2oat_exec:s0 $NOVO
sh -n $NOVO && mount -o bind $NOVO $ALVO
