# monta a imagem de teste da câmera: mesma imagem que está no boot, só com o Image.gz novo
import struct,sys,hashlib,gzip,os
A=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/'
L=524288; PG=2048; up=lambda n:(n+PG-1)//PG*PG; pad=lambda b:b+b'\0'*(up(len(b))-len(b))
u32=lambda b,o:struct.unpack_from('<I',b,o)[0]
base=open(A+'imagens/boot-arm64.img','rb').read()
droid=base[L:]; assert droid[:8]==b'ANDROID!'
ks,rs,ss,dts=u32(droid,8),u32(droid,16),u32(droid,24),u32(droid,40); assert u32(droid,36)==PG and ss==0
kern=droid[PG:PG+ks]; rd=droid[PG+up(ks):][:rs]; dt=droid[PG+up(ks)+up(rs):][:dts]
resto=droid[PG+up(ks)+up(rs)+up(dts):]; assert dt[:4]==b'QCDT' and resto[:16]==b'SEANDROIDENFORCE'
novo=open(A+'kernel/out/arch/arm64/boot/Image.gz','rb').read()
crua=gzip.decompress(novo); assert crua[56:60]==b'ARM\x64', 'não é Image arm64'
velha=gzip.decompress(kern[:]) if kern[:2]==b'\x1f\x8b' else b''
print('kernel no boot: %d (Image %d) | novo: %d (Image %d) | text_offset %#x -> %#x'%(ks,len(velha),len(novo),len(crua),struct.unpack_from('<Q',velha,8)[0],struct.unpack_from('<Q',crua,8)[0]))
h=bytearray(droid[:PG]); struct.pack_into('<I',h,8,len(novo))
print('endereços: kernel %#x ramdisk %#x (%d) tags %#x'%(u32(droid,12),u32(droid,20),rs,u32(droid,32)), 'cmdline:',droid[64:576].split(b'\0')[0].decode())
print('fim do kernel descomprimido em %#x'%(u32(droid,12)+len(crua)))
def monta(lk): 
    lk=open(A+lk,'rb').read()[:L]; return lk+b'\0'*(L-len(lk))+bytes(h)+pad(novo)+pad(rd)+pad(dt)+b'SEANDROIDENFORCE'
for nome,lk,lim in(('camera/recovery-camera.img','imagens/teste-arm64.img',15728640),('camera/boot-camera.img','imagens/lk2nd-msm8916.img',13631488)):
    b=monta(lk); assert len(b)<=lim,(len(b),lim); open(A+nome,'wb').write(b); print(nome,len(b),'de',lim,hashlib.sha256(b).hexdigest())
