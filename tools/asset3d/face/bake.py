import sys;sys.path.insert(0,'fx')
from lib import *;from marks import M
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation as Ro
from scipy.sparse import coo_matrix,diags
from scipy.ndimage import distance_transform_edt,gaussian_filter,binary_erosion,binary_dilation
from skimage import color
N=480;T=2048
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def views(b,g):
    r=ref(b).astype(int);gr=(r[...,1]>r[...,0]+25)&(r[...,1]>r[...,2]+25);ys,xs=np.where(~gr);top=np.percentile(ys,.05)
    hh=np.percentile(ys,99.9)-top;m=ys<top+hh*.38;cx=np.median(xs[m]);s=hh*.56;P=g.pos[g.head>.5]
    return int(cx-s/2),int(top-s*.08),int(s),(P[:,0].max()+P[:,0].min())/2,(P[:,1].max()+P[:,1].min())/2
def weld(pos,idx):
    _,q=np.unique(np.round(pos,5),axis=0,return_inverse=True);q=q.ravel();n=q.max()+1;t=q[idx];e=np.r_[t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]];e=np.r_[e,e[:,::-1]]
    A=coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)).tocsr();A.data[:]=1;A=diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A;P=np.zeros((n,3));P[q]=pos
    return P,q,t,A
def normals(P,t):
    f=np.cross(P[t[:,1]]-P[t[:,0]],P[t[:,2]]-P[t[:,0]]);n=np.zeros_like(P)
    for k in range(3): np.add.at(n,t[:,k],f)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
def free_uv(g):
    '''한 점짜리 UV 를 받은 면(옛 땜질)에 아틀라스 빈 칸을 나눠 줌'''
    a,b_,c=(g.uv[g.idx[:,k]] for k in range(3));ar=np.abs((b_[:,0]-a[:,0])*(c[:,1]-a[:,1])-(b_[:,1]-a[:,1])*(c[:,0]-a[:,0]));bad=np.where((ar<1e-9)&(g.head[g.idx].min(1)>.35))[0]
    if not len(bad): return 0
    good=np.setdiff1d(np.arange(len(g.idx)),bad);_,_,tid=raster(g.uv*T,np.zeros(len(g.uv)),g.idx,g.uv,T,T,np.isin(np.arange(len(g.idx)),good));c=16
    occ=binary_dilation(tid>=0,iterations=3)[:T//c*c,:T//c*c].reshape(T//c,c,T//c,c).any((1,3));free=np.argwhere(~occ);assert len(free)>=len(bad),(len(free),len(bad))
    old=g.uv[g.idx[bad]].mean(1);n=len(g.pos);src=g.idx[bad].ravel();cell=free[:len(bad),::-1]*c
    uv=(cell[:,None]+np.array([[2,2],[13,2],[2,13]]))/T
    g.pos,g.nrm,g.J,g.W,g.head=(np.concatenate([x,x[src]]) for x in(g.pos,g.nrm,g.J,g.W,g.head));g.uv=np.r_[g.uv,uv.reshape(-1,2)];g.idx=g.idx.copy();g.idx[bad]=n+np.arange(len(bad)*3).reshape(-1,3);g.patch=(cell,old);return len(bad)
# 삐죽 나온 조각을 눌러 넣을 자리: (공 반지름 m, 다듬는 횟수, 자리 함수)
def region(b,P):
    x,y,z=P.T;f=P[:,2].max()
    R={'chihuahua':(.0075,6,ss(f-.075,f-.06,z)*ss(.346,.336,y)),'corgi':(.0075,4,ss(f-.085,f-.07,z)*ss(.318,.31,y)),'shiba':(.0075,4,ss(f-.075,f-.06,z)*ss(.35,.342,y)),
     'shihtzu':(.012,8,ss(.13,.15,z)*ss(.405,.395,y)),'samoyed':(.010,10,ss(.37,.385,y)*ss(.055,.042,np.abs(x))*ss(.1,.12,z)),'bichon':(.012,10,np.maximum(ss(.405,.42,y),ss(.345,.33,y)*ss(.17,.2,z))),
     'schnauzer':(.009,5,ss(f-.09,f-.07,z)*ss(.385,.375,y)),'maltese':(.008,4,ss(.13,.15,z)*ss(.395,.385,y)),'frenchie':(.008,3,ss(f-.07,f-.055,z)*ss(.30,.29,y))}
    return R.get(b)
def tidy(b,g):
    r=region(b,g.pos)
    if r is None: return
    from scipy.ndimage import binary_closing,binary_fill_holes
    rad,it,m=r;m=m*ss(.3,.6,g.head);P,q,t,Ad=weld(g.pos,g.idx);M_=np.zeros(len(P));M_[q]=m;h=.0016;K=(g.head>.05)[g.idx].any(1);tr=P[t[K]]
    lo=tr.min((0,1))-.03;dim=np.ceil((tr.max((0,1))+.03-lo)/h).astype(int);V=np.zeros(dim,bool);n=14;u=np.array([(i/n,j/n) for i in range(n+1) for j in range(n+1-i)])
    pts=(tr[:,None,0]*(1-u.sum(1))[None,:,None]+tr[:,None,1]*u[None,:,0,None]+tr[:,None,2]*u[None,:,1,None]).reshape(-1,3);V[tuple(((pts-lo)/h).astype(int).T)]=True
    V=binary_closing(V,iterations=2);hit=sum((np.maximum.accumulate(V if a_>0 else np.flip(V,ax_),ax_) if a_>0 else np.flip(np.maximum.accumulate(np.flip(V,ax_),ax_),ax_)).astype(int) for ax_ in range(3) for a_ in(1,-1));V|=hit>=5
    D=distance_transform_edt(V)*h;O=distance_transform_edt(~(D>rad))*h<rad      # 열기: 얇은 조각이 사라진 덩어리
    out,near=distance_transform_edt(~O,return_indices=True);ip=np.clip(((P-lo)/h).astype(int),0,dim-1).T;d=out[tuple(ip)]*h;tgt=(near[(slice(None),)+tuple(ip)].T+.5)*h+lo
    k=(M_*ss(h*.9,h*2,d)*(d<.022))[:,None];P=P*(1-k)+tgt*k
    for _ in range(it): P=P+.55*M_[:,None]*(Ad@P-P)
    g.pos=P[q];print(b,'눌러 넣은 점',int((k>.5).sum()),'최대 mm',round(float((d*(k[:,0]>.5)).max()*1000),1),'덩어리',int(O.sum()),flush=True)
def bake(b,g,log=print):
    g.patch=None;log(b,'새 칸',free_uv(g))
    x0,y0,s,mx,cy=views(b,g);w=.27;tidy(b,g);K=(g.head>.5)[g.idx].all(1);idx=g.idx
    P2=np.c_[(g.pos[:,0]-mx+w/2)/w*N,N-(g.pos[:,1]-cy+w/2)/w*N];_,zb,_=raster(P2,g.pos[:,2],idx,g.uv,N,N,K)
    keys=list(M[b]);A=np.array([M[b][k] for k in keys]);R2=np.c_[x0+A[:,0]/N*s,y0+A[:,1]/N*s];X=[]
    for k,a in zip(keys,A):
        i,j=int(a[2]),int(a[3]);win=zb[max(0,j-3):j+4,max(0,i-3):i+4];win=win[win>-1e8];z=np.median(win) if len(win) else np.nan
        X.append(((a[2]/N-.5)*w+mx,(.5-a[3]/N)*w+cy,z))
    X=np.array(X);ok=~np.isnan(X[:,2]);
    if not ok.all(): log(b,'점 없음',[k for k,o in zip(keys,ok) if not o])
    X,R2,keys=X[ok],R2[ok],[k for k,o in zip(keys,ok) if o];wt=np.array([1.6 if k in('eL','eR','n') else 1. if k in('m','cL','cR','kL','kR') else .6 for k in keys])
    X0=X.mean(0)
    def proj(p,q): r=Ro.from_rotvec(p[:3]).apply(q-X0);return np.c_[p[3]*r[:,0]+p[4],-p[3]*r[:,1]+p[5]],r[:,2]
    best=None
    for yaw in(-.6,0,.6):
        f=least_squares(lambda p:np.r_[((proj(p,X)[0]-R2)*wt[:,None]).ravel(),p[:3]*8],[0,yaw,0,1900,*R2.mean(0)],x_scale=[.1,.1,.1,300,30,30],loss='soft_l1',f_scale=12)
        if best is None or f.cost<best.cost: best=f
    p=best.x;rot=Ro.from_rotvec(p[:3]);res=R2-proj(p,X)[0]
    log(b,'yaw',round(np.degrees(p[1])),'pitch',round(np.degrees(p[0])),'px/m',round(p[3]),'오차',dict(zip(keys,np.round(np.linalg.norm(res,axis=1)).astype(int).tolist())))
    # 머리 대칭면
    e0,e1=X[keys.index('eL')],X[keys.index('eR')];ax=(e1-e0)/np.linalg.norm(e1-e0);mid=(e0+e1)/2
    mir=lambda q:q-2*((q-mid)@ax)[:,None]*ax
    # 남은 오차는 매끈하게 휘어 맞춤 (양쪽 대칭 점도 같이 써서 반쪽 사진도 안정)
    d=lambda a,c:np.linalg.norm(a[:,None]-c[None],axis=2);phi=lambda r:np.exp(-(r/.055)**2);C=np.linalg.solve(phi(d(X,X))+np.diag(.05/wt),res)
    warp=lambda q:proj(p,q)[0]+phi(d(q,X))@C
    # 매끈한 노멀
    P,q,t,Ad=weld(g.pos,idx);S=P.copy()
    for _ in range(6): S=S+.6*(Ad@S-S)
    ns=normals(S,t)[q]
    def cam(pos,nr):      # 사진 카메라에서 본 자리·앞면 정도
        uv=np.concatenate([warp(pos[i:i+60000]) for i in range(0,len(pos),60000)]);return uv,rot.apply(pos-X0)[:,2],rot.apply(nr)[:,2]
    vuv,vz,_=cam(g.pos,ns);_,zcam,_=raster(vuv,vz,idx,g.uv,1024,1024,(g.head>.25)[idx].any(1))
    # 사진: 초록 배경·초록 물 제거
    r=ref(b).astype(float);gx=r[...,1]-np.maximum(r[...,0],r[...,2]);bg=binary_dilation(gx>28,iterations=2);cl=r.copy();cl[...,1]=np.minimum(r[...,1],(r[...,0]+r[...,2])/2*1.02)
    i=distance_transform_edt(bg,return_distances=False,return_indices=True);cl=cl[i[0],i[1]];alpha=np.clip(distance_transform_edt(~bg)/7,0,1)
    # 아틀라스 텍셀마다 3D 자리
    A2=np.c_[g.uv]*T;at,_,tid=raster(A2,np.zeros(len(g.uv)),idx,np.c_[g.pos,ns,g.head],T,T);use=tid>=0
    old=np.zeros((T,T,3));yy,xx=np.where(use);old[yy,xx]=sample(g.tex,(xx+.5)/T,(yy+.5)/T)
    if g.patch:
        for (cx_,cy_),u in zip(*g.patch): S_=(slice(cy_,cy_+16),slice(cx_,cx_+16));old[S_]=np.where(use[S_][...,None],sample(g.tex,u[0:1],u[1:2])[0],0)
    hd=use&(at[...,6]>.35);Y,Xx=np.where(hd);Q=at[Y,Xx,:3];Nn=at[Y,Xx,3:6]
    def look(Q,Nn):
        uv,z,f=cam(Q,Nn);u,v=uv[:,0],uv[:,1];col=sample(cl,u/1024,v/1024);iu,iv=np.clip(u.astype(int),0,1023),np.clip(v.astype(int),0,1023)
        vis=ss(.0095,.0045,zcam[iv,iu]-z)*(zcam[iv,iu]>-1e8);return col,ss(.12,.5,f)*vis*alpha[iv,iu]*((u>2)&(u<1021)&(v>2)&(v<1021))
    c1,w1=look(Q,Nn);c2,w2=look(mir(Q),Nn-2*(Nn@ax)[:,None]*ax)
    if b not in('poodle','shihtzu','bichon') and abs(p[1])>.2:      # 옆을 본 사진: 먼 쪽 뺨은 가까운 쪽을 뒤집어 씀
        near=(Q-X[keys.index('n')])@ax*-np.sign(p[1]);far=ss(.000,.012,-near)*ss(.2,.33,abs(p[1]));w1=w1*(1-far*(w2>.02))
    w2=w2*(1-w1)**1.5;W=w1+w2;hc=(c1*w1[:,None]+c2*w2[:,None])/np.maximum(W,1e-6)[:,None];cov=np.clip(W*1.25,0,1)*ss(.35,.7,at[Y,Xx,6])
    # 몸 색 맞춤: 같은 자리의 옛 색 → 사진 색 (Lab 채널별 분위 맞춤)
    o=color.rgb2lab(old[Y,Xx]/255.);h=color.rgb2lab(hc.clip(0,255)/255.);m=cov>.8;qs=np.linspace(0.5,99.5,60);allo=color.rgb2lab(old[yy,xx]/255.);new=allo.copy()
    for k in range(3):
        a,c=np.percentile(o[m,k],qs),np.percentile(h[m,k],qs);a=a+np.arange(60)*1e-4;v=np.interp(allo[:,k],a,c);v+=np.where(allo[:,k]<a[0],allo[:,k]-a[0],np.where(allo[:,k]>a[-1],allo[:,k]-a[-1],0))*.6;new[:,k]=v
    corr=np.zeros((T,T,3));corr[yy,xx]=color.lab2rgb(new)*255
    corr[...,1]=np.minimum(corr[...,1],(corr[...,0]+corr[...,2])/2*1.02+2)
    if b in('bichon','maltese','samoyed','spitz','jindo','shihtzu'):
        lu=corr.mean(2);med=np.median(corr[use&(lu>150)],0);hh=np.zeros((T,T));hh[Y,Xx]=1;k_=(ss(150,95,lu)*hh)[...,None] if b!='shihtzu' else (ss(75,40,lu)*hh)[...,None];corr=corr*(1-k_)+(med if b!='shihtzu' else np.array([150,112,78]))*k_
    out=corr.copy();out[Y,Xx]=corr[Y,Xx]*(1-cov[:,None])+hc*cov[:,None]
    i=distance_transform_edt(~use,return_distances=False,return_indices=True);out=out[i[0],i[1]].clip(0,255).astype('u1')
    log(b,'덮은 비율',round(float(cov.mean()),2),'머리 텍셀',len(Y));g.nrm=ns;return out,ns,(P,q,t,Ad),X,keys
if __name__=='__main__':
    from multiprocessing import Pool
    def show(b):pass
