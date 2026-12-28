"""강아지 마감: 뚫린 발바닥 막기(젤리), 발목 뼈, 비숑 머리 새로 만들기, 푸들·시츄 고개 바로잡기.
PET_IN(원본 폴더) PET_OUT(저장 폴더) PET_REF(정면 그림 폴더) python finish.py [견종,...]   — 이미 마감한 파일은 건너뜀"""
import sys,os,json,io,struct,collections;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from lib import *
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
def loops(g):
    _,first,q=np.unique(np.round(g.pos,5),axis=0,return_index=True,return_inverse=True);q=q.ravel();t=q[g.idx];t=t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])]
    c=collections.Counter()
    for a,b in ((0,1),(1,2),(2,0)):
        for e in zip(t[:,a].tolist(),t[:,b].tolist()): c[e]+=1
    nx=collections.defaultdict(list)
    for (a,b),n in c.items():
        if c.get((b,a),0)<n: nx[a].append(b)
    out=[]
    while nx:
        s=next(iter(nx));L=[s];cur=s;seen={s:0}
        while nx.get(cur):
            n=nx[cur].pop()
            if not nx[cur]: del nx[cur]
            if n in seen:
                k=seen[n];lp=L[k:]
                if len(lp)>=3: out.append(lp)
                for x in L[k+1:]: seen.pop(x,None)
                L=L[:k+1];cur=n;continue
            seen[n]=len(L);L.append(n);cur=n
        nx.pop(cur,None)
    return [first[l] for l in out]
def vnormals(P,t):
    _,q=np.unique(np.round(P,5),axis=0,return_inverse=True);q=q.ravel();f=np.cross(P[t[:,1]]-P[t[:,0]],P[t[:,2]]-P[t[:,0]]);n=np.zeros((q.max()+1,3))
    for k in range(3): np.add.at(n,q[t[:,k]],f)
    return (n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12))[q]
def dense(g):
    D=np.zeros((len(g.pos),len(g.names)));np.add.at(D,(np.repeat(np.arange(len(D)),4),g.J.ravel()),g.W.ravel());return D
def undense(g,D):
    g.J=np.argsort(-D,1)[:,:4];g.W=np.take_along_axis(D,g.J,1);g.W/=g.W.sum(1,keepdims=True)
def append(g,pos,uv,J,W,col,tri):
    n=len(g.pos);g.pos=np.r_[g.pos,pos];g.uv=np.r_[g.uv,uv];g.J=np.r_[g.J,J];g.W=np.r_[g.W,W];g.col=np.r_[g.col,col];g.nrm=np.r_[g.nrm,np.zeros((len(pos),3))];g.idx=np.r_[g.idx,np.asarray(tri)+n];return np.arange(n,n+len(pos))
PAD=[(0,-.30,.50,.36,1.),(-.62,.22,.20,.27,.8),(-.23,.60,.20,.27,.8),(.23,.60,.20,.27,.8),(.62,.22,.20,.27,.8)]
def up_uv(g,L):      # 바닥 그늘이 진 가장자리 대신 조금 위 발등의 털색
    P=g.pos[L];c=(P.min(0)+P.max(0))/2;m=np.where((g.pos[:,1]>.022)&(g.pos[:,1]<.05)&(np.hypot(g.pos[:,0]-c[0],g.pos[:,2]-c[2])<.055)&(g.col[:,0]>.95))[0];co=sample(g.tex,g.uv[m,0],g.uv[m,1]).mean(1);m=m[co>=np.quantile(co,.45)]
    d=np.linalg.norm(P[:,None][:,:,[0,2]]-g.pos[m][None][:,:,[0,2]],axis=2);return g.uv[m[d.argmin(1)]]
def soles(g):
    new=[]
    for L in loops(g):
        P=g.pos[L]
        if len(L)<8 or P[:,1].mean()>.05: 
            if len(L)<=6: g.idx=np.r_[g.idx,[[L[0],L[i+1],L[i]] for i in range(1,len(L)-1)]]      # 작은 틈은 그냥 메움
            continue
        n=len(L);lo,hi=P.min(0),P.max(0);c=(lo+hi)/2;h=(hi-lo)/2;K=7;y0=np.quantile(P[:,1],.15)-.0005
        Q=np.empty((2*n,3));Q[0::2]=P;Q[1::2]=(P+np.roll(P,-1,0))/2;src=np.repeat(L,2);ring=[];col=[]
        for k in range(1,K+1):
            t=(k/K)**.9 if k<K else 1-1e-3;R=c+(Q-c)*(1-t);R[:,1]=Q[:,1]+(y0-Q[:,1])*ss(0,.35,t)
            u,v=(R[:,0]-c[0])/h[0],(R[:,2]-c[2])/h[2];pad=np.zeros(2*n)
            for a,b,ra,rb,s in PAD: pad=np.maximum(pad,s*ss(1.12,.72,np.hypot((u-a)/ra,(v-b)/rb)))
            R[:,1]-=.0032*pad-.0014*(1-pad)*ss(.05,.3,t);ring.append(R);q=np.clip(pad/.7,0,1)[:,None];col.append(np.array([.80,.74,.72])*(1-q)+np.array([.21,.155,.15])*q)
        R=np.concatenate(ring);i=np.tile(np.repeat(np.arange(n),2),K);m=2*n;tri=[]
        for k in range(K-1):
            for a in range(m): b=(a+1)%m;A,B,C,D=k*m+a,k*m+b,(k+1)*m+a,(k+1)*m+b;tri+=[[A,C,B],[B,C,D]]
        up=up_uv(g,L);first=append(g,R,up[i],g.J[np.asarray(L)[i]],g.W[np.asarray(L)[i]],np.concatenate(col),tri);st=[]
        base=append(g,P,up,g.J[L],g.W[L],np.ones((n,3)),np.zeros((0,3),int))
        for a in range(n): b=(a+1)%n;p,q_,r=first[2*a],first[2*a+1],first[(2*a+2)%m];st+=[[base[a],p,q_],[base[a],q_,base[b]],[base[b],q_,r]]
        g.idx=np.r_[g.idx,st];new.append((c,h,g.names[np.bincount(g.J[L][np.arange(n),g.W[L].argmax(1)]).argmax()]))
    return new
def ankles(g,S):
    sk=g.j['skins'][0];ibm=g.read(sk['inverseBindMatrices']).reshape(-1,4,4).astype(float).copy();D=dense(g);y=g.pos[:,1];g.ibm=ibm
    for c,h,_ in S:
        side='R' if c[0]<0 else 'L';fr='F' if c[2]>0 else 'B'
        # 왼쪽·오른쪽 이름은 모델마다 정해져 있으니 가장 가까운 아래다리 뼈를 고름
        low=[k for k,n in enumerate(g.names) if n.endswith('_low')];k=min(low,key=lambda k:np.hypot(*(np.linalg.inv(g.ibm[k])[3,[0,2]]-c[[0,2]])));nm=g.names[k][:-4]+'_paw'
        if nm in g.names: continue
        p=np.array([c[0],.038,c[2]-h[2]*.35,1.]);loc=p@g.ibm[k];M=g.ibm[k].copy();M[3,:3]-=loc[:3]
        g.ibm=np.r_[g.ibm,M[None]];g.names.append(nm);g.j['nodes'].append({'name':nm,'translation':loc[:3].tolist()});ni=len(g.j['nodes'])-1;g.j['nodes'][sk['joints'][k]].setdefault('children',[]).append(ni);sk['joints'].append(ni)
        w=D[:,k]*ss(.056,.028,y);D=np.c_[D,w];D[:,k]-=w
    undense(g,D)
def save(g,dst,tex=None,q=88):
    j=json.loads(json.dumps(g.j));out,views,accs=bytearray(),[],[]
    def view(d):
        while len(out)%4: out.append(0)
        views.append({'buffer':0,'byteOffset':len(out),'byteLength':len(d)});out.extend(d);return len(views)-1
    def acc(a,typ,norm=False,mm=False):
        o={'bufferView':view(a.tobytes()),'componentType':{'u1':5121,'u2':5123,'u4':5125,'f4':5126}[a.dtype.str[1:]],'count':len(a),'type':typ}
        if norm:o['normalized']=True
        if mm:o['min']=np.atleast_1d(a.min(0)).tolist();o['max']=np.atleast_1d(a.max(0)).tolist()
        accs.append(o);return len(accs)-1
    use=np.unique(g.idx);m=np.zeros(len(g.pos),int);m[use]=np.arange(len(use));idx=m[g.idx].ravel();W=np.round(g.W[use]*255).astype(int);W[np.arange(len(W)),W.argmax(1)]+=255-W.sum(1)
    p=j['meshes'][0]['primitives'][0];p['attributes']={'POSITION':acc(g.pos[use].astype('<f4'),'VEC3',mm=True),'NORMAL':acc(g.nrm[use].astype('<f4'),'VEC3'),'TEXCOORD_0':acc(g.uv[use].astype('<f4'),'VEC2'),'JOINTS_0':acc(g.J[use].astype('u1'),'VEC4'),'WEIGHTS_0':acc(W.astype('u1'),'VEC4',norm=True),'COLOR_0':acc(np.c_[np.round(g.col[use]*255),np.full(len(use),255)].astype('u1'),'VEC4',norm=True)}
    p['indices']=acc(idx.astype('<u2' if len(use)<65536 else '<u4'),'SCALAR');j['skins'][0]['inverseBindMatrices']=acc(g.ibm.reshape(-1,16).astype('<f4'),'MAT4');memo={}
    for a in j.get('animations',[]):
        for s in a['samplers']:
            for k in('input','output'):
                if s[k] not in memo: memo[s[k]]=acc(g.read(s[k]).astype('<f4'),g.j['accessors'][s[k]]['type'],mm=k=='input')
                s[k]=memo[s[k]]
    if tex is None: v=g.j['bufferViews'][g.j['images'][0]['bufferView']];o=v.get('byteOffset',0);raw=bytes(g.b[o:o+v['byteLength']])
    else: f=io.BytesIO();Image.fromarray(tex).save(f,'JPEG',quality=q,optimize=True);raw=f.getvalue()
    j['images'][0]={'bufferView':view(raw),'mimeType':'image/jpeg'}
    while len(out)%4: out.append(0)
    j['bufferViews'],j['accessors'],j['buffers']=views,accs,[{'byteLength':len(out)}];js=json.dumps(j,separators=(',',':'),ensure_ascii=False).encode();js+=b' '*(-len(js)%4)
    open(dst,'wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(out))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(out),0x004E4942)+out);return len(out)+len(js)
# ---- 푸들·시츄: 돌아간 고개를 정면으로 (돌리기 + 남은 만큼 밀기) : 요(도), 롤(도), 축 z, 얼굴 자리
TURN={'poodle':(14,2,.165,((-.059,.395),(-.004,.39),(-.061,.334))),'shihtzu':(-20,-9,.13,((.0085,.347),(.06,.3565),(.0475,.316)))}
def straighten(b,g):
    yaw,roll,z0,F=TURN[b];hw=dense(g)[:,g.names.index('head')];w=ss(.25,.9,hw)
    def zat(x,y): m=(np.hypot(g.pos[:,0]-x,g.pos[:,1]-y)<.006)&(hw>.5);return g.pos[m][:,2].max()
    E=np.array([[x,y,zat(x,y)] for x,y in F])
    def rot(P,w):
        a=np.radians(yaw)*w;c,s=np.cos(a),np.sin(a);x,z=P[:,0],P[:,2]-z0;P=np.c_[x*c+z*s,P[:,1],-x*s+z*c+z0]
        a=np.radians(roll)*w;c,s=np.cos(a),np.sin(a);x,y=P[:,0],P[:,1]-.34;return np.c_[x*c-y*s,x*s+y*c+.34,P[:,2]]
    one=np.ones(3);R=rot(E,one);mid=(R[0]+R[1])/2;print(b,'돌린 뒤',R.round(4).tolist())
    zs=[z0,mid[2],R[2,2]];dx=[0,-mid[0],-R[2,0]]      # 뒤통수 0 → 눈 → 코: 가운데로 미는 양
    push=lambda P,w:P+np.c_[np.interp(P[:,2],zs,dx)*w,np.zeros((len(P),2))]
    g.pos=push(rot(g.pos,w),w);R=push(R,one);print(b,'FACE eyes',R[0,:2].round(4),R[1,:2].round(4),'mouth',R[2,:2].round(4))
def one(b,I,O):
    g=G(I+f'dog_{b}.glb')
    if 'leg_FL_paw' in g.names: return print(b,'이미 마감함')
    g.col=np.ones((len(g.pos),3));tex=None;nv=g.nrm.copy()
    if b in TURN: straighten(b,g)
    if b=='bichon':
        from bichon import head;tex=head(g);g.tex=tex
    old=len(g.pos);S=soles(g);ankles(g,S);N=vnormals(g.pos,g.idx)
    if b in TURN or b=='bichon': g.nrm=N
    else: g.nrm[len(nv):]=N[len(nv):]
    print(b,'발바닥',len(S),'정점',old,'→',len(g.pos),'면',len(g.idx),'MB',round(save(g,O+f'dog_{b}.glb',tex)/1e6,2),flush=True)
if __name__=='__main__':
    I,O=os.environ['PET_IN'].rstrip('/')+'/',os.environ['PET_OUT'].rstrip('/')+'/'
    for b in (sys.argv[1].split(',') if len(sys.argv)>1 else NAMES): one(b,I,O)
