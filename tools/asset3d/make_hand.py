"""리드줄을 쥔 손(+소매) GLB 를 수식(SDF)으로 만듦.  python make_hand.py out.glb
앞(-Z)이 손가락 쪽, 위(+Y)가 손등, 오른손. 단위 m."""
import sys, io, os, json, struct
import numpy as np
from PIL import Image
from skimage.measure import marching_cubes
from scipy.ndimage import gaussian_filter

def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
def cap(p, a, b, ra, rb):
    a, b = np.array(a), np.array(b); ab = b - a; h = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(p - a - h[..., None] * ab, axis=-1) - (ra + (rb - ra) * h)
def ell(p, c, r): q = (p - np.array(c)) / np.array(r); n = np.linalg.norm(q, axis=-1); return (n - 1) * min(r)

# 손가락마다 (밑마디 관절 자리, 굵기, 길이 비율, 옆으로 벌어진 정도)
F = [(-.0292, .0085, -.036, .0094, .98, .03), (-.0100, .0112, -.041, .0098, 1.07, .0), (.0092, .0096, -.038, .0094, 1.01, -.03), (.0262, .0052, -.030, .0083, .84, -.07)]
def joints(x, y, z, s, w):      # 밑마디 → 첫째 → 둘째 관절 → 끝 (줄을 감아 쥔 모양)
    k = np.array((x, y, z)); a = k + np.array((w * .16, -.0105, -.034)) * s; b = a + np.array((w * .02, -.0255, -.0005)) * s; return k, a, b, b + np.array((-w * .05, -.0045, .0195)) * s
def dist(p, c): return np.linalg.norm(p - np.array(c), axis=-1)
def crease(p, c, ax, r, w=.0011, deep=.0009):      # 관절 주름: 손가락을 가로지르는 얕은 홈
    q = p - c; t = q @ (ax / np.linalg.norm(ax)); return deep * np.exp(-(t / w) ** 2) * np.exp(-(np.linalg.norm(q, axis=-1) / (r * 1.7)) ** 4)
def hand(p):
    d = smin(ell(p, (-.004, .001, -.004), (.0395, .0145, .043)), ell(p, (.004, -.004, .022), (.033, .0170, .036)), .016)
    d = smin(d, ell(p, (-.027, -.010, .010), (.0165, .0150, .031)), .013)          # 엄지 두덩
    d = smin(d, ell(p, (.021, -.009, .008), (.0120, .0125, .034)), .012)           # 새끼 두덩
    d = smin(d, ell(p, (0, -.003, .062), (.0245, .0168, .052)), .02)               # 손목
    d = smin(d, dist(p, (.0195, .0085, .047)) - .0065, .010)                       # 손목뼈
    d = smin(d, ell(p, (-.004, -.0125, -.034), (.0300, .0125, .030)), .008)        # 주먹 안쪽 (뚫려 보이지 않게)
    fs = None; cut = 0
    for x, y, z, r, s, w in F:
        k, a, b, c = joints(x, y, z, s, w)
        f = smin(cap(p, k, a, r * 1.10, r * .93), smin(cap(p, a, b, r * .97, r * .86), cap(p, b, c, r * .86, r * .74), .003), .003)
        f = smin(f, dist(p, k + (0, .0002, .002)) - r * 1.10, .009); f = smin(f, dist(p, a + (0, .0004, 0)) - r * .96, .005); f = smin(f, dist(p, b + (0, -.0006, -.0008)) - r * .88, .003)      # 관절뼈
        for t, u in ((a, a - k), (a + (0, .0012, .0022), a - k), (b, b - a)): cut = cut + crease(p, t, u, r)
        fs = f if fs is None else smin(fs, f, .0009)      # 손가락 사이 골이 또렷하게
        d = smin(d, cap(p, k + np.array((-x * .35, -.0042, .036)), k + (0, .0002, .004), r * .55, r * .80), .007)      # 손등 힘줄
    d = smin(d, fs, .0085)
    t = smin(cap(p, (-.031, -.008, .008), (-.0415, -.0165, -.026), .0118, .0094), cap(p, (-.0415, -.0165, -.026), (-.0385, -.0215, -.0560), .0093, .0076), .006)
    t = smin(t, dist(p, (-.0415, -.0160, -.026)) - .0097, .005); t = smin(t, ell(p, (-.0388, -.0213, -.0550), (.0078, .0076, .0100)), .003)
    cut = cut + crease(p, np.array((-.0415, -.0160, -.026)), np.array((.1, -.17, -1.)), .0095, deep=.0006)
    for zz in (.047, .0505): cut = cut + .0006 * np.exp(-((p[..., 2] - zz - .0015 * np.sin(p[..., 0] * 120)) / .0011) ** 2)      # 손목 주름
    return smin(d, t, .0040) + cut
def sleeve(p):
    q = p - np.array((0, -.004, 0)); a = np.arctan2(q[..., 1], q[..., 0]); z = p[..., 2]
    r = np.sqrt(q[..., 0] ** 2 + (q[..., 1] * 1.22) ** 2); cuff = z < .083
    fold = .0011 * np.sin(z * 120 + 2.2 * np.sin(a + .6) + .8 * np.sin(a * 3)) + .0007 * np.sin(z * 260 - 1.7 * np.sin(a * 2 + 1))
    R = np.where(cuff, .0318 + .0005 * np.cos(a * 46), .0345 + (z - .083) * .055 + fold * np.clip((z - .083) * 40, 0, 1))
    return np.maximum(r - R, np.maximum(.057 - z, z - .24)) * .8

def mesh(fn, lo, hi, v):
    ax = [np.arange(l, h, v) for l, h in zip(lo, hi)]; P = np.stack(np.meshgrid(*ax, indexing='ij'), -1)
    d = gaussian_filter(fn(P), .5); V, T, _, _ = marching_cubes(d, 0, spacing=(v,) * 3); V = V + np.array(lo); e = 4e-4
    N = np.stack([fn(V + np.eye(3)[i] * e) - fn(V - np.eye(3)[i] * e) for i in range(3)], 1); N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12
    if ((np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]) * N[T[:, 0]]).sum(1) < 0).mean() > .5: T = T[:, ::-1]
    return V, N, T
V, N, T = mesh(hand, (-.07, -.06, -.1), (.055, .035, .1), float(os.environ.get('HAND_GRID', .0019)))
ao = np.clip(np.mean([hand(V + N * h) / h for h in (.003, .007, .012)], 0), 0, 1)
red = np.zeros(len(V))
for x, y, z, r, s, w in F:
    k, a, b, c = joints(x, y, z, s, w)
    for q, wd, m in ((k, .009, .42), (a, .008, .62), (b, .008, .55), (c, .010, .60)): red = np.maximum(red, m * np.exp(-((V - q) ** 2).sum(1) / wd ** 2 * .8))
red = np.maximum(red, .55 * np.exp(-((V - np.array((-.0388, -.0213, -.0580))) ** 2).sum(1) / .012 ** 2)); red = np.maximum(red, .3 * np.exp(-((V - np.array((-.027, -.018, .010))) ** 2).sum(1) / .02 ** 2))
mott = sum(np.sin(V @ np.array(q) + o) for q, o in (((310, 120, 95), 0), ((-140, 260, 210), 2), ((520, -340, 410), 4), ((90, -480, 620), 1))) / 4      # 피부 얼룩
red = np.clip(red + mott * .09, 0, 1); ao = np.clip(ao + mott * .02, 0, 1)
nail = (np.linalg.norm((V - np.array((-.0440, -.0165, -.0590))) / np.array((.0060, .0062, .0068)), axis=1) < 1) & (N[:, 0] * -.72 + N[:, 1] * .55 + N[:, 2] * -.42 > .55)
uvh = np.stack([np.where(nail, .97, .03 + .82 * red), .02 + .96 * ao], 1)
g = np.linspace(0, 1, 64); U, A = np.meshgrid(g, g)
skin = np.array([232, 184, 154]) * (1 - U[..., None]) + np.array([216, 138, 116]) * U[..., None]; skin[:, 59:] = (240, 200, 186)
shade = np.array([.62, .42, .36]) + (1 - np.array([.62, .42, .36])) * (A[..., None] ** .8); hand_tex = np.clip(skin * shade, 0, 255).astype('u1')
Vs, Ns, Ts = mesh(sleeve, (-.07, -.06, .05), (.07, .06, .25), .0034)
uvs = np.stack([(np.arctan2(Vs[:, 1], Vs[:, 0]) / np.pi * .5 + .5), Vs[:, 2] * 5], 1)
rng = np.random.default_rng(1); y, x = np.mgrid[0:256, 0:256]
knit = 1 + .10 * np.sin(y / 256 * 2 * np.pi * 42 + 1.3 * np.abs(np.sin(x / 256 * np.pi * 60))) + rng.normal(0, .045, (256, 256)); knit_tex = np.clip(np.array([86, 104, 132]) * knit[..., None], 0, 255).astype('u1')
out = bytearray(); views = []; accs = []
def view(b):
    while len(out) % 4: out.append(0)
    views.append({'buffer': 0, 'byteOffset': len(out), 'byteLength': len(b)}); out.extend(b); return len(views) - 1
def acc(a, t, ct, mm=False):
    d = {'bufferView': view(a.tobytes()), 'componentType': ct, 'count': len(a), 'type': t}
    if mm: d['min'] = a.min(0).tolist(); d['max'] = a.max(0).tolist()
    accs.append(d); return len(accs) - 1
def img(a): f = io.BytesIO(); Image.fromarray(a).save(f, 'JPEG', quality=93, subsampling=0); return {'bufferView': view(f.getvalue()), 'mimeType': 'image/jpeg'}
prim = lambda V, N, U, T, m: {'primitives': [{'attributes': {'POSITION': acc(V.astype('<f4'), 'VEC3', 5126, True), 'NORMAL': acc(N.astype('<f4'), 'VEC3', 5126), 'TEXCOORD_0': acc(U.astype('<f4'), 'VEC2', 5126)}, 'indices': acc(T.ravel().astype('<u4'), 'SCALAR', 5125), 'material': m}]}
j = {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': [0, 1]}], 'nodes': [{'mesh': 0, 'name': 'Hand'}, {'mesh': 1, 'name': 'Sleeve'}],
     'meshes': [prim(V, N, uvh, T, 0), prim(Vs, Ns, uvs, Ts, 1)], 'images': [img(hand_tex), img(knit_tex)], 'textures': [{'source': 0}, {'source': 1}],
     'materials': [{'pbrMetallicRoughness': {'baseColorTexture': {'index': i}, 'metallicFactor': 0, 'roughnessFactor': r}} for i, r in ((0, .55), (1, .95))]}
while len(out) % 4: out.append(0)
j['bufferViews'], j['accessors'], j['buffers'] = views, accs, [{'byteLength': len(out)}]
b = json.dumps(j).encode(); b += b' ' * (-len(b) % 4)
open(sys.argv[1], 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(b) + len(out)) + struct.pack('<II', len(b), 0x4E4F534A) + b + struct.pack('<II', len(out), 0x004E4942) + out)
print('손', len(T), '소매', len(Ts), '면', (28 + len(b) + len(out)) // 1024, 'KB')
