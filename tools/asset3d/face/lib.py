import json,struct,io,numpy as np
from PIL import Image
CT={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'};NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
import os
STAGE=os.environ.get('PET_SRC','src')+'/'      # 굽기 전 원래 GLB (이미 구운 파일을 넣으면 두 번 구워짐)
REF=os.environ.get('PET_REF','ref')+'/m3d_%s_front_1.png'      # 모델을 뽑을 때 쓴 정면 그림 (저장소에 없음)
NAMES='beagle bichon bordercollie chihuahua corgi dachshund frenchie golden jindo labrador maltese mix pomeranian poodle samoyed schnauzer shiba shihtzu spitz yorkie'.split()
def ref(b): return np.asarray(Image.open(REF%('retriever' if b=='golden' else b)).convert('RGB'))
class G:
    def __init__(s,f):
        b=open(f,'rb').read();n=struct.unpack('<I',b[12:16])[0];s.j=json.loads(b[20:20+n]);s.b=b[28+n:]
        p=s.j['meshes'][0]['primitives'][0];s.p=p;a=p['attributes']
        s.pos=s.read(a['POSITION']).astype(float);s.nrm=s.read(a['NORMAL']).astype(float);s.uv=s.read(a['TEXCOORD_0']).astype(float);s.J=s.read(a['JOINTS_0']).astype(int);s.W=s.read(a['WEIGHTS_0']).astype(float)
        s.W/=s.W.sum(1,keepdims=True);s.idx=s.read(p['indices']).ravel().astype(int).reshape(-1,3)
        v=s.j['bufferViews'][s.j['images'][0]['bufferView']];o=v.get('byteOffset',0);s.tex=np.asarray(Image.open(io.BytesIO(s.b[o:o+v['byteLength']])).convert('RGB'))
        s.names=[s.j['nodes'][i]['name'] for i in s.j['skins'][0]['joints']]
        h=s.names.index('head');s.head=np.where(s.J==h,s.W,0).sum(1)
    def read(s,i):
        a=s.j['accessors'][i];v=s.j['bufferViews'][a['bufferView']];c=NC[a['type']]
        return np.frombuffer(s.b,np.dtype(CT[a['componentType']]),a['count']*c,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
def sample(tex,u,v):
    h,w=tex.shape[:2];x=np.clip(u*w-.5,0,w-1.001);y=np.clip(v*h-.5,0,h-1.001);i=x.astype(int);k=y.astype(int);fx=(x-i)[...,None];fy=(y-k)[...,None];t=tex.astype(float)
    return (t[k,i]*(1-fx)+t[k,np.minimum(i+1,w-1)]*fx)*(1-fy)+(t[np.minimum(k+1,h-1),i]*(1-fx)+t[np.minimum(k+1,h-1),np.minimum(i+1,w-1)]*fx)*fy
def raster(P2,Z,tri,attrs,H,W,keep=None):
    """P2: 화면 px, Z: 클수록 앞. attrs: (n,k). 결과 (H,W,k), zbuf, tri id"""
    out=np.zeros((H,W,attrs.shape[1]));zb=np.full((H,W),-1e9);ids=np.full((H,W),-1)
    for n,t in enumerate(tri):
        if keep is not None and not keep[n]: continue
        a,b,c=P2[t];x0,x1=int(max(0,np.floor(min(a[0],b[0],c[0])))),int(min(W-1,np.ceil(max(a[0],b[0],c[0]))));y0,y1=int(max(0,np.floor(min(a[1],b[1],c[1])))),int(min(H-1,np.ceil(max(a[1],b[1],c[1]))))
        if x1<x0 or y1<y0: continue
        d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(d)<1e-9: continue
        X,Y=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5)
        l0=((b[1]-c[1])*(X-c[0])+(c[0]-b[0])*(Y-c[1]))/d;l1=((c[1]-a[1])*(X-c[0])+(a[0]-c[0])*(Y-c[1]))/d;l2=1-l0-l1
        m=(l0>=-1e-3)&(l1>=-1e-3)&(l2>=-1e-3)
        if not m.any(): continue
        z=l0*Z[t[0]]+l1*Z[t[1]]+l2*Z[t[2]];S=(slice(y0,y1+1),slice(x0,x1+1));m&=z>zb[S]
        zb[S][m]=z[m];ids[S][m]=n;out[S][m]=(l0[m][:,None]*attrs[t[0]]+l1[m][:,None]*attrs[t[1]]+l2[m][:,None]*attrs[t[2]])
    return out,zb,ids
