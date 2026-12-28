# Instalar

Só para o SM-G600FY com bootloader G600FYVJU1BPL3 e a ROM [lineage-17.1-20261019-UNOFFICIAL-o7prolte](https://github.com/creeperxyz86/releases_o7prolte/releases/tag/17.1-beta), de creeperxyz86. As imagens estão na página de versões (Releases), com as somas em `SHA256SUMS`.

1. Guarde cópias das suas partições `boot` e `recovery` fora do celular.
2. Copie a imagem e `imagens/grava.sh` para o celular.
3. Como root, grave primeiro no `recovery` para testar:
   ```sh
   sh grava.sh boot-camera.img recovery <soma sha256>
   ```
4. Desligue e ligue com Volume+, Home e Power. Se o Android abrir e funcionar, grave a mesma imagem no `boot`.
5. Devolva um recovery ao `recovery`, por exemplo `recovery-twrp64.img`.

`boot-camera.img` já traz lk2nd e Magisk. **Não use a "Instalação direta" do Magisk**: ela espera um boot comum, e aqui a partição começa pelo lk2nd.

O teste original usou `recovery-camera.img`, que só difere na parte do lk2nd. O passo 3 com `boot-camera.img` não foi testado; se preferir repetir o caminho testado, use `recovery-camera.img`.

**Deixe o SELinux em `permissive`, como a ROM vem.** Em `enforcing`, o aparelho de testes ficou reiniciando sem parar. A causa provável é a própria ROM: ela não traz as regras do aparelho, e a GPU fica sem o rótulo que o sistema espera.

## Voltar atrás

- Pelo TWRP: Install Image, escolha sua cópia do boot e grave em Boot.
- Sem TWRP: modo download (Volume-, Home e Power) e `heimdall flash --BOOT boot-original.img`.

## Android híbrido

Descompacte `on7-hibrido-v3.zip` no celular e rode `sh hibrido.sh instalar` como root. Ele confere se a ROM é a mesma e baixa o driver de vídeo de 64 bits. A instalação do zero desta versão ainda não foi testada.
