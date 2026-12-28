# vagues periodiques -> normales + caustiques (vraie refraction de rayons)
import numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter
N=512; r=np.random.default_rng(5); k=np.fft.fftfreq(N,1/N); kx,ky=np.meshgrid(k,k); K=np.hypot(kx,ky)
def h(lo,hi,p): 
    a=np.where((K>=lo)&(K<=hi),1/np.maximum(K,1)**p,0); f=np.fft.ifft2(a*np.exp(2j*np.pi*r.random((N,N)))).real; return f/f.std()
def gr(z): F=np.fft.fft2(z); return np.fft.ifft2(F*2j*np.pi*kx).real,np.fft.ifft2(F*2j*np.pi*ky).real
z=h(2,22,2.0); gx,gy=gr(z); s=np.hypot(gx,gy).std()*3.2; n=np.stack([gx/s,gy/s],-1); n=np.clip(n*.5+.5,0,1); Image.fromarray((np.dstack([n,np.ones((N,N))])*255).astype('u1')).save('data/vagues.png')
z=h(2,9,1.6); gx,gy=gr(z); q=.030/np.hypot(gx,gy).std(); H=np.zeros((N,N)); yy,xx=np.mgrid[0:N,0:N]/N
for i in range(60):
    j=r.random((2,N,N))/N; dx=gx*q; dy=gy*q; X=((xx+j[0]+dx)%1*N).astype(int)%N; Y=((yy+j[1]+dy)%1*N).astype(int)%N; np.add.at(H,(Y,X),1)
H/=60; H=gaussian_filter(H,1.3,mode='wrap'); H=np.clip((H-.35)/4.2,0,1)**.72; Image.fromarray((H*255).astype('u1')).save('data/caustique.png'); print(H.mean(),H.max())
