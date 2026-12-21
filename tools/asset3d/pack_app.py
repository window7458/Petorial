"""GLB를 앱에 넣을 크기로 줄인다: 정점 합치기 + 부드러운 노멀 + JPEG 텍스처 + 비금속 재질.

    python pack_app.py in.glb out.glb [텍스처 크기=1024]
"""
import sys, io, json, struct
import numpy as np
from PIL import Image
CT = {5120: 'i1', 5121: 'u1', 5122: '<i2', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}

# 옆모습 주둥이가 양옆 막대로 튀어나온 견종: 코끝에서 뒤로 (거리, 허용 반폭) + 높이 범위 (m)
MUZZLE = {
    'shiba': ((0, .015), (.01, .020), (.02, .025), (.03, .0295), (.04, .036), (.05, .2)),
    'corgi': ((0, .012), (.01, .019), (.02, .027), (.03, .030), (.04, .033), (.05, .037), (.062, .043), (.075, .2)),
    'chihuahua': ((0, .011), (.012, .013), (.02, .016), (.03, .021), (.04, .026), (.05, .034), (.06, .041), (.075, .2)),
}
MUZZLE_Y = {'shiba': (.298, .3445), 'corgi': (.245, .297), 'chihuahua': (.295, .335)}
MUZZLE_X = {'shiba': -.0055}      # 코가 가운데에서 벗어난 만큼
MUZZLE_FLOOR = {'shiba': .305, 'corgi': .268, 'chihuahua': .30}      # 막대 끝이 턱 아래로 늘어지지 않게
MUZZLE_BRIGHT = {'shiba': 135, 'corgi': 170, 'chihuahua': 140}        # 이보다 어두운 자리(코·입선)는 색을 안 가져옴

def trim_muzzle(pos, uv, idx, name, tex):
    """막대를 주둥이 옆면까지 눌러 넣고, 그 자리 색은 가장 가까운 정상 피부에서 가져옴. src = 새 정점이 온 원래 정점 번호."""
    z, w = np.array(MUZZLE[name]).T; lo, hi = MUZZLE_Y[name]
    lim = np.interp(pos[:, 2].max() - pos[:, 2], z, w)
    x0 = MUZZLE_X.get(name, 0); dx = pos[:, 0] - x0
    ok = (pos[:, 1] < lo) | (pos[:, 1] > hi) | (np.abs(dx) <= lim)
    new = pos.copy(); new[~ok, 0] = x0 + np.sign(dx[~ok]) * lim[~ok]
    new[~ok, 1] = np.maximum(new[~ok, 1], MUZZLE_FLOOR[name])
    if name == 'chihuahua': new[~ok, 2] = np.minimum(new[~ok, 2], pos[:, 2].max() - .024)   # 막대가 코보다 앞으로 나와 있음
    t = idx.reshape(-1, 3); bad = np.where((~ok)[t].any(1))[0]
    h, wd = tex.shape[:2]; px = np.clip((uv * [wd, h]).astype(int), 0, [wd - 1, h - 1]); col = tex[px[:, 1], px[:, 0]].astype(float)
    stem = np.zeros(len(pos), bool); stem[t[bad].ravel()] = True
    good = np.where(ok & ~stem & (pos[:, 2].max() - pos[:, 2] < .09) & (col.mean(1) > MUZZLE_BRIGHT[name]))[0]
    c = new[t[bad]].mean(1); near = np.empty(len(bad), int)
    for n, d in enumerate(((c[:, None] - pos[good][None]) ** 2).sum(2)):
        g = good[np.argsort(d)[:60]]; near[n] = g[((col[g] - np.median(col[g], 0)) ** 2).sum(1).argmin()]
    src = np.concatenate([np.arange(len(pos)), t[bad].ravel()]); t = t.copy()
    t[bad] = len(pos) + np.arange(len(bad) * 3).reshape(-1, 3)
    return new[src], np.concatenate([uv, np.repeat(uv[near], 3, 0)]), t.ravel(), src

DARK_FEET = {'labrador', 'mix', 'yorkie', 'schnauzer', 'bordercollie', 'frenchie'}
WHITE = {'bichon', 'maltese', 'samoyed', 'spitz', 'jindo'}   # 흰 개: 몸·꼬리·귀의 까만 얼룩을 지움 (얼굴은 그대로)

def drop_crumbs(pos, idx, small=120):
    """발밑에 떨어진 작은 조각(본체와 이어지지 않은 면 묶음) 제거"""
    _, q = np.unique(np.round(pos, 5), axis=0, return_inverse=True); t = q.ravel()[idx.reshape(-1, 3)]
    lab = np.arange(t.max() + 1)
    while True:
        m = lab[t].min(1); new = lab.copy(); np.minimum.at(new, t.ravel(), np.repeat(m, 3)); new = new[new]
        if (new == lab).all(): break
        lab = new
    f = lab[t[:, 0]]; return idx.reshape(-1, 3)[np.bincount(f)[f] >= small].ravel()

def whiten(pos, uv, idx, tex, tail_only=False):
    h, wd = tex.shape[:2]; t = idx.reshape(-1, 3)
    def lum(u): return tex[np.clip((u[:, 1] * h).astype(int), 0, h - 1), np.clip((u[:, 0] * wd).astype(int), 0, wd - 1)].astype(float).mean(1)
    a, b, c = (uv[t[:, k]] for k in range(3))
    dark = np.min([lum(a), lum(b), lum(c), lum((a + b + c) / 3), lum((a + b) / 2), lum((b + c) / 2), lum((a + c) / 2)], 0)
    cen = pos[t].mean(1); face = (cen[:, 2] > pos[:, 2].max() - .13) & (cen[:, 1] > .25)
    paw = cen[:, 1] < .03
    bad = np.where((dark < 120) & ~face & ~paw)[0]; ok = np.where((dark > 165) & ~face)[0]
    if tail_only:      # 말린 꼬리의 까만 틈·그늘만 (시바)
        T = (cen[:, 2] < -.12) & (cen[:, 1] > .302); bad = np.where((dark < 95) & T)[0]; ok = np.where((dark > 135) & T)[0]
    if not len(bad) or not len(ok): return pos, uv, idx, np.arange(len(pos))
    near = np.array([ok[((cen[ok] - cen[i]) ** 2).sum(1).argmin()] for i in bad])
    src = np.concatenate([np.arange(len(pos)), t[bad].ravel()]); uv = np.concatenate([uv, np.repeat(uv[t[near]].mean(1), 3, 0)]); t = t.copy()
    t[bad] = len(pos) + np.arange(len(bad) * 3).reshape(-1, 3)
    return pos[src], uv, t.ravel(), src

def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

SMOOTH_BACK = {'spitz': 14, 'samoyed': 12}      # 꼬리·엉덩이 면이 각지게 갈라진 견종: 매끈하게 다듬는 횟수

def fix_skin(pos, idx, J, W, names, bones, name):
    """움직일 때 살이 찢어지지 않게 뼈 가중치를 이웃끼리 섞음. 말린 꼬리는 앞쪽 절반이 엉덩이에 묶여 잘려 보였으므로 통째로 꼬리 뼈를 따르게 함."""
    from scipy.sparse import coo_matrix, diags
    _, q = np.unique(np.round(pos, 5), axis=0, return_inverse=True); q = q.ravel(); n = q.max() + 1; nb = len(names)
    P = np.zeros((n, 3)); P[q] = pos; D = np.zeros((n, nb)); full = np.zeros((len(pos), nb))
    for k in range(4): np.add.at(full, (np.arange(len(pos)), J[:, k]), W[:, k])
    D[q] = full / full.sum(1, keepdims=True)
    t = q[idx.reshape(-1, 3)]; e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); e = np.concatenate([e, e[:, ::-1]])
    A = coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (n, n)).tocsr(); A.data[:] = 1
    A = diags(1 / np.maximum(np.asarray(A.sum(1)).ravel(), 1)) @ A
    b = {k: i for i, k in enumerate(names)}; hip = bones[b['tail1']][2] + .027
    back = np.percentile(P[(P[:, 2] > -.06) & (P[:, 2] < -.02), 1], 98)
    over = (P[:, 1] > back + .012) & (P[:, 2] < -.08); curled = (over & (P[:, 2] > hip)).sum() > 60 and P[over, 1].max() > back + .035
    if curled:
        tail = D[:, b['tail1']] + D[:, b['tail2']]
        up = ss(back - .004, back + .03, P[:, 1]) * (P[:, 2] < -.08)
        want = .62 * np.maximum(np.where(P[:, 2] < hip, tail * ss(back - .07, back - .01, P[:, 1]), 0), up)
        rest = D.copy(); rest[:, b['tail1']] = rest[:, b['tail2']] = 0; none = rest.sum(1) < 1e-3; rest[none, b['hips']] = 1
        D = rest / rest.sum(1, keepdims=True) * (1 - want[:, None]); D[:, b['tail1']] += want
    head = D[:, b['head']] > .995; keep = D.copy()
    for _ in range(14):
        D = .4 * D + .6 * (A @ D); D[head] = keep[head]
    k = np.argsort(-D, 1)[:, :4]; w = np.take_along_axis(D, k, 1); w /= w.sum(1, keepdims=True)
    if name in SMOOTH_BACK:
        m = (ss(-.10, -.14, P[:, 2]) * ss(.16, .2, P[:, 1]))[:, None]
        for _ in range(SMOOTH_BACK[name]): P = P + .55 * m * (A @ P - P); P = P - .52 * m * (A @ P - P)
    if name == 'frenchie':      # 입가 양옆에 삐죽하게 튀어나온 조각
        m = (ss(.10, .06, P[:, 2].max() - P[:, 2]) * ss(.225, .24, P[:, 1]) * ss(.312, .295, P[:, 1]) * ss(.022, .034, np.abs(P[:, 0])))[:, None]
        for _ in range(30): P = P + .6 * m * (A @ P - P)
    print('   ', name, '말린 꼬리' if curled else '')
    return P[q] if name in SMOOTH_BACK or name == 'frenchie' else pos, k[q], w[q]

def pack(src, dst, size=1024):
    b = open(src, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + n]); bin_ = b[28 + n:]
    def read(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; dt = np.dtype(CT[a['componentType']]); c = NC[a['type']]
        assert v.get('byteStride', dt.itemsize * c) == dt.itemsize * c
        return np.frombuffer(bin_, dt, a['count'] * c, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)
    out, views, accs = bytearray(), [], []
    def view(data):
        while len(out) % 4: out.append(0)
        views.append({'buffer': 0, 'byteOffset': len(out), 'byteLength': len(data)}); out.extend(data); return len(views) - 1
    def acc(arr, typ, norm=False, mm=False):
        ct = {'u1': 5121, 'u2': 5123, 'u4': 5125, 'f4': 5126}[arr.dtype.str[1:]]
        a = {'bufferView': view(arr.tobytes()), 'componentType': ct, 'count': len(arr), 'type': typ}
        if norm: a['normalized'] = True
        if mm: a['min'] = np.atleast_1d(arr.min(0)).tolist(); a['max'] = np.atleast_1d(arr.max(0)).tolist()
        accs.append(a); return len(accs) - 1
    for m in j['meshes']:
        for p in m['primitives']:
            at = p['attributes']; pos = read(at['POSITION']); uv = read(at['TEXCOORD_0']); idx = read(p['indices']).ravel().astype(np.int64)
            keep = np.arange(len(pos)); dog = src.replace('\\', '/').split('/')[-1][:-4]
            if 'JOINTS_0' in at:
                v = j['bufferViews'][j['images'][0]['bufferView']]; o = v.get('byteOffset', 0)
                tex = np.asarray(Image.open(io.BytesIO(bin_[o:o + v['byteLength']])).convert('RGB'))
                idx = drop_crumbs(pos, idx); sk = j['skins'][0]
                bones = np.linalg.inv(read(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1))[:, :3, 3]
                pos, J4, W4 = fix_skin(pos, idx, read(at['JOINTS_0']).astype(int), read(at['WEIGHTS_0']).astype(float), [j['nodes'][i]['name'] for i in sk['joints']], bones, dog)
                if dog == 'retriever':      # 두 앞발 사이에 남은 바닥 그림자 고리
                    c = pos[idx.reshape(-1, 3)].mean(1); idx = idx.reshape(-1, 3)[~((c[:, 1] < .05) & (np.abs(c[:, 0]) < .022) & (c[:, 2] > 0))].ravel()
                if dog not in DARK_FEET:      # 발밑에 붙어 남은 까만 바닥 그림자 조각
                    t = idx.reshape(-1, 3); u = uv[t].mean(1); hh, ww = tex.shape[:2]
                    lum = tex[np.clip((u[:, 1] * hh).astype(int), 0, hh - 1), np.clip((u[:, 0] * ww).astype(int), 0, ww - 1)].astype(float).mean(1)
                    idx = t[~((pos[t][:, :, 1].max(1) < .017) & (lum < 62))].ravel()
                if dog in MUZZLE: pos, uv, idx, keep = trim_muzzle(pos, uv, idx, dog, tex)
                if dog == 'shiba':
                    pos, uv, idx, k2 = whiten(pos, uv, idx, tex, True); keep = keep[k2]
                if dog in WHITE: pos, uv, idx, keep = whiten(pos, uv, idx, tex)
            _, pid = np.unique(np.round(pos, 5), axis=0, return_inverse=True); pid = pid.ravel()
            nrm = np.zeros((pid.max() + 1, 3)); t = idx.reshape(-1, 3)
            fn = np.cross(pos[t[:, 1]] - pos[t[:, 0]], pos[t[:, 2]] - pos[t[:, 0]]).astype(np.float64)
            for k in range(3): np.add.at(nrm, pid[t[:, k]], fn)
            nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-12)
            _, first, inv = np.unique(np.column_stack([pid, np.round(uv, 5)]), axis=0, return_index=True, return_inverse=True)
            idx = inv.ravel()[idx]; at2 = {
                'POSITION': acc(pos[first].astype('<f4'), 'VEC3', mm=True),
                'NORMAL': acc(nrm[pid[first]].astype('<f4'), 'VEC3'),
                'TEXCOORD_0': acc(uv[first].astype('<f4'), 'VEC2')}
            if 'JOINTS_0' in at:
                w = W4[keep[first]]; w /= w.sum(1, keepdims=True)
                q = np.round(w * 255).astype(np.int64); q[np.arange(len(q)), w.argmax(1)] += 255 - q.sum(1)
                at2['JOINTS_0'] = acc(J4[keep[first]].astype('u1'), 'VEC4'); at2['WEIGHTS_0'] = acc(q.astype('u1'), 'VEC4', norm=True)
            p['attributes'] = at2; p['indices'] = acc(idx.astype('<u2' if len(first) < 65536 else '<u4'), 'SCALAR')
    for s in j.get('skins', []): s['inverseBindMatrices'] = acc(read(s['inverseBindMatrices']).astype('<f4'), 'MAT4')
    memo = {}
    for a in j.get('animations', []):
        for s in a['samplers']:
            for k in ('input', 'output'):
                if s[k] not in memo: memo[s[k]] = acc(read(s[k]).astype('<f4'), j['accessors'][s[k]]['type'], mm=k == 'input')
                s[k] = memo[s[k]]
    for im in j.get('images', []):
        v = j['bufferViews'][im['bufferView']]; o = v.get('byteOffset', 0)
        pic = Image.open(io.BytesIO(bin_[o:o + v['byteLength']])).convert('RGB')
        if pic.width > size: pic = pic.resize((size, size), Image.LANCZOS)
        f = io.BytesIO(); pic.save(f, 'JPEG', quality=86); im['bufferView'] = view(f.getvalue()); im['mimeType'] = 'image/jpeg'
    for m in j['materials']: m['pbrMetallicRoughness'].update(metallicFactor=0, roughnessFactor=0.9)
    while len(out) % 4: out.append(0)
    j['bufferViews'], j['accessors'], j['buffers'] = views, accs, [{'byteLength': len(out)}]
    js = json.dumps(j, separators=(',', ':'), ensure_ascii=False).encode(); js += b' ' * (-len(js) % 4)
    open(dst, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(out)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(out), 0x004E4942) + out)
    return len(b), 28 + len(js) + len(out)

if __name__ == '__main__':
    a, z = pack(sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 1024)
    print(sys.argv[2].replace('\\', '/').split('/')[-1], f'{a / 1e6:.2f} -> {z / 1e6:.2f} MB')
