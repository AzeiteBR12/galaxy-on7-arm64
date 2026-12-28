# Armazenamento

Em 27 de dezembro de 2026, o `/data` do aparelho de testes travou em somente leitura. Esta página conta o que houve, como foi consertado e o que mudou por causa disso.

## Fechar o armazenamento ao desligar

As partidas examinadas começavam assim, mesmo depois de um desligamento normal:

```
EXT4-fs (mmcblk0p27): INFO: recovery required on readonly filesystem
EXT4-fs (mmcblk0p27): recovery complete
```

O Android não conseguia desmontar `/data`, por três motivos:

1. A ROM não espera: `ro.build.shutdown_timeout=0`. O `init` tenta desmontar, encerra tudo e tenta de novo na mesma hora.
2. O Magisk monta arquivos dos módulos em `/system`, só para leitura, e o `init` só desmonta o que aceita gravação.
3. O LSPosed e a pasta na RAM criam montagens dentro de `/data`.

O `celular/on7-fecha.sh` espera o último aviso do desligamento (`sys.powerctl`) e escreve `u` em `/proc/sysrq-trigger`. O kernel grava o que falta, limpa o diário e deixa tudo só para leitura. O Android 11 faz o mesmo pedido quando o desligamento trava; o 10 não.

Tempos de um desligamento real, contados do aviso e lidos em `/sys/fs/pstore/console-ramoops`:

| Tempo | O que aconteceu |
|---|---|
| 0,5 s | a pasta da RAM já estava guardada |
| 0,6 s | tudo só para leitura |
| 2,4 s | o `init` terminou, sem nada para desmontar |

Na partida seguinte, `/data` montou sem recuperação, e cerca de 2 segundos mais cedo.

- O que um app tentar gravar depois do aviso se perde. Ele seria encerrado naquele instante de qualquer jeito.
- Se a bateria acabar ou o celular travar, a recuperação continua necessária.
- O script só age se a propriedade tiver mesmo um valor. Sem essa conferência, uma falha do `resetprop` travaria o celular em uso.

`celular/testes/desligamento.sh` testa isso no celular com pastas e avisos falsos.

## Quando `/data` travou

O diário do ext4, lido direto do chip, mostrou a sequência:

1. A última transação foi confirmada, mas 8 blocos dela (32 KB) nunca chegaram ao chip. No lugar havia conteúdo de 26 minutos antes.
2. No mesmo segundo, o ext4 não conseguiu ler uma pasta e travou `/data`, como manda a opção `errors=remount-ro`.
3. Ao ligar no TWRP, a montagem repassou o diário e copiou o conteúdo velho por cima de 8 blocos bons. **O estrago em disco veio desse passo.**

As versões certas dos 8 blocos ainda estavam no próprio diário, gravadas nos 3 minutos anteriores. Elas foram devolvidas ao lugar, e só então o `e2fsck -fy` rodou. Numa simulação no computador, rodar o `e2fsck -fy` direto perdia arquivos; nessa ordem, nenhum se perdeu.

**A causa não foi provada.** A partição foi lida inteira, sem nenhum bloco ilegível. As suspeitas são o desgaste do chip, que já passou da vida prevista, e a tensão da bateria, que parece ter caído pouco antes (leitura ainda não conferida).

### Se acontecer com você

1. Copie seus arquivos **antes** de reiniciar: a próxima montagem repassa o diário, até a do TWRP.
2. Guarde uma cópia do diário e dos metadados, e teste o conserto nela antes de mexer no chip.
3. Não use o `dd` de 32 bits do busybox além de 2 GB: ele volta a ler do começo, sem avisar. O `medidas/leblocos.c` usa endereços de 64 bits e só lê:
   ```sh
   zig cc -target aarch64-linux-musl -O2 -static -s medidas/leblocos.c -o leblocos
   # no celular, em /data/local/tmp: lê a partição toda; o último número é o tamanho dela em MB
   su -c "/data/local/tmp/leblocos /dev/block/mmcblk0p27 varre 12331"
   ```
