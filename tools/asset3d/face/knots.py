# 목 앞에 구겨져 뭉친 메시를 펴고 색을 둘레 털색으로 맞춤 (한 번만 실행).  python knots.py corgi samoyed
import sys,os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from write import *
from bake import weld,normals
from scipy.ndimage import gaussian_filter,distance_transform_edt
ST=os.environ.get('PET_STAGE','assets/simulation/stage/')
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
AT={'corgi':[(0,.211,.186,.036)],'samoyed':[(0,.255,.186,.045),(0,.288,.165,.042)]}
for b in sys.argv[1:]:
    g=G(ST+f'dog_{b}.glb');T=g.tex.shape[0];im=g.tex.astype(float)
    o,_,t=raster(g.uv*T,np.zeros(len(g.pos)),g.idx,g.pos,T,T);on=t>=0
    P,q,tr,Ad=weld(g.pos,g.idx);nr=g.nrm.copy()
    for x,y,z,R in AT[b]:
        c=np.array([x,y,z]);near=np.where(np.linalg.norm(P-c,axis=1)<R*1.3)[0]
        cnt=np.array([(np.linalg.norm(P[near]-P[i],axis=1)<.007).sum() for i in near]);k=near[cnt>=max(8,np.percentile(cnt,75))];c=np.median(P[k],0);print(b,'뭉친 가운데',c.round(3),'점',len(k))
        w=ss(R,R*.6,np.linalg.norm(P-c,axis=1))[:,None]
        for _ in range(250): P=P+.6*w*(Ad@P-P)
        Nn=normals(P,tr)[q];S=Nn.copy();ww=ss(R,R*.6,np.linalg.norm(P-c,axis=1))[q][:,None];nr=nr*(1-ww)+S*ww
        d=np.linalg.norm(o[...,:3]-c,axis=-1);m=ss(R*.8,R*.45,d)*on;ring=on&(d>R*.8)&(d<R*1.3);f=np.median(im[ring],0)
        noise=gaussian_filter(np.random.default_rng(2).normal(0,1,(T,T)),(3,.8))*18;im=im*(1-m[...,None])+(f+noise[...,None])*m[...,None]
    g.pos=P[q];g.nrm=nr/np.maximum(np.linalg.norm(nr,axis=1,keepdims=True),1e-9)
    print(b,write(g,im.clip(0,255).astype('u1'),ST+f'dog_{b}.glb',88)//1024,'KB')
