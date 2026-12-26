"""La grana vicina di tavoli, tagliere, pavimenti e forno: R venature e tagli, G farina, B pietra (si ripete ai bordi).
Uso: python3 casa/strumenti/grana.py"""
import numpy as np, random
from PIL import Image, ImageDraw, ImageFilter
N=512; rng=np.random.default_rng(3); random.seed(3)
def rumore(fx,fy):
    # rumore morbido che si ripete ai bordi
    g=rng.random((fy,fx)).astype(np.float32)
    ys=np.arange(N)*fy/N; xs=np.arange(N)*fx/N
    y0=ys.astype(int); x0=xs.astype(int); ty=(ys-y0)[:,None]; tx=(xs-x0)[None,:]
    tx=tx*tx*(3-2*tx); ty=ty*ty*(3-2*ty)
    a=g[np.ix_(y0%fy,x0%fx)]; b=g[np.ix_(y0%fy,(x0+1)%fx)]; c=g[np.ix_((y0+1)%fy,x0%fx)]; d=g[np.ix_((y0+1)%fy,(x0+1)%fx)]
    return (a*(1-tx)+b*tx)*(1-ty)+(c*(1-tx)+d*tx)*ty
# R: venature lungo x, pori, tagli di coltello
onda=rumore(3,6)*1.1+rumore(8,16)*0.3
y=np.arange(N)[:,None]/N*np.ones((1,N))
ven=np.abs(np.sin((y*23+onda)*np.pi))**0.35
R=0.5+(ven-0.75)*0.55+(rumore(16,160)-0.5)*0.35+(rumore(128,256)-0.5)*0.18
tagli=Image.new("L",(N,N),128); d=ImageDraw.Draw(tagli)
for i in range(90):
    x,yy=random.uniform(0,N),random.uniform(0,N); a=random.gauss(1.15,0.35) if i%3 else random.gauss(2.0,0.3); l=random.uniform(12,60)
    for ox in (-N,0,N):
        for oy in (-N,0,N):
            p=(x+ox,yy+oy,x+ox+np.cos(a)*l,yy+oy+np.sin(a)*l)
            d.line(p,fill=62,width=1); d.line((p[0]+1.5,p[1],p[2]+1.5,p[3]),fill=178,width=1)
R=R+(np.array(tagli,np.float32)-128)/255
# G: farina a chiazze e granelli
m=np.clip((rumore(5,5)*0.7+rumore(17,17)*0.3-0.56)*4,0,1)
G=m*(0.35+0.65*(rumore(200,200)>0.45))+(rumore(256,256)>0.83)*0.45*np.clip(m*3+0.15,0,1)
# i granelli si ammorbidiscono: netti, la compressione (che tratta i tre canali insieme) faceva a quadretti anche le venature
def sfoca(c,r):
    t=Image.fromarray((np.clip(np.tile(c,(3,3)),0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))
    return np.array(t,np.float32)[N:2*N,N:2*N]/255
G=sfoca(G,1.4)
# B: pietra: macchie, pori, graffi
B=0.5+(rumore(6,6)-0.5)*0.3+(rumore(24,24)-0.5)*0.3+(rumore(96,96)-0.5)*0.22+(rumore(256,256)-0.5)*0.2
B=B-(rumore(180,180)>0.82)*0.14
im=np.stack([np.clip(x,0,1)*255 for x in (R,G,B)],-1).astype(np.uint8)
Image.fromarray(im).save("materiali/interni/dettaglio.webp",quality=88,method=6)
