"""Efface de la lumiere cuite les ombres des cartes et jetons figes, retires du jeu. OUT=dossier de cuisson python ombres.py ecrire poker bj, puis export.py lum"""
import numpy as np, json, sys, os, shutil
from PIL import Image
from scipy.ndimage import gaussian_filter as gf, median_filter, binary_dilation, binary_erosion
S=os.environ['OUT']+'/'; r=open('donnees/villa.bin','rb').read(); n=np.frombuffer(r,'<i4',1)[0]; h=json.loads(r[4:4+n])['surf']; o=4+n+h['o']; nv,ni=h['nv'],h['ni']
V=np.frombuffer(r,'<f4',nv*3,o).reshape(-1,3); N=np.frombuffer(r,'<f4',nv*3,o+12*nv).reshape(-1,3); U=np.frombuffer(r,'<f4',nv*2,o+48*nv).reshape(-1,2); C=np.frombuffer(r,'u1',nv*4,o+56*nv).reshape(-1,4); T=np.frombuffer(r,'<i4',ni,o+64*nv).reshape(-1,3)
A=[np.load(S+f'surf{i}.npy') for i in range(3)]; R=A[0].shape[0]; Q=400; im=[]; vert=(C[:,1]>C[:,0].astype(int)+40)|(C[:,2]>C[:,0].astype(int)+40)
def carte(X0,X1,Z0,Z1,Y0,Y1):
    W,H=int((X1-X0)*Q),int((Z1-Z0)*Q); gu=np.full((H,W,2),np.nan); x=np.arange(W)/Q+X0+.5/Q; z=np.arange(H)/Q+Z0+.5/Q; x,z=np.meshgrid(x,z); k=0; Vt=V[T]; s=(N[T[:,0]][:,1]>.9)&(Vt[:,:,1].min(1)>Y0)&(Vt[:,:,1].max(1)<Y1)&(Vt[:,:,0].max(1)>X0)&(Vt[:,:,0].min(1)<X1)&(Vt[:,:,2].max(1)>Z0)&(Vt[:,:,2].min(1)<Z1)&vert[T[:,0]]
    for t in T[s]:
        a,b,c=V[t]; d=(b[2]-c[2])*(a[0]-c[0])+(c[0]-b[0])*(a[2]-c[2])
        if abs(d)<1e-9: continue
        l1=((b[2]-c[2])*(x-c[0])+(c[0]-b[0])*(z-c[2]))/d; l2=((c[2]-a[2])*(x-c[0])+(a[0]-c[0])*(z-c[2]))/d; l3=1-l1-l2; m=(l1>=-1e-4)&(l2>=-1e-4)&(l3>=-1e-4); gu[m]=(l1[...,None]*U[t[0]]+l2[...,None]*U[t[1]]+l3[...,None]*U[t[2]])[m]; k+=1
    ok=~np.isnan(gu[...,0]); u=np.nan_to_num(gu); print(k,'triangles',ok.mean(), 'y', V[T[s]][:,:,1].min() if k else None); return ok,np.clip((u[...,1]*R).astype(int),0,R-1),np.clip((u[...,0]*R).astype(int),0,R-1)
for nom,b in (("poker",(-.5,2.5,.8,2.6,.74,.78)),("bj",(4.1,6.5,2.0,4.1,.84,.88)),("billard",(-1.7,1.5,-3.6,-1.2,.7,.9))):
    ok,iy,ix=carte(*b)
    if not ok.any(): continue
    L=A[0][iy,ix,:3].astype('f4'); l=L@np.array([.21,.72,.07],'f4'); w=ok.astype('f4'); g0=gf(l*w,4)/np.maximum(gf(w,4),1e-4)
    ref=gf(np.where(ok,g0,0),70)/np.maximum(gf(w,70),1e-4); 
    for _ in range(3): m=ok&(g0>.86*ref); ref=gf(g0*m,45)/np.maximum(gf(m.astype('f4'),45),1e-4)
    noir=binary_dilation(ok&(g0<.86*ref),iterations=14)&ok
    if nom=="billard" or "voir" in sys.argv: noir&=ok
    k=(ok&~noir).astype('f4'); F=np.stack([gf(L[...,c]*k,26)/np.maximum(gf(k,26),1e-5) for c in range(3)],-1); D=gf(noir.astype('f4'),6)[...,None]; D=np.where(noir[...,None],np.maximum(D,.5)*1.,D); D=np.clip(D*1.6,0,1); N_=L*(1-D)+F*D
    v=lambda a:(np.clip((a@np.array([.21,.72,.07],'f4'))*ok/np.percentile(l[ok],98),0,1)**.45*255).astype('u1'); a=np.hstack([v(L),(noir*255).astype('u1'),v(N_)]); im.append(Image.fromarray(a).resize((1500,int(1500*a.shape[0]/a.shape[1]))))
    if "ecrire" in sys.argv and nom in sys.argv:
        for i in range(3):
            L=A[i][iy,ix,:3].astype('f4'); F=np.stack([gf(L[...,c]*k,26)/np.maximum(gf(k,26),1e-5) for c in range(3)],-1); q=(D[...,0]>.01)&ok; A[i][iy[q],ix[q],:3]=(L*(1-D)+F*D)[q]
if "ecrire" in sys.argv: [np.save(S+f'surf{i}.npy',A[i]) for i in range(3)]
H=sum(i.size[1] for i in im); z=Image.new('L',(1500,H)); y=0
for i in im: z.paste(i,(0,y)); y+=i.size[1]
z.save(S+'feutres.png')
