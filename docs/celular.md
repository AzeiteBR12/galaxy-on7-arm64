# Ajustes no Android

Os scripts de `celular/` vão em `/data/adb/service.d/`, com permissão 755. O Magisk os executa ao ligar. Para desfazer, apague o arquivo e reinicie, salvo quando o próprio script indica outro passo.

| Script | O que faz |
|---|---|
| `zram.sh` | ZRAM de 400 MB com lzo e 4 fluxos; lê do swap só a página pedida |
| `on7-bloco.sh` | bloco de leitura do armazenamento em 512 KB |
| `on7-saude.sh` | avisa por notificação se o chip de armazenamento piorar |
| `no-autostart.sh` | impede que os apps iniciem sozinhos, menos os da lista `LIVRES`, que você preenche |
| `on7-pasta-ram.sh` | modelo: mantém na RAM uma pasta que um app regrava sem parar |

O Magisk roda esses arquivos com o busybox, em que `pidof` e `tune2fs` se comportam de outro jeito. Por isso alguns trocam para `/system/bin/sh` logo no início.

## Uma pasta na RAM

Um app de música regravava o arquivo da fila inteiro a cada 3 segundos. O `medidas/rastreia.sh` mostrou qual era, e o `on7-pasta-ram.sh` resolveu:

| Com a música tocando | Antes | Depois |
|---|---|---|
| Gravado no armazenamento pelo app | 2 GB por hora | 0,007 GB por hora |

O script põe um `tmpfs` de até 24 MB sobre a pasta antes de o app abrir. A cada 30 minutos, e quando o celular é desligado normalmente, ele copia para o armazenamento só o que mudou. Se o aparelho apagar de repente, a pasta volta ao que era na última cópia.

O acesso à pasta original precisa ser isolado com `mount --make-private`. Sem isso, o `tmpfs` cobre também esse acesso, e as cópias se perdem.

A cópia periódica e a do desligamento foram testadas em uma pasta falsa; com o app real, foi medida a gravação durante 3 minutos e meio de música.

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

- **`on7_ram`**: esvazia a lista do PinnerService, que prendia cerca de 100 MB de RAM. O `system.prop` faz o Android compilar em modo leve os apps usados por outros. No microG, a leitura a cada abertura caiu de 115 para 48 MB.
- **`on7_lanterna`**: acende a lanterna direto no LED, conserta a câmera que não abre e faz a foto chegar aos outros apps. Repassa o resto à biblioteca original e, sem o driver da câmera no kernel, oferece só a lanterna. Veja [camera.md](camera.md). Para instalar, compile com `compila.sh` (ou use o pacote da versão), copie `camera.msm8916.so`, `module.prop`, `service.sh` e `instala.sh` para uma pasta do celular e rode `su -mm -c "sh /caminho/instala.sh"`. Funciona porque o SELinux desta ROM está em modo permissivo.
- **`on7_wifi`** (opcional): segura o Wi-Fi com sinal fraco, como explicado acima. O instalador copia o arquivo de configuração do rádio que já está no celular e muda duas linhas; o original não é alterado. Para instalar, compile com `compila.sh` (ou use o pacote da versão), copie `radiocmd`, `module.prop`, `service.sh`, `uninstall.sh` e `instala.sh` para uma pasta do celular e rode `su -mm -c "sh /caminho/instala.sh"`. O Wi-Fi desliga e liga uma vez. Se trocar de ROM, instale de novo.

## Medidas

Os scripts que rodam no computador leem da variável `ON7` o endereço do adb:

```sh
export ON7=<ip:porta ou serial>
medidas/medir.sh marca teste      # começo
medidas/medir.sh le teste         # o que mudou desde então
medidas/rastreia.sh 60            # quem grava no armazenamento
```

Nos arquivos marcados com `MODELO`, troque os nomes `com.exemplo` pelos do seu aparelho; `mede.sh` e `disputa.sh` medem o microG, ou outro app indicado em `APP` e `PROVEDOR`.

`mede.sh`, `disputa.sh` e `seq.sh` rodam no celular e esperam os programas `solta` e `carga` em `/data/local/tmp/on7-medidas/`. Para compilar cada um: `zig cc -target aarch64-linux-musl -O2 -static -s solta.c -o solta`.
