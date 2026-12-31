# Instalar

Só para o SM-G600FY com bootloader G600FYVJU1BPL3 e a ROM [lineage-17.1-20261019-UNOFFICIAL-o7prolte](https://github.com/creeperxyz86/releases_o7prolte/releases/tag/17.1-beta), de creeperxyz86. As imagens estão na página de versões (Releases), com as somas em `SHA256SUMS`.

## Qual arquivo baixar

| Para | Arquivo | Versão |
|---|---|---|
| ter o kernel de 64 bits, com câmera e Magisk | `boot-camera.img` | [v1.0](https://github.com/AzeiteBR12/galaxy-on7-arm64/releases/tag/v1.0) |
| experimentar esse kernel pelo recovery, sem trocar o `boot` | `recovery-camera.img` | v1.0 |
| ter o TWRP com kernel de 64 bits | `recovery-twrp64.img` | v1.0 |
| abrir apps que só existem em arm64 | `on7-hibrido-v3.zip` | v1.0 |
| consertar a câmera nos outros apps e a lanterna | `on7_lanterna-v4.zip` | [v1.5](https://github.com/AzeiteBR12/galaxy-on7-arm64/releases/tag/v1.5) |
| segurar o Wi-Fi com sinal fraco (opcional) | `on7_wifi-v1.zip` | [v1.2](https://github.com/AzeiteBR12/galaxy-on7-arm64/releases/tag/v1.2) |
| usar o On7 como tela de outro celular, com o [scrcpy](scrcpy.md) (opcional) | `scrcpy-sem-fila-v1.5.apk` | [v1.4](https://github.com/AzeiteBR12/galaxy-on7-arm64/releases/tag/v1.4) |
| liberar uns 100 MB de RAM | `on7sempin.apk`, com os arquivos de `modulos/on7_ram/` | v1.0 |
| voltar ao kernel de fábrica da ROM | `boot-original.img` e `recovery-original.img` | v1.0 |

Baixe também o `SHA256SUMS` da mesma versão e confira, na pasta dos downloads:

```sh
sha256sum -c --ignore-missing SHA256SUMS
```

Cada arquivo tem que aparecer como `OK` ou `SUCESSO`. **Um download cortado no meio não dá erro nenhum**, e só essa conferência mostra.

## Gravar

1. Guarde cópias das suas partições `boot` e `recovery` fora do celular.
2. Copie para uma pasta do celular a imagem, o `SHA256SUMS` e o `imagens/grava.sh`.
3. Como root, grave primeiro no `recovery`, para testar:
   ```sh
   sh grava.sh boot-camera.img recovery
   ```
4. Desligue e ligue com Volume+, Home e Power. Se o Android abrir e funcionar, grave a mesma imagem no `boot`.
5. Devolva um recovery ao `recovery`, por exemplo `recovery-twrp64.img`.

O `grava.sh` só aceita `boot` e `recovery`, confere a imagem com o `SHA256SUMS`, guarda uma cópia do que havia na partição e relê o chip depois de gravar. Se algo não conferir, ele devolve a cópia e avisa. **Só reinicie depois de ver "Pronto"**; se aparecer "não desligue o celular", grave de novo antes.

`boot-camera.img` já traz lk2nd e Magisk. **Não use a "Instalação direta" do Magisk**: ela espera um boot comum, e aqui a partição começa pelo lk2nd.

O teste original usou `recovery-camera.img`, que só difere na parte do lk2nd. O passo 3 com `boot-camera.img` não foi testado; se preferir repetir o caminho testado, use `recovery-camera.img`.

**Deixe o SELinux em `permissive`, como a ROM vem.** Em `enforcing`, o aparelho de testes ficou reiniciando sem parar. A causa provável é a própria ROM: ela não traz as regras do aparelho, e a GPU fica sem o rótulo que o sistema espera.

## Voltar atrás

- Pelo TWRP: Install Image, escolha sua cópia do boot e grave em Boot.
- Sem TWRP: modo download (Volume-, Home e Power) e `heimdall flash --BOOT boot-original.img`.

## Android híbrido

Descompacte o `on7-hibrido-v3.zip` no celular e, no lugar do `hibrido.sh` que vem nele, use o [`hibrido/hibrido.sh`](../hibrido/hibrido.sh) daqui, que é mais novo. Com o Android ligado, rode como root:

```sh
sh hibrido.sh instalar    # confere a ROM e o pacote, e baixa o driver de vídeo de 64 bits
sh hibrido.sh estado
sh hibrido.sh tirar       # desfaz
```

Se a instalação for interrompida, rode de novo: ele limpa o que ficou pela metade. O script foi testado no computador, com um sistema de mentira (`hibrido/testes/instalar.sh`); a instalação do zero no aparelho ainda não foi repetida com esta versão.
