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

Num segundo reinício, o resultado se repetiu: tudo só para leitura em 0,5 s, e partida sem recuperação. As duas medidas usaram uma versão de teste com as mesmas funções dos scripts daqui. A versão definitiva já ligou o celular sem problemas; falta ver o primeiro desligamento com ela.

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

**A causa não foi provada.** A partição foi lida inteira, sem nenhum bloco ilegível. A principal suspeita é a bateria, que está gasta (veja abaixo). O chip também já passou da vida prevista.

### A bateria

Com a bateria gasta, a tensão despenca quando o celular exige energia, mesmo com metade da carga na tela. Estas são as menores leituras do dia da falha, fora da tomada, no histórico do próprio Android (`dumpsys batterystats --history`):

| Carga na tela | Menor tensão |
|---|---|
| 95 a 100% | 3,90 V |
| 75 a 79% | 3,56 V |
| 65 a 69% | 3,36 V |
| 60 a 64% | 3,32 V |
| 50 a 54% | 2,95 V |

O chip de armazenamento recebe 2,9 V de um regulador (`pm8916_l8`), então quase não sobrava folga.

- **No dia da falha**, nove minutos antes, a tensão estava em 3,17 V, com 49%. O celular carregou por 3 minutos e meio e saiu da tomada; a falha veio 5 minutos depois. Não há leitura nesse intervalo, e por isso ainda é uma suspeita.
- **Três dias antes**, o chip deu erro 13 segundos depois de uma leitura de 3,21 V, e o celular apagou.

O `medidas/bateria.sh` mede a resistência interna: ocupa o processador por alguns segundos e compara a tensão com a corrente. Com 77% de carga, deu de 0,3 a 0,4 ohm. Uma bateria boa fica perto de 0,1 a 0,2.

O `celular/on7-tensao.sh` avisa por notificação quando a tensão passa de 3,3 V para baixo fora da tomada. No dia da falha, teria avisado 18 minutos antes. Na noite seguinte, numa descarga de verdade, a notificação apareceu 9 segundos depois de a tensão passar do limite, com 51% na tela. A solução de verdade é trocar a bateria.

### Se acontecer com você

1. Copie seus arquivos **antes** de reiniciar: a próxima montagem repassa o diário, até a do TWRP.
2. Guarde uma cópia do diário e dos metadados, e teste o conserto nela antes de mexer no chip.
3. Não use o `dd` de 32 bits do busybox além de 2 GB: ele volta a ler do começo, sem avisar. O `medidas/leblocos.c` usa endereços de 64 bits e só lê:
   ```sh
   zig cc -target aarch64-linux-musl -O2 -static -s medidas/leblocos.c -o leblocos
   # no celular, em /data/local/tmp: lê a partição toda; o último número é o tamanho dela em MB
   su -c "/data/local/tmp/leblocos /dev/block/mmcblk0p27 varre 12331"
   ```
