# Mudanças no kernel

Base: `Galaxy-MSM8916/android_kernel_samsung_msm8916`, ramo `lineage-17.1`, commit `2c1ef8b1a50c7a67403a786b9056d3cd60bb5c7d` (Linux 3.10.108). O On7 só tinha configuração de 32 bits.

## Baixar o código

`kernel/prepara.sh` baixa a base, aplica os patches e confere o resultado com a soma do git. Se algo falhar no meio, ele apaga o que começou, e é só rodar de novo. Depois, `kernel/mk.sh` compila; os comandos estão no [README](../README.pt-BR.md#compilar-o-kernel).

## Patch 1: suporte a arm64

### Placa e compilação

| Arquivo | Mudança | Motivo |
|---|---|---|
| `arch/arm64/Kconfig` | opções do projeto O7 e recursos da Samsung | só existiam em `arch/arm` |
| `arch/arm64/configs/*` | configuração do MSM8916, do On7 e do SELinux | não havia nenhuma para 64 bits |
| `arch/arm64/boot/dts/samsung` | link para a árvore de dispositivos do arm | os mesmos `.dts` servem aos dois |
| `arch/arm64/Makefile` | correções das errata 843419 e 835769 do Cortex-A53 | o processador r0p0 pode errar contas e endereços |
| `arch/arm64/Makefile` | `-mstrict-align` | acesso desalinhado à memória de dispositivo gera falha |
| `sec_board_arm64.c` (novo) | revisão da placa, classe `sec` e termistor | em 32 bits isso ficava no descritor de máquina, que o arm64 não tem |
| `sec_restart_reason.c` (separado de `sec_debug.c`) | guarda o motivo do reinício | sem ele, "reiniciar no recovery" não funciona |
| `sec-switch.c`, `dlog.h` | mudaram de pasta | estavam em `arch/arm` |

### Comunicação com o modem e os outros processadores

- **`smem.c`**: a memória compartilhada passa a ser mapeada com `ioremap_wc`, que aceita os acessos feitos pelo driver em 64 bits.
- **`smp2p.c`**: os campos do cabeçalho são lidos e escritos com `readl`/`writel`, em 32 bits inteiros.
- **`dma-removed.c`**: `memset_io` no lugar de `memset`.

### Programas de 32 bits sobre o kernel de 64

- **`f_fs.c`**: `compat_ioctl` para o adb pelo cabo.
- **`unistd32.h`**: chamada `memfd_create`.
- **`armbw-pm.c`**: contadores de desempenho lidos pelos nomes do AArch64.

### Menos RAM

O aparelho tem 1,4 GB, e os tamanhos padrão de 64 bits desperdiçam memória.

- **`sparsemem.h`**: seções de 128 MB em vez de 1 GB, para não reservar 8 MB para memória que não existe.
- **`fs/dcache.c` e `fs/inode.c`**: tabelas com 65536 e 32768 entradas; o padrão gastaria quatro vezes mais que em 32 bits.
- **`mm_types.h`, `blk-core.c`, `fs/buffer.c`**: um campo de rastreio sai de `struct page` quando o rastreio está desligado.

### ZRAM mais rápida

- **`lib/lzo` e `lib/lz4`**: compiladas sem `-mstrict-align`, porque só tocam memória comum.
- **`lzodefs.h`**: usa as cópias de 64 bits também no arm64.

### Diagnóstico

- **`msm8916-sec-o7lte-swa-r0*.dts`**: área `ramoops`, que guarda o registro do kernel depois de um travamento.
- **`msm-poweroff.c`**: num pânico, reinicia mantendo a RAM ligada, em vez de parar na tela de upload da Samsung.
- **`sm5703_fled.c`**: cria a classe `camera` quando o kernel não tem câmera, para a lanterna continuar funcionando.

O restante do patch são cabeçalhos `mach/*`, que só existem em 32 bits, protegidos por `#ifdef CONFIG_ARM`.

## Patch 2: compilação

Com o GNU make 4.3 ou mais novo, o `#` dentro de funções mudou de tratamento, e o kernel inteiro era recompilado toda vez. A correção em `scripts/Kbuild.include` reduziu uma recompilação de cerca de 7 minutos para 24 segundos no computador usado.

## Patch 3: câmera

Veja [camera.md](camera.md).

## Defeitos conhecidos

O kernel tem uma peça (`CONFIG_PROCESS_RECLAIM`) que deveria mandar para a ZRAM a memória dos apps em segundo plano quando falta RAM. Ela não funciona, por dois erros que já vêm da base:

- **`mm/process_reclaim.c`**: um contador que começa em 0 é diminuído antes do teste e nunca mais volta a zero, então a rotina nunca é chamada. Depois de 14 horas com pouca RAM livre, `reclaim_avg_efficiency` continuava em 0.
- **`fs/proc/task_mmu.c`**: o limite de páginas, `~0`, vale -1 num `int`. Cada escrita em `/proc/PID/reclaim` para depois de 128 KB.

O mecanismo em si está bom: percorrendo a memória de um app em pedaços de 128 KB, 146 MB foram para a ZRAM em 3 segundos. É o que faz o script `on7-comprime.sh`, que contorna os dois erros sem mexer no kernel; veja [memoria.md](memoria.md). A correção no próprio kernel está pronta e só entra aqui depois de testada no aparelho.
