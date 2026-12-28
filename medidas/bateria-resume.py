"""Calcula a resistência interna com a saída de bateria.sh. Uso: python3 bateria-resume.py arquivo"""
import statistics as s, sys
R={}; O=[]
for l in open(sys.argv[1],encoding='utf8'):
    if l[0]=='#': print(l.strip()); continue
    x=l.split()
    if len(x)<4: continue
    if x[1] not in R: O.append(x[1])
    R.setdefault(x[1],[]).append((float(x[0]),int(x[2]),int(x[3])))
if len(O)<2 or min(len(R[k]) for k in O)<8: sys.exit('leituras insuficientes: o teste não chegou ao fim. As linhas acima, com #, dizem o motivo')
M={}; print('fase       n   mV: média  mín  máx | mA: média  mín  máx')
for k in O:
    r=[q for q in R[k] if q[0]>=R[k][0][0]+2.5]; v=[q[1] for q in r]; i=[q[2] for q in r]; M[k]=(s.mean(v),s.mean(i)); print('%-8s %3d   %d  %d  %d | %d  %d  %d'%(k,len(r),s.mean(v),min(v),max(v),s.mean(i),min(i),max(i)))
for a,b in zip(O,O[1:]):
    dv,di=M[b][0]-M[a][0],M[b][1]-M[a][1]
    if abs(di)>150: print('%s -> %s: %+d mV com %+d mA = %.2f ohm'%(a,b,dv,di,dv/di))
P=[(q[2],q[1]) for k in O for q in R[k]]; mx=s.mean(p[0] for p in P); my=s.mean(p[1] for p in P); sxy=sum((x-mx)*(y-my) for x,y in P); sxx=sum((x-mx)**2 for x,_ in P); syy=sum((y-my)**2 for _,y in P)
print('reta por %d leituras: %.2f ohm, sem carga %d mV, correlação %.2f | menor %d mV, maior corrente %d mA'%(len(P),sxy/sxx,my-sxy/sxx*mx,sxy/(sxx*syy)**.5,min(p[1] for p in P),max(abs(p[0]) for p in P)))
