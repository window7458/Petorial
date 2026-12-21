"""실사 공원 그림(v3 bg_park_day)에서 원경(tex_park.jpg)과 나뭇잎·벚꽃 가지 카드(tex_leaf.png, 왼쪽 잎·오른쪽 꽃)를 만듦.  python make_outdoor.py bg_park_day.png out_dir"""
import sys
import numpy as np
from PIL import Image, ImageDraw
im = Image.open(sys.argv[1]).convert('RGB'); out = sys.argv[2]; W, H = im.size
im.crop((0, 0, W, int(H * .612))).resize((1024, int(1024 * H * .612 / W)), Image.LANCZOS).save(out + '/tex_park.jpg', quality=88)
rng = np.random.default_rng(3)
def branch(pink):
    """잎(또는 벚꽃)이 달린 잔가지 한 장, 512px"""
    Z = 2; N = 512 * Z; img = Image.new('RGBA', (N, N), (0, 0, 0, 0)); d = ImageDraw.Draw(img); items = []
    twigs = [((N * .5, N * .98), -np.pi / 2 + a, N * l) for a, l in ((0, .85), (-.55, .62), (.55, .62), (-1.0, .45), (1.0, .45))]
    for (x, y), a, L in twigs:
        for i in range(40):
            t = i / 40; px, py = x + np.cos(a + t * .3 * np.sign(a + np.pi / 2)) * L * t, y + np.sin(a) * L * t
            d.ellipse([px - 5 * (1.2 - t), py - 5 * (1.2 - t), px + 5 * (1.2 - t), py + 5 * (1.2 - t)], fill=(74, 54, 40, 255))
            if t > .12:
                for _ in range(3 if pink else 2): items.append((px + rng.normal(0, 34 if pink else 24), py + rng.normal(0, 34 if pink else 24), a + rng.choice([-1, 1]) * rng.uniform(.4, 1.5)))
    items = [items[i] for i in rng.permutation(len(items))]
    for n, (px, py, a) in enumerate(items):
        lit = .62 + .5 * n / len(items) + rng.normal(0, .07)
        if pink:
            r = rng.uniform(17, 24); c0 = np.array([250, 214, 224]) * min(lit, 1.02)
            for k in range(5):
                q = a + k * 2 * np.pi / 5; sq = rng.uniform(.6, 1); cx, cy = px + np.cos(q) * r * .62, py + np.sin(q) * r * .62 * sq
                d.ellipse([cx - r * .5, cy - r * .46, cx + r * .5, cy + r * .46], fill=(*np.clip(c0 + rng.normal(0, 5, 3), 0, 255).astype(int), 255))
            d.ellipse([px - 4, py - 4, px + 4, py + 4], fill=(196, 92, 120, 255))
        else:
            L = rng.uniform(52, 78); w = L * rng.uniform(.2, .27); u = np.array([np.cos(a), np.sin(a)]); v = np.array([-u[1], u[0]]); P = np.array([px, py])
            tt = np.linspace(0, 1, 14); wd = w * np.sin(np.pi * tt ** .8) * (1 + .06 * np.sin(tt * 60))
            up = [tuple(P + u * L * t + v * q) for t, q in zip(tt, wd)]; dn = [tuple(P + u * L * t - v * q) for t, q in zip(tt, wd)]
            c = np.array([88, 134, 50]) * lit + np.array([rng.normal(0, 12), rng.normal(0, 8), 0])
            d.polygon(up + dn[::-1], fill=(*np.clip(c, 0, 255).astype(int), 255)); d.polygon(up + [tuple(P + u * L), tuple(P)], fill=(*np.clip(c * 1.16, 0, 255).astype(int), 255))
            d.line([tuple(P), tuple(P + u * L * .95)], fill=(*np.clip(c * 1.35, 0, 255).astype(int), 255), width=2)
    img = img.resize((512, 512), Image.LANCZOS); a = np.asarray(img).copy(); m = a[..., 3] < 8
    a[m, :3] = (235, 196, 208) if pink else (80, 118, 44)      # 투명한 곳 색 번짐 방지
    return a
Image.fromarray(np.hstack([branch(False), branch(True)]), 'RGBA').quantize(200, method=Image.Quantize.FASTOCTREE).save(out + '/tex_leaf.png', optimize=True)
b = np.asarray(Image.open(out + '/tex_park.jpg')); print('바닥 색', b[-30:].reshape(-1, 3).mean(0).round(), '하늘 색', b[:30].reshape(-1, 3).mean(0).round(), b.shape)
