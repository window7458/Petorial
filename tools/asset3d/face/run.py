import sys
from bake import *;from multiprocessing import Pool;from PIL import ImageDraw
def one(b):
    L=[];g=G(STAGE+f'dog_{b}.glb');out,ns,_,X,keys=bake(b,g,lambda *a:L.append(' '.join(map(str,a))));from write import write;L.append(f'{b} MB '+str(round(write(g,out,f'out/dog_{b}.glb')/1e6,2)))
    K=(g.head>.3)[g.idx].any(1);_,_,_,mx,cy=views(b,g);im=[]
    for yaw,tex in((0,g.tex),(0,out),(.75,out),(-.75,out)):
        c,s=np.cos(yaw),np.sin(yaw);zc=.18;x=(g.pos[:,0]-mx)*c-(g.pos[:,2]-zc)*s;z=(g.pos[:,0]-mx)*s+(g.pos[:,2]-zc)*c;nx=ns[:,0]*c-ns[:,2]*s;nz=ns[:,0]*s+ns[:,2]*c;w=.25;n=360
        o,zb,_=raster(np.c_[(x+w/2)/w*n,n-(g.pos[:,1]-cy+w/2)/w*n],z,g.idx,np.c_[g.uv,nx,ns[:,1],nz],n,n,K);col=sample(tex,o[...,0],o[...,1])*(.7+.35*np.clip(o[...,2:]@np.array([.3,.6,.7]),0,1))[...,None];col[zb<-1e8]=200;im.append(Image.fromarray(col.clip(0,255).astype('u1')))
    c=Image.new('RGB',(n*4,n));[c.paste(i,(k*n,0)) for k,i in enumerate(im)];return b,c,'\n'.join(L)
if __name__=='__main__':
    B=sys.argv[1].split(',') if len(sys.argv)>1 else NAMES
    with Pool(3) as p:R=p.map(one,B,chunksize=1)
    for b,c,l in R:print(l)
    for k in range(0,len(R),5):
        s=Image.new('RGB',(1440,360*len(R[k:k+5])));[s.paste(r[1],(0,i*360)) for i,r in enumerate(R[k:k+5])];s.save(f'{sys.argv[2] if len(sys.argv)>2 else "t"}{k//5}.jpg',quality=90)
