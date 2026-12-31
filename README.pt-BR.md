# Galaxy On7 em arm64

[English](README.md) | **Português (Brasil)**

Kernel de 64 bits para o Samsung Galaxy On7 (SM-G600FY, `o7prolte`, Snapdragon 410), com um Android 10 híbrido: o sistema continua em 32 bits e gasta pouca RAM, e os apps que só existem em arm64 também abrem.

> **Cuidado:** estes scripts gravam partições e foram testados em um único aparelho, com a [LineageOS 17.1 não oficial de creeperxyz86](https://github.com/creeperxyz86/releases_o7prolte/releases/tag/17.1-beta) e bootloader G600FYVJU1BPL3. Um erro pode deixar o celular sem ligar. Guarde cópias de `boot` e `recovery` antes de começar.

## Por onde começar

| Quero | Preciso de | Guia |
|---|---|---|
| o kernel de 64 bits no meu On7 | as imagens da [v1.0](https://github.com/AzeiteBR12/galaxy-on7-arm64/releases/tag/v1.0) | [Instalar](docs/instalar.md) |
| abrir apps que só existem em arm64 | o kernel acima e o pacote do Android híbrido | [Android híbrido](docs/instalar.md#android-híbrido) |
| consertar a câmera nos outros apps e a lanterna | o módulo da [v1.5](https://github.com/AzeiteBR12/galaxy-on7-arm64/releases/tag/v1.5) | [Câmera](docs/camera.md) |
| um celular com mais folga de RAM | dois scripts | [Memória](docs/memoria.md) |
| gravar menos no armazenamento e fechá-lo direito | os scripts de `celular/` | [Ajustes no Android](docs/celular.md) e [Armazenamento](docs/armazenamento.md) |
| usar o On7 como tela de outro celular, até em jogos | o LSPosed e o módulo da [v1.4](https://github.com/AzeiteBR12/galaxy-on7-arm64/releases/tag/v1.4) | [Scrcpy sem fila](docs/scrcpy.md) |

Cada parte é independente, menos o Android híbrido, que precisa do kernel. **Antes de gravar qualquer imagem, confira o download**: um arquivo cortado no meio não dá erro nenhum. O guia de instalação mostra como.

## O que funciona

| Parte | Situação |
|---|---|
| Tela, toque, som, Wi-Fi, Bluetooth, chip/LTE, carga, USB | funciona |
| Apps arm64 no Android de 32 bits | funciona (testado com o Firefox arm64) |
| TWRP com kernel arm64 | funciona |
| Câmera: fotos com a traseira e a frontal, flash | funciona |
| Câmera: vídeo com som (1080p, 30 quadros por segundo, traseira) | funciona |
| Câmera: foto e vídeo dentro de outros apps | funciona, com o módulo `on7_lanterna` 4 |
| Lanterna | acende na hora, com o módulo `on7_lanterna` |
| Câmera que às vezes não abria depois de ligar | consertada pelo mesmo módulo |
| Wi-Fi que caía com metade do sinal | ajuste opcional: aguenta mais tempo e volta mais rápido com o módulo `on7_wifi` |
| Armazenamento que ficava aberto em todo desligamento | fecha direito com o script `on7-fecha.sh` |
| Apps em segundo plano ocupando a RAM | vão para a ZRAM com o script `on7-comprime.sh`; o tempo esperando o armazenamento caiu de 5,9% para 3,6% |
| On7 como tela de outro celular (scrcpy) | atraso estável em uns 75 ms, em vez de crescer até 190, e vários dedos, com o módulo `scrcpy-sem-fila` |

## Versões em uso no aparelho de testes

| Parte | Versão |
|---|---|
| ROM | [lineage-17.1-20261019-UNOFFICIAL-o7prolte](https://github.com/creeperxyz86/releases_o7prolte/releases/tag/17.1-beta), de [creeperxyz86](https://github.com/creeperxyz86) |
| `boot` | `boot-camera.img`, da [v1.0](https://github.com/AzeiteBR12/galaxy-on7-arm64/releases/tag/v1.0) |
| `recovery` | `recovery-twrp64.img`, da v1.0 |
| Peças de 64 bits do Android | `on7-hibrido-v3.zip`, da v1.0; só serve para essa ROM |
| Módulos do Magisk | `on7_ram` 1 e `on7_lanterna` 4; opcionais: `on7_wifi` 1 e LSPosed 2.2.3 |

## Documentação

- [Mudanças no kernel](docs/kernel.md)
- [Câmera em 64 bits](docs/camera.md)
- [Instalar e voltar atrás](docs/instalar.md)
- [Ajustes no Android](docs/celular.md)
- [Memória: ZRAM e apps em segundo plano](docs/memoria.md)
- [Armazenamento: desligamento, bateria e `/data` em somente leitura](docs/armazenamento.md)
- [Scrcpy sem fila](docs/scrcpy.md)

## Pastas

- `kernel/`: mudanças do kernel em patches, com scripts para baixar a base e compilar
- `imagens/`: monta `boot` e `recovery`; `grava.sh` só grava se a soma do arquivo conferir e relê a partição depois
- `camera/`: troca o kernel da imagem, colhe o diagnóstico e analisa as bibliotecas
- `twrp64/`: imagem de teste que escolhe entre Android e TWRP pelo Volume+
- `hibrido/`: scripts que somam as peças de 64 bits ao Android; as peças estão no pacote da versão
- `modulos/`: módulos do Magisk para a câmera, a lanterna, o Wi-Fi e para liberar RAM
- `lsposed/`: módulos do LSPosed, um que conserta o scrcpy e um modelo que faz um app gravar menos; `compila.sh` compila os dois
- `celular/`: scripts de `/data/adb/service.d`: ZRAM, apps em segundo plano, bloco de leitura, início automático, pasta na RAM, registros desligados, fechamento do armazenamento, compilação noturna e avisos de desgaste e de bateria fraca
- `medidas/`: ferramentas para medir a leitura e a gravação do armazenamento, ler o chip bloco a bloco, testar a bateria e medir a resposta do Wi-Fi

## Compilar o kernel

É preciso ter o GCC 4.9 do Android (`aarch64-linux-android-4.9`).

```sh
kernel/prepara.sh       # baixa a base, aplica os patches e confere o resultado
cd kernel
GCC64=/caminho/do/gcc ./mk.sh msm8916_sec_defconfig VARIANT_DEFCONFIG=msm8916_sec_o7lte_swaopen_defconfig SELINUX_DEFCONFIG=selinux_defconfig
GCC64=/caminho/do/gcc ./mk.sh -j4 Image.gz
```

## O que não está aqui

As bibliotecas da câmera e o driver de vídeo de 64 bits são da Samsung e da Qualcomm e não têm licença para redistribuição. As bibliotecas já vêm na ROM; o driver é baixado por `hibrido.sh`.

A ROM também fica de fora: baixe-a da [página de creeperxyz86](https://github.com/creeperxyz86/releases_o7prolte/releases/tag/17.1-beta).

As imagens prontas ficam nas versões (Releases), fora do histórico do git. Para remontá-las, coloque em `imagens/` estes arquivos, junto com o `SHA256SUMS` da versão, e rode `python3 imagens/montar.py`:

- `boot-original.img` e `recovery-original.img`
- `lk2nd-msm8916.img`
- `teste-arm64.img`: lk2nd nos primeiros 512 KB, seguido do boot do Android com o kernel arm64

## Testes

Os scripts mais arriscados têm testes, que também cobrem arquivos cortados, falta de espaço e interrupções no meio:

| Teste | Onde roda |
|---|---|
| `hibrido/testes/instalar.sh`, `kernel/testes/prepara.sh`, `celular/testes/computador.sh` | em qualquer Linux |
| `imagens/testes/grava.sh` | no celular, em partições de mentira na RAM |
| `celular/testes/desligamento.sh`, `modulos/testes/instaladores.sh` | no celular, em pastas de mentira |

O começo de cada um diz como rodar.

## Colaboradores

| Quem | Papel |
|---|---|
| [@AzeiteBR12](https://github.com/AzeiteBR12) | ideia, decisões, testes no aparelho e manutenção |
| [Claude](https://github.com/claude), da Anthropic | código, diagnóstico e documentação |

## Autoria e créditos

O código e os textos deste repositório foram escritos pelo **Claude**, da Anthropic, a pedido e com testes no aparelho feitos por quem mantém o repositório.

O projeto só existe por causa do trabalho destes grupos:

- [creeperxyz86](https://github.com/creeperxyz86): a ROM [lineage-17.1-20261019-UNOFFICIAL-o7prolte](https://github.com/creeperxyz86/releases_o7prolte/releases/tag/17.1-beta), usada em todos os testes
- [Galaxy-MSM8916](https://github.com/Galaxy-MSM8916/android_kernel_samsung_msm8916): base do kernel, com código da Samsung, da Qualcomm e do Linux
- [lk2nd](https://github.com/msm8916-mainline/lk2nd): carregador que permite ligar um kernel de 64 bits
- [LineageOS](https://github.com/LineageOS), [Asus-MSM8916](https://github.com/Asus-MSM8916) e [TheMuppets](https://github.com/TheMuppets): sistema e peças de 64 bits
- [TWRP](https://twrp.me) e [Magisk](https://github.com/topjohnwu/Magisk)

## Licença

GPL-2.0, a mesma do kernel. Veja `LICENSE`.
