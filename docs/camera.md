# Câmera no kernel de 64 bits

Sensores: traseiro S5K3L2XX e frontal S5K5E3YX. O driver fica em `drivers/media/platform/msm/camera_v2_o7`.

## O problema

As bibliotecas de câmera são de 32 bits e não têm código-fonte. Elas falam com o kernel por `ioctl`, passando estruturas com ponteiros, `long` e `timeval`, que têm o dobro do tamanho em 64 bits. O driver original trazia uma camada de compatibilidade incompleta e com erros.

## A solução

`msm_compat32.c` fica na porta de entrada. Para cada comando, ele:

1. lê a estrutura de 32 bits enviada pelo programa;
2. monta a de 64 bits na pilha do próprio programa, com `compat_alloc_user_space()`;
3. chama o driver;
4. converte a resposta de volta.

Os drivers só enxergam o formato de 64 bits. O JPEG tem uma camada própria, reescrita em `jpeg_10/msm_jpeg_sync.c`.

## Defeitos corrigidos

| Onde | Defeito | Efeito |
|---|---|---|
| relógios (ispif, cpp, cci, csiphy, csid, isp, jpeg) | `-1` de 32 bits virava 4294967295 em 64 bits | os blocos da câmera não ligariam |
| `msm_eeprom.c` | a LZO grava 8 bytes num campo de 4 | corromperia a memória ao ler a calibração |
| `msm.c` | espera infinita pelo serviço da câmera | o Android poderia travar ao ligar; agora espera no máximo 30 s |
| `camera.c` | busca de bits em variável de 32 bits | leria memória vizinha |
| cabeçalhos `COMPAT` | estruturas duplicadas e diferentes | removidas, com um único formato |

## Como os formatos foram descobertos

- `kernel/layout/sonda.c` e `compara.py` comparam cada estrutura em 32 e 64 bits.
- `camera/analise/ioctls.py` e `ioctls_jpeg.py` listam os comandos usados por uma biblioteca.
- `camera/analise/chamadas.py` mostra o código em volta de cada comando.
- `camera/analise/sensores.py` decodifica a sequência de ligar e desligar dos sensores.

Os scripts de `analise/` precisam dos pacotes Python `pyelftools` e `capstone`.

## Diagnóstico no aparelho

```sh
camera/diag.sh <ip:porta ou serial>
echo 1 > /sys/module/msm/parameters/msm_cam_debug        # etapas; 2 = cada registrador
echo 1 > /sys/module/msm_compat32/parameters/debug       # cada comando convertido
```

Falhas de conversão aparecem no `dmesg` com o prefixo `cam_compat32:`.

## Resultado

No kernel antigo de 32 bits, a câmera quase nunca abria e raramente tirava foto. No primeiro teste em 64 bits, abriu nas 4 tentativas e salvou uma foto completa de 4128x3096, sem falha de conversão. Foto frontal, flash, vídeo e uso prolongado ainda não foram testados.
