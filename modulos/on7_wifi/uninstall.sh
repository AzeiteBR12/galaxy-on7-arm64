#!/system/bin/sh
# O Magisk roda isto no reinício que remove o módulo. Só um ajuste fica guardado no Android; o resto some sozinho.
( until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 3; done; settings delete global wifi_score_params ) > /dev/null 2>&1 &
