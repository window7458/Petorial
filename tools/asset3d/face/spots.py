# 눈에 띄는 작은 자국 고치기 (한 번만 실행).  python spots.py labrador corgi
#  labrador: 화면에서 털을 밝게 하므로(tint) 코는 미리 그만큼 어둡게 해서 까만 코로 보이게 함
#  corgi: 입꼬리 옆 초승달 모양 이음 자국을 둘레 털색으로 메움
import sys,os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from write import *
from scipy.ndimage import gaussian_filter,distance_transform_edt
ST=os.environ.get('PET_STAGE','assets/simulation/stage/')
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
for b in sys.argv[1:]:
    g=G(ST+f'dog_{b}.glb');T=g.tex.shape[0];o,z,t=raster(g.uv*T,np.zeros(len(g.pos)),g.idx,np.c_[g.pos,g.head],T,T);on=t>=0
    x,y,Z,hd=o[...,0],o[...,1],o[...,2],o[...,3];im=g.tex.astype(float);H=g.pos[g.head>.5];n=H[H[:,2].argmax()]
    if b=='labrador':
        d=np.sqrt(((x-n[0])/1.15)**2+(y-n[1]+.003)**2+((Z-n[2])*.7)**2);m=(ss(.019,.0125,d)*on*(hd>.3))[...,None]
        sm=np.stack([gaussian_filter(im[...,k],1.5) for k in range(3)],-1);out=im*(1-m)+np.clip(sm*.42,4,44)*np.array([.97,.98,1.04])*m
    if b=='corgi':
        from scipy.spatial import cKDTree
        R=.0125;w=np.zeros((T,T));out=im.copy();rng=np.random.default_rng(1);gr=gaussian_filter(rng.normal(0,1,(T,T)),(1.8,.7))*14
        for s_ in(-1,1):
            c=np.array([n[0]+s_*.0335,n[1]-.0235]);r=np.hypot(x-c[0],y-c[1]);side=on&(hd>.3)&(Z>n[2]-.09)&(x*s_>0)
            q=side&(r<R);k=np.argwhere(side&(r>R)&(r<R*1.7));k=k[rng.permutation(len(k))[:6000]].T;tr=cKDTree(np.stack([x[k[0],k[1]],y[k[0],k[1]],Z[k[0],k[1]]],1))
            p=np.stack([x[q],y[q],Z[q]],1);d,h=tr.query(p,k=400);a=1/(d+.002)**2;col=(im[k[0],k[1]][h]*a[...,None]).sum(1)/a.sum(1)[:,None]
            mm=ss(R,R*.65,r[q])[:,None];out[q]=im[q]*(1-mm)+(col+gr[q][:,None])*mm;w[q]=mm[:,0]
        m=w
    bj=distance_transform_edt(~on,return_distances=False,return_indices=True);out[~on]=out[bj[0],bj[1]][~on]
    print(b,'코끝',n.round(3),'고친 비율',round(float(m.sum()/on.sum()),4),write(g,out.clip(0,255).astype('u1'),ST+f'dog_{b}.glb',86)//1024,'KB')
