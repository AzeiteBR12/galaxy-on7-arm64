#!/system/bin/sh
# Silencia os registros do Android (logcat): menos trabalho para o processador e menos gravação no chip.
# Usa log.tag porque o LSPosed apaga persist.log.tag assim que alguém o define.
# log.tag some ao reiniciar, por isso este script roda a cada partida.
# Para depurar: setprop log.tag "" (ou só um assunto: setprop log.tag.NOME V).
# Para desfazer de vez: apagar este arquivo e reiniciar.
setprop log.tag S
