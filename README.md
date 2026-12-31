# Galaxy On7 on arm64

**English** | [Português (Brasil)](README.pt-BR.md)

A 64-bit kernel for the Samsung Galaxy On7 (SM-G600FY, `o7prolte`, Snapdragon 410), with a hybrid Android 10: the system stays 32-bit and uses little RAM, while arm64-only apps also run.

> **Warning:** these scripts write to partitions and were tested on a single device, running [creeperxyz86's unofficial LineageOS 17.1](https://github.com/creeperxyz86/releases_o7prolte/releases/tag/17.1-beta) with bootloader G600FYVJU1BPL3. A mistake can leave the phone unable to boot. Back up `boot` and `recovery` before you start.

## Where to start

| I want | I need | Guide (in Portuguese) |
|---|---|---|
| the 64-bit kernel on my On7 | the images from [v1.0](https://github.com/AzeiteBR12/galaxy-on7-arm64/releases/tag/v1.0) | [Installing](docs/instalar.md) |
| to open arm64-only apps | the kernel above and the hybrid Android package | [Hybrid Android](docs/instalar.md#android-híbrido) |
| the camera working inside other apps, and the torch | the module from [v1.5](https://github.com/AzeiteBR12/galaxy-on7-arm64/releases/tag/v1.5) | [Camera](docs/camera.md) |
| more free RAM | two scripts | [Memory](docs/memoria.md) |
| fewer writes to storage, and a clean shutdown | the scripts in `celular/` | [Android tweaks](docs/celular.md) and [Storage](docs/armazenamento.md) |
| the On7 as a screen for another phone, even for games | LSPosed and the module from [v1.4](https://github.com/AzeiteBR12/galaxy-on7-arm64/releases/tag/v1.4) | [Scrcpy without the queue](docs/scrcpy.md) (English summary at the top) |

Each part stands alone, except hybrid Android, which needs the kernel. **Check the download before flashing any image**: a truncated file gives no error by itself. The installation guide shows how.

## What works

| Part | Status |
|---|---|
| Screen, touch, sound, Wi-Fi, Bluetooth, SIM/LTE, charging, USB | works |
| arm64 apps on 32-bit Android | works (tested with Firefox arm64) |
| TWRP with the arm64 kernel | works |
| Camera: rear and front photos, flash | works |
| Camera: video with sound (1080p, 30 fps, rear) | works |
| Camera: photos and video inside other apps | works with the `on7_lanterna` 4 module |
| Torch | turns on instantly with the `on7_lanterna` module |
| Camera sometimes refusing to open after boot | repaired by the same module |
| Wi-Fi dropping at half signal | optional fix: holds longer and comes back faster with the `on7_wifi` module |
| Storage left open at every shutdown | closes cleanly with the `on7-fecha.sh` script |
| Background apps filling the RAM | moved to ZRAM by the `on7-comprime.sh` script; time spent waiting for storage fell from 5.9% to 3.6% |
| The On7 as a screen for another phone (scrcpy) | steady delay of about 75 ms instead of growing up to 190, and multi-touch, with the `scrcpy-sem-fila` module |

## Versions on the test device

| Part | Version |
|---|---|
| ROM | [lineage-17.1-20261019-UNOFFICIAL-o7prolte](https://github.com/creeperxyz86/releases_o7prolte/releases/tag/17.1-beta) by [creeperxyz86](https://github.com/creeperxyz86) |
| `boot` | `boot-camera.img` from [v1.0](https://github.com/AzeiteBR12/galaxy-on7-arm64/releases/tag/v1.0) |
| `recovery` | `recovery-twrp64.img` from v1.0 |
| 64-bit Android parts | `on7-hibrido-v3.zip` from v1.0; it only fits this ROM |
| Magisk modules | `on7_ram` 1 and `on7_lanterna` 4; optional: `on7_wifi` 1 and LSPosed 2.2.3 |

## Documentation

The guides and code comments are in Brazilian Portuguese:

- [Kernel changes](docs/kernel.md)
- [64-bit camera](docs/camera.md)
- [Installing and reverting](docs/instalar.md)
- [Android tweaks](docs/celular.md)
- [Memory: ZRAM and background apps](docs/memoria.md)
- [Storage: shutdown, battery and read-only `/data`](docs/armazenamento.md)
- [Scrcpy without the queue](docs/scrcpy.md)

## Folders

- `kernel/`: the kernel changes as patches, with scripts to fetch the base and build
- `imagens/`: builds `boot` and `recovery`; `grava.sh` only writes if the file checksum matches, then reads the partition back
- `camera/`: swaps the kernel in the image, collects diagnostics and analyses the libraries
- `twrp64/`: test image that chooses between Android and TWRP with Volume Up
- `hibrido/`: scripts that add the 64-bit parts to Android; the parts are in the release package
- `modulos/`: Magisk modules for the camera, the torch, Wi-Fi and for freeing RAM
- `lsposed/`: LSPosed modules, one that fixes scrcpy and a template that makes an app write less; `compila.sh` builds both
- `celular/`: `/data/adb/service.d` scripts: ZRAM, background apps, read-ahead, app autostart, folder in RAM, logging off, clean storage shutdown, overnight compilation, and wear and weak-battery alerts
- `medidas/`: tools to measure storage reads and writes, read the chip block by block, test the battery and measure Wi-Fi response

## Building the kernel

You need Android's GCC 4.9 (`aarch64-linux-android-4.9`).

```sh
kernel/prepara.sh       # fetches the base, applies the patches and verifies the result
cd kernel
GCC64=/path/to/gcc ./mk.sh msm8916_sec_defconfig VARIANT_DEFCONFIG=msm8916_sec_o7lte_swaopen_defconfig SELINUX_DEFCONFIG=selinux_defconfig
GCC64=/path/to/gcc ./mk.sh -j4 Image.gz
```

## What is not here

The camera libraries and the 64-bit graphics driver belong to Samsung and Qualcomm and carry no redistribution licence. The libraries already ship with the ROM; `hibrido.sh` downloads the driver.

The ROM is not included either: get it from [creeperxyz86's page](https://github.com/creeperxyz86/releases_o7prolte/releases/tag/17.1-beta).

Prebuilt images are in the Releases, outside the git history. To rebuild them, place these in `imagens/`, along with the `SHA256SUMS` of that release, and run `python3 imagens/montar.py`:

- `boot-original.img` and `recovery-original.img`
- `lk2nd-msm8916.img`
- `teste-arm64.img`: lk2nd in the first 512 KB, followed by the Android boot image with the arm64 kernel

## Tests

The riskiest scripts have tests, which also cover truncated files, lack of space and interruptions halfway:

| Test | Where it runs |
|---|---|
| `hibrido/testes/instalar.sh`, `kernel/testes/prepara.sh`, `celular/testes/computador.sh` | on any Linux machine |
| `imagens/testes/grava.sh` | on the phone, on fake partitions in RAM |
| `celular/testes/desligamento.sh`, `modulos/testes/instaladores.sh` | on the phone, in fake folders |

The top of each file says how to run it.

## Contributors

| Who | Role |
|---|---|
| [@AzeiteBR12](https://github.com/AzeiteBR12) | idea, decisions, on-device testing and maintenance |
| [Claude](https://github.com/claude), by Anthropic | code, diagnostics and documentation |

## Authorship and credits

The code and texts in this repository were written by **Claude**, by Anthropic, at the request of the repository's maintainer, who tested them on the device.

The project only exists thanks to the work of:

- [creeperxyz86](https://github.com/creeperxyz86): the [lineage-17.1-20261019-UNOFFICIAL-o7prolte](https://github.com/creeperxyz86/releases_o7prolte/releases/tag/17.1-beta) ROM, used in every test
- [Galaxy-MSM8916](https://github.com/Galaxy-MSM8916/android_kernel_samsung_msm8916): kernel base, with code from Samsung, Qualcomm and Linux
- [lk2nd](https://github.com/msm8916-mainline/lk2nd): the bootloader that makes a 64-bit kernel bootable
- [LineageOS](https://github.com/LineageOS), [Asus-MSM8916](https://github.com/Asus-MSM8916) and [TheMuppets](https://github.com/TheMuppets): system and 64-bit parts
- [TWRP](https://twrp.me) and [Magisk](https://github.com/topjohnwu/Magisk)

## Licence

GPL-2.0, the same as the kernel. See `LICENSE`.
