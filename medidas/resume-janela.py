# soma as gravações de um intervalo do rastro, por arquivo: resume-janela.py <rastro.txt> <início> <fim> <nomes.txt>
# nomes.txt: saída, no celular, de: find <pastas> -xdev -exec stat -c "%i %s %n" {} +
import re,sys,collections
nome={}
for l in open(sys.argv[4],errors='replace'):
    p=l.rstrip('\n').split(' ',2)
    if len(p)==3 and p[0].isdigit(): nome[p[0]]=(p[2].replace('/data/data/','').replace('/data/media/0/Android/data/','sd:'),int(p[1]))
a,b=float(sys.argv[2]),float(sys.argv[3]); W=collections.Counter(); N=collections.Counter(); Z=collections.Counter(); C=collections.defaultdict(collections.Counter); F=collections.Counter(); mx=collections.Counter()
for l in open(sys.argv[1],errors='replace'):
    m=re.match(r'\s*(.+?)-(\d+)\s+\[\d+\]\s+\S*\s*([\d.]+): (\w+): dev (\d+),(\d+) ino (\d+)(.*)',l)
    if not m or not a<=float(m[3])<b: continue
    i=m[7]; w=re.search(r'pos (\d+) len (\d+) copied (\d+)',m[8])
    if w: W[i]+=int(w[3]); N[i]+=1; Z[i]+=w[1]=='0'; mx[i]=max(mx[i],int(w[1])+int(w[3])); C[i][m[1]]+=1
    elif 'sync' in m[4]: F[i]+=1
print('%.0f s: %.1f MB gravados, %d fsync, %d arquivos'%(b-a,sum(W.values())/1e6,sum(F.values()),len(W)))
for i,v in W.most_common(16): print('%8.0f KB em %5d gravações de ~%5.0f B | %4d recomeços | fsync %3d | até %5d KB | %s | %s'%(v/1024,N[i],v/N[i],Z[i],F[i],mx[i]/1024,nome.get(i,('(inode %s, já apagado)'%i,0))[0][-95:],', '.join('%s×%d'%x for x in C[i].most_common(2))))
