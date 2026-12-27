import os,sys;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from write import *;from marks import M
from multiprocessing import Pool
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
E={'shiba':.37,'jindo':.368,'corgi':.333,'golden':.3975,'maltese':.359,'poodle':.392,'shihtzu':.35,'bichon':.377,'pomeranian':.37,'chihuahua':.349,'yorkie':.355,'dachshund':.386,'frenchie':.331,'beagle':.3915,'schnauzer':.39,'spitz':.365,'bordercollie':.388,'samoyed':.3575,'labrador':.406,'mix':.386}
def one(b):
    g=G(f'out/dog_{b}.glb');h=g.names.index('head');y,z=g.pos[:,1],g.pos[:,2];hx=g.pos[g.head>.9]
    t=np.maximum(ss(E[b]-.03,E[b]+.015,y)*ss(-.01,.04,z), ss(.35,.6,g.head)*ss(.02,.06,z))      # 머리·귀 전체를 머리뼈에
    n=len(g.names);D=np.zeros((len(g.pos),n));np.add.at(D,(np.repeat(np.arange(len(D)),4),g.J.ravel()),g.W.ravel());loose=float(((D[:,h]<.9)&(t>.95)).sum());D*=1-t[:,None];D[:,h]+=t
    g.J=np.argsort(-D,1)[:,:4];g.W=np.take_along_axis(D,g.J,1);g.W/=g.W.sum(1,keepdims=True)
    return b,int(loose),round(write(g,g.tex,STAGE_OUT+f'dog_{b}.glb',86)/1e6,2)
STAGE_OUT='assets/simulation/stage/'
if __name__=='__main__':
    with Pool(3) as p: print(p.map(one,NAMES))
