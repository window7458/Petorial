"""리드줄을 쥔 손(+소매) GLB 를 수식(SDF)으로 만듦.  python make_hand.py out.glb
앞(-Z)이 손가락 쪽, 위(+Y)가 손등, 오른손. 단위 m."""
import sys, io, json, struct
import numpy as np
from PIL import Image
from skimage.measure import marching_cubes
from scipy.ndimage import gaussian_filter

def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
def cap(p, a, b, ra, rb):
    a, b = np.array(a), np.array(b); ab = b - a; h = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(p - a - h[..., None] * ab, axis=-1) - (ra + (rb - ra) * h)
def ell(p, c, r): q = (p - np.array(c)) / np.array(r); n = np.linalg.norm(q, axis=-1); return (n - 1) * min(r)

F = [(-.0305, .010, -.041, .0098, 1.0), (-.0103, .0125, -.046, .0102, 1.06), (.0098, .0105, -.043, .0097, 1.0), (.0275, .006, -.035, .0086, .84)]
def hand(p):
    d = smin(ell(p, (-.004, 0, -.008), (.043, .0175, .046)), ell(p, (.004, -.004, .02), (.036, .019, .036)), .016)
    d = smin(d, ell(p, (-.03, -.009, .012), (.0185, .0165, .032)), .014)          # 엄지 두덩
    d = smin(d, ell(p, (0, -.003, .06), (.0275, .0195, .05)), .02)                 # 손목
    fs = None
    for x, y, z, r, s in F:
        k = np.array((x, y, z)); a = k + np.array((x * .05, -.011, -.030)) * s; b = a + np.array((0, -.0265, .003)) * s; c = b + np.array((0, -.003, .021)) * s
        f = smin(cap(p, k, a, r * 1.06, r * .98), smin(cap(p, a, b, r * 1.0, r * .92), cap(p, b, c, r * .92, r * .82), .004), .004)
        f = smin(f, np.linalg.norm(p - k - np.array((0, .0008, 0)), axis=-1) - r * 1.12, .008)
        d_ = f
        fs = d_ if fs is None else smin(fs, d_, .0022)
        d = smin(d, np.minimum(cap(p, k + np.array((0, -.004, .03)), k, r * .7, r * 1.0), 9), .01)
    d = smin(d, fs, .006)
    t = smin(cap(p, (-.036, -.008, .006), (-.0475, -.016, -.026), .0118, .0108), cap(p, (-.0475, -.016, -.026), (-.029, -.0255, -.0545), .0106, .0088), .005)
    return smin(d, t, .0045)
def sleeve(p):
    q = p - np.array((0, -.004, 0)); a = np.arctan2(q[..., 1], q[..., 0]); z = p[..., 2]
    r = np.sqrt(q[..., 0] ** 2 + (q[..., 1] * 1.22) ** 2); cuff = z < .083
    R = np.where(cuff, .0355 + .0006 * np.cos(a * 46), .040 + (z - .083) * .10 + .0022 * np.sin(z * 210 + 1.5 * np.sin(a * 2)) * np.clip((z - .083) * 40, 0, 1))
    return np.maximum(r - R, np.maximum(.057 - z, z - .24)) * .8

def mesh(fn, lo, hi, v):
    ax = [np.arange(l, h, v) for l, h in zip(lo, hi)]; P = np.stack(np.meshgrid(*ax, indexing='ij'), -1)
    d = gaussian_filter(fn(P), .7); V, T, _, _ = marching_cubes(d, 0, spacing=(v,) * 3); V = V + np.array(lo); e = 4e-4
    N = np.stack([fn(V + np.eye(3)[i] * e) - fn(V - np.eye(3)[i] * e) for i in range(3)], 1); N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12
    if ((np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]) * N[T[:, 0]]).sum(1) < 0).mean() > .5: T = T[:, ::-1]
    return V, N, T
V, N, T = mesh(hand, (-.07, -.06, -.1), (.055, .035, .1), .0025)
ao = np.clip(np.mean([hand(V + N * h) / h for h in (.003, .007, .012)], 0), 0, 1)
red = np.zeros(len(V))
for x, y, z, r, s in F:
    k = np.array((x, y, z)); a = k + np.array((x * .05, -.011, -.030)) * s
    for c, w, m in ((k, .010, .55), (a, .010, .7)): red = np.maximum(red, m * np.exp(-((V - c) ** 2).sum(1) / w ** 2 * .8))
red = np.maximum(red, .5 * np.exp(-((V - np.array((-.029, -.0255, -.0545))) ** 2).sum(1) / .012 ** 2))
nail = (np.linalg.norm((V - np.array((-.036, -.0205, -.0585))) / np.array((.0085, .0075, .0065)), axis=1) < 1) & (N[:, 2] < -.45)
uvh = np.stack([np.where(nail, .97, .03 + .82 * red), .02 + .96 * ao], 1)
g = np.linspace(0, 1, 64); U, A = np.meshgrid(g, g)
skin = np.array([236, 190, 160]) * (1 - U[..., None]) + np.array([222, 140, 118]) * U[..., None]; skin[:, 59:] = (243, 205, 188)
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
