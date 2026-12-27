from lib import *
def write(g,tex,dst,q=82):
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
    p=j['meshes'][0]['primitives'][0];p['attributes']={'POSITION':acc(g.pos[use].astype('<f4'),'VEC3',mm=True),'NORMAL':acc(g.nrm[use].astype('<f4'),'VEC3'),'TEXCOORD_0':acc(g.uv[use].astype('<f4'),'VEC2'),'JOINTS_0':acc(g.J[use].astype('u1'),'VEC4'),'WEIGHTS_0':acc(W.astype('u1'),'VEC4',norm=True)}
    p['indices']=acc(idx.astype('<u2' if len(use)<65536 else '<u4'),'SCALAR')
    for s in j['skins']: s['inverseBindMatrices']=acc(g.read(s['inverseBindMatrices']).astype('<f4'),'MAT4')
    memo={}
    for a in j.get('animations',[]):
        for s in a['samplers']:
            for k in('input','output'):
                if s[k] not in memo: memo[s[k]]=acc(g.read(s[k]).astype('<f4'),g.j['accessors'][s[k]]['type'],mm=k=='input')
                s[k]=memo[s[k]]
    f=io.BytesIO();Image.fromarray(tex).save(f,'JPEG',quality=q,optimize=True);j['images'][0]={'bufferView':view(f.getvalue()),'mimeType':'image/jpeg'}
    while len(out)%4: out.append(0)
    j['bufferViews'],j['accessors'],j['buffers']=views,accs,[{'byteLength':len(out)}];js=json.dumps(j,separators=(',',':'),ensure_ascii=False).encode();js+=b' '*(-len(js)%4)
    open(dst,'wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(out))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(out),0x004E4942)+out);return len(js)+len(out)+28
