import sys,struct
from elftools.elf.elffile import ELFFile
from capstone import *
import re,glob
M=ord('g')
for fn in sys.argv[1:]:
    e=ELFFile(open(fn,'rb')); s=e.get_section_by_name('.text')
    if not s: continue
    d=s.data(); ac=set()
    for o in range(0,len(d)-3,4):
        w=struct.unpack_from('<I',d,o)[0]
        if (w>>8)&0xff==M and (w&0xff)<40 and ((w>>16)&0x3fff) in(0,4,8,12,16,24,36,40,44,48,56): ac.add(w)
    md=Cs(CS_ARCH_ARM,CS_MODE_THUMB); md.skipdata=True; lo={}
    for i in md.disasm(d,s['sh_addr']):
        m=re.match(r'(\w+), #(0x[0-9a-f]+|\d+)$',i.op_str)
        if not m: continue
        r,v=m[1],int(m[2],0)
        if i.mnemonic=='movt':
            if r in lo and i.address-lo[r][1]<64:
                w=(v<<16)|lo[r][0]
                if (w>>8)&0xff==M and (w&0xff)<40 and ((w>>16)&0x3fff)<64: ac.add(w)
        elif i.mnemonic in('movw','mov.w','mov','movs'):
            lo[r]=(v&0xffff,i.address)
            if (v>>8)==M and (v&0xff)<40: ac.add(v)
    if ac: print(fn.split('/')[-1],[ '%08x(nr%d tam%d)'%(w,w&0xff,(w>>16)&0x3fff) for w in sorted(ac,key=lambda w:w&0xff)])
