# 흰 개: 눈·코·입 말고 남은 검은 얼룩을 둘레 털색으로 메움.  python clean_white.py bichon ...
import sys,os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from write import *
from scipy.ndimage import gaussian_filter,distance_transform_edt,binary_dilation
ST=os.environ.get('PET_STAGE','assets/simulation/stage/')
FACE={'bichon':((-.0265,.375),(.045,.379),(.029,.324)),'maltese':((-.033,.359),(.023,.359),(-.005,.319)),'samoyed':((-.025,.3575),(.0235,.3575),(0,.313)),'spitz':((-.027,.365),(.025,.365),(0,.311))}
for b in sys.argv[1:]:
    g=G(ST+f'dog_{b}.glb');T=g.tex.shape[0];o,z,t=raster(g.uv*T,np.zeros(len(g.pos)),g.idx,np.c_[g.pos,g.head],T,T);on=t>=0
    x,y,Z,hd=o[...,0],o[...,1],o[...,2],o[...,3];eL,eR,m=FACE[b];nz=g.pos[g.head>.5][:,2].max()
    near=lambda c,r:(np.hypot(x-c[0],y-c[1])<r)&(Z>.05)
    nose=(np.hypot(x-m[0],(y-m[1]-.022)*1.1)<.021)&(Z>nz-.045);mouth=(abs(x-m[0])<.02)&(abs(y-m[1])<.009)&(Z>nz-.05)
    keep=near(eL,.017)|near(eR,.017)|nose|mouth;im=g.tex.astype(float);L=im@np.array([.3,.59,.11]);sat=im.max(-1)-im.min(-1)
    good0=on&~keep&(hd<.5);ref=np.median(im[good0&(L>150)],0);bad=on&~keep&(L<np.where(hd>.5,125,150));bad=binary_dilation(bad,iterations=5)&~keep
    ok=on&~bad&~keep&(L>135);i=distance_transform_edt(~ok,return_distances=False,return_indices=True);fillc=np.stack([gaussian_filter(im[...,c][i[0],i[1]],6) for c in range(3)],-1)
    d=L-gaussian_filter(L,4);new=fillc*.6+ref*.4+np.clip(d,-14,14)[...,None];a=np.clip(gaussian_filter(bad.astype(float),2)*1.6,0,1)[...,None];a[keep]=0
    off=~on;out=im*(1-a)+new*a;bj=distance_transform_edt(~on,return_distances=False,return_indices=True);out[off]=out[bj[0],bj[1]][off]
    print(b,'고친 비율',round(bad.sum()/on.sum(),3),'털색',ref.round(),write(g,out.clip(0,255).astype('u1'),ST+f'dog_{b}.glb',86)//1024,'KB')
