#!/system/bin/sh
# Reproduz a câmera que abre "cega" (sem lente e sem flash) e mostra o que cada biblioteca faz. Não acende a luz.
# Uso: su -mm -c "sh /caminho/cega.sh <biblioteca> <nome da peça> ..."   peças: s5k3l2xx msm_eeprom msm_flash msm_sensor_init "qcom,actuator 1-0018"
T=$(cd "$(dirname "$0")" && pwd); chmod 755 $T/prova; L=$1; shift; N=
[ "$(dumpsys media.camera | grep -A1 'Active Camera Clients' | tail -1)" = "[]" ] || { echo "a câmera está em uso: não mexo"; exit 1; }
trap '[ -n "$N" ] && [ -e "$N.guardado" ] && mv "$N.guardado" "$N"' EXIT INT TERM
for nome in "$@"; do
    N=; for v in /sys/class/video4linux/*; do [ "$(cat $v/name)" = "$nome" ] && N=/dev/${v##*/}; done
    if [ "$nome" = nada ]; then echo "##### nada escondido"; stop qcamerasvr; sleep 1; start qcamerasvr; sleep 3
    else [ -n "$N" ] || { echo "não achei $nome"; continue; }
        # o serviço desiste da peça se o arquivo dela não aparecer em 500 ms
        echo "##### $nome ($N) atrasada"; stop qcamerasvr; sleep 1; mv $N $N.guardado; start qcamerasvr; sleep 3; mv $N.guardado $N; fi
    setprop debug.on7.camera ""
    timeout 40 runcon u:r:mediaserver:s0 $T/prova $L sem-luz 2>&1 | grep -E 'abrir|flash|carregou|fechar' | tr -s ' '
    echo "consertos: [$(getprop debug.on7.camera)]"
done
