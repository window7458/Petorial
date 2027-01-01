"""꼬리 바로잡기: 등에 붙어 굳은 꼬리 끝 떼기, 꼬리뼈를 진짜 꼬리에 다시 묶기, 다리·등에서 살짝 띄우기.
PET_IN(지금 쓰는 GLB 폴더) PET_OUT(저장 폴더) python tails.py [견종,...]   — 두 번 돌리면 꼬리가 더 들리므로 원본에 한 번만"""
import sys,os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from finish import *
from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import dijkstra
# 견종: (꼬리 길이 m = 끝에서 뿌리까지 겉면 거리, 뿌리에서 드는 각, 길이를 따라 더 펴는 각) 각은 도, + 가 위·앞(말림), - 가 뒤로 폄
TAIL={'samoyed':(.135,14,25),'maltese':(.135,14,25),'poodle':(.125,18,20),'shihtzu':(.115,12,20),'corgi':(.045,0,0),'golden':(.175,10,18),'mix':(.20,10,15),'pomeranian':(.165,38,30),
 'chihuahua':(.14,12,25),'yorkie':(.14,0,0),'dachshund':(.165,8,15),'frenchie':(.045,0,0),'beagle':(.175,25,30),'schnauzer':(.165,8,15),'bordercollie':(.14,12,20),'labrador':(.17,3,10),
 'jindo':(.172,-10,-62),'shiba':(.155,-10,-62),'spitz':(.19,0,0),'bichon':(.085,0,0)}
CUT={'jindo':(-.172,-.105,.322),'shiba':(-.172,-.118,.312),'spitz':(-.182,-.115,.326),'bichon':(-.196,-.095,.36)}      # 등에 붙은 자리 z 범위, 자르는 높이
def weld(P): _,f,q=np.unique(np.round(P,5),axis=0,return_index=True,return_inverse=True);return f,q.ravel()
def graph(g):
    f,q=weld(g.pos);P=g.pos[f];t=q[g.idx];e=np.r_[t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]];e=np.unique(np.sort(e[e[:,0]!=e[:,1]],1),axis=0);return f,q,P,e
def dist(g,src):
    f,q,P,e=graph(g);A=coo_matrix((np.linalg.norm(P[e[:,0]]-P[e[:,1]],axis=1),(e[:,0],e[:,1])),shape=(len(P),)*2).tocsr();return dijkstra(A,directed=False,indices=np.unique(q[src]),min_only=True)[q]
def smooth(g,m,n,lam=.5):
    f,q,P,e=graph(g);mw=np.zeros(len(P),bool);np.logical_or.at(mw,q,m);deg=np.bincount(e.ravel(),minlength=len(P)).clip(1)
    for _ in range(n):
        for l in (lam,-lam*1.02):      # 부피가 줄지 않게
            s=np.zeros_like(P);np.add.at(s,e[:,0],P[e[:,1]]);np.add.at(s,e[:,1],P[e[:,0]]);P=np.where(mw[:,None],P+l*(s/deg[:,None]-P),P)
    g.pos=P[q]
def paint(g,w,target,always=False):
    '''꼬리가 닿아 있던 그늘 자국을 털색으로. w: 정점마다 칠하는 정도, 어두운 곳만(always 면 모두)'''
    H,Wd=g.tex.shape[:2];tri=g.idx[(w[g.idx]>0).any(1)];a,_,ids=raster(g.uv*[Wd,H],np.zeros(len(g.uv)),tri,w[:,None],H,Wd);m=ids>=0
    for _ in range(3):      # 조각 가장자리까지 번지게
        for ax,st in ((0,1),(0,-1),(1,1),(1,-1)): n=np.roll(m,st,ax)&~m;a[n]=np.roll(a,st,ax)[n];m|=n
    t=g.tex.astype(float);T=np.array(target,float);k=a[m][:,0]
    if not always: k=k*ss(.97,.80,t[m].mean(1)/T.mean())
    t[m]=t[m]*(1-k[:,None])+(T+.25*(t[m]-t[m].mean(0)))*k[:,None];g.tex=t.clip(0,255).astype('u1')
def furcolor(g,m,q=.6): c=sample(g.tex,g.uv[m,0],g.uv[m,1]);o=np.argsort(c.mean(1));n=len(o);return np.median(c[o[int(n*(q-.15)):int(n*(q+.15))]],0)
def cap(g,L,shape,src,color=None):
    '''구멍 L 을 동심원으로 메움. shape(Q,t): 가장자리 Q 에서 가운데로 t 만큼 간 자리. src: 털색을 가져올 정점'''
    Q=g.pos[L];n=len(L);K=6;L=np.asarray(L);R=np.concatenate([Q]+[shape(Q,k/K if k<K else .999) for k in range(1,K+1)])
    co=sample(g.tex,g.uv[src,0],g.uv[src,1]);near=np.linalg.norm(g.pos[src]-Q.mean(0),axis=1);c=co[np.argsort(near)[:60]];uv=g.uv[src[np.argsort(near)[:60]][np.linalg.norm(c-np.median(c,0),axis=1).argmin()]] if color is None else g.uv[src[np.linalg.norm(co-color,axis=1).argmin()]]
    i=np.tile(np.arange(n),K+1);st=len(g.pos);append(g,R,np.tile(uv,(len(R),1)),g.J[L[i]],g.W[L[i]],np.ones((len(R),3)),np.zeros((0,3),int));tri=[]
    for a in range(n):
        b=(a+1)%n
        for k in range(K): A,B,C,D=st+k*n+a,st+k*n+b,st+(k+1)*n+a,st+(k+1)*n+b;tri+=[[A,C,B],[B,C,D]]
    g.idx=np.r_[g.idx,tri];return np.arange(st,st+len(R))
def unstick(b,g):
    z0,z1,y1=CUT[b];P=g.pos;D=dense(g);tw=D[:,g.names.index('tail1')]+D[:,g.names.index('tail2')]
    N=vnormals(P,g.idx);m=(P[:,2]>-.19)&(P[:,2]<-.03)&(N[:,1]>.25)&(P[:,1]>.22)&(tw<.45)
    A=lambda p:np.c_[np.ones(len(p)),p[:,2],p[:,2]**2,p[:,0]**2,p[:,0]**4*100]      # 등 높이 h(x,z)
    for _ in range(8): c=np.linalg.lstsq(A(P[m]),P[m,1],rcond=None)[0];r=P[:,1]-A(P)@c;m&=(r<.0035)&(r>-.006)
    h=lambda p:A(p)@c;r=P[:,1]-h(P);zone=(P[:,2]>z0)&(P[:,2]<z1)&(abs(P[:,0])<.068)
    new=(tw>.99)&(b=='bichon')      # 비숑의 새 꼬리는 그대로
    kill=zone&(r>.0035)&(P[:,1]<y1)&~new
    if b=='spitz': kill=((r>.0035)&(P[:,2]<z1)&(P[:,2]>-.2)&(P[:,1]>.27))|((P[:,2]<=-.2)&(P[:,1]>.25))      # 너덜한 옛 꼬리는 통째로 걷어냄
    g.idx=g.idx[~kill[g.idx].any(1)]
    # 떨어져 나온 조각 버림
    from scipy.sparse.csgraph import connected_components as cc
    f,q,W_,e=graph(g);_,lab=cc(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(len(W_),)*2));cnt=np.bincount(lab[q[np.unique(g.idx)]],minlength=lab.max()+1);lb=lab[q];small=cnt[lb]<200;g.idx=g.idx[~small[g.idx].any(1)]
    col=None
    if b!='bichon':
        side=np.where((P[:,2]>-.10)&(P[:,2]<-.02)&(abs(r)<.006)&(abs(P[:,0])<.045))[0];col=furcolor(g,side)
        near=ss(.030,.006,np.maximum(0,r))*ss(-.05,-.09,P[:,2])*ss(-.235,-.215,P[:,2])*ss(.085,.06,abs(P[:,0]))*(P[:,1]>.235);near[new]=0
        if b=='shiba': near=ss(.030,.006,np.maximum(0,r))*ss(-.235,-.180,P[:,2])*ss(-.04,-.09,P[:,2])*ss(.078,.030,abs(P[:,0]))*ss(.22,.265,P[:,1])      # 짙은 등 무늬를 꼬리까지 부드럽게
        paint(g,near,col,b in('spitz','shiba'))
        if b=='spitz': paint(g,ss(-.14,-.17,P[:,2])*ss(.13,.17,P[:,1]),col)
        if b=='jindo': paint(g,ss(.300,.315,P[:,1])*(P[:,2]<-.1)*.75,col)
    back=np.where((abs(r)<.004)&(P[:,2]>z0-.03)&(P[:,2]<z1+.06)&~kill&(tw<.5))[0];tip=None
    for L in loops(g):
        C=g.pos[L].mean(0)
        if not(z0-.03<C[2]<z1+.03 and C[1]>.24): continue
        if len(L)<3: continue
        hi=(g.pos[L][:,1]-h(g.pos[L])).mean()>.011
        if hi and b not in('bichon','spitz'):      # 꼬리 쪽 끝: 둥글게 마무리
            Q=g.pos[L];n=np.cross(Q-C,np.roll(Q,-1,0)-C).sum(0);n/=np.linalg.norm(n);rad=np.linalg.norm(Q-C,axis=1).mean();inner=g.pos[np.where((dist(g,np.array(L))<.03)&(dist(g,np.array(L))>.015))[0]].mean(0);n=n if n@(C-inner)>0 else -n
            near=np.where(dist(g,np.array(L))<.02)[0];new=cap(g,L,lambda Q,t:C+(Q-C)*np.sqrt(max(0,1-t*t))+n*rad*1.25*t,near);tip=new if tip is None or len(new)>len(tip) else tip;print(b,'꼬리 끝 메움',len(L),C.round(3))
        else:      # 등 쪽 구멍
            s=np.array([p[0]*0 for p in g.pos[L]])
            def sh(Q,t): R=C+(Q-C)*(1-t);e=Q[:,1]-h(Q);R[:,1]=h(R)+e*(1-ss(0,.5,t));return R
            cap(g,L,sh,back,col);print(b,'등 메움',len(L),C.round(3))
    return tip
def plume(g):
    '''스피츠 새 꼬리: 엉덩이 속에서 나와 뒤로 올라갔다가 등 위에서 (닿지 않게) 앞으로 말리는 풍성한 꼬리'''
    from scipy.interpolate import CubicSpline
    X=np.array([(-.185,.245),(-.215,.268),(-.243,.300),(-.252,.338),(-.238,.372),(-.208,.388),(-.180,.380)]);l=np.r_[0,np.cumsum(np.linalg.norm(np.diff(X,axis=0),axis=1))];S=l[-1];cs=CubicSpline(l,X);N,M=34,28;t=np.linspace(0,1,N);C=cs(t*S);T=cs(t*S,1);T/=np.linalg.norm(T,axis=1,keepdims=True)
    rad=np.interp(t,[0,.15,.4,.7,.9,1],[.020,.019,.024,.025,.017,.002]);a=np.arange(M)/M*2*np.pi;P=[];
    for k in range(N):
        nz,ny=-T[k,1],T[k,0];wob=1+.05*np.sin(a*5+k*.9)+.04*np.sin(a*3-k*1.7)
        P.append(np.c_[np.cos(a)*rad[k]*wob,C[k,1]+np.sin(a)*rad[k]*wob*ny,C[k,0]+np.sin(a)*rad[k]*wob*nz])
    P=np.concatenate(P);tri=[]
    for k in range(N-1):
        for m in range(M): A,B,D,E=k*M+m,k*M+(m+1)%M,(k+1)*M+m,(k+1)*M+(m+1)%M;tri+=[[A,B,D],[B,E,D]]
    tri=np.array(tri);n=vnormals(P,tri)
    if ((P-np.c_[np.zeros(len(P)),np.repeat(C[:,1],M),np.repeat(C[:,0],M)])*n).sum()<0: tri=tri[:,::-1]
    m=np.where((g.pos[:,1]>.2)&(g.pos[:,1]<.3)&(g.pos[:,2]>-.1)&(g.pos[:,2]<.05))[0];co=sample(g.tex,g.uv[m,0],g.uv[m,1]);uv=g.uv[m[np.argsort(co.mean(1))[int(len(m)*.6)]]];n0=len(g.pos)
    append(g,P,np.tile(uv,(len(P),1)),np.zeros((len(P),4),int),np.tile([1.,0,0,0],(len(P),1)),np.ones((len(P),3)),tri);d=np.full(len(g.pos),9.);d[n0:]=np.repeat((1-t)*S,M);return d,S
def rebind(b,g,d,L):
    '''꼬리뼈 두 마디를 진짜 꼬리로'''
    n=g.names.index;D=dense(g);t1,t2,hp=n('tail1'),n('tail2'),n('hips');D[:,hp]+=D[:,t1]+D[:,t2];D[:,[t1,t2]]=0
    w=ss(L+.012,L-.03,d);q=ss(L*.72,L*.3,d);D*=(1-w)[:,None];D[:,t1]+=w*(1-q);D[:,t2]+=w*q;undense(g,D)
    ring=lambda a,e=.007:g.pos[abs(d-a)<e].mean(0);p1,p2=ring(L),ring(L*.52);N=g.j['nodes'];sk=g.j['skins'][0]['joints'];par={c:i for i,x in enumerate(N) for c in x.get('children',[])}
    for k,p,pk in ((t1,p1,None),(t2,p2,t1)):
        P=np.r_[p,1.];pk=sk.index(par[sk[k]]);N[sk[k]]['translation']=(P@g.ibm[pk])[:3].tolist();M=g.ibm[k].copy();M[3,:3]-=(P@g.ibm[k])[:3];g.ibm[k]=M
    T={sk[t1],sk[t2]}
    for a in g.j['animations']: a['channels']=[c for c in a['channels'] if not(c['target']['node'] in T and c['target']['path']!='rotation')]      # 옛 자리로 끌려가지 않게
    return p1
def pose(g,d,L,lift,curl,p1):
    '''뿌리부터 끝으로 조금씩 돌려 펴기 (x 축), 옆으로 쏠린 꼬리는 가운데로 (y 축)'''
    K=14;ed=np.linspace(L,0,K+1);C=[p1]+[g.pos[abs(d-x)<.009].mean(0) for x in ed[1:-1]];C=[np.array(c,float) for c in C];tip=g.pos[d.argmin()]
    yaw=np.arctan2(tip[0]-p1[0],-(tip[2]-p1[2]))*.75 if abs(tip[0])>.02 and lift>=0 else 0
    P=g.pos.copy()
    for k in range(K-1,-1,-1):      # 끝 마디부터: 그 마디보다 끝 쪽을 그 마디 둘레로 돌림
        w=ss(ed[k]+.010,ed[k]-.012,d) if k else ss(L+.014,L-.022,d)
        ax=np.radians(curl/(K-1) if k else lift)*w;ay=(yaw if k==0 else 0)*w;q=P-C[k];c,s=np.cos(ax),np.sin(ax);y,z=q[:,1]*c-q[:,2]*s,q[:,1]*s+q[:,2]*c;c,s=np.cos(ay),np.sin(ay);x=q[:,0];P=np.c_[x*c+z*s,y,-x*s+z*c]+C[k]
    g.pos=P
def one(b,I,O):
    g=G(I+f'dog_{b}.glb');a=g.p['attributes'];g.col=g.read(a['COLOR_0'])[:,:3]/255.;g.ibm=g.read(g.j['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).astype(float).copy();L,lift,curl=TAIL[b];n0=len(g.pos);P0=g.pos.copy()
    tip=unstick(b,g) if b in CUT else None
    if b=='bichon': src=[int(np.where(g.pos[:,1]>.3,np.where(g.pos[:,2]<-.15,g.pos[:,1],-9),-9).argmax())]
    elif b=='spitz': src=[0]
    elif tip is not None: src=tip[-1:]
    else: src=[int(np.where(g.pos[:,1]>(.2 if b in('frenchie','corgi') else .05),g.pos[:,2],9).argmin())]
    d=dist(g,np.array(src))
    if b=='bichon': d=np.where(np.isfinite(d),d,9)
    if b=='spitz': d,S=plume(g);L=S-.02
    p1=rebind(b,g,d,L)
    if lift or curl: pose(g,d,L,lift,curl,p1)
    N=vnormals(g.pos,g.idx);m=np.r_[np.linalg.norm(g.pos[:n0]-P0,axis=1)>1e-5,np.ones(len(g.pos)-n0,bool)]
    f,q=weld(g.pos);mw=np.zeros(len(f),bool);np.logical_or.at(mw,q,m);m=mw[q];g.nrm[m]=N[m]
    print(b,'꼬리 정점',int((d<L).sum()),'뿌리',p1.round(3),'MB',round(save(g,O+f'dog_{b}.glb',g.tex if b in('jindo','shiba','spitz') else None,90)/1e6,2),flush=True)
if __name__=='__main__':
    I,O=os.environ['PET_IN'].rstrip('/')+'/',os.environ['PET_OUT'].rstrip('/')+'/'
    for b in (sys.argv[1].split(',') if len(sys.argv)>1 else TAIL): one(b,I,O)
