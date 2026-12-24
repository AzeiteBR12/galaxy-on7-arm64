#!/system/bin/sh
# O limite do rádio está no arquivo que este módulo troca (system/etc/firmware/wlan/prima).
# Aqui ficam os dois ajustes do próprio Android; o primeiro se perde a cada reinício.
until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 3; done

# 1. a demora do roteador em responder deixa de derrubar a conexão
for i in 1 2 3 4 5 6; do
    cmd wifi set-ipreach-disconnect disabled
    cmd wifi get-ipreach-disconnect | grep -q false && break
    sleep 5
done

# 2. com os dados móveis ligados, troca de rede pelo sinal previsto para daqui a 5 s, e não a 15 s
V="horizon=5,nud=0"
[ "$(settings get global wifi_score_params)" = "$V" ] || settings put global wifi_score_params "$V"
