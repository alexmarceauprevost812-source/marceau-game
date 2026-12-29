import cv2,numpy as np,os
B='/mnt/user-data/uploads/3-2-1-action/references/decor_carte/brut/'; O='textures/'; N=512
def aplanit(a,s=60):   # enleve les grandes taches de lumiere pour que la repetition ne se voie pas
    f=a.astype(np.float32); return np.clip(f-cv2.GaussianBlur(f,(0,0),s)+f.mean((0,1)),0,255)
def meilleur(a,axe,lo=560):   # coupe la ou le motif se repete le mieux
    if axe==1: a=a.transpose(1,0,2)
    g=cv2.cvtColor(a.astype(np.uint8),cv2.COLOR_BGR2GRAY).astype(np.float32); t=g[:24]; best=(1e18,len(g))
    for h in range(lo,len(g)-24):
        d=((g[h:h+24]-t)**2).mean()
        if d<best[0]: best=(d,h)
    a=a[:best[1]]
    return a.transpose(1,0,2) if axe==1 else a
def fondu(a,b=40):     # fond les bords opposes ensemble
    a=a.astype(np.float32)
    for ax in (0,1):
        if ax==1: a=a.transpose(1,0,2)
        n=len(a); w=np.linspace(0,1,b)[:,None,None]; top=a[:b].copy(); bot=a[n-b:].copy()
        a=a[:n-b].copy(); a[:b]=top*w+bot*(1-w)
        if ax==1: a=a.transpose(1,0,2)
    return a
def decale(a,k=220):   # melange avec une copie decalee : aucune couture pour les matieres sans motif
    a=a.astype(np.float32); h,w=a.shape[:2]; r=np.roll(np.roll(a,h//2,0),w//2,1)
    yy,xx=np.mgrid[0:h,0:w]; d=np.minimum(np.minimum(yy,h-1-yy),np.minimum(xx,w-1-xx)).astype(np.float32)
    m=np.clip(d/k,0,1)[...,None]; m=m*m*(3-2*m); out=a*m+r*(1-m); mu=out.mean((0,1)); sd=a.std()/max(out.std(),1); return np.clip((out-mu)*sd+mu,0,255)
def normale(a,force):
    g=cv2.cvtColor(a.astype(np.uint8),cv2.COLOR_BGR2GRAY).astype(np.float32)/255; g=np.pad(g,8,mode='wrap'); g=cv2.GaussianBlur(g,(0,0),.8)
    dx=cv2.Sobel(g,cv2.CV_32F,1,0,ksize=3)[8:-8,8:-8]*force; dy=cv2.Sobel(g,cv2.CV_32F,0,1,ksize=3)[8:-8,8:-8]*force
    n=np.dstack([-dx,-dy,np.ones_like(dx)]); n/=np.linalg.norm(n,axis=2,keepdims=True); return ((n[...,::-1]*.5+.5)*255).astype(np.uint8)   # BGR pour cv2 -> RGB = x,y,z
def sauve(nom,a,force=2.0,neutre=False,cible=None):
    a=cv2.resize(a.astype(np.float32),(N,N),interpolation=cv2.INTER_AREA)
    if neutre:     # gris clair : la couleur du jeu reste, la texture ajoute le grain
        g=cv2.cvtColor(a.astype(np.uint8),cv2.COLOR_BGR2GRAY).astype(np.float32); g=g/np.percentile(g,92)*235; a=np.dstack([np.clip(g,0,255)]*3)
    if cible is not None: a=np.clip(a+(np.array(cible[::-1],np.float32)*255-a.mean((0,1)))*.6,0,255)
    cv2.imwrite(O+nom+'.png',a.astype(np.uint8)); cv2.imwrite(O+nom+'_n.png',normale(a,force))
    return float(cv2.cvtColor(a.astype(np.uint8),cv2.COLOR_BGR2GRAY).mean()/255)
L=lambda n:cv2.imread(B+n+'.png'); M={}
M['herbe']=sauve('herbe',decale(aplanit(L('herbe'))),2.5,cible=(.29,.40,.17))
M['terre']=sauve('terre',decale(aplanit(L('terre')[:,170:610]),120),2.5)
M['asphalte']=sauve('asphalte',decale(aplanit(L('asphalte'))),3.0,neutre=True)
M['roche']=sauve('roche',decale(aplanit(L('roche'))),2.5)
M['ecorce']=sauve('ecorce',fondu(aplanit(L('ecorce')),90),3.0)
M['aiguilles']=sauve('aiguilles',decale(L('aiguilles'),160),2.0,cible=(.13,.26,.13))
M['beton']=sauve('beton',decale(aplanit(L('beton'),30)),2.5,neutre=True)
for n,f,ne in (('planches_peintes',2.2,True),('bois_planches',2.0,True),('bardeaux',2.5,True),('tole',2.0,True),('brique',2.5,False)):
    a=L(n); a=aplanit(a,90); a=meilleur(meilleur(a,0),1); M[n]=sauve(n,fondu(a,16),f,neutre=ne)
# variation a grande echelle (sans couture, faite par calcul) pour casser la repetition du gazon
rng=np.random.default_rng(4); f=np.fft.fft2(rng.normal(size=(N,N))); ky,kx=np.meshgrid(np.fft.fftfreq(N)*N,np.fft.fftfreq(N)*N,indexing='ij'); k=np.hypot(kx,ky); k[0,0]=1
n1=np.real(np.fft.ifft2(f/k**1.7)); n1=(n1-n1.mean())/n1.std()
f2=np.fft.fft2(rng.normal(size=(N,N))); n2=np.real(np.fft.ifft2(f2/k**1.7)); n2=(n2-n2.mean())/n2.std()
v=np.dstack([200+18*n1-10*n2, 205+20*n1, 200+18*n1+14*n2]); cv2.imwrite(O+'variation.png',np.clip(v,120,255).astype(np.uint8)); M['variation']=float(v.mean()/255)
# nuages seuls (noir = ciel) a ajouter par-dessus le ciel du jeu, qui garde son jour et sa nuit
c=L('ciel_nuages').astype(np.float32)/255; hsv=cv2.cvtColor((c*255).astype(np.uint8),cv2.COLOR_BGR2HSV).astype(np.float32); m=np.clip((70-hsv[...,1])/45,0,1)*np.clip((hsv[...,2]-150)/60,0,1)
m=cv2.GaussianBlur(m,(0,0),2); m[:120]*=np.linspace(0,1,120)[:,None]; w=64; e=np.linspace(0,1,w)[None,:]; m[:,:w]=m[:,:w]*e+m[:,-w:][:,::-1]*(1-e)*0+m[:,:w]*0; 
l=m[:,:w].copy(); r=m[:,-w:].copy(); m[:,:w]=l*e; m[:,-w:]=r*e[:,::-1]
m[600:]=0   # rien sous l'horizon
cv2.imwrite(O+'nuages.png',(np.dstack([m*.80,m*.80,m*.82])*255).astype(np.uint8))
import json; json.dump(M,open('moyennes.json','w'),indent=1); print(M)
t=[cv2.imread(O+n+'.png') for n in ('herbe','terre','asphalte','roche','ecorce','aiguilles','beton','planches_peintes','bois_planches','bardeaux','tole','brique')]
cv2.imwrite('planche.jpg',np.vstack([np.hstack([np.tile(x,(2,2,1))[::2,::2] for x in t[i:i+6]]) for i in (0,6)]))
