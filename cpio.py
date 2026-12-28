"""Peças em comum para abrir e montar imagens de boot. Um arquivo cortado ou trocado é recusado, em vez de virar uma imagem quebrada."""
import hashlib, lzma, os, struct, sys, zlib

PG = 2048                                   # página das imagens do On7
LK = 524288                                 # os primeiros 512 KB são do lk2nd
LIMITE = {'boot': 13631488, 'recovery': 15728640}       # tamanho das partições


def para(motivo): sys.exit(f'ERRO: {motivo}')
def up(n): return (n + PG - 1) // PG * PG
def pad(b): return b + b'\0' * (up(len(b)) - len(b))
def u32(b, o): return struct.unpack_from('<I', b, o)[0]


def abre(nome):
    """Lê um arquivo de entrada e, se houver um SHA256SUMS ao lado, confere a soma."""
    if not os.path.exists(nome): para(f'falta o arquivo {os.path.abspath(nome)}')
    d = open(nome, 'rb').read(); lista = os.path.join(os.path.dirname(nome), 'SHA256SUMS'); somas = {}
    if os.path.exists(lista): somas = {n.lstrip('*'): s for s, n in (l.split(None, 1) for l in open(lista, encoding='utf8').read().splitlines() if l.strip())}
    s = somas.get(os.path.basename(nome))
    if s and s != hashlib.sha256(d).hexdigest(): para(f'{nome} não confere com o SHA256SUMS: baixe de novo')
    if not s: print(f'aviso: {os.path.basename(nome)} não está num SHA256SUMS ao lado dele; só confiro o formato')
    return d


def partes(d, nome):
    """Separa uma imagem de boot em cabeçalho, kernel, ramdisk e árvore de dispositivos."""
    if d[:8] != b'ANDROID!': para(f'{nome} não é uma imagem de boot do Android')
    k, r, s, pg, t = (u32(d, o) for o in (8, 16, 24, 36, 40))
    if pg != PG or s: para(f'{nome} não tem o formato das imagens do On7')
    a = PG + up(k); b = a + up(r)
    if not k or not r or len(d) < b + t: para(f'{nome} está cortada: tem {len(d)} bytes e devia ter ao menos {b + t}')
    return bytearray(d[:PG]), d[PG:PG + k], d[a:a + r], d[b:b + t]


def ramdisk(nome):
    """Devolve o ramdisk de uma imagem de boot, já descomprimido e inteiro."""
    r = partes(abre(nome), nome)[2]
    try:
        if r[:2] != b'\x1f\x8b': return lzma.decompress(r)
        z = zlib.decompressobj(31); d = z.decompress(r)
    except (lzma.LZMAError, zlib.error) as e: para(f'o ramdisk de {nome} está corrompido ({e})')
    if not z.eof: para(f'o ramdisk de {nome} acaba antes da hora: a imagem está cortada')
    return d


def comprime(d):
    r = lzma.compress(d, format=lzma.FORMAT_ALONE, filters=[{'id': lzma.FILTER_LZMA1, 'preset': 9 | lzma.PRESET_EXTREME, 'dict_size': 1 << 23}])
    if lzma.decompress(r) != d: para('a compressão do ramdisk falhou')
    return r


def junta(inicio, cab, kern, rd, dt):
    """Monta a imagem: o que vem antes (lk2nd), cabeçalho, kernel, ramdisk e árvore de dispositivos."""
    cab = bytearray(cab); struct.pack_into('<I', cab, 8, len(kern)); struct.pack_into('<I', cab, 16, len(rd))
    return inicio + bytes(cab) + pad(kern) + pad(rd) + pad(dt) + b'SEANDROIDENFORCE'


def grava(nome, d, particao):
    """Só cria o arquivo se ele couber na partição, e nunca deixa um pela metade."""
    if len(d) > LIMITE[particao]: para(f'{nome} ficou com {len(d)} bytes e não cabe em {particao} ({LIMITE[particao]}). Nada foi criado')
    with open(nome + '.novo', 'wb') as f: f.write(d)
    os.replace(nome + '.novo', nome); print(f'{nome}: {len(d)} de {LIMITE[particao]} bytes, sha256 {hashlib.sha256(d).hexdigest()}')


def entradas(raw, tudo=False):
    """Percorre os arquivos de um ramdisk: nome, modo, major, minor e conteúdo; com tudo=True, também dono, grupo e nº de links."""
    o = 0
    while True:
        if raw[o:o + 6] != b'070701': para('o ramdisk não está no formato esperado, ou acaba antes da hora')
        f = [int(raw[o + 6 + i * 8:o + 14 + i * 8], 16) for i in range(13)]; n = f[11]
        nome = raw[o + 110:o + 110 + n - 1].decode(); s = (o + 110 + n + 3) & ~3; d = raw[s:s + f[6]]; o = (s + f[6] + 3) & ~3
        if nome == 'TRAILER!!!': return
        yield (nome, f[1], f[2], f[3], f[4], f[9], f[10], d) if tudo else (nome, f[1], f[9], f[10], d)
