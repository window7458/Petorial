"""비숑 머리: 동그란 솜사탕 털 + 작은 주둥이 + 늘어진 귀를 좌우 대칭으로 새로 만들고, 정면 그림의 잘 보이는 반쪽을 양쪽에 입힘."""
import os
from lib import *
from scipy.ndimage import distance_transform_edt,gaussian_filter
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
KM=1920.;NOSE=(341,373,.348)      # 그림 px/m, 코 자리(px, px, 모델 y)
def ell(p,c,r): c,r=np.array(c),np.array(r);q=(p-c)/r;k=np.linalg.norm(q,axis=-1);return (k-1)*k/np.maximum(np.linalg.norm(q/r,axis=-1),1e-9)
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1);return b*(1-h)+a*h-k*h*(1-h)
def skull(p):
    d=ell(p,(0,.392,.135),(.080,.066,.074));d=smin(d,ell(p,(0,.345,.152),(.064,.046,.060)),.02);d=smin(d,ell(p,(0,.3385,.202),(.0365,.0285,.040)),.016)
    d=smin(d,ell(p,(0,.324,.205),(.026,.018,.030)),.010);return smin(d,ell(p,(0,.3495,.2415),(.0128,.0098,.0085)),.003)
def ear(s): return lambda p:smin(ell(p,(s*.072,.352,.130),(.024,.050,.036)),ell(p,(s*.062,.392,.128),(.026,.026,.034)),.02)
def neck(p): return smin(ell(p,(0,.300,.098),(.056,.062,.056)),ell(p,(0,.262,.085),(.058,.05,.06)),.02)
def tail(p): return smin(ell(p,(0,.330,-.236),(.037,.039,.041)),ell(p,(0,.272,-.216),(.021,.040,.026)),.018)
def star(sdf,c,nu,nv,lo=.004,hi=.2):
    '''중심에서 본 별 모양 껍질: 방향마다 겉면까지 거리. +z 가 u=.5'''
    u=np.linspace(0,1,nu+1);v=np.linspace(0,1,nv+1);U,V=np.meshgrid(u,v);a=(U-.5)*2*np.pi;e=(V-.5)*np.pi;d=np.stack([np.sin(a)*np.cos(e),-np.sin(e),np.cos(a)*np.cos(e)],-1);r=np.full(U.shape,hi);L=np.zeros_like(r);c=np.array(c)
    for _ in range(26): m=(L+r)/2;ins=sdf(c+d*m[...,None])<0;L=np.where(ins,m,L);r=np.where(ins,r,m)
    P=c+d*r[...,None];i=lambda y,x:y*(nu+1)+x;T=[]
    for y in range(nv):
        for x in range(nu):
            if y>0:T.append((i(y,x),i(y+1,x),i(y,x+1)))
            if y<nv-1:T.append((i(y,x+1),i(y+1,x),i(y+1,x+1)))
    return P.reshape(-1,3),np.c_[U.ravel(),V.ravel()],np.array(T)
def head(g):
    from finish import dense,append,vnormals
    r=ref('bichon').astype(float);gx=r[...,1]-np.maximum(r[...,0],r[...,2]);bg=distance_transform_edt(gx<28)<7;cl=r.copy();cl[...,1]=np.minimum(r[...,1],(r[...,0]+r[...,2])/2*1.01)
    i=distance_transform_edt(bg,return_distances=False,return_indices=True);cl=cl[i[0],i[1]]
    fur=cl[430:900,300:560];fur=fur/np.maximum(np.stack([gaussian_filter(fur[...,k],26) for k in range(3)],-1),1)      # 몸 털결 (밝기 고르게)
    base=np.array([243,238,231.])
    def paint(P,N,front=1):
        x,y=np.abs(P[:,0]),P[:,1];mid=NOSE[0]+np.interp(y,[.30,.348,.376,.45],[2,0,11,20]);u,v=mid+x*KM,NOSE[1]-(y-NOSE[2])*KM
        face=sample(cl,np.clip(u,0,1023)/1024,np.clip(v,0,1023)/1024);w=ss(.25,.62,N[:,2])*ss(125,190,v)*ss(500,455,v)*ss(NOSE[0]+200,NOSE[0]+150,u)
        def tile(a,b): f=lambda q,n:np.abs((q/n)%2-1)*.98+.01;return sample(fur,f(a*KM*.8,260),f(b*KM*.8,470))
        n=np.abs(N)**3;n/=n.sum(1,keepdims=True);back=(tile(P[:,2]+.3,y)*n[:,:1]+tile(P[:,0]+.3,P[:,2])*n[:,1:2]+tile(P[:,0]+.3,y)*n[:,2:])*base
        dark=ss(185,120,face.mean(1));clean=np.maximum(np.maximum(ss(.046,.054,x),ss(.402,.41,y)),ss(.316,.300,y));k_=(clean*dark)[:,None];face=face*(1-k_)+base*.96*k_      # 눈·코 밖의 얼룩 지움
        w=w*front;lift=face*(1-.35*ss(120,190,face.mean(1)))[:,None]+base*(.35*ss(120,190,face.mean(1)))[:,None]
        return lift*w[:,None]+back*(1-w[:,None])
    T=2048;out=np.zeros((T,T,3));gain=base/np.median(g.tex.reshape(-1,3)[g.tex.reshape(-1,3).mean(1)>150],0);old=np.asarray(Image.fromarray(g.tex).resize((1024,1024),Image.LANCZOS));out[1024:,:1024]=(old*np.clip(gain,1,1.25)*.985).clip(0,250)
    # 옛 머리 걷어내기: 새 머리 밖으로 나온 머리 면만
    hw=dense(g)[:,g.names.index('head')];g.uv=g.uv*.5+[0,.5];sd=np.minimum(skull(g.pos),np.minimum(ear(1)(g.pos),ear(-1)(g.pos)));D=dense(g);nm=g.names.index;tw=D[:,nm('tail1')]+D[:,nm('tail2')];cut=((hw>.55)&(sd>-.004)&(g.pos[:,1]>.285))|((tw>.6)&(g.pos[:,1]>.27))|((hw>.12)&(g.pos[:,2]>.15)&(g.pos[:,1]>.284)&(sd>-.004));g.idx=g.idx[~cut[g.idx].any(1)]
    h=g.names.index('head')
    for sdf,c,nu,nv,(x0,y0,w,hh) in ((skull,(0,.372,.150),120,76,(0,0,2048,1024)),(ear(1),(.070,.366,.129),40,30,(1024,1024,512,512)),(ear(-1),(-.070,.366,.129),40,30,(1536,1024,512,512)),(neck,(0,.285,.092),36,26,(1024,1536,512,512)),(tail,(0,.305,-.226),40,30,(1536,1536,512,512))):
        P,uv,t=star(sdf,c,nu,nv)
        if sdf in(skull,neck,tail):      # 털 뭉치처럼 아주 살짝 울퉁불퉁 (얼굴은 매끈)
            q=P-np.array(c);a=np.abs(q[:,0]);k=ss(.04,-.02,P[:,2]-.17)*(1.6 if sdf is tail else 1);P=P+q/np.linalg.norm(q,axis=1,keepdims=True)*(.0022*k*(np.sin(a*150+P[:,2]*90)*np.sin(P[:,1]*170+1)))[:,None]
        N=vnormals(P,t);a,_,tid=raster(np.c_[uv[:,0]*w,uv[:,1]*hh],np.zeros(len(P)),t,np.c_[P,N],hh,w);m=tid>=0;im=np.zeros((hh,w,3));A=a[m].copy();A[:,3:]*=1 if sdf is not neck else [1,1,.01];im[m]=paint(A[:,:3],A[:,3:]/np.maximum(np.linalg.norm(A[:,3:],axis=1,keepdims=True),1e-9),0 if sdf in(neck,tail) else 1)
        i=distance_transform_edt(~m,return_distances=False,return_indices=True);out[y0:y0+hh,x0:x0+w]=im[i[0],i[1]]
        J=np.tile([h,0,0,0],(len(P),1));W=np.tile([1.,0,0,0],(len(P),1))
        if sdf is neck: w_=ss(.27,.33,P[:,1]);J=np.tile([nm('neck'),nm('chest'),h,0],(len(P),1));W=np.c_[1-abs(w_*2-1)*.8-.1,(1-w_)*.8+.05,w_*.8+.05,w_*0];W/=W.sum(1,keepdims=True)
        if sdf is tail: w_=ss(.27,.325,P[:,1]);J=np.tile([nm('tail1'),nm('tail2'),0,0],(len(P),1));W=np.c_[1-w_,w_,w_*0,w_*0]
        append(g,P,np.c_[(x0+1+uv[:,0]*(w-2))/T,(y0+1+uv[:,1]*(hh-2))/T],J,W,np.ones((len(P),3)),t)
    return out.clip(0,255).astype('u1')
