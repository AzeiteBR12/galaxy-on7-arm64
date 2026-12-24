# decodifica msm_camera_sensor_slave_info (280 bytes) a partir do ponteiro devolvido por <sensor>_open_lib
import sys,struct
from elftools.elf.elffile import ELFFile
def le(fn,lib):
    e=ELFFile(open(fn,'rb')); m=bytearray(0x10000)
    for g in e.iter_segments():
        if g['p_type']=='PT_LOAD': m[g['p_vaddr']:g['p_vaddr']+g['p_filesz']]=g.data()
    a=struct.unpack_from('<I',m,lib)[0]; t=bytes(m[a:a+280]); s=lambda o:t[o:o+32].split(b'\0')[0].decode('latin1')
    print('##',fn.split('/')[-1],hex(a)); print(' bruto 0..140:',t[:140].hex(' ',4))
    print(' nome %r | eeprom %r | foco %r'%(s(0),s(32),s(64)))
    cam,=struct.unpack_from('<I',t,96); sl,fq,at=struct.unpack_from('<H2xII',t,100); rg,idv=struct.unpack_from('<HH',t,112)
    print(' câmera %d | endereço %#x (7 bits %#x) | i2c_freq %d | addr_type %d | reg. do id %#x | id %#x'%(cam,sl,sl>>1,fq,at,rg,idv))
    ps,n,pd,nd=struct.unpack_from('<IH2xIH2x',t,120); print(' ligar @%#x x%d | desligar @%#x x%d | init_params_valid %d'%(ps,n,pd,nd,t[136]), struct.unpack_from('<3I',t,140))
    V=('vdig','vio','vana','vaf','v_cust1','v_cust2'); G=('RESET','VANA','VDIG','VIO','VAF','STANDBY','...')
    for r,p,c in(('LIGA',ps,n),('DESLIGA',pd,nd)):
        for k in range(min(c,40) if p else 0):
            ty,v,cv,dl=struct.unpack_from('<IH2xiH',m,p+56*k); print('   %-7s %-4s %d  valor %-9d espera %d ms'%(r,('CLK','GPIO','VREG','MUX')[ty] if ty<4 else ty,v,cv,dl))
le('blobs/vendor/lib/libmmcamera_s5k3l2xx.so',0x4104); le('blobs/vendor/lib/libmmcamera_s5k5e3yx.so',0x2e20)
