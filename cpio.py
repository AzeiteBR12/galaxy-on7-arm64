import struct,gzip,zlib,lzma,sys
def ramdisk(fn):
    d=open(fn,'rb').read(); k,r,pg=[struct.unpack('<I',d[o:o+4])[0] for o in (8,16,36)]
    rd=d[pg+(k+pg-1)//pg*pg:][:r]
    return zlib.decompressobj(31).decompress(rd) if rd[:2]==b'\x1f\x8b' else lzma.decompress(rd)
def entries(raw):
    o=0
    while True:
        assert raw[o:o+6]==b'070701'
        f=[int(raw[o+6+i*8:o+14+i*8],16) for i in range(13)]
        mode,size,ns=f[1],f[6],f[11]
        name=raw[o+110:o+110+ns-1].decode(); s=(o+110+ns+3)&~3
        data=raw[s:s+size]; o=(s+size+3)&~3
        if name=='TRAILER!!!': return
        yield name,mode,f[9],f[10],data
