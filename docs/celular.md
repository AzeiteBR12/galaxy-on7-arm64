# Ajustes no Android

Os scripts de `celular/` vão em `/data/adb/service.d/`, com permissão 755. O Magisk os executa ao ligar. Para desfazer, apague o arquivo e reinicie, salvo quando o próprio script indica outro passo.

| Script | O que faz |
|---|---|
| `zram.sh` | ZRAM de 400 MB com lzo e 4 fluxos; lê do swap só a página pedida |
| `on7-bloco.sh` | bloco de leitura do armazenamento em 512 KB |
| `on7-saude.sh` | avisa por notificação se o chip de armazenamento piorar |
| `no-autostart.sh` | impede que os apps iniciem sozinhos, menos os da lista `LIVRES`, que você preenche |
| `on7-bt-midia.sh` | modelo: evita que o Bluetooth abra um app de música quando o celular liga; ainda não conferido em um reinício |

O Magisk roda esses arquivos com o busybox, em que `pidof` e `tune2fs` se comportam de outro jeito. Por isso alguns trocam para `/system/bin/sh` logo no início.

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
- **`on7_lanterna`**: biblioteca de câmera que oferece só a lanterna quando o kernel não tem câmera. Se `/dev/media0` ou `/dev/media1` existir, ela entrega tudo à biblioteca original.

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
