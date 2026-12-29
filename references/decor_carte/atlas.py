# atlas de la vegetation : jupe de branches (repetable de gauche a droite), ecorce, touffe d'herbe
import cv2,numpy as np
rng=np.random.default_rng(11); W,H=512,1024; A=np.zeros((H,W,4),np.float32)
ai=cv2.imread('textures/aiguilles.png').astype(np.float32); ec=cv2.imread('textures/ecorce.png').astype(np.float32); he=cv2.imread('textures/herbe.png').astype(np.float32)
# --- jupe : rangees 0..383. Pleine en haut, pointes de branches qui pendent en bas
h=384; u=np.arange(W)[None,:]; v=(np.arange(h)[:,None]+.5)/h; bord=np.full(W,.54,np.float32)
for k in range(26):
    c=rng.uniform(0,W); w=rng.uniform(14,34); l=rng.uniform(.18,.42); d=np.abs((np.arange(W)-c+W/2)%W-W/2); bord=np.maximum(bord,.54+l*np.clip(1-d/w,0,1)**.7)
n=rng.normal(size=(h,W)).astype(np.float32); n=cv2.GaussianBlur(np.tile(n,(1,3)),(0,0),1.6)[:,W:2*W]; n/=n.std()
alpha=((bord[None,:]-v)*9+n*1.1>0).astype(np.float32)
trous=cv2.GaussianBlur(np.tile(rng.normal(size=(h,W)).astype(np.float32),(1,3)),(0,0),7)[:,W:2*W]; trous/=trous.std(); alpha*=((trous<1.7)|(v<.45)).astype(np.float32)
col=np.tile(ai,(1,1,1))[:h,:W]*(.50+.62*np.clip(v/np.maximum(bord[None,:],.01),0,1)**1.3)[...,None]
col+=np.array([8,22,10],np.float32)*np.clip((v-bord[None,:]+.16)/.16,0,1)[...,None]     # pousses plus claires au bout
A[:h,:,:3]=np.clip(col,0,255); A[:h,:,3]=alpha
# --- ecorce : rangees 384..639 (opaque)
A[384:640,:,:3]=ec[:256,:W]*.9; A[384:640,:,3]=1
# --- touffe d'herbe : rangees 640..1023
g=np.zeros((384,W,4),np.uint8); base=he.reshape(-1,3).mean(0)
for k in range(170):
    x0=rng.uniform(40,W-40); ht=372*rng.uniform(.3,1)**1.7; bend=rng.normal(0,70); wd=rng.uniform(1.8,4.5); t=np.linspace(0,1,14)
    xs=x0+bend*t**2; ys=383-ht*t; ww=wd*(1-t)**.8+.6
    poly=np.concatenate([np.stack([xs-ww,ys],1),np.stack([xs+ww,ys],1)[::-1]]).astype(np.int32)
    c=np.clip(base*rng.uniform(.72,1.12)+np.array([rng.uniform(-4,4),rng.uniform(0,12),rng.uniform(0,10)]),0,255)
    cv2.fillPoly(g,[poly],(int(c[0]),int(c[1]),int(c[2]),255),cv2.LINE_AA)
gg=g.astype(np.float32); gg[...,:3]*=(.8+.25*(1-(np.arange(384)[:,None,None]+.5)/384)); A[640:,:,:3]=gg[...,:3]; A[640:,:,3]=gg[...,3]/255
# couleur sous les zones transparentes (pas de halo noir au loin)
m=(A[...,3]>.5).astype(np.uint8); _,idx=cv2.distanceTransformWithLabels(1-m,cv2.DIST_L2,3,labelType=cv2.DIST_LABEL_PIXEL); ys,xs=np.nonzero(m); lut=np.zeros((idx.max()+1,3),np.float32); lut[idx[ys,xs]]=A[ys,xs,:3]; A[...,:3]=np.where(m[...,None]>0,A[...,:3],lut[idx])
cv2.imwrite('textures/vegetation.png',np.dstack([A[...,:3],A[...,3]*255]).astype(np.uint8))
p=np.full((H,W,3),(150,120,160),np.float32); a=A[...,3:]; cv2.imwrite('atlas_apercu.jpg',(A[...,:3]*a+p*(1-a)).astype(np.uint8))
