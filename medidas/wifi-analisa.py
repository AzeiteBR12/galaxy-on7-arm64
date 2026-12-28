# resume o sinal.log do wifi-gravador.sh: resposta do roteador por nível de sinal e os sinais antes de cada queda
# uso: python3 -I wifi-analisa.py sinal.log
import re,sys,collections
L=[]
for l in open(sys.argv[1]):
    a=l.split()
    if len(a)>=7 and re.fullmatch(r'-?\d+',a[1]): L.append((a[0],int(a[1]),a[2],a[3],None if a[4]=='x' else float(a[4]),int(a[5]),int(a[6])))
    elif len(a)>=5: L.append((a[0],-127,a[1] if a[1] in '01' else '0',next((x for x in a if re.match(r'(wlan|rmnet|tun|dummy)',x)),'-'),None,int(a[-2]),int(a[-1])))
if not any(x[2]=='1' and x[1]>-127 for x in L): sys.exit('nenhuma medição com o Wi-Fi ligado neste arquivo')
print('%d medições, de %s a %s | bateria %d%% -> %d%%, mínima %.2f V'%(len(L),L[0][0],L[-1][0],L[0][5],L[-1][5],min(x[6] for x in L)/1000))
C=[x for x in L if x[2]=='1' and x[1]>-127]; print('conectado: pior sinal %d dBm'%min(x[1] for x in C))
for a,b,n in ((-65,1,'melhor que -65'),(-75,-65,'-65 a -75'),(-80,-75,'-75 a -80'),(-85,-80,'-80 a -85'),(-90,-85,'-85 a -90'),(-126,-90,'pior que -90')):
    y=[x for x in C if a<=x[1]<b]; r=[x[4] for x in y if x[4] is not None]
    if y: print('  %-15s %3d medições | roteador respondeu %3.0f%% | em média %.0f ms'%(n,len(y),100*len(r)/len(y),sum(r)/len(r) if r else 0))
print('rede em uso:',dict(collections.Counter(x[3] for x in L))); ant=None
for i,x in enumerate(L):
    e=(x[2],x[3])
    if e!=ant and ant: print('mudou às %s: ligado=%s rede=%s | sinais antes: %s'%(x[0],x[2],x[3],[y[1] for y in L[max(0,i-8):i]]))
    ant=e
