"""Monta arm64-twrp.img: uma imagem de teste que escolhe entre o Android e o TWRP pelo Volume+. Pode ser chamado de qualquer pasta.
Precisa do seletor compilado nesta pasta e de boot-original.img, recovery-original.img e teste-arm64.img em imagens/."""
import os, sys
os.chdir(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, '..')
from cpio import LK, abre, comprime, entradas, grava, junta, para, partes, ramdisk

if not os.path.exists('seletor'): para('falta o seletor. Compile o seletor.c como programa estático de ARM 32 bits, por exemplo: zig cc -target arm-linux-musleabi -Os -static -s seletor.c -o seletor')
saida = bytearray(); ino = [300000]


def poe(nome, modo, uid=0, gid=0, nlink=1, maj=0, mn=0, dados=b''):
    ino[0] += 1
    h = [ino[0], modo, uid, gid, nlink, 0, len(dados), 0, 0, maj, mn, len(nome) + 1, 0]
    saida.extend(b'070701' + b''.join(b'%08X' % v for v in h) + nome.encode() + b'\0')
    saida.extend(b'\0' * (-len(saida) % 4)); saida.extend(dados); saida.extend(b'\0' * (-len(saida) % 4))


poe('init', 0o100750, dados=open('seletor', 'rb').read())
for pasta, img in (('a', '../imagens/boot-original.img'), ('t', '../imagens/recovery-original.img')):
    poe(pasta, 0o040755, nlink=2)
    for n, m, u, g, nl, maj, mn, d in entradas(ramdisk(img), tudo=True):
        if n != '.': poe(pasta + '/' + n, m, u, g, 1 if m & 0o170000 != 0o040000 else 2, maj, mn, d)
poe('TRAILER!!!', 0)
saida.extend(b'\0' * (-len(saida) % 512))
base = abre('../imagens/teste-arm64.img'); cab, kern, _, dt = partes(base[LK:], 'teste-arm64.img (depois do lk2nd)')
grava('arm64-twrp.img', junta(base[:LK], cab, kern, comprime(bytes(saida)), dt), 'recovery')
for n, m, _, _, d in entradas(bytes(saida)):
    if n in ('init', 'a/init', 't/init', 'a/fstab.qcom', 't/twres'): print(' ', n, oct(m), len(d))
