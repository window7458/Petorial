"""demo/3d 의 강아지 GLB를 찍어 견종 카드 그림(img/<id>.webp)을 만들어요.
실행: python demo/app/make_thumbs.py  (Playwright + Chrome, Pillow 필요)
"""
import base64, functools, http.server, io, os, threading
from pathlib import Path

from PIL import Image
from playwright.sync_api import sync_playwright

from build_data import IDS

APP = Path(__file__).resolve().parent
DEMO = APP.parent
PAGE = """<!doctype html><meta charset=utf-8>
<script type="importmap">{"imports":{"three":"./three.module.min.js"}}</script>
<script type="module">
import * as THREE from 'three';
import { loadGLB } from './glb.js';
const r = new THREE.WebGLRenderer({antialias:true, alpha:true, preserveDrawingBuffer:true});
r.setSize(600,600); r.outputColorSpace = THREE.SRGBColorSpace; r.toneMapping = THREE.NeutralToneMapping;
document.body.appendChild(r.domElement);
window.shot = async id => {
  const scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(22,1,0.01,100);
  scene.add(new THREE.HemisphereLight(0xffffff,0xe6d8f2,2.6));
  const sun = new THREE.DirectionalLight(0xffffff,1.8); sun.position.set(1.2,2.6,1.8); scene.add(sun);
  const fill = new THREE.DirectionalLight(0xffe2c4,1.2); fill.position.set(-1.5,1.2,1.5); scene.add(fill);
  r.toneMappingExposure = 1.15;
  const { scene: g, clips } = await loadGLB(`dog_${id}.glb`);
  const idle = clips.find(c => c.name === 'Idle');
  if (idle) { const m = new THREE.AnimationMixer(g); m.clipAction(idle).play(); m.update(0); }
  g.rotation.y = 0.5; scene.add(g); g.updateMatrixWorld(true);
  const box = new THREE.Box3().setFromObject(g, true), c = box.getCenter(new THREE.Vector3()), s = box.getSize(new THREE.Vector3());
  const dist = Math.max(s.x,s.y,s.z) / Math.tan(THREE.MathUtils.degToRad(11)) * 0.8;
  cam.position.set(c.x, c.y + dist*0.16, c.z + dist); cam.lookAt(c);
  r.render(scene,cam); return r.domElement.toDataURL('image/png');
};
window.ready = true;
</script>"""


def main():
    class Quiet(http.server.SimpleHTTPRequestHandler):
        extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".js": "text/javascript"}
        def log_message(self, *a): pass
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=str(DEMO)))
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    base = f"http://127.0.0.1:{srv.server_port}/3d/"
    (APP / "img").mkdir(exist_ok=True)
    with sync_playwright() as p:
        b = p.chromium.launch(channel="chrome", args=["--use-angle=swiftshader", "--enable-unsafe-swiftshader"])
        pg = b.new_page()
        pg.on("pageerror", lambda e: print("ERR", e))
        pg.route("**/__thumb.html", lambda route: route.fulfill(body=PAGE, content_type="text/html"))
        pg.goto(base + "__thumb.html")
        pg.wait_for_function("window.ready")
        for i in [*IDS, "mix"]:
            data = pg.evaluate("id => window.shot(id)", i).split(",", 1)[1]
            im = Image.open(io.BytesIO(base64.b64decode(data))).convert("RGBA")
            im = im.crop(im.getbbox())
            if i == "labrador":  # 검은 털은 윤곽만 보여서 어두운 부분을 밝혀요
                lift = [round(26 + 229 * (v / 255) ** 0.65) for v in range(256)]
                im = im.point(lift * 3 + list(range(256)))
            side = int(max(im.size) * 1.04)
            sq = Image.new("RGBA", (side, side))
            sq.paste(im, ((side - im.width) // 2, side - im.height - (side - max(im.size)) // 2))
            sq.resize((360, 360), Image.LANCZOS).save(APP / "img" / f"{i}.webp", quality=86)
            print(i, im.size)
        b.close()
    srv.shutdown()


if __name__ == "__main__":
    main()
    os._exit(0)
