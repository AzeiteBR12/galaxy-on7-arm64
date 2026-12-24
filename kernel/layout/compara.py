"""compara o formato das estruturas em 32 e 64 bits a partir do DWARF"""
import sys
from elftools.elf.elffile import ELFFile
from elftools.elf.relocation import RelocationHandler as RH
# o formato ILP32 usa o tipo 1 (R_AARCH64_P32_ABS32), igual ao ABS32 de 64 bits (258)
RH._RELOCATION_RECIPES_AARCH64[1]=RH._RELOCATION_RECIPES_AARCH64[258]
def load(p):
    f=open(p,'rb'); e=ELFFile(f); d=e.get_dwarf_info(relocate_dwarf_sections=True)
    g={}
    for cu in d.iter_CUs():
        for die in cu.iter_DIEs():
            if die.tag=='DW_TAG_variable' and 'DW_AT_name' in die.attributes and die.get_parent().tag=='DW_TAG_compile_unit':
                g[die.attributes['DW_AT_name'].value.decode()]=die
        for die in cu.iter_DIEs():
            if die.tag=='DW_TAG_structure_type' and 'DW_AT_name' in die.attributes and 'DW_AT_byte_size' in die.attributes:
                g['struct '+die.attributes['DW_AT_name'].value.decode()]=die
    return g
def ty(die): return die.get_DIE_from_attribute('DW_AT_type') if 'DW_AT_type' in die.attributes else None
def nm(die): return die.attributes['DW_AT_name'].value.decode() if die is not None and 'DW_AT_name' in die.attributes else ''
def strip(t):
    while t is not None and t.tag in('DW_TAG_typedef','DW_TAG_const_type','DW_TAG_volatile_type'): t=ty(t)
    return t
def psize(cu): return cu['address_size']
def size(t):
    t=strip(t)
    if t is None: return 0
    if 'DW_AT_byte_size' in t.attributes: return t.attributes['DW_AT_byte_size'].value
    if t.tag=='DW_TAG_array_type':
        n=1
        for c in t.iter_children():
            if c.tag=='DW_TAG_subrange_type': n*=c.attributes['DW_AT_upper_bound'].value+1 if 'DW_AT_upper_bound' in c.attributes else 0
        return n*size(ty(t))
    if t.tag=='DW_TAG_pointer_type': return PS
    return 0
def flat(t,off=0,pre=''):
    """lista (caminho, offset, tamanho, tipo)"""
    t0=t; t=strip(t)
    if t is None: return
    if t.tag in('DW_TAG_structure_type','DW_TAG_union_type'):
        for c in t.iter_children():
            if c.tag!='DW_TAG_member': continue
            o=c.attributes['DW_AT_data_member_location'].value if 'DW_AT_data_member_location' in c.attributes else 0
            if isinstance(o,list): o=o[1]
            n=nm(c); yield from flat(ty(c),off+o,pre+('.' if pre and n else '')+n)
    elif t.tag=='DW_TAG_array_type':
        e=strip(ty(t))
        if e.tag in('DW_TAG_structure_type','DW_TAG_union_type'):
            n=size(t)//size(e)
            yield from flat(e,off,pre+'[0..%d]'%(n-1))
        else: yield (pre,off,size(t),'%s[%d]'%(nm(e) or e.tag[7:],size(t)//max(size(e),1)))
    elif t.tag=='DW_TAG_pointer_type':
        x=strip(ty(t)); yield (pre,off,size(t),'*'+((nm(x) or x.tag[7:]) if x is not None else 'void'))
    else: yield (pre,off,size(t),nm(t0) or nm(t) or t.tag[7:])
if __name__=='__main__':
    a=load(sys.argv[1]); b=load(sys.argv[2]); mostra='-v' in sys.argv; so=[x for x in sys.argv[3:] if x!='-v']
    for k in a:
        if k.startswith('struct '): continue
        if k not in b or (so and k not in so): continue
        t64,t32=ty(a[k]),ty(b[k]); n=nm(strip(t64))
        PS=8; l64=list(flat(t64)); s64=size(t64); PS=4; l32=list(flat(t32)); s32=size(t32)
        ig = s64==s32 and [x[:3] for x in l64]==[x[:3] for x in l32]
        print('%-9s %-40s 32=%-5d 64=%-5d'%('igual' if ig else 'DIFERE',n,s32,s64))
        if mostra or not ig:
            if len(l64)<70:
                for x,y in zip(l64,l32):
                    m=' ' if x[1:3]==y[1:3] else '*'
                    print('      %s %-46s 32: %4d/%-3d 64: %4d/%-3d %s'%(m,x[0],y[1],y[2],x[1],x[2],x[3]))
