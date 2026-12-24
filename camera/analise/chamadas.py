# mostra o código em volta de cada ioctl de uma biblioteca: chamadas.py <lib> <nr,nr,...> [antes] [depois]
import sys,re
from elftools.elf.elffile import ELFFile
from capstone import *
fn=sys.argv[1]; alvos={int(x) for x in sys.argv[2].split(',')}
antes=int(sys.argv[3]) if len(sys.argv)>3 else 30; depois=int(sys.argv[4]) if len(sys.argv)>4 else 8
e=ELFFile(open(fn,'rb')); s=e.get_section_by_name('.text'); d=s.data(); base=s['sh_addr']
# nomes: símbolos locais/exportados e entradas da PLT
nomes={}
for t in('.dynsym','.symtab'):
    x=e.get_section_by_name(t)
    if x:
        for y in x.iter_symbols():
            if y['st_value'] and y['st_info']['type']=='STT_FUNC': nomes[y['st_value']&~1]=y.name
rel=e.get_section_by_name('.rel.plt'); plt=e.get_section_by_name('.plt'); ds=e.get_section_by_name('.dynsym')
if rel and plt:
    for k,r in enumerate(rel.iter_relocations()): nomes[plt['sh_addr']+20+12*k]=ds.get_symbol(r['r_info_sym']).name
md=Cs(CS_ARCH_ARM,CS_MODE_THUMB); md.skipdata=True
ins=list(md.disasm(d,base)); lo={}
import struct
def lit(i):
    m=re.search(r'\[pc, #(0x[0-9a-f]+|\d+)\]',i.op_str)
    if not m: return None
    a=((i.address+4)&~3)+int(m[1],0)-base
    return struct.unpack_from('<I',d,a)[0] if 0<=a<=len(d)-4 else None
for k,i in enumerate(ins):
    w=None
    if i.mnemonic in('movw','mov.w','movt'):
        m=re.match(r'(\w+), #(0x[0-9a-f]+|\d+)$',i.op_str)
        if m:
            r,v=m[1],int(m[2],0)
            if i.mnemonic=='movt':
                if r in lo and i.address-lo[r][1]<64: w=(v<<16)|lo[r][0]
            else: lo[r]=(v&0xffff,i.address)
    elif i.mnemonic.startswith('ldr') and 'pc' in i.op_str: w=lit(i)
    if w and (w>>8)&0xff==0x56 and (w>>30) and (w&0xff)-0xC0 in alvos:
        f=max((a for a in nomes if a<=i.address),default=0)
        print('\n### PRIV+%d tam=%d em %#x (%s+%#x)'%((w&0xff)-0xC0,(w>>16)&0x3fff,i.address,nomes.get(f,'?'),i.address-f))
        for j in ins[max(0,k-antes):k+depois]:
            t=''
            if j.mnemonic in('bl','blx','b.w') and j.op_str.startswith('#'): t='   ; '+nomes.get(int(j.op_str[1:],0),'')
            l=lit(j) if j.mnemonic.startswith('ldr') and 'pc' in j.op_str else None
            if l is not None: t='   ; =%#x'%l
            print('  %s%x  %-8s %s%s'%('>' if j is i else ' ',j.address,j.mnemonic,j.op_str,t))
