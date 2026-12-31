# Ajustes no Android

Cada ajuste é independente: use só os que quiser. Todos precisam do Magisk.

Nesta página: [instalar um script](#instalar-um-script) · [pasta na RAM](#uma-pasta-na-ram) · [app que grava sem parar](#um-app-que-grava-as-preferências-sem-parar) · [compilação da madrugada](#compilação-refeita-toda-noite-por-causa-do-lsposed-paliativo) · [registros](#registros-desligados) · [vídeo](#vídeo) · [Wi-Fi fraco](#wi-fi-com-sinal-fraco-opcional) · [bloco de leitura](#por-que-512-kb) · [módulos](#módulos-do-magisk) · [medidas](#medidas)

## Os scripts

| Assunto | Script | O que faz |
|---|---|---|
| Memória | `zram.sh` | ZRAM de 640 MB com lzo e 4 fluxos; lê do swap só a página pedida |
| Memória | `on7-comprime.sh` | manda para a ZRAM os apps que foram para segundo plano |
| Armazenamento | `on7-bloco.sh` | bloco de leitura em 512 KB |
| Armazenamento | `on7-fecha.sh` | fecha o armazenamento no fim do desligamento |
| Armazenamento | `on7-saude.sh` | avisa por notificação se o chip piorar |
| Armazenamento | `on7-registros.sh` | desliga os registros do Android (logcat), mesmo com o LSPosed |
| Armazenamento | `on7-pasta-ram.sh` | **modelo:** mantém na RAM uma pasta que um app regrava sem parar; também fecha o armazenamento, então não use junto com o `on7-fecha.sh` |
| Bateria | `on7-tensao.sh` | avisa por notificação se a tensão cair demais, mesmo com carga na tela |
| Apps | `no-autostart.sh` | **modelo:** impede que os apps iniciem sozinhos, menos os da lista `LIVRES` |
| Apps | `on7-compila.sh` | paliativo: não compila de madrugada os apps cujo resultado o LSPosed apaga; depende do Android híbrido |

- **Servem para qualquer On7 com esta ROM:** `zram.sh`, `on7-comprime.sh`, `on7-bloco.sh`, `on7-fecha.sh` e `on7-saude.sh`.
- **Os modelos** precisam ser preenchidos antes. Sem isso, eles não fazem nada.
- Mais detalhes: [memória](memoria.md), [armazenamento e bateria](armazenamento.md).

## Instalar um script

No computador, com o celular no adb:

```sh
S=zram.sh       # o script escolhido
adb push celular/$S /data/local/tmp/
adb shell "su -c 'cp /data/local/tmp/$S /data/adb/service.d/ && chmod 755 /data/adb/service.d/$S'"
adb reboot
```

Para desfazer, apague o arquivo e reinicie: `adb shell "su -c 'rm /data/adb/service.d/zram.sh'"`. O `no-autostart.sh` é a exceção: antes de apagá-lo, rode-o com a palavra `desfazer`.

O Magisk roda esses arquivos com o busybox, em que `pidof` e `tune2fs` se comportam de outro jeito. Por isso alguns trocam para `/system/bin/sh` logo no início.

`celular/testes/` tem os testes: `computador.sh` roda em qualquer Linux, e `desligamento.sh`, no celular, com pastas e avisos falsos.

## Uma pasta na RAM

Um app de música regravava o arquivo da fila inteiro a cada 3 segundos. O `medidas/rastreia.sh` mostrou qual era, e o `on7-pasta-ram.sh` resolveu:

| Com a música tocando | Antes | Depois |
|---|---|---|
| Gravado no armazenamento pelo app | 2 GB por hora | 0,007 GB por hora |

O script põe um `tmpfs` de até 24 MB sobre a pasta antes de o app abrir. A cada 30 minutos, e quando o celular é desligado ou reiniciado, ele copia para o armazenamento só o que mudou. Se o aparelho apagar de repente, a pasta volta ao que era na última cópia.

O acesso à pasta original precisa ser isolado com `mount --make-private`. Sem isso, o `tmpfs` cobre também esse acesso, e as cópias se perdem.

A cópia periódica e a do desligamento foram testadas em pastas falsas, com `celular/testes/desligamento.sh`; com o app real, foi medida a gravação durante 3 minutos e meio de música.

A primeira versão só guardava a pasta quando o desligamento era pelo menu. Agora ela também guarda no comando `reboot`, que não dá o primeiro aviso.

## Um app que grava as preferências sem parar

Outro app de música regravava as preferências cerca de uma vez por segundo, e cada gravação ia na hora para o chip. Sozinho, ele aparecia em 72% das transações do diário do ext4.

`lsposed/grava-menos` é um modelo de módulo do LSPosed que segura essas gravações: cada arquivo vai para o chip no máximo uma vez a cada 5 segundos, e na hora em que a pessoa sai da tela do app. Na memória, os valores continuam sempre atuais.

| Gravações forçadas (`fsync`) em 150 s de música | Antes | Depois |
|---|---|---|
| do app | 180 | 60 |
| do sistema todo | 283 | 144 |

Para usar:

1. Troque `com.exemplo.musica` pelo pacote do app em `AndroidManifest.xml` e em `Hook.java`.
2. Compile com `FERRAMENTAS=<build-tools> ANDROID_JAR=<android.jar da API 29> lsposed/compila.sh grava-menos`.
3. Instale o `grava-menos.apk`, ative-o no LSPosed e reabra o app.

**Limites.** `commit()` também é adiado e responde "gravado" antes de gravar. Se o app for morto de repente, os últimos segundos se perdem. Não use em apps que guardam nas preferências algo que não pode voltar no tempo.

`teste/testa.sh` roda o código no computador, 100 vezes mais rápido. Foi ele que mostrou um defeito da primeira versão: cada saída da tela deixava uma gravação a mais agendada, e a economia sumia aos poucos. No celular, a versão corrigida ficou em uma gravação a cada 5,0 segundos depois de 6 saídas, e continuou assim com o app aberto por 2 h 50 min.

O LSPosed 2.2.3 funciona no Android híbrido, mas só alcança os apps de 32 bits.

## Compilação refeita toda noite por causa do LSPosed (paliativo)

De madrugada, na tomada, o Android compila os apps mais usados para eles abrirem mais rápido. Com o LSPosed, todo app da lista (escopo) de algum módulo perdia esse resultado assim que abria, e na noite seguinte o trabalho recomeçava. Um único app de mensagens gravava 890 MB por noite, sem ganho nenhum.

O rastreio das exclusões no ext4 mostrou que quem apaga é o `lspd`, o serviço do LSPosed. Com o SELinux permissivo, de que esta ROM precisa, ele desliga o próprio compilador e não aceita nenhum código compilado nesses apps.

O `on7-compila.sh` lê o escopo a cada partida e faz o Android pular esses apps: a tentativa acaba em 1 segundo, sem gravar nada. Os outros continuam sendo compilados. Ele depende do Android híbrido.

**É um paliativo.** Os apps do escopo continuam rodando sem compilação, mais pesados. Deixe na lista de cada módulo só os apps que precisam dele; quem sai volta a ser compilado depois de reiniciar.

## Registros desligados

O `on7-registros.sh` faz `setprop log.tag S`. Com música tocando, o logcat caiu de 163 linhas em 10 segundos para nenhuma.

O caminho mais conhecido, `persist.log.tag`, não serve com o LSPosed: ele apaga essa propriedade em menos de 1 segundo. Em `log.tag` ele não mexe.

Para depurar, ligue só o que interessa, por exemplo `setprop log.tag.NOME V`. Os registros dos módulos dentro do LSPosed também param; os módulos continuam funcionando.

## Vídeo

O Snapdragon 410 abre H.264 num bloco próprio para isso (Venus), mas não VP9 nem AV1. Nesses dois formatos, o processador faz todo o trabalho.

O teste foi com o YouTube modificado pelo [Morphe](https://github.com/MorpheApp/morphe-patches), usando os patches oficiais do projeto deles, e ajustado para pedir só H.264. Foram registradas 11 aberturas de vídeo. O decodificador por software ficou parado em todas; em 10 delas o Android mostrou o do chip (`OMX.qcom.video.decoder.avc`), e na outra o nome não apareceu.

O YouTube também grava o vídeo no armazenamento enquanto toca: foram 337 MB em cerca de 15 minutos, em 1080p a 60 quadros. A tela do On7 é 720p, então 720p mostra praticamente o mesmo e grava menos. Essa economia ainda não foi medida.

Para ver quem abriu cada vídeo: `dumpsys media.resource_manager`. Para ver quanto cada app gravou por hora: `dumpsys storaged --hours 24 --threshold 0`.

## Wi-Fi com sinal fraco (opcional)

**Este ajuste não é obrigatório.** É uma questão de preferência: nada no projeto depende dele, e sem ele o Wi-Fi funciona como na ROM. Só vale a pena se o seu cai com sinal fraco.

O Wi-Fi caía com metade do sinal, quando ainda dava para usar. O `medidas/wifi-gravador.sh` mostrou duas causas:

1. O Android desliga a rede se o roteador deixa de responder a 5 perguntas seguidas, o que leva menos de 4 segundos (`IpReachabilityMonitor`).
2. Abaixo de -76 dBm, o rádio passa a procurar outros roteadores, e o atual se perde logo em seguida.

O módulo `on7_wifi` corrige as duas. Foram três voltas pela casa até um ponto de sinal ruim, somando um ajuste de cada vez:

| Ajustes | Conectado abaixo de -76 dBm | Sem Wi-Fi depois da queda |
|---|---|---|
| só o `wifi_score_params` | 5 s | 24 s |
| + a demora do roteador não derruba a rede | 2 s | 12 s |
| + busca por outros roteadores só abaixo de -90 dBm | 45 s | 5 s |

Foi uma volta por etapa, então os tempos são uma indicação, não uma média. Os dados móveis estavam desligados; nesse caso o `wifi_score_params` não tem efeito.

**O limite que sobra é do aparelho.** De -78 dBm para baixo, o roteador respondeu de 0 a 8% das vezes: o celular ainda o ouvia, mas o contrário não.

**Com os dados móveis ligados**, o Android troca o Wi-Fi pelo 4G abaixo de -83 dBm, como no padrão. O módulo só encurta a previsão de sinal que ele usa para decidir, de 15 para 5 segundos.

**Não use com vários roteadores ou repetidores de mesmo nome.** O celular demoraria a passar para o mais próximo.

## O que não funcionou

Esconder o `MediaBrowserService` de um app de música enquanto o celular liga evita que o Bluetooth o abra, mas quebra o app se alguém apertar play no fone nesse intervalo. O script que fazia isso foi retirado. Em apps cujo botão de mídia não depende desse serviço, ele pode ser desativado com `pm disable`.

## Por que 512 KB

Teste com dois programas disputando o armazenamento (`medidas/disputa.sh`) e leitura contínua de um arquivo grande (`medidas/seq.sh`):

| Bloco | Espera dos outros programas | Leitura contínua |
|---|---|---|
| 128 KB | 105 ms | 94 MB/s |
| 256 KB | 115 ms | 113 MB/s |
| **512 KB** | 127 ms | 126 MB/s |
| 1 MB | 237 ms | 124 MB/s |
| 2 MB (padrão) | 416 ms | 125 MB/s |

## Módulos do Magisk

- **`on7_ram`**: esvazia a lista do PinnerService, que prendia cerca de 100 MB de RAM. O `system.prop` faz o Android compilar em modo leve os apps usados por outros. No microG, a leitura a cada abertura caiu de 115 para 48 MB. Para instalar, copie `on7sempin.apk` (da [v1.0](https://github.com/AzeiteBR12/galaxy-on7-arm64/releases/tag/v1.0)), `module.prop`, `system.prop` e `instala.sh` para uma pasta do celular, rode `su -c "sh /caminho/instala.sh"` e reinicie.
- **`on7_lanterna`**: acende a lanterna direto no LED, conserta a câmera que não abre, ou que abre sem lente e sem flash, e faz a foto chegar aos outros apps. Repassa o resto à biblioteca original e, sem o driver da câmera no kernel, oferece só a lanterna. Veja [camera.md](camera.md). Para instalar, compile com `compila.sh` (ou use o pacote da versão), copie `camera.msm8916.so`, `module.prop`, `service.sh` e `instala.sh` para uma pasta do celular e rode `su -mm -c "sh /caminho/instala.sh"`. Funciona porque o SELinux desta ROM está em modo permissivo.
- **`on7_wifi`** (opcional): segura o Wi-Fi com sinal fraco, como explicado acima. O instalador copia o arquivo de configuração do rádio que já está no celular e muda duas linhas; o original não é alterado. Para instalar, compile com `compila.sh` (ou use o pacote da versão), copie `radiocmd`, `module.prop`, `service.sh`, `uninstall.sh` e `instala.sh` para uma pasta do celular e rode `su -mm -c "sh /caminho/instala.sh"`. O Wi-Fi desliga e liga uma vez. Se trocar de ROM, instale de novo.

## Medidas

Os scripts que rodam no computador leem da variável `ON7` o endereço do adb:

```sh
export ON7=<ip:porta ou serial>
medidas/medir.sh marca teste      # começo
medidas/medir.sh le teste         # o que mudou desde então
medidas/rastreia.sh 60            # quem grava no armazenamento
```

`mede.sh` e `disputa.sh` medem o microG, ou outro app indicado em `APP` e `PROVEDOR`.

`mede.sh`, `disputa.sh` e `seq.sh` rodam no celular e esperam os programas `solta` e `carga` em `/data/local/tmp/on7-medidas/`. Para compilar cada um: `zig cc -target aarch64-linux-musl -O2 -static -s solta.c -o solta`.
