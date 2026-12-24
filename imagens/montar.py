import struct,lzma
exec(open('../cpio.py').read())
L=524288; PG=2048; up=lambda n:(n+PG-1)//PG*PG; pad=lambda b:b+b'\0'*(up(len(b))-len(b))
t=open('teste-arm64.img','rb').read(); droid=t[L:]
ks,rs,dts=[struct.unpack('<I',droid[o:o+4])[0] for o in (8,16,40)]
kern=droid[PG:PG+ks]; dt=droid[PG+up(ks)+up(rs):][:dts]
raw=ramdisk('recovery-original.img')
rd=lzma.compress(raw,format=lzma.FORMAT_ALONE,filters=[{'id':lzma.FILTER_LZMA1,'preset':9|lzma.PRESET_EXTREME,'dict_size':1<<23}])
assert lzma.decompress(rd)==raw
hdr=bytearray(droid[:PG]); struct.pack_into('<I',hdr,16,len(rd))
rec=t[:L]+bytes(hdr)+pad(kern)+pad(rd)+pad(dt)+b'SEANDROIDENFORCE'
lk=open('lk2nd-msm8916.img','rb').read(); assert len(lk)<=L
boot=lk+b'\0'*(L-len(lk))+droid
open('recovery-twrp64.img','wb').write(rec); open('boot-arm64.img','wb').write(boot)
print('recovery',len(rec),'de 15728640 | boot',len(boot),'de 13631488')
