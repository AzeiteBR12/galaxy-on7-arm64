import struct,lzma,hashlib
exec(open('../cpio.py').read())
def full(raw):
    o=0
    while True:
        f=[int(raw[o+6+i*8:o+14+i*8],16) for i in range(13)]
        ns,size=f[11],f[6]; name=raw[o+110:o+110+ns-1].decode(); s=(o+110+ns+3)&~3
        data=raw[s:s+size]; o=(s+size+3)&~3
        if name=='TRAILER!!!': return
        yield name,f[1],f[2],f[3],f[4],f[9],f[10],data
out=bytearray(); ino=[300000]
def add(name,mode,uid=0,gid=0,nlink=1,maj=0,mn=0,data=b''):
    ino[0]+=1
    h=[ino[0],mode,uid,gid,nlink,0,len(data),0,0,maj,mn,len(name)+1,0]
    out.extend(b'070701'+b''.join(b'%08X'%v for v in h)+name.encode()+b'\0')
    out.extend(b'\0'*(-len(out)%4)); out.extend(data); out.extend(b'\0'*(-len(out)%4))
add('init',0o100750,data=open('seletor','rb').read())
for pre,img in (('a','../imagens/boot-original.img'),('t','../imagens/recovery-original.img')):
    add(pre,0o040755,nlink=2)
    for n,m,u,g,nl,maj,mn,d in full(ramdisk(img)):
        if n=='.': continue
        add(pre+'/'+n,m,u,g,1 if m&0o170000!=0o040000 else 2,maj,mn,d)
add('TRAILER!!!',0)
out.extend(b'\0'*(-len(out)%512))
rd=lzma.compress(bytes(out),format=lzma.FORMAT_ALONE,filters=[{'id':lzma.FILTER_LZMA1,'preset':9|lzma.PRESET_EXTREME,'dict_size':1<<23}])
assert lzma.decompress(rd)==bytes(out)
base=open('../imagens/teste-arm64.img','rb').read()
L=524288; boot=base[L:]; PG=2048; up=lambda n:(n+PG-1)//PG*PG; pad=lambda b:b+b'\0'*(up(len(b))-len(b))
ks,rs,ss,dts=[struct.unpack('<I',boot[o:o+4])[0] for o in (8,16,24,40)]
kern=boot[PG:PG+ks]; dt=boot[PG+up(ks)+up(rs):][:dts]
hdr=bytearray(boot[:PG]); struct.pack_into('<I',hdr,16,len(rd))
img=base[:L]+bytes(hdr)+pad(kern)+pad(rd)+pad(dt)+b'SEANDROIDENFORCE'
open('arm64-twrp.img','wb').write(img)
print('ramdisk lzma',len(rd),'| imagem',len(img),'| partição 15728640 | sobra',15728640-len(img))
for n,m,_,_,d in entries(bytes(out)):
    if n in ('init','a/init','t/init','a/fstab.qcom','t/twres'): print(' ',n,oct(m),len(d))
