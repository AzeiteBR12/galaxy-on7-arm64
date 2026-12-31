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

## A câmera que às vezes não abria

Mesmo com o kernel certo, em um de três reinícios a câmera traseira e a lanterna não funcionaram.

**Causa.** Ao ligar, o serviço da câmera (`mm-qcamera-daemon`) reconhece os sensores e procura os arquivos deles em `/dev`. Quem cria esses arquivos é o `ueventd`, do Android. O serviço tenta abrir cada um 100 vezes, com 5 ms entre as tentativas, e desiste depois de 500 ms. Se o celular está ocupado e o arquivo demora mais, o sensor fica de fora até o serviço ser reiniciado.

**Efeito em cadeia.** Nesse mesmo momento, o Android abre a câmera para saber se há flash e guarda a resposta até reiniciar. Com a falha, ele registra "sem flash", e a lanterna para de funcionar mesmo que a câmera volte.

**Às vezes ela abre, mas cega.** Depende de qual arquivo se atrasa:

| Peça | O que acontece |
|---|---|
| sensor traseiro (`s5k3l2xx`) ou frontal (`s5k5e3yx`) | aquela câmera se recusa a abrir |
| `msm_sensor_init` | as duas abrem sem erro, mas sem lente e sem flash, e o app fecha em seguida |
| `msm_flash` | a traseira funciona, sem flash |
| `msm_eeprom` e o motor do foco | nada que se note ao abrir |

Nos casos do meio, a biblioteca original guarda os dados errados até o processo acabar. Por isso não basta reiniciar o serviço da câmera: é preciso reiniciar também o `mediaserver`.

**Sinais.**

- no `dmesg`: `camera_check_event_status : event_data status out of bounds`, com `0X10001`
- no `logcat`: `module_sensor_start_session:1063 failed`
- em `dumpsys media.camera`: `Has a flash unit: false` na câmera traseira
- ali também, depois que um app tenta abrir a câmera: `focal-length: 0.00` (o certo é 3.60 na traseira e 1.92 na frontal)

**Correção.** O módulo `on7_lanterna` entra no lugar da biblioteca da câmera e repassa tudo à original. Se a câmera se recusa a abrir, ele reinicia o serviço e tenta de novo, o que leva cerca de 2 segundos. `getprop debug.on7.camera` mostra quantos consertos houve desde que o celular ligou.

Se ela abre cega, o módulo, a partir da versão 4, reinicia o serviço da câmera e depois o `mediaserver`. Leva uns 11 segundos, em geral enquanto o celular ainda está ligando, e acontece no máximo duas vezes por partida. `getprop debug.on7.cega` mostra quantas vezes foi preciso.

**Como reproduzir.** Os dois testes escondem por alguns segundos o arquivo de uma peça enquanto o serviço liga. Nenhum abre app nem acende a luz:

- `modulos/on7_lanterna/testes/cega.sh` mostra o que cada câmera informa ao abrir;
- `modulos/on7_lanterna/testes/partida.sh` imita a partida do celular com o `mediaserver` de verdade.

```sh
su -mm -c "sh /caminho/partida.sh /caminho/camera.msm8916.so nada msm_sensor_init msm_flash s5k3l2xx sempre:msm_sensor_init"
```

Com o `msm_sensor_init` atrasado, a versão 3 termina sem flash e a 4 termina com ele. Com `sempre:`, a peça nunca aparece: o módulo tenta duas vezes e para, e a lanterna continua funcionando.

Não se sabe se esta era a causa das falhas no kernel antigo de 32 bits, mas o serviço é o mesmo e o sintoma também.

## Foto que não chegava em outros apps

**Sintoma.** Com a câmera traseira, em cena clara, o app pedia a foto e ficava esperando para sempre. O app de câmera da ROM funcionava.

**Causa.** A maioria dos apps deixa o ZSL desligado, que é o padrão da ROM. Nesse modo, com o sensor a 30 quadros por segundo, o quadro da foto é captado, passa pelo VFE e pelo CPP sem erro, e a biblioteca fechada da câmera não o entrega. No escuro o sensor cai para uns 14 quadros por segundo, e a foto chega. O motivo dentro da biblioteca não foi encontrado, e não se sabe se com o kernel de 32 bits era igual.

**Correção.** O módulo `on7_lanterna`, desde a versão 3, oferece o ZSL ligado quando o app lê os ajustes da câmera; quem o desliga de propósito, como o app de câmera ao filmar, é respeitado. Para fotos de 1920x1080 a memória reservada é quase a mesma. Para 12 MP, sobe para uns 150 MB, como no app de câmera.

**Como reproduzir.** `modulos/on7_lanterna/testes/foto` tem um programa que pede uma foto como outro app pediria e descarta a imagem. A exposição mínima deixa o sensor a 30 quadros por segundo:

```sh
export CLASSPATH=/data/local/tmp/foto-teste.zip
app_process /system/bin FotoTeste 0 1920x1080 640x360 off 2000 exposure-compensation=-12
```

## Lanterna sem ligar a câmera

A biblioteca original acende a lanterna ligando o sensor e o processador de imagem inteiros, que ficam trabalhando enquanto a luz está acesa. O módulo escreve direto no LED: o tempo até acender caiu de 3,3 s para 8 ms, e ela não depende mais do serviço da câmera.

## Como os formatos foram descobertos

- `kernel/layout/sonda.c` e `compara.py` comparam cada estrutura em 32 e 64 bits.
- `camera/analise/ioctls.py` e `ioctls_jpeg.py` listam os comandos usados por uma biblioteca.
- `camera/analise/chamadas.py` mostra o código em volta de cada comando.
- `camera/analise/trecho.py` desmonta um trecho de biblioteca, com nomes de funções e textos.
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

No kernel antigo de 32 bits, a câmera quase nunca abria e raramente tirava foto. No primeiro teste em 64 bits, abriu nas 4 tentativas e salvou uma foto completa de 4128x3096, sem falha de conversão. A falha ao ligar, descrita acima, apareceu dois reinícios depois e foi corrigida no módulo.

Depois passaram também o flash, duas fotos frontais de 2576x1932 e um vídeo de 24 segundos em 1920x1080, com som, 30 quadros por segundo e nenhuma interrupção. A foto e o vídeo dentro de outro app passaram com o `on7_lanterna` 3. O uso prolongado ainda não foi testado.

Detalhe conhecido: o tempo de exposição e o ISO gravados nos dados da foto vêm errados. A imagem não é afetada.
