# Scrcpy sem fila

> **In English:** [ScrcpyForAndroid](https://github.com/zwc456baby/ScrcpyForAndroid) mirrors one phone on another. While gaming, its delay kept growing, the picture could freeze for good, and only one finger worked. This LSPosed module stamps each frame with a real time so Android can drop the old ones, sends the video straight to the server port instead of through an ADB nested inside the app, never discards a key frame for being late, survives the decoder swap when the mirrored screen rotates, and sends the right position for every finger. On a Snapdragon 410, the delay went from 110–190 ms and rising to about 75 ms and steady. Made for app version 1.5.1; the November 2026 code has the same bugs.

O [ScrcpyForAndroid](https://github.com/zwc456baby/ScrcpyForAndroid) mostra e controla um celular na tela de outro. Aqui ele serve para usar, pelo On7, um celular com a tela queimada. Em jogos o atraso crescia sem parar, a imagem às vezes congelava de vez, e só um dedo funcionava. O módulo `lsposed/scrcpy-sem-fila` corrige isso sem mudar o app.

## Resultado

Tempo entre o celular espelhado desenhar uma imagem e ela aparecer no On7. Imagem de teste a 60 quadros por segundo, em 1280x720 e 6 Mbps, pelo cabo:

| | Sem o módulo | Com o módulo |
|---|---|---|
| No começo | uns 110 ms | uns 75 ms |
| Depois de 15 a 25 segundos | 170 a 190 ms | uns 75 ms |
| Quadros por segundo na tela | 59 a 60 | 58 a 59 |

Com o módulo, foram dois minutos e meio seguidos sem o atraso subir. Numa das cinco rodadas, com o On7 terminando uma instalação, apareceram 54 quadros por segundo.

Baixar a resolução para 800x448 ajudava pouco: o atraso começava menor e crescia do mesmo jeito.

Dois outros testes, também pelo cabo:

- **Girar a tela** do celular espelhado, como ao entrar e sair de um jogo: 14 giros seguidos, e a imagem continuou viva em todos.
- **Conexão ruim:** com 60 ms de atraso acrescentados de propósito, a imagem seguiu normal, só 60 ms mais tarde. Depois de uma parada de 2 segundos, voltou ao presente em cerca de meio segundo.

O número não inclui o toque nem o tempo do próprio jogo. Falta repetir a medida com um jogo de verdade.

## O que estava errado

As linhas citadas são da versão 1.5.1. O código de novembro de 2026, já na 1.7.0, tem os mesmos defeitos.

**O atraso que crescia.** Cada quadro [vai para a tela com hora zero](https://github.com/zwc456baby/ScrcpyForAndroid/blob/a7927a00e5ab860e52974153d343c95a0951e55b/app/src/main/java/org/client/scrcpy/Scrcpy.java#L466-L467). Para o Android, isso quer dizer "mostre todos, um por vez". Se dois chegam juntos, forma-se uma fila que não se desfaz mais, porque o jogo e a tela correm os dois a 60 quadros por segundo. O módulo dá a cada quadro uma hora marcada, com espera de no máximo 17 ms; quem passar disso toma o lugar do anterior.

**O caminho torto.** O vídeo passava por um ADB dentro do app, que manda um pedaço e espera a confirmação: 1 em cada 100 quadros chegava mais de 40 ms atrasado. Direto na porta do servidor (7007), esse valor cai para 31 ms. O app também [dormia 5 ms](https://github.com/zwc456baby/ScrcpyForAndroid/blob/a7927a00e5ab860e52974153d343c95a0951e55b/app/src/main/java/org/client/scrcpy/Scrcpy.java#L504) sempre que não havia dado; agora acorda quando ele chega.

**A imagem que congelava ao pesar.** A cada 10 segundos vem um quadro completo. Se ele demorar mais que o limite do app (30 a 100 ms, contados do primeiro quadro da conexão), o app [o joga fora e para de mostrar os seguintes](https://github.com/zwc456baby/ScrcpyForAndroid/blob/a7927a00e5ab860e52974153d343c95a0951e55b/app/src/main/java/org/client/scrcpy/Scrcpy.java#L456-L463) até vir outro em dia. Quem conecta com o celular parado e depois abre um jogo pode nunca mais receber um em dia. O módulo não joga fora nenhum quadro completo, e só pula adiante quando o atraso passa de meio segundo de verdade.

**A imagem que morria ao girar.** Quando a tela gira, o app troca de decodificador. Se a troca pega a espera pelo próximo quadro no meio, o Android devolve um erro, e [a linha do vídeo termina calada](https://github.com/zwc456baby/ScrcpyForAndroid/blob/a7927a00e5ab860e52974153d343c95a0951e55b/app/src/main/java/org/client/scrcpy/decoder/VideoDecoder.java#L105-L128); sem ela, o app trava para sempre na entrada do decodificador. O módulo trata esse erro como "nada pronto ainda" e segue com o decodificador novo.

**Só um dedo.** Do segundo dedo em diante, o app [manda a posição do primeiro](https://github.com/zwc456baby/ScrcpyForAndroid/blob/a7927a00e5ab860e52974153d343c95a0951e55b/app/src/main/java/org/client/scrcpy/Scrcpy.java#L188), e o botão embaixo dele nunca é apertado. O servidor já entendia vários; o módulo manda a posição certa. Há um [pedido aberto](https://github.com/zwc456baby/ScrcpyForAndroid/issues/1) sobre isso no projeto do app.

Do atraso que sobra, 12 ms são o On7 abrindo cada quadro e uns 10 ms são a espera marcada. O resto é o celular espelhado comprimindo a imagem e as duas telas, que só trocam de quadro a cada 16,7 ms.

## Instalar

1. Baixe o `scrcpy-sem-fila-v1.5.apk` e o `SHA256SUMS` da [v1.4](https://github.com/AzeiteBR12/galaxy-on7-arm64/releases/tag/v1.4) e confira com `sha256sum -c SHA256SUMS`.
2. Instale-o no celular que mostra a imagem. Ele precisa ter o LSPosed.
3. No LSPosed, ative "On7: scrcpy sem fila". O app já vem marcado na lista.
4. Feche e abra o scrcpy. Não precisa reiniciar.

Se preferir compilar, use `FERRAMENTAS=<build-tools> ANDROID_JAR=<android.jar da API 29> lsposed/compila.sh scrcpy-sem-fila`. A assinatura será outra, então desinstale antes o que veio pronto.

Para desfazer, desative o módulo e reabra o app. Sem o caminho direto, o módulo deixa o app usar o de sempre; isso está no código, mas ainda não foi testado.

## Pelo cabo, sem depender do Wi-Fi

Com os dois celulares no computador, o vídeo pode ir só pelo USB. Na ida e volta de um pacote, o cabo levou 4 ms, e no pior caso 11; o Wi-Fi levou 13, e no pior caso 73.

```sh
A=<serial do celular espelhado>; B=<serial do celular que mostra>   # veja em: adb devices
adb -s $A tcpip 5555
adb -s $A forward tcp:6555 tcp:5555 && adb -s $B reverse tcp:5556 tcp:6555   # conexão do app
adb -s $A forward tcp:7010 tcp:7007 && adb -s $B reverse tcp:7010 tcp:7010   # vídeo direto, usado pelo módulo
```

No app, use o endereço `127.0.0.1:5556`. Os caminhos somem quando um dos cabos sai. **Desconfie do cabo:** um que mal passava dados deixou o atraso em meio segundo, sem nenhum erro no app.

## Pelo Wi-Fi

O celular espelhado cochila entre um pacote e outro para poupar bateria, e isso atrasa cada toque. Com a economia desligada nele, a resposta média caiu de 67 para 5 ms, e a pior, de 221 para 9:

```sh
su -c "cmd wifi force-hi-perf-mode enabled"    # vale até reiniciar; "disabled" desfaz
```

O comando foi testado no Android 16. Nas duas medições pelo Wi-Fi houve uma travada de 1,6 segundo, com e sem o caminho direto; o roteador usado travou de vez no mesmo dia, então falta repetir com outro.

## Limites

- **Só foi testado com a versão 1.5.1 do app.** Em outra, os nomes internos podem ter mudado, e aí o módulo não age.
- Conta com uma tela de 60 Hz, como a do On7.
- O servidor do app abre a porta 7007 para a rede, com ou sem o módulo, e aceita a primeira conexão que chegar. Use em rede de confiança.
- Nesta ROM, os apps marcados no LSPosed rodam sem compilação; veja [celular.md](celular.md#compilação-refeita-toda-noite-por-causa-do-lsposed-paliativo). Para o scrcpy não fez diferença nas medições.
