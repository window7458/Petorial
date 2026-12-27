"""강아지 소리 만들기 (무료, 공개 녹음에서 배운 소리라 출처 표시 없이 씀)
1) earshot make --spec tools/asset3d/sound/spec.json -o snd/out --format mp3   (https://github.com/Leonxlnx/earshot)
2) python tools/asset3d/sound/cut.py   → 짖기를 한 번씩 잘라 assets/simulation/stage/snd_*.mp3 로 저장. ffmpeg 필요"""
import subprocess as sp,numpy as np,glob,os,re
ST='assets/simulation/stage/';SR=44100
def rd(f): return np.frombuffer(sp.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,'f4').copy()
def wr(x,n,br='72k'):
    x=x.copy();k=int(.004*SR);x[:k]*=np.linspace(0,1,k);k=min(len(x)//3,int(.04*SR));x[-k:]*=np.linspace(1,0,k);x*=.85/max(1e-6,abs(x).max())
    sp.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-b:a',br,ST+f'snd_{n}.mp3'],input=x.astype('f4').tobytes(),check=True);return round(len(x)/SR,2)
def split(x):      # 조용한 틈에서 나눠 한 번씩
    w=int(.01*SR);e=np.sqrt(np.convolve(x**2,np.ones(w)/w,'same'));on=e>e.max()*.12;d=np.flatnonzero(np.diff(np.r_[0,on.astype(int),0]));seg=[list(p) for p in d.reshape(-1,2)];out=[]
    for a,b in seg:
        if out and a-out[-1][1]<.05*SR: out[-1][1]=b
        else: out.append([a,b])
    return [(a,b,e[a:b].max()) for a,b in out if b-a>.05*SR]
for k in('bark','yap'):
    P=[]
    for f in sorted(glob.glob(f'snd/out/{k}_*.mp3')):
        x=rd(f);S=split(x);print(f[-10:],[(round(a/SR,2),round((b-a)/SR,2)) for a,b,_ in S])
        for a,b,p in S: P.append((p,x[max(0,a-int(.01*SR)):min(len(x),b+int(.09*SR))]))
    keep=[];
    for p,x in sorted(P,key=lambda t:-t[0]):
        if .1<len(x)/SR<.75 and not any(len(x)==len(y) and np.corrcoef(x,y)[0,1]>.97 for y in keep): keep.append(x)
    print(k,len(keep),[wr(x,f'{k}{i+1}') for i,x in enumerate(keep[:4])])
C=dict(whine=(0,9),howl=(0,9),grunt=(0,9),crunch=(.1,.62),tear=(0,9),paper=(0,9))
for k,(a,b) in C.items():
    for i,f in enumerate(sorted(glob.glob(f'snd/out/{k}_*.mp3'))): x=rd(f);wr(x[int(a*SR):int(b*SR)],f'{k}{i+1}')
for i in(1,2): wr(rd(f'snd/out/growl_{i}.mp3')[int(3*SR):int(5.6*SR)],f'growl{i}')
for k,b in(('pant',6),('snore',4),('squeak',1),('sigh',3),('thunder',6),('bell',3)): wr(rd(f'snd/out/{k}.mp3')[:int(b*SR)],k+'1')
L=glob.glob(ST+'snd_*.mp3');print(len(L),sum(map(os.path.getsize,L))//1024,'KB')
