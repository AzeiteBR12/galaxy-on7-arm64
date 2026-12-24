# desmonta um trecho de biblioteca ARM/Thumb por endereço, com nomes de funções e textos: trecho.py <lib> <início hex> <fim hex> [tudo]
import sys,struct,re
from elftools.elf.elffile import ELFFile
from capstone import *
fn,ini,fim=sys.argv[1],int(sys.argv[2],16),int(sys.argv[3],16); tudo=len(sys.argv)>4
e=ELFFile(open(fn,'rb')); m=bytearray()
for g in e.iter_segments():
    if g['p_type']=='PT_LOAD':
        f=g['p_vaddr']+g['p_filesz']; m.extend(b'\0'*max(0,f-len(m))); m[g['p_vaddr']:f]=g.data()
nomes={}; ds=e.get_section_by_name('.dynsym')
for y in ds.iter_symbols():
    if y['st_value']: nomes[y['st_value']&~1]=y.name
plt=e.get_section_by_name('.plt'); rel=e.get_section_by_name('.rel.plt')
for k,r in enumerate(rel.iter_relocations()): nomes[plt['sh_addr']+20+12*k]=ds.get_symbol(r['r_info_sym']).name
md=Cs(CS_ARCH_ARM,CS_MODE_THUMB); md.skipdata=True; reg={}
for i in md.disasm(bytes(m[ini:fim]),ini):
    x=''
    if i.mnemonic in('bl','blx','b.w') and i.op_str.startswith('#'): x=nomes.get(int(i.op_str[1:],0),'?')
    q=re.match(r'(\w+), \[pc, #(0x[0-9a-f]+|\d+)\]',i.op_str)
    if q and i.mnemonic.startswith('ldr'):
        a=((i.address+4)&~3)+int(q[2],0)
        if a+4<=len(m): v=struct.unpack_from('<I',m,a)[0]; reg[q[1]]=v; x='=%#x'%v
    q=re.match(r'(\w+), pc$',i.op_str)
    if q and i.mnemonic=='add' and q[1] in reg:
        v=(reg[q[1]]+i.address+4)&0xffffffff
        if v<len(m):
            s=bytes(m[v:v+90]).split(b'\0')[0]
            if len(s)>1 and all(9<=c<127 for c in s): x='"%s"'%s.decode().strip()
            elif v&~1 in nomes: x='&'+nomes[v&~1]
    if tudo or x or i.mnemonic.startswith(('b','cb','cmp','pop','push')) or 'movw' in i.mnemonic: print('  %x  %-7s %s%s'%(i.address,i.mnemonic,i.op_str,'   ; '+x if x else ''))
