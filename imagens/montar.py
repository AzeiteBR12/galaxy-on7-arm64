"""Monta recovery-twrp64.img e boot-arm64.img, com o kernel arm64. Pode ser chamado de qualquer pasta.
Precisa, na pasta imagens/: teste-arm64.img, recovery-original.img e lk2nd-msm8916.img, das versões publicadas.
Ponha também o SHA256SUMS da mesma versão, para que os downloads sejam conferidos."""
import os, sys
os.chdir(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, '..')
from cpio import LK, abre, comprime, grava, junta, para, partes, ramdisk

teste = abre('teste-arm64.img'); lk = abre('lk2nd-msm8916.img')
if len(lk) > LK: para('o lk2nd não cabe nos 512 KB reservados para ele')
cab, kern, _, dt = partes(teste[LK:], 'teste-arm64.img (depois do lk2nd)')
if dt[:4] != b'QCDT': para('teste-arm64.img não tem a árvore de dispositivos esperada')
grava('recovery-twrp64.img', junta(teste[:LK], cab, kern, comprime(ramdisk('recovery-original.img')), dt), 'recovery')
grava('boot-arm64.img', lk + b'\0' * (LK - len(lk)) + teste[LK:], 'boot')
