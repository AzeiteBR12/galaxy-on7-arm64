# Memória

O On7 tem 1,4 GB de RAM. Quando ela acaba, o Android joga fora pedaços dos apps e os lê de novo do armazenamento, que é lento e, no aparelho de testes, já passou da vida prevista. A ZRAM evita parte disso: guarda na própria RAM, comprimidas, as páginas paradas.

Dois scripts cuidam dela:

| Script | O que faz |
|---|---|
| `celular/zram.sh` | cria uma ZRAM de 640 MB; antes eram 400 |
| `celular/on7-comprime.sh` | manda para ela a memória dos apps que foram para segundo plano |

## Resultado

| | 400 MB | 640 MB, com o script |
|---|---|---|
| Lido do armazenamento, por hora de processador | 2,80 GB | 2,03 GB |
| Páginas buscadas no armazenamento, por hora de processador | 6.946 | 5.379 |
| Tempo do processador esperando o armazenamento | 5,9% | 3,6% |
| Gravado, por hora ligado | 572 MB | 333 MB |
| Período medido | 14,8 h | 4,8 h |

Os dois períodos começam quando o celular liga, e a partida é o trecho que mais lê. Contando só as últimas 3,3 horas, a leitura caiu para 1,23 GB e a espera, para 2,6%.

É o uso de uma pessoa em dias diferentes, não um teste controlado, e parte do segundo período foi gasta com as medições do [scrcpy](scrcpy.md). A direção é clara; os números exatos, não.

Os 640 MB são o limite do que entra, não o que a ZRAM ocupa. Medido em uso, 285 MB de memória viraram 131 MB comprimidos: cheia, ela ocuparia uns 300 MB de RAM.

## Por que o script existe

Só aumentar a ZRAM não bastava: em uso normal, ela não passava de 200 MB. O kernel espera a RAM quase acabar para comprimir, e aí é a hora em que o app da tela mais precisa dela.

O `on7-comprime.sh` se adianta. A cada 20 segundos, com o celular acordado, ele procura apps que estejam há uns 40 segundos em segundo plano e com mais de 70 MB na RAM, e manda a memória deles para a ZRAM. Cada app vai no máximo uma vez a cada 10 minutos, e só se tiver voltado a crescer.

Em cinco horas de uso ele agiu 27 vezes, 22 delas no app de mensagens. Alguns casos:

| App | Antes | Depois |
|---|---|---|
| mensagens | 234 MB | 75 MB |
| navegador | 167 MB | 83 MB |
| música, parado | 103 MB | 51 MB |

O registro fica em `/dev/on7-comprime.txt`, na RAM, e some ao reiniciar. Os limites estão no começo do script. Para ver o que ele faria, sem fazer nada:

```sh
su -c 'SECO=1 INTERVALO=2 REG=/data/local/tmp/simulado.txt sh /data/adb/service.d/on7-comprime.sh'
```

**Precisa de um kernel com `/proc/PID/reclaim`**, como o daqui. Sem isso, o script sai logo no início. O recurso do kernel que deveria fazer esse trabalho sozinho está quebrado; o defeito e o contorno estão em [kernel.md](kernel.md#defeitos-conhecidos).

**O que ainda incomoda:** o Android às vezes fecha apps em segundo plano com a ZRAM pela metade. Quem decide isso é o `lowmemorykiller` adaptativo, que não foi alterado.

## Como medir

Os contadores começam em zero quando o celular liga:

```sh
grep -E '^(pgmajfault|pswpin|pswpout) ' /proc/vmstat   # páginas buscadas, e idas e voltas da ZRAM
cat /sys/block/mmcblk0/stat                            # 3º e 7º números: setores de 512 bytes lidos e gravados
head -1 /proc/stat                                     # tempo do processador; o 5º número é a espera
cat /sys/block/zram0/mm_stat                           # memória guardada, comprimida e ocupada
```

`pgmajfault` conta também o que volta da ZRAM. Para saber quantas páginas vieram do armazenamento, desconte `pswpin`.
