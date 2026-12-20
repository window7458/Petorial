"""초록(또는 자홍) 배경 시트에서 물건을 잘라 투명 PNG로 저장 (간단한 크로마키).

    python cut_green.py 시트.png 출력폴더 이름1,이름2,...  [magenta]

식물처럼 초록색인 물건은 자홍(#FF00FF) 배경으로 그리고 마지막에 magenta 를 붙인다.
"""
import sys, numpy as np
from PIL import Image
from scipy import ndimage

def cut(path, names, out_dir, key='green'):
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.int32)
    r, g, b = a[...,0], a[...,1], a[...,2]
    rgb = a.copy()
    if key == 'magenta':
        k = np.minimum(r, b) - g                 # 자홍이 얼마나 강한지
        alpha = np.clip((90 - k) * 255 / 60, 0, 255).astype(np.uint8)
        spill = np.minimum(r, b) > g; lim = np.maximum(g, np.minimum(r, b) - 40)
        rgb[...,0][spill] = np.minimum(r, lim)[spill]; rgb[...,2][spill] = np.minimum(b, lim)[spill]
    else:
        green = (g - np.maximum(r, b))           # 초록이 얼마나 강한지
        alpha = np.clip((90 - green) * 255 / 60, 0, 255).astype(np.uint8)   # 30~90 사이는 부드럽게
        # 가장자리 초록 번짐 제거: 초록이 남은 픽셀은 g를 r,b 최댓값으로 낮춤
        spill = g > np.maximum(r, b); rgb[...,1][spill] = np.maximum(r, b)[spill]
    mask = alpha > 40
    lab, n = ndimage.label(ndimage.binary_closing(mask, iterations=3))
    sizes = ndimage.sum(mask, lab, range(1, n + 1))
    keep = [i + 1 for i, s in enumerate(sizes) if s > 3000]
    boxes = sorted((ndimage.find_objects(lab)[k - 1], k) for k in keep)
    # 읽는 순서: 위 줄부터 왼쪽→오른쪽 (2x2 시트면 1 2 / 3 4)
    rowh = a.shape[0] / 2
    boxes.sort(key=lambda t: (int(((t[0][0].start + t[0][0].stop) / 2) // rowh), t[0][1].start))
    out = []
    for (sl, k), nm in zip(boxes, names):
        ys, xs = sl; pad = 6
        y0, y1, x0, x1 = max(ys.start-pad,0), ys.stop+pad, max(xs.start-pad,0), xs.stop+pad
        region = (lab[y0:y1, x0:x1] == k)
        region = ndimage.binary_dilation(region, iterations=2)
        im = np.dstack([rgb[y0:y1, x0:x1].clip(0,255).astype(np.uint8), (alpha[y0:y1, x0:x1] * region).astype(np.uint8)])
        Image.fromarray(im, 'RGBA').save(f'{out_dir}/{nm}.png'); out.append((nm, im.shape[1], im.shape[0]))
    print(path, len(keep), 'parts ->', out)

if __name__ == '__main__':
    cut(sys.argv[1], sys.argv[3].split(','), sys.argv[2], sys.argv[4] if len(sys.argv) > 4 else 'green')
