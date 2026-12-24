import sys,struct,re
from elftools.elf.elffile import ELFFile
from capstone import *
from capstone.arm import *
def cods(fn):
    e=ELFFile(open(fn,'rb')); achou={}
    s=e.get_section_by_name('.text')
    if not s: return achou
    d=s.data(); base=s['sh_addr']
    # literais
    for o in range(0,len(d)-3,4):
        w=struct.unpack_from('<I',d,o)[0]
        if (w>>8)&0xff==0x56 and (w>>30) in(1,2,3) and (w&0xff)>=0xC0 and ((w>>16)&0x3fff)<0x1000: achou.setdefault(w,set()).add('lit')
    md=Cs(CS_ARCH_ARM,CS_MODE_THUMB); md.skipdata=True; md.detail=False
    lo={}
    for i in md.disasm(d,base):
        if i.mnemonic in('movw','mov.w','movt','mov','movs'):
            m=re.match(r'(\w+), #(0x[0-9a-f]+|\d+)$',i.op_str)
            if not m: continue
            r,v=m[1],int(m[2],0)
            if i.mnemonic=='movt':
                if r in lo and i.address-lo[r][1]<64:
                    w=(v<<16)|lo[r][0]
                    if (w>>8)&0xff==0x56 and (w&0xff)>=0xC0: achou.setdefault(w,set()).add('mov')
            else: lo[r]=(v&0xffff,i.address)
    return achou
if __name__=='__main__':
    for f in sys.argv[1:]:
        a=cods(f)
        if a: print(f.split('/')[-1]); [print('   %08x dir=%d nr=PRIV+%-3d tam=%-4d'%(w,w>>30,(w&0xff)-0xC0,(w>>16)&0x3fff)) for w in sorted(a,key=lambda w:(w&0xff,w))]
