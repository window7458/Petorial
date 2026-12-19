// 펫토리얼 3D 시뮬레이터 (three.js)
// 강아지는 코드로 만든 3D 모델이라 견종별 색·귀·털을 바꿀 수 있고, 동작도 코드로 움직인다.
// 나중에 리깅된 glb 모델로 바꿀 때는 buildDog()와 pose()만 교체하면 된다.
import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';

const BREEDS = {
  retriever: { s: 1.22, main: 0xE7B36A, light: 0xF6DDB0, dark: 0xC98F45, ear: 'flop', tail: 'feather', snout: 1.0, leg: 1.0, fluffy: 0 },
  maltese:   { s: 0.80, main: 0xFBF8F3, light: 0xFFFFFF, dark: 0xEDE6DC, ear: 'longhair', tail: 'plume', snout: 0.7, leg: 0.85, fluffy: 1, bow: 0xF28CA8 },
  poodle:    { s: 0.84, main: 0xC4743F, light: 0xD9925C, dark: 0xA85F31, ear: 'puff', tail: 'pom', snout: 0.85, leg: 1.0, fluffy: 2 },
  shihtzu:   { s: 0.82, main: 0xFAF5EE, light: 0xFFFFFF, dark: 0xC79053, ear: 'longhair', tail: 'plume', snout: 0.45, leg: 0.8, fluffy: 1, bow: 0x8FD3C1, patch: true },
  bichon:    { s: 0.82, main: 0xFFFDF9, light: 0xFFFFFF, dark: 0xEFE7DB, ear: 'puff', tail: 'plume', snout: 0.6, leg: 0.9, fluffy: 2 },
  corgi:     { s: 0.98, main: 0xE58E45, light: 0xFFF7EE, dark: 0xC46F2C, ear: 'bigup', tail: 'stub', snout: 0.95, leg: 0.55, fluffy: 0 },
  shiba:     { s: 0.96, main: 0xD9853F, light: 0xFCEFDF, dark: 0xB86A2B, ear: 'up', tail: 'curl', snout: 0.85, leg: 0.95, fluffy: 0 },
  jindo:     { s: 1.06, main: 0xF3E8D6, light: 0xFFFFFF, dark: 0xDCCBB0, ear: 'up', tail: 'curl', snout: 0.9, leg: 1.0, fluffy: 0 },
  mix:       { s: 1.00, main: 0x2E2724, light: 0xC07E45, dark: 0x1D1816, ear: 'mixed', tail: 'feather', snout: 0.9, leg: 0.95, fluffy: 0 },
};

const ROOM = { w: 7, d: 6 };            // 바닥 크기
const SPOTS = {                         // 집 안 물건 위치 (x, z)
  bowl: new THREE.Vector3(-1.35, 0, 1.35), water: new THREE.Vector3(-1.85, 0, 0.75),
  bed: new THREE.Vector3(1.2, 0, -1.9), pad: new THREE.Vector3(1.5, 0, 1.9), home: new THREE.Vector3(0, 0, 0.6),
};

let renderer, scene, camera, controls, clock, raf, mountEl;
let dog, D, breedId = null, parts = {};
let room, park, lights = {}, props = {}, poopMesh, zz, ball, heartSprites = [];
let night = false, mode = 'room';
const st = { pos: new THREE.Vector3(0, 0, 0.6), yaw: 0, task: null, queue: [], pose: 'idle', t: 0, mood: '', idleT: 3, carry: false };
let callbacks = { onPet: () => {}, onClean: () => {} };

/* ------------------------------------------------------------------ 재질 */
const mat = (c, o = {}) => new THREE.MeshStandardMaterial({ color: c, roughness: 0.85, metalness: 0, ...o });
const shadowAll = g => g.traverse(m => { if (m.isMesh) { m.castShadow = true; m.receiveShadow = true; } });
function tex(url, rep) {
  // 질감은 다 불러온 뒤에 붙인다 (불러오는 동안 바닥이 까맣게 보이지 않게)
  const t = new THREE.TextureLoader().load(url, () => { t.userData.mats?.forEach(m => { m.map = t; m.color.set(0xffffff); m.needsUpdate = true; }); });
  t.colorSpace = THREE.SRGBColorSpace; t.wrapS = t.wrapT = THREE.RepeatWrapping; if (rep) t.repeat.set(rep[0], rep[1]); t.userData.mats = []; return t;
}
function texMat(url, rep, base, o = {}) { const t = tex(url, rep); const m = mat(base, o); t.userData.mats.push(m); m.userData.tex = t; return m; }
/* ------------------------------------------------------------------ 강아지 모델 */
function fuzz(group, radius, count, color, spread, y0 = 0) {
  // 곱슬·솜털 견종: 작은 공을 여러 개 붙여 털 뭉치를 만든다
  const g = new THREE.IcosahedronGeometry(radius, 1), m = mat(color, { roughness: 1 });
  for (let i = 0; i < count; i++) {
    const s = new THREE.Mesh(g, m);
    const th = Math.random() * Math.PI * 2, ph = Math.acos(2 * Math.random() - 1);
    s.position.set(Math.sin(ph) * Math.cos(th) * spread.x, y0 + Math.cos(ph) * spread.y, Math.sin(ph) * Math.sin(th) * spread.z);
    s.scale.setScalar(0.75 + Math.random() * 0.5);
    group.add(s);
  }
}
function buildDog(id) {
  const B = BREEDS[id] || BREEDS.shiba; D = B;
  const g = new THREE.Group(); parts = {};
  const M = mat(B.main), L = mat(B.light), K = mat(0x1b1412, { roughness: 0.35 }), W = mat(0xffffff, { roughness: 0.2 });
  const legH = 0.42 * B.leg, bodyY = legH + 0.24;

  // 몸통
  const body = new THREE.Group(); body.position.y = bodyY; g.add(body); parts.body = body;
  const torso = new THREE.Mesh(new THREE.CapsuleGeometry(0.27, 0.5, 8, 16), M); torso.rotation.x = Math.PI / 2; body.add(torso);
  const belly = new THREE.Mesh(new THREE.SphereGeometry(0.25, 20, 16), L); belly.scale.set(0.95, 0.8, 1.25); belly.position.set(0, -0.08, 0.18); body.add(belly);
  if (B.patch) { const p = new THREE.Mesh(new THREE.SphereGeometry(0.2, 16, 12), mat(B.dark)); p.scale.set(1.2, 0.6, 1.1); p.position.set(0, 0.18, -0.12); body.add(p); }
  if (id === 'corgi' || id === 'shiba' || id === 'mix') { const c = new THREE.Mesh(new THREE.SphereGeometry(0.22, 18, 14), L); c.scale.set(0.9, 1, 0.7); c.position.set(0, -0.02, 0.36); body.add(c); }
  if (B.fluffy) fuzz(body, 0.13, B.fluffy === 2 ? 46 : 30, B.main, new THREE.Vector3(0.27, 0.25, 0.5));

  // 다리 (엉덩이·어깨 기준으로 회전)
  parts.legs = [];
  [[-0.15, 0.3], [0.15, 0.3], [-0.15, -0.3], [0.15, -0.3]].forEach(([x, z], i) => {
    const hip = new THREE.Group(); hip.position.set(x, bodyY - 0.08, z); g.add(hip);
    const leg = new THREE.Mesh(new THREE.CapsuleGeometry(0.075, legH - 0.1, 6, 10), i < 2 ? M : M); leg.position.y = -legH / 2; hip.add(leg);
    const paw = new THREE.Mesh(new THREE.SphereGeometry(0.09, 14, 10), id === 'mix' || id === 'shiba' || id === 'corgi' ? L : M); paw.scale.set(1, 0.65, 1.25); paw.position.set(0, -legH + 0.02, 0.03); hip.add(paw);
    if (B.fluffy) fuzz(hip, 0.07, 8, B.main, new THREE.Vector3(0.07, legH / 2, 0.07), -legH / 2);
    hip.userData.front = i < 2; parts.legs.push(hip);
  });

  // 목·머리
  const neck = new THREE.Group(); neck.position.set(0, bodyY + 0.12, 0.42); g.add(neck); parts.neck = neck;
  const head = new THREE.Group(); head.position.set(0, 0.2, 0.08); neck.add(head); parts.head = head;
  const skull = new THREE.Mesh(new THREE.SphereGeometry(0.25, 24, 18), M); skull.scale.set(1, 0.95, 0.95); head.add(skull);
  const cheek = new THREE.Mesh(new THREE.SphereGeometry(0.2, 20, 14), L); cheek.scale.set(1.05, 0.7, 0.8); cheek.position.set(0, -0.08, 0.1); head.add(cheek);
  const sn = 0.11 + 0.09 * B.snout;
  const muzzle = new THREE.Mesh(new THREE.SphereGeometry(0.12, 18, 14), L); muzzle.scale.set(1.05, 0.8, sn / 0.12); muzzle.position.set(0, -0.07, 0.2 + sn * 0.4); head.add(muzzle);
  const nose = new THREE.Mesh(new THREE.SphereGeometry(0.045, 14, 10), K); nose.scale.set(1.2, 0.85, 0.9); nose.position.set(0, -0.02, 0.22 + sn * 1.25); head.add(nose);
  const tongue = new THREE.Mesh(new THREE.BoxGeometry(0.07, 0.015, 0.1), mat(0xF07C8A)); tongue.position.set(0, -0.13, 0.22 + sn * 0.9); tongue.rotation.x = 0.5; tongue.visible = false; head.add(tongue); parts.tongue = tongue;
  parts.eyes = [];
  [-1, 1].forEach(sx => {
    const e = new THREE.Group(); e.position.set(0.1 * sx, 0.04, 0.2); head.add(e);
    const ball = new THREE.Mesh(new THREE.SphereGeometry(0.048, 16, 12), K); e.add(ball);
    const hi = new THREE.Mesh(new THREE.SphereGeometry(0.013, 8, 6), W); hi.position.set(0.015 * sx, 0.018, 0.04); e.add(hi);
    parts.eyes.push(e);
  });
  if (B.fluffy) fuzz(head, 0.1, B.fluffy === 2 ? 34 : 18, B.main, new THREE.Vector3(0.24, 0.24, 0.2), 0.06);

  // 귀
  parts.ears = [];
  [-1, 1].forEach(sx => {
    const ear = new THREE.Group(); ear.position.set(0.17 * sx, 0.17, -0.02); head.add(ear);
    let type = B.ear; if (type === 'mixed') type = sx < 0 ? 'up' : 'flop';
    let m;
    if (type === 'up' || type === 'bigup') {
      const big = type === 'bigup' ? 1.45 : 1;
      m = new THREE.Mesh(new THREE.ConeGeometry(0.08 * big, 0.2 * big, 4), M); m.position.y = 0.09 * big; m.rotation.z = -0.25 * sx;
      const inner = new THREE.Mesh(new THREE.ConeGeometry(0.05 * big, 0.14 * big, 4), mat(0xF2B7A8)); inner.position.set(0, -0.01, 0.022); m.add(inner);
      ear.userData.up = true;
    } else {
      const len = type === 'longhair' ? 0.3 : type === 'puff' ? 0.22 : 0.24;
      m = new THREE.Mesh(new THREE.SphereGeometry(0.1, 14, 10), type === 'flop' ? mat(B.dark) : M); m.scale.set(0.55, len / 0.1 / 2, 0.9); m.position.set(0.03 * sx, -len / 2 + 0.03, 0);
      if (type !== 'flop') fuzz(m, 0.06, 8, B.main, new THREE.Vector3(0.08, 0.1, 0.08));
    }
    ear.add(m); parts.ears.push(ear);
  });
  if (B.bow) { const bow = new THREE.Mesh(new THREE.TorusGeometry(0.05, 0.02, 8, 16), mat(B.bow)); bow.position.set(0, 0.27, -0.02); bow.rotation.y = Math.PI / 2; head.add(bow); }

  // 꼬리
  const tail = new THREE.Group(); tail.position.set(0, bodyY + 0.12, -0.5); g.add(tail); parts.tail = tail;
  if (B.tail === 'curl') {
    const c = new THREE.Mesh(new THREE.TorusGeometry(0.11, 0.055, 10, 20, Math.PI * 1.5), M); c.position.set(0, 0.12, -0.04); c.rotation.set(0, Math.PI / 2, 0.4); tail.add(c);
    const tip = new THREE.Mesh(new THREE.SphereGeometry(0.06, 10, 8), L); tip.position.set(0, 0.2, 0.06); tail.add(tip);
  } else if (B.tail === 'stub') {
    const c = new THREE.Mesh(new THREE.SphereGeometry(0.07, 10, 8), M); c.position.set(0, 0.03, -0.03); tail.add(c);
  } else if (B.tail === 'pom') {
    const c = new THREE.Mesh(new THREE.CapsuleGeometry(0.035, 0.18, 4, 8), M); c.position.set(0, 0.1, -0.05); c.rotation.x = -0.5; tail.add(c);
    fuzz(tail, 0.06, 12, B.main, new THREE.Vector3(0.08, 0.08, 0.08), 0.22);
  } else {
    const c = new THREE.Mesh(new THREE.CapsuleGeometry(0.05, 0.32, 6, 10), M); c.position.set(0, 0.12, -0.14); c.rotation.x = -0.9; tail.add(c);
    if (B.tail === 'plume') fuzz(tail, 0.07, 14, B.main, new THREE.Vector3(0.08, 0.1, 0.12), 0.18);
    if (B.tail === 'feather') { const f = new THREE.Mesh(new THREE.SphereGeometry(0.07, 10, 8), L); f.scale.set(0.8, 0.8, 2.2); f.position.set(0, 0.12, -0.18); f.rotation.x = -0.9; tail.add(f); }
  }
  // 목줄 (산책할 때만)
  const collar = new THREE.Mesh(new THREE.TorusGeometry(0.2, 0.025, 8, 20), mat(0xE8694A)); collar.position.set(0, 0.02, 0); collar.rotation.x = Math.PI / 2 - 0.3; neck.add(collar); parts.collar = collar;

  g.scale.setScalar(B.s); shadowAll(g);
  g.traverse(m => { if (m.isMesh) m.userData.isDog = true; });
  return g;
}


/* ------------------------------------------------------------------ v2 그림 강아지 (2.5D) */
// 3D 방 안에 v2 그림을 세워서 움직인다. 자세마다 그림을 바꾸고, 가는 방향에 따라 좌우를 뒤집는다.
const USE_SPRITES = true;
const POSES = ['stand', 'sit', 'lie', 'walk', 'eat'];
const FALLBACK = { walk: 'stand', eat: 'stand' };
let spr = null;
function blobTexture() {
  const c = document.createElement('canvas'); c.width = c.height = 128; const x = c.getContext('2d');
  const g = x.createRadialGradient(64, 64, 4, 64, 64, 62); g.addColorStop(0, 'rgba(40,25,10,.55)'); g.addColorStop(1, 'rgba(40,25,10,0)');
  x.fillStyle = g; x.fillRect(0, 0, 128, 128); return new THREE.CanvasTexture(c);
}
function buildSpriteDog(id) {
  const B = BREEDS[id] || BREEDS.shiba; D = { ...B, leg: 1 };
  const g = new THREE.Group(); parts = {};
  const H = 1.25 * Math.sqrt(B.s);
  const mat2 = new THREE.MeshBasicMaterial({ transparent: true, alphaTest: 0.08, depthWrite: true, side: THREE.DoubleSide });
  const plane = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), mat2); plane.userData.isDog = true; g.add(plane);
  const blob = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshBasicMaterial({ map: blobTexture(), transparent: true, depthWrite: false }));
  blob.rotation.x = -Math.PI / 2; blob.position.y = 0.01; g.add(blob);
  const tex = {}, loader = new THREE.TextureLoader();
  const load = (pose, file) => loader.load(`assets/dogs/${file}_${id}.png`, t => { t.colorSpace = THREE.SRGBColorSpace; tex[pose] = t; if (pose === 'stand' && !spr.cur) setPose('stand'); }, undefined, () => { if (FALLBACK[pose]) tex[pose] = null; });
  POSES.forEach(pz => load(pz, pz));
  parts.head = new THREE.Object3D(); g.add(parts.head);
  parts.collar = new THREE.Object3D();
  spr = { g, plane, blob, tex, H, cur: null, flip: 1 };
  return g;
}
function setPose(name) {
  let t = spr.tex[name]; if (!t && FALLBACK[name]) { name = FALLBACK[name]; t = spr.tex[name]; } if (!t) return;
  if (spr.cur === name && spr.plane.material.map === t) return;
  spr.cur = name; spr.plane.material.map = t; spr.plane.material.needsUpdate = true;
  const w = t.image.width / 520 * spr.H, h = t.image.height / 520 * spr.H;
  spr.w = w; spr.h = h; spr.plane.scale.set(w, h, 1); spr.plane.position.y = h / 2 - 0.02;
  spr.blob.scale.set(w * 0.85, Math.max(0.35, w * 0.35), 1);
}
function spritePose(dt, t) {
  const name = st.pose, happy = st.mood === 'happy' || name === 'happy';
  const map = { idle: 'stand', sniff: 'eat', walk: 'walk', run: 'walk', trot: 'walk', eat: 'eat', sit: 'sit', lie: 'lie', sleep: 'lie', happy: 'sit', poop: 'sit' };
  setPose(st.mood === 'sad' && name !== 'walk' && name !== 'run' ? 'lie' : (map[name] || 'stand'));
  // 카메라 쪽을 보게 세우기
  const cp = camera.position; spr.plane.rotation.y = Math.atan2(cp.x - st.pos.x, cp.z - st.pos.z);
  // 가는 방향이 화면 오른쪽이면 옆모습 그림을 뒤집기 (옆모습 그림은 왼쪽을 봄)
  const head = new THREE.Vector3(Math.sin(st.yaw), 0, Math.cos(st.yaw));
  const right = new THREE.Vector3().subVectors(cp, st.pos).setY(0).normalize().cross(new THREE.Vector3(0, 1, 0)).multiplyScalar(-1);
  const goingRight = head.dot(right) > 0.05, goingLeft = head.dot(right) < -0.05;
  if (goingRight) spr.flip = -1; else if (goingLeft) spr.flip = 1;
  const side = spr.cur === 'walk' || spr.cur === 'eat';
  spr.plane.scale.x = spr.w * (side ? spr.flip : 1);
  // 움직임
  let y = spr.h / 2 - 0.02, rz = 0, sx = 1, sy = 1;
  if (name === 'walk' || name === 'trot') { y += Math.abs(Math.sin(t * 10)) * 0.05; rz = Math.sin(t * 10) * 0.04; }
  if (name === 'run') { y += Math.abs(Math.sin(t * 15)) * 0.09; rz = Math.sin(t * 15) * 0.06; }
  if (name === 'eat' || name === 'sniff') { rz = Math.sin(t * 9) * 0.03 * spr.flip; y -= Math.abs(Math.sin(t * 9)) * 0.02; }
  if (happy) { y += Math.abs(Math.sin(t * 7)) * 0.22; sy = 1 + Math.sin(t * 14) * 0.03; }
  if (name === 'sleep' || name === 'lie') { const b = Math.sin(t * (name === 'sleep' ? 1.6 : 2.4)) * 0.025; sy = 1 + b; sx = 1 - b * 0.5; }
  if (name === 'idle' || name === 'sit') sy = 1 + Math.sin(t * 3) * 0.012;
  spr.plane.position.y = y + (sy - 1) * spr.h / 2; spr.plane.rotation.z = rz;
  // 걸음에 맞춰 윗부분을 앞뒤로 살짝 기울여 다리를 내딛는 느낌을 준다
  const pa = spr.plane.geometry.attributes.position;
  const walking = name === 'walk' || name === 'trot' || name === 'run';
  const sh = walking ? Math.sin(t * (name === 'run' ? 15 : 10)) * 0.06 : (happy ? Math.sin(t * 7) * 0.03 : 0);
  for (let i = 0; i < pa.count; i++) { const vy = pa.getY(i); pa.setX(i, (pa.getX(i) > 0 ? 0.5 : -0.5) + (vy > 0 ? sh : 0)); }
  pa.needsUpdate = true;
  spr.plane.scale.y = spr.h * sy; spr.plane.scale.x *= sx;
  spr.plane.material.color.set(night ? 0x9AA0C8 : (st.mood === 'sad' ? 0xD8D2CC : 0xFFFFFF));
  propSprites.forEach(m => { m.rotation.y = Math.atan2(cp.x - m.position.x, cp.z - m.position.z); });
  // 공 물고 있을 때 입 위치
  parts.head.position.set(-spr.flip * spr.w * 0.38 * (side ? 1 : 0.2), spr.h * (side ? 0.45 : 0.35), 0.12);
  parts.head.rotation.y = spr.plane.rotation.y;
}

/* v2 소품 그림 세우기 */
const propSprites = [];
function propSprite(file, h, pos, group) {
  const m = new THREE.MeshBasicMaterial({ transparent: true, alphaTest: 0.1, side: THREE.DoubleSide });
  const mesh = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), m); mesh.position.copy(pos); group.add(mesh);
  const blob = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshBasicMaterial({ map: blobTexture(), transparent: true, depthWrite: false }));
  blob.rotation.x = -Math.PI / 2; blob.position.set(pos.x, 0.012, pos.z); group.add(blob);
  new THREE.TextureLoader().load(`assets/${file}.png`, t => { t.colorSpace = THREE.SRGBColorSpace; m.map = t; m.needsUpdate = true;
    const w = t.image.width / t.image.height * h; mesh.scale.set(w, h, 1); mesh.position.y = h / 2 - 0.03; blob.scale.set(w * 0.9, w * 0.4, 1); });
  propSprites.push(mesh); return mesh;
}

/* ------------------------------------------------------------------ 방 · 공원 */
function buildRoom() {
  const r = new THREE.Group();
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(ROOM.w, ROOM.d), texMat('assets/wood.jpg', [5, 4], 0xC99A68, { roughness: 0.7 }));
  floor.rotation.x = -Math.PI / 2; floor.receiveShadow = true; floor.userData.floor = true; r.add(floor);
  const wallM = mat(0xF6E9DA), sage = mat(0xB8CBB3);
  const back = new THREE.Mesh(new THREE.PlaneGeometry(ROOM.w, 3.2), wallM); back.position.set(0, 1.6, -ROOM.d / 2); back.receiveShadow = true; r.add(back);
  const left = new THREE.Mesh(new THREE.PlaneGeometry(ROOM.d, 3.2), wallM); left.position.set(-ROOM.w / 2, 1.6, 0); left.rotation.y = Math.PI / 2; left.receiveShadow = true; r.add(left);
  const wain = new THREE.Mesh(new THREE.BoxGeometry(ROOM.w, 0.9, 0.04), sage); wain.position.set(0, 0.45, -ROOM.d / 2 + 0.02); r.add(wain);
  const wainL = new THREE.Mesh(new THREE.BoxGeometry(0.04, 0.9, ROOM.d), sage); wainL.position.set(-ROOM.w / 2 + 0.02, 0.45, 0); r.add(wainL);
  // 창문
  const win = new THREE.Group(); win.position.set(0.6, 1.75, -ROOM.d / 2 + 0.03); r.add(win);
  const glass = new THREE.Mesh(new THREE.PlaneGeometry(1.8, 1.3), new THREE.MeshBasicMaterial({ color: 0xBFE4FF })); win.add(glass); props.glass = glass;
  const fm = mat(0xFFFFFF);
  [[0, 0.68, 1.95, 0.08], [0, -0.68, 1.95, 0.08], [-0.94, 0, 0.08, 1.4], [0.94, 0, 0.08, 1.4], [0, 0, 0.06, 1.3]].forEach(([x, y, w, h]) => { const b = new THREE.Mesh(new THREE.BoxGeometry(w, h, 0.06), fm); b.position.set(x, y, 0.02); win.add(b); });
  const cur = mat(0xFFF6EA, { transparent: true, opacity: 0.92 });
  [-1.25, 1.25].forEach(x => { const c = new THREE.Mesh(new THREE.BoxGeometry(0.5, 1.7, 0.05), cur); c.position.set(x, -0.05, 0.06); win.add(c); });
  // 러그
  const rug = new THREE.Mesh(new THREE.CircleGeometry(1.35, 48), texMat('assets/rug.jpg', [3, 3], 0xEFE3D2)); rug.rotation.x = -Math.PI / 2; rug.position.set(0, 0.005, 0.6); rug.receiveShadow = true; rug.userData.floor = true; r.add(rug);
  // 강아지 침대
  const bed = new THREE.Group(); bed.position.copy(SPOTS.bed); r.add(bed);
  const ring = new THREE.Mesh(new THREE.TorusGeometry(0.62, 0.2, 14, 32), mat(0xD9A57A)); ring.rotation.x = Math.PI / 2; ring.position.y = 0.18; bed.add(ring);
  const cushion = new THREE.Mesh(new THREE.CylinderGeometry(0.58, 0.6, 0.12, 32), mat(0xFFF1DC)); cushion.position.y = 0.08; bed.add(cushion);
  // 밥그릇 · 물그릇
  const bowl = new THREE.Group(); bowl.position.copy(SPOTS.bowl); r.add(bowl);
  const bw = new THREE.Mesh(new THREE.CylinderGeometry(0.26, 0.2, 0.14, 28, 1, true), mat(0xF2E4CF, { side: THREE.DoubleSide })); bw.position.y = 0.07; bowl.add(bw);
  const bb = new THREE.Mesh(new THREE.CircleGeometry(0.2, 24), mat(0xE9D8BE)); bb.rotation.x = -Math.PI / 2; bb.position.y = 0.01; bowl.add(bb);
  const food = new THREE.Group(); bowl.add(food); props.food = food;
  const kg = new THREE.SphereGeometry(0.035, 6, 5), km = mat(0xA86A35);
  for (let i = 0; i < 40; i++) { const k = new THREE.Mesh(kg, km); const a = Math.random() * 6.28, rr = Math.random() * 0.2; k.position.set(Math.cos(a) * rr, 0.06 + Math.random() * 0.06, Math.sin(a) * rr); food.add(k); }
  food.visible = false;
  const water = new THREE.Group(); water.position.copy(SPOTS.water); r.add(water);
  const ww = new THREE.Mesh(new THREE.CylinderGeometry(0.22, 0.18, 0.12, 28, 1, true), mat(0x7FB2E5, { side: THREE.DoubleSide })); ww.position.y = 0.06; water.add(ww);
  const wt = new THREE.Mesh(new THREE.CircleGeometry(0.2, 24), mat(0x9FD6F5, { roughness: 0.1, transparent: true, opacity: 0.85 })); wt.rotation.x = -Math.PI / 2; wt.position.y = 0.09; water.add(wt);
  // 배변 패드
  const pad = new THREE.Mesh(new THREE.PlaneGeometry(0.9, 0.7), mat(0xFFFFFF)); pad.rotation.x = -Math.PI / 2; pad.position.set(SPOTS.pad.x, 0.006, SPOTS.pad.z); r.add(pad);
  const padE = new THREE.Mesh(new THREE.PlaneGeometry(0.75, 0.55), mat(0xCFE8F5)); padE.rotation.x = -Math.PI / 2; padE.position.set(SPOTS.pad.x, 0.008, SPOTS.pad.z); r.add(padE);
  // 화분
  const plant = new THREE.Group(); plant.position.set(-2.95, 0, -2.45); r.add(plant);
  const pot = new THREE.Mesh(new THREE.CylinderGeometry(0.28, 0.22, 0.5, 20), mat(0xE7A27C)); pot.position.y = 0.25; plant.add(pot);
  const lm = mat(0x5E9F5B);
  for (let i = 0; i < 9; i++) { const lf = new THREE.Mesh(new THREE.SphereGeometry(0.22, 12, 8), lm); lf.scale.set(0.5, 1.2, 0.18); const a = i / 9 * 6.28; lf.position.set(Math.cos(a) * 0.22, 0.85 + Math.random() * 0.35, Math.sin(a) * 0.22); lf.rotation.set(Math.sin(a) * 0.6, a, Math.cos(a) * 0.6); plant.add(lf); }
  // 낮은 벤치와 장난감
  const bench = new THREE.Mesh(new THREE.BoxGeometry(1.4, 0.08, 0.45), mat(0xC89A6A)); bench.position.set(-1.4, 0.42, -2.6); r.add(bench);
  [[-1.95, -2.6], [-0.85, -2.6]].forEach(([x, z]) => { const l = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.42, 0.4), mat(0xB4865A)); l.position.set(x, 0.21, z); r.add(l); });
  const rope = new THREE.Mesh(new THREE.TorusGeometry(0.12, 0.04, 8, 16), mat(0x7FB2E5)); rope.rotation.x = Math.PI / 2; rope.position.set(1.3, 0.04, -0.6); r.add(rope);
  // 밤 조명 (스탠드)
  const lamp = new THREE.Group(); lamp.position.set(2.9, 0, -2.5); r.add(lamp);
  const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.03, 1.5, 8), mat(0x8A7A6A)); pole.position.y = 0.75; lamp.add(pole);
  const shade = new THREE.Mesh(new THREE.ConeGeometry(0.28, 0.32, 20, 1, true), mat(0xFFF0D6, { side: THREE.DoubleSide, emissive: 0x000000 })); shade.position.y = 1.6; lamp.add(shade); props.shade = shade;
  if (USE_SPRITES) {
    [bed, bowl, water, plant].forEach(o => o.children.forEach(c => { if (c !== food) c.visible = false; }));
    food.visible = false;
    props.bedS = propSprite('bed', 0.75, SPOTS.bed.clone().add(new THREE.Vector3(0, 0, -0.15)), r);
    props.bowlS = propSprite('bowl', 0.32, SPOTS.bowl.clone(), r);
    props.waterS = propSprite('water', 0.3, SPOTS.water.clone(), r);
    const dp = propSprite('plant', 1.0, new THREE.Vector3(-2.3, 0, -2.5), r);
    const dk = propSprite('kennel', 1.05, new THREE.Vector3(-1.9, 0, -1.7), r);
    r.userData.defaults = [dp, dk, bench];
    rope.visible = false; propSprite('rope', 0.28, new THREE.Vector3(1.3, 0, -0.6), r);
  }
  shadowAll(r); floor.castShadow = false; back.castShadow = false; left.castShadow = false;
  return r;
}
function buildPark() {
  const p = new THREE.Group();
  const grass = new THREE.Mesh(new THREE.PlaneGeometry(40, 20), texMat('assets/grass.jpg', [24, 12], 0x8CC46E)); grass.rotation.x = -Math.PI / 2; grass.receiveShadow = true; p.add(grass);
  const path = new THREE.Mesh(new THREE.PlaneGeometry(40, 1.6), texMat('assets/path.jpg', [30, 1.2], 0xE4D6BE)); path.rotation.x = -Math.PI / 2; path.position.set(0, 0.01, 0.6); path.receiveShadow = true; p.add(path); props.path = path;
  const trees = new THREE.Group(); p.add(trees); props.trees = trees;
  for (let i = 0; i < 16; i++) {
    const t = new THREE.Group(); t.position.set(-20 + i * 2.6 + Math.random(), 0, -2.6 - Math.random() * 2.5); trees.add(t);
    const trunk = new THREE.Mesh(new THREE.CylinderGeometry(0.1, 0.14, 1.1, 8), mat(0x8B6544)); trunk.position.y = 0.55; t.add(trunk);
    const pink = i % 3 === 0; const cm = mat(pink ? 0xF6C6D3 : 0x7DB86E);
    for (let k = 0; k < 4; k++) { const c = new THREE.Mesh(new THREE.IcosahedronGeometry(0.55, 1), cm); c.position.set((Math.random() - 0.5) * 0.6, 1.4 + Math.random() * 0.5, (Math.random() - 0.5) * 0.6); t.add(c); }
  }
  for (let i = 0; i < 14; i++) { const b = new THREE.Mesh(new THREE.IcosahedronGeometry(0.3, 1), mat(0x6FA862)); b.position.set(-18 + i * 2.8, 0.2, -1.2 - Math.random()); b.scale.set(1.3, 0.8, 1); p.add(b); }
  shadowAll(p); grass.castShadow = false;
  return p;
}

/* ------------------------------------------------------------------ 효과 */
function makeText(t, size = 64, color = '#ffffff') {
  const c = document.createElement('canvas'); c.width = 256; c.height = 128; const x = c.getContext('2d');
  x.font = `800 ${size}px Pretendard, sans-serif`; x.fillStyle = color; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText(t, 128, 64);
  const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: new THREE.CanvasTexture(c), transparent: true, depthWrite: false })); s.scale.set(0.8, 0.4, 1); return s;
}
function spawnHearts() {
  for (let i = 0; i < 4; i++) {
    const h = makeText('♥', 90, '#FF7A8A'); h.position.copy(st.pos).add(new THREE.Vector3((Math.random() - 0.5) * 0.6, 1.1 * D.s, (Math.random() - 0.5) * 0.4));
    h.userData.v = 0.6 + Math.random() * 0.4; h.userData.life = 1.4; scene.add(h); heartSprites.push(h);
  }
}

/* ------------------------------------------------------------------ 행동 */
// 할 일(task) 하나씩 처리: walk(목표), eat, drink, sleep, sit, happy, play(공), poop
function enqueue(...tasks) { st.queue.push(...tasks); if (!st.task) next(); }
function interrupt(...tasks) { st.queue = []; st.task = null; if (st.carry) dropBall(); enqueue(...tasks); }
function next() { st.task = st.queue.shift() || null; if (st.task) { st.task.t = 0; st.task.start && st.task.start(); } }
const walkTo = (p, speed = 1.3) => ({ type: 'walk', target: p.clone(), speed });
const doFor = (pose, sec, extra = {}) => ({ type: 'pose', pose, sec, ...extra });

function clampFloor(v) {
  const m = mode === 'room' ? { x: 2.1, z: ROOM.d / 2 - 0.5 } : { x: 6, z: 1.4 };
  v.x = THREE.MathUtils.clamp(v.x, -m.x, m.x); v.z = THREE.MathUtils.clamp(v.z, mode === 'room' ? -m.z + 0.4 : -0.2, m.z); return v;
}
function near(spot, off = 0.55) { const d = new THREE.Vector3().subVectors(st.pos, spot).setY(0); if (d.lengthSq() < 0.01) d.set(0, 0, 1); return spot.clone().add(d.normalize().multiplyScalar(off * D.s + 0.15)); }
function faceTo(p) { st.faceTarget = p.clone(); }

function dropBall() { st.carry = false; if (ball) { scene.attach(ball); ball.position.y = 0.11; ball.userData.v = new THREE.Vector3(); } }

function act(k) {
  if (!dog) return;
  if (k === 'feed') { props.food.visible = !USE_SPRITES; interrupt(walkTo(near(SPOTS.bowl, 0.5)), { ...doFor('eat', 4), face: SPOTS.bowl, end: () => { props.food.visible = false; } }, doFor('happy', 1.2)); }
  else if (k === 'drink') interrupt(walkTo(near(SPOTS.water, 0.5)), { ...doFor('eat', 2.5), face: SPOTS.water });
  else if (k === 'play') throwBall();
  else if (k === 'pet' || k === 'soothe') interrupt(walkTo(new THREE.Vector3(0, 0, 2.0), 1.8), { ...doFor('happy', 1.6), face: camera.position.clone().setY(0) }, doFor('sit', 2));
  else if (k === 'walk') goWalk();
  else if (k === 'clean') { if (poopMesh) { poopMesh.visible = false; } interrupt(doFor('happy', 1.2)); }
  else if (k === 'sleep') interrupt(walkTo(SPOTS.bed.clone()), doFor('sleep', 9999));
}
function throwBall() {
  if (mode !== 'room') return;
  ball.visible = true; scene.attach(ball); st.carry = false;
  ball.position.set(camera.position.x * 0.2, 0.6, 2.4);
  const tgt = clampFloor(new THREE.Vector3((Math.random() - 0.5) * 4, 0, -1 - Math.random() * 1.2));
  ball.userData.v = new THREE.Vector3(tgt.x - ball.position.x, 2.2, tgt.z - ball.position.z).multiplyScalar(0.9);
  interrupt({ type: 'chase', speed: 2.6 }, walkTo(new THREE.Vector3(0, 0, 1.9), 2.0), { ...doFor('happy', 1.0), start: () => dropBall(), face: camera.position.clone().setY(0) });
}
function goWalk() {
  setMode('park'); parts.collar.visible = true;
  st.pos.set(-1.5, 0, 0.6); st.yaw = Math.PI / 2;
  interrupt({ type: 'trot', sec: 7, end: () => { setMode('room'); parts.collar.visible = false; st.pos.set(0, 0, 0.6); } }, doFor('happy', 1.2));
}
function wanderTick(dt) {
  if (st.task || mode !== 'room') return;
  st.idleT -= dt;
  if (st.idleT > 0) return;
  if (night) { enqueue(walkTo(SPOTS.bed.clone()), doFor('sleep', 9999)); return; }
  if (st.mood === 'sad') { enqueue(doFor('lie', 5)); st.idleT = 4; return; }
  const r = Math.random();
  if (r < 0.55) enqueue(walkTo(clampFloor(new THREE.Vector3((Math.random() - 0.5) * 6, 0, (Math.random() - 0.5) * 5)), 0.9), doFor('sniff', 1.5 + Math.random() * 2));
  else if (r < 0.75) enqueue(doFor('sit', 3 + Math.random() * 3));
  else if (r < 0.88) enqueue(doFor('lie', 4 + Math.random() * 4));
  else enqueue(walkTo(near(SPOTS.water, 0.5), 0.9), { ...doFor('eat', 2), face: SPOTS.water });
  st.idleT = 2 + Math.random() * 4;
}

/* ------------------------------------------------------------------ 포즈 (매 프레임) */
const lerp = THREE.MathUtils.lerp;
function pose(dt, t) {
  const P = parts, task = st.task; let name = st.pose;
  let legF = 0, legAmp = 0, bob = 0, bodyPitch = 0, bodyLow = 0, headPitch = 0, headYaw = 0, tailWag = 0.25, tailUp = 0, earDown = 0, eyesOpen = 1, tongue = false, sitAmt = 0, lieAmt = 0;
  const happy = st.mood === 'happy' || name === 'happy';
  tailWag = happy ? 0.9 : st.mood === 'sad' ? 0.05 : 0.3;
  if (name === 'walk' || name === 'trot' || name === 'run') {
    legF = name === 'run' ? 16 : name === 'trot' ? 12 : 9; legAmp = name === 'run' ? 0.85 : 0.55; bob = name === 'run' ? 0.05 : 0.025; tailWag = Math.max(tailWag, 0.5); headPitch = 0.05;
  }
  if (name === 'idle') { headYaw = Math.sin(t * 0.7) * 0.35; headPitch = Math.sin(t * 0.45) * 0.08; }
  if (name === 'sniff') { headPitch = 0.75; headYaw = Math.sin(t * 2.5) * 0.25; bodyPitch = 0.08; }
  if (name === 'eat') { headPitch = 0.95 + Math.sin(t * 9) * 0.12; bodyPitch = 0.12; tailWag = 0.8; }
  if (name === 'sit') { sitAmt = 1; headYaw = Math.sin(t * 0.8) * 0.25; }
  if (name === 'lie') { lieAmt = 1; headPitch = 0.25; headYaw = Math.sin(t * 0.5) * 0.3; tailWag = 0.08; }
  if (name === 'sleep') { lieAmt = 1; headPitch = 0.55; eyesOpen = 0.08; tailWag = 0; }
  if (name === 'happy') { bob = Math.abs(Math.sin(t * 7)) * 0.18; tongue = true; headPitch = -0.2; }
  if (name === 'poop') { sitAmt = 0.6; tailUp = 0.6; }
  if (st.mood === 'sad' && name !== 'sleep') { earDown = 1; headPitch += 0.3; tailUp = -0.7; }
  if (st.carry) headPitch = -0.1;

  const k = Math.min(1, dt * 8);
  P._sit = lerp(P._sit || 0, sitAmt, k); P._lie = lerp(P._lie || 0, lieAmt, k);
  P._hp = lerp(P._hp || 0, headPitch, k); P._hy = lerp(P._hy || 0, headYaw, k);
  const s = P._sit, l = P._lie, legH = 0.42 * D.leg;
  // 다리
  P.legs.forEach((hip, i) => {
    const ph = (i === 0 || i === 3) ? 0 : Math.PI;
    let rx = Math.sin(t * legF + ph) * legAmp;
    if (hip.userData.front) rx = lerp(rx, -1.35, l) ;
    else { rx = lerp(rx, 1.2, Math.max(s, l * 0.9)); }
    hip.rotation.x = rx;
    hip.position.y = lerp(legH + 0.16, 0.16, hip.userData.front ? l : Math.max(s * 0.55, l));
  });
  const bodyY = legH + 0.24;
  P.body.position.y = lerp(bodyY, bodyY - legH * 0.75, l) - s * legH * 0.25 + bob;
  P.body.rotation.x = -s * 0.42 + bodyPitch;
  P.neck.position.y = lerp(bodyY + 0.12, bodyY - legH * 0.6, l) + s * legH * 0.25 + bob;
  P.neck.position.z = 0.42 - s * 0.08;
  P.head.rotation.x = P._hp - s * 0.1; P.head.rotation.y = P._hy;
  P.tail.position.y = lerp(bodyY + 0.12, bodyY - legH * 0.7, l) - s * legH * 0.6;
  P.tail.rotation.y = Math.sin(t * (happy ? 14 : 6)) * tailWag;
  P.tail.rotation.x = -tailUp * 0.8;
  P.ears.forEach((e, i) => { const sx = i ? 1 : -1; e.rotation.z = (e.userData.up ? -0.5 : 0.25) * sx * earDown; e.rotation.x = e.userData.up ? earDown * 0.6 : Math.sin(t * legF) * 0.1 * legAmp; });
  const blink = (t % 4.2) > 4.05 ? 0.1 : 1;
  P.eyes.forEach(e => e.scale.y = lerp(e.scale.y, Math.min(eyesOpen, blink), 0.5));
  P.tongue.visible = tongue || name === 'run';
  // 숨쉬기
  P.body.scale.set(1, 1 + Math.sin(t * (name === 'sleep' ? 1.6 : 3)) * 0.02, 1);
}

/* ------------------------------------------------------------------ 업데이트 */
function update(dt) {
  st.t += dt; const t = st.t;
  wanderTick(dt);
  const task = st.task;
  st.pose = 'idle';
  if (task) {
    task.t += dt;
    if (task.type === 'walk') {
      const to = clampFloor(task.target.clone()), d = new THREE.Vector3().subVectors(to, st.pos).setY(0), dist = d.length();
      st.pose = task.speed > 2 ? 'run' : 'walk';
      if (dist < 0.08) next(); else { faceTo(to); st.pos.addScaledVector(d.normalize(), Math.min(dist, task.speed * dt * D.s)); }
    } else if (task.type === 'chase') {
      st.pose = 'run';
      const to = ball.position.clone().setY(0), d = new THREE.Vector3().subVectors(to, st.pos).setY(0), dist = d.length();
      faceTo(to);
      if (ball.userData.v.lengthSq() < 0.05 && dist < 0.35 * D.s + 0.2) { st.carry = true; parts.head.attach(ball); ball.position.set(0, USE_SPRITES ? 0 : -0.12, USE_SPRITES ? 0.02 : 0.38); next(); }
      else st.pos.addScaledVector(d.normalize(), Math.min(dist, task.speed * dt * D.s));
    } else if (task.type === 'trot') {
      st.pose = 'trot'; st.yaw = Math.PI / 2;
      props.path.material.userData.tex.offset.x += dt * 0.55; props.trees.position.x -= dt * 1.4; if (props.trees.position.x < -2.6) props.trees.position.x += 2.6;
      if (task.t > task.sec) { task.end && task.end(); next(); }
    } else if (task.type === 'pose') {
      st.pose = task.pose; if (task.face) faceTo(task.face);
      if (task.t > task.sec) { task.end && task.end(); next(); }
    }
  } else if (st.mood === 'sad') st.pose = 'lie';
  // 방향 돌기
  if (st.faceTarget) { const d = new THREE.Vector3().subVectors(st.faceTarget, st.pos); if (d.lengthSq() > 0.001) { const want = Math.atan2(d.x, d.z); let diff = ((want - st.yaw + Math.PI * 3) % (Math.PI * 2)) - Math.PI; st.yaw += diff * Math.min(1, dt * 7); } }
  dog.position.copy(st.pos);
  if (USE_SPRITES) spritePose(dt, t); else { dog.rotation.y = st.yaw; pose(dt, t); }
  // 공 물리
  if (ball && ball.visible && !st.carry && ball.parent === scene) {
    const v = ball.userData.v || new THREE.Vector3(); v.y -= 9.8 * dt; ball.position.addScaledVector(v, dt);
    if (ball.position.y < 0.11) { ball.position.y = 0.11; v.y = Math.abs(v.y) * 0.45; v.x *= 0.8; v.z *= 0.8; if (Math.abs(v.y) < 0.4) v.y = 0; }
    clampFloor(ball.position); ball.rotation.x += v.z * dt * 4; ball.rotation.z -= v.x * dt * 4;
    if (v.y === 0) { v.multiplyScalar(1 - dt * 1.5); }
    ball.userData.v = v;
  }
  // Zzz · 하트
  zz.visible = st.pose === 'sleep'; if (zz.visible) { zz.position.set(st.pos.x + 0.3, (USE_SPRITES ? 0.75 : 0.9) * D.s + Math.sin(t * 1.5) * 0.08, st.pos.z); zz.material.opacity = 0.6 + Math.sin(t * 2) * 0.4; }
  heartSprites = heartSprites.filter(h => { h.userData.life -= dt; h.position.y += h.userData.v * dt; h.material.opacity = Math.max(0, h.userData.life / 1.4); if (h.userData.life <= 0) { scene.remove(h); return false; } return true; });
  // 카메라는 강아지를 살짝 따라감
  const look = mode === 'park' ? new THREE.Vector3(st.pos.x, 0.45, 0.4) : new THREE.Vector3(st.pos.x * 0.45, 0.35, st.pos.z * 0.2);
  controls.target.lerp(look, Math.min(1, dt * 1.2));
  controls.update();
}
function loop() {
  raf = requestAnimationFrame(loop);
  if (!renderer.domElement.isConnected) { clock.getDelta(); return; }
  const raw = clock.getDelta(); st.dtAvg = (st.dtAvg || raw) * 0.9 + raw * 0.1;
  const dt = Math.min(0.1, raw);
  if (dog) update(dt);
  renderer.render(scene, camera);
}

/* ------------------------------------------------------------------ 모드 · 밤 */
function setMode(m) {
  mode = m; room.visible = m === 'room'; park.visible = m === 'park'; if (ball) ball.visible = false;
  if (poopMesh) poopMesh.visible = m === 'room' && poopMesh.userData.on;
  applyLight();
}
function applyLight() {
  const sky = mode === 'park' ? (night ? 0x1F2850 : 0xBFE3F7) : (night ? 0x2A2C4A : 0xF4E6D6);
  scene.background = new THREE.Color(sky); scene.fog = new THREE.Fog(sky, 10, 26);
  lights.hemi.intensity = night ? 0.45 : 1.15; lights.hemi.color.set(night ? 0x8C96D8 : 0xFFF4E4);
  lights.sun.intensity = night ? 0.35 : 2.1; lights.sun.color.set(night ? 0x9FB0FF : 0xFFE3BE);
  lights.lamp.intensity = night && mode === 'room' ? 6 : 0;
  props.glass.material.color.set(night ? 0x1E2550 : 0xBFE4FF);
  props.shade.material.emissive.set(night ? 0xFFC87A : 0x000000);
}

/* ------------------------------------------------------------------ 입력 */
function setupInput(el) {
  const ray = new THREE.Raycaster(), v2 = new THREE.Vector2(); let down = null;
  el.addEventListener('pointerdown', e => { down = { x: e.clientX, y: e.clientY, t: performance.now() }; });
  el.addEventListener('pointerup', e => {
    if (!down || Math.hypot(e.clientX - down.x, e.clientY - down.y) > 8 || performance.now() - down.t > 500) { down = null; return; }
    down = null;
    const r = el.getBoundingClientRect(); v2.set(((e.clientX - r.left) / r.width) * 2 - 1, -((e.clientY - r.top) / r.height) * 2 + 1);
    ray.setFromCamera(v2, camera);
    const hits = ray.intersectObjects(scene.children, true);
    for (const h of hits) {
      if (!h.object.visible) continue;
      if (h.object.userData.isDog) { callbacks.onPet(); return; }
      if (poopMesh && poopMesh.visible && (h.object === poopMesh || h.object.parent === poopMesh)) { callbacks.onClean(); return; }
      if (h.object.userData.floor && mode === 'room') {
        const p = clampFloor(h.point.clone().setY(0));
        interrupt(walkTo(p, 1.6), doFor('sniff', 1.2));
        mark(p); return;
      }
    }
  });
}
let marker;
function mark(p) { marker.position.set(p.x, 0.02, p.z); marker.visible = true; marker.userData.life = 0.8; const f = () => { marker.userData.life -= 0.03; marker.scale.setScalar(1 + (0.8 - marker.userData.life)); marker.material.opacity = marker.userData.life; if (marker.userData.life > 0) requestAnimationFrame(f); else marker.visible = false; }; f(); }


/* ------------------------------------------------------------------ 우리 집 사진 → 가구 배치 */
// furniture: [{type, label, x(-1~1, 왼→오), z(-1~1, 벽→카메라), size}]
let furnGroup = null;
function furnPiece(type, size) {
  const g = new THREE.Group(), k = size === 'small' ? 0.7 : size === 'large' ? 1.3 : 1;
  const box = (w, h, d, c, x = 0, y = 0, z = 0) => { const m = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), mat(c)); m.position.set(x, y + h / 2, z); g.add(m); return m; };
  const cyl = (r, h, c, x = 0, y = 0, z = 0) => { const m = new THREE.Mesh(new THREE.CylinderGeometry(r, r, h, 20), mat(c)); m.position.set(x, y + h / 2, z); g.add(m); return m; };
  if (type === 'sofa') { box(1.7, 0.42, 0.75, 0x9AA3A8); box(1.7, 0.5, 0.18, 0x8E979C, 0, 0.42, -0.28); box(0.18, 0.3, 0.75, 0x8E979C, -0.85, 0.42); box(0.18, 0.3, 0.75, 0x8E979C, 0.85, 0.42); }
  else if (type === 'table') { box(1.1, 0.06, 0.65, 0xC89A6A, 0, 0.68); [[-.48, -.26], [.48, -.26], [-.48, .26], [.48, .26]].forEach(([x, z]) => box(0.06, 0.68, 0.06, 0xA8794C, x, 0, z)); }
  else if (type === 'chair') { box(0.45, 0.05, 0.45, 0xC89A6A, 0, 0.45); box(0.45, 0.45, 0.05, 0xC89A6A, 0, 0.5, -0.2); [[-.19, -.19], [.19, -.19], [-.19, .19], [.19, .19]].forEach(([x, z]) => box(0.04, 0.45, 0.04, 0xA8794C, x, 0, z)); }
  else if (type === 'bed') { box(1.5, 0.45, 2.0, 0xF3EEE6); box(1.5, 0.7, 0.1, 0xC8A27A, 0, 0, -1.0); box(0.6, 0.12, 0.35, 0xFFFFFF, -0.35, 0.45, -0.7); box(0.6, 0.12, 0.35, 0xFFFFFF, 0.35, 0.45, -0.7); }
  else if (type === 'cat_tower') { cyl(0.07, 1.5, 0xD9C3A0, -0.2); cyl(0.07, 1.0, 0xD9C3A0, 0.25); box(0.8, 0.06, 0.55, 0xB98A5E, 0, 0); box(0.55, 0.05, 0.45, 0xE8D8C3, 0.25, 1.0); box(0.55, 0.05, 0.45, 0xE8D8C3, -0.2, 1.5); box(0.4, 0.3, 0.4, 0xE8D8C3, -0.2, 0.55); }
  else if (type === 'stairs') { [0, 1, 2].forEach(i => box(0.5, 0.15 * (i + 1), 0.25, 0xE6D3BC, 0, 0, 0.25 - i * 0.25)); }
  else if (type === 'shelf') { box(0.9, 1.6, 0.35, 0xD8B892); [0.4, 0.8, 1.2].forEach(y => box(0.84, 0.03, 0.3, 0xF2E6D6, 0, y, 0.03)); }
  else if (type === 'tv_stand') { box(1.4, 0.45, 0.4, 0xC89A6A); box(1.1, 0.62, 0.04, 0x1F1F24, 0, 0.5, 0); }
  else if (type === 'trash_can') { cyl(0.18, 0.45, 0xB9C2C8); }
  else if (type === 'toy_box') { box(0.6, 0.35, 0.4, 0x8FC1E3); }
  else if (type === 'crate') { box(0.8, 0.6, 0.55, 0x7D7368); box(0.7, 0.5, 0.02, 0xEDE6DC, 0, 0.05, 0.28); }
  else if (type === 'rug') { const m = new THREE.Mesh(new THREE.CircleGeometry(0.9, 40), mat(0xE7D2C0)); m.rotation.x = -Math.PI / 2; m.position.y = 0.007; g.add(m); }
  else if (type === 'cable') { const m = new THREE.Mesh(new THREE.TorusGeometry(0.35, 0.015, 6, 40, Math.PI * 1.4), mat(0x222222)); m.rotation.x = -Math.PI / 2; m.position.y = 0.02; g.add(m); }
  else if (type === 'plant') { cyl(0.2, 0.4, 0xE7A27C); const lm = mat(0x5E9F5B); for (let i = 0; i < 7; i++) { const lf = new THREE.Mesh(new THREE.SphereGeometry(0.17, 10, 8), lm); lf.scale.set(0.5, 1.2, 0.2); const a = i / 7 * 6.28; lf.position.set(Math.cos(a) * 0.15, 0.65 + Math.random() * 0.25, Math.sin(a) * 0.15); lf.rotation.set(Math.sin(a) * .6, a, Math.cos(a) * .6); g.add(lf); } }
  else return null;
  g.scale.setScalar(k); shadowAll(g); return g;
}
function setFurniture(list) {
  if (!room) return;
  if (furnGroup) room.remove(furnGroup);
  furnGroup = new THREE.Group(); room.add(furnGroup);
  // 사진으로 가구를 넣으면 기본 소품(벤치·화분·개집)은 숨긴다
  room.userData.defaults?.forEach(o => o.visible = !(list && list.length));
  const keep = [SPOTS.bowl, SPOTS.water, SPOTS.bed, SPOTS.pad];
  (list || []).slice(0, 14).forEach(f => {
    const piece = furnPiece(f.type, f.size); if (!piece) return;
    let x = THREE.MathUtils.clamp(+f.x || 0, -1, 1) * 2.7, z = THREE.MathUtils.clamp(+f.z || 0, -1, 1) * 2.3;
    for (const sp of keep) if (Math.hypot(sp.x - x, sp.z - z) < 0.9) { x += x < sp.x ? -0.9 : 0.9; }
    x = THREE.MathUtils.clamp(x, -2.9, 2.9);
    piece.position.set(x, 0, z);
    if (z < -1.6 && f.type !== 'rug' && f.type !== 'cable') piece.rotation.y = 0; else piece.rotation.y = x < -1.5 ? Math.PI / 2 : x > 1.5 ? -Math.PI / 2 : 0;
    furnGroup.add(piece);
  });
}

/* ------------------------------------------------------------------ 바깥에서 쓰는 함수 */
function init() {
  renderer = new THREE.WebGLRenderer({ antialias: true, alpha: false, preserveDrawingBuffer: true });
  renderer.setPixelRatio(Math.min(2, window.devicePixelRatio)); renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.outputColorSpace = THREE.SRGBColorSpace; renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.05;
  renderer.domElement.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;touch-action:none;display:block';
  scene = new THREE.Scene();
  camera = new THREE.PerspectiveCamera(40, 1, 0.1, 60); camera.position.set(0, 3.0, 7.6);
  controls = new OrbitControls(camera, renderer.domElement);
  controls.enablePan = false; controls.enableDamping = true; controls.minDistance = 3.5; controls.maxDistance = 10;
  controls.minPolarAngle = 0.55; controls.maxPolarAngle = 1.45; controls.minAzimuthAngle = -0.8; controls.maxAzimuthAngle = 0.8;
  controls.target.set(0, 0.45, 0.3);
  lights.hemi = new THREE.HemisphereLight(0xFFF4E4, 0xC9A888, 1.1); scene.add(lights.hemi);
  lights.sun = new THREE.DirectionalLight(0xFFE3BE, 2); lights.sun.position.set(3, 6, 4); lights.sun.castShadow = true;
  lights.sun.shadow.mapSize.set(1024, 1024); Object.assign(lights.sun.shadow.camera, { left: -6, right: 6, top: 6, bottom: -6 }); lights.sun.shadow.radius = 4; lights.sun.shadow.bias = -0.0005; scene.add(lights.sun);
  lights.lamp = new THREE.PointLight(0xFFC27A, 0, 7, 1.6); lights.lamp.position.set(2.9, 1.5, -2.4); scene.add(lights.lamp);
  room = buildRoom(); scene.add(room); park = buildPark(); park.visible = false; scene.add(park);
  ball = new THREE.Mesh(new THREE.SphereGeometry(0.11, 20, 16), mat(0xC8E03C, { roughness: 0.6 })); ball.castShadow = true; ball.visible = false; ball.userData.v = new THREE.Vector3(); scene.add(ball);
  poopMesh = new THREE.Group(); [[0, 0.05, 0.09], [0.02, 0.11, 0.07], [0, 0.16, 0.045]].forEach(([x, y, r]) => { const m = new THREE.Mesh(new THREE.SphereGeometry(r, 12, 10), mat(0x8A5A36, { roughness: 0.6 })); m.position.set(x, y, 0); m.scale.y = 0.75; poopMesh.add(m); });
  poopMesh.position.set(SPOTS.pad.x - 0.1, 0, SPOTS.pad.z); poopMesh.visible = false; shadowAll(poopMesh); scene.add(poopMesh);
  zz = makeText('Z z', 60, '#ffffff'); zz.visible = false; scene.add(zz);
  marker = new THREE.Mesh(new THREE.RingGeometry(0.12, 0.17, 32), new THREE.MeshBasicMaterial({ color: 0xFFFFFF, transparent: true })); marker.rotation.x = -Math.PI / 2; marker.visible = false; scene.add(marker);
  clock = new THREE.Clock();
  setupInput(renderer.domElement);
  new ResizeObserver(() => resize()).observe(document.body);
  applyLight(); loop();
}
function resize() {
  if (!mountEl) return; const w = mountEl.clientWidth, h = mountEl.clientHeight; if (!w || !h) return;
  renderer.setSize(w, h, false); camera.aspect = w / h; camera.updateProjectionMatrix();
}
const Sim3D = {
  mount(el, opt = {}) {
    if (!renderer) init();
    mountEl = el; el.appendChild(renderer.domElement); resize(); setTimeout(resize, 50);
    if (opt.onPet) callbacks.onPet = opt.onPet; if (opt.onClean) callbacks.onClean = opt.onClean;
    Sim3D.setBreed(opt.breed || 'shiba');
  },
  setBreed(id) {
    if (id === breedId && dog) return; breedId = id;
    if (dog) scene.remove(dog);
    dog = USE_SPRITES ? buildSpriteDog(id) : buildDog(id); scene.add(dog); parts.collar.visible = mode === 'park';
  },
  act(k) { act(k); if (k === 'pet' || k === 'soothe' || k === 'clean') spawnHearts(); },
  hearts: () => spawnHearts(),
  setMood(m) { st.mood = m === 'sleep' ? '' : (m || ''); if (m === 'sleep' && !night) {} },
  setNight(n) { if (n === night) return; night = n; applyLight(); if (n && !st.task) st.idleT = 0; if (!n && st.task && st.task.pose === 'sleep') { st.task = null; st.queue = []; } },
  setPoop(on) { if (!poopMesh) return; if (on && !poopMesh.userData.on && mode === 'room') { interrupt(walkTo(SPOTS.pad.clone().add(new THREE.Vector3(0.25, 0, 0))), doFor('poop', 2.2, { end: () => { poopMesh.visible = true; } })); } if (!on) poopMesh.visible = false; poopMesh.userData.on = on; },
  setFurniture(list) { setFurniture(list); },
  ready: true,
  debug: () => ({ mode, task: st.task && (st.task.type + ':' + (st.task.pose || '')), pose: st.pose, fps: Math.round(1 / Math.max(1e-3, st.dtAvg || 0)) }),
};
window.Sim3D = Sim3D;
window.dispatchEvent(new Event('sim3d-ready'));
