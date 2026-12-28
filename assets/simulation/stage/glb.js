// 우리 GLB(tools/asset3d 로 만든 강아지·소품) 전용 작은 로더.
// 지원: 메시 1개 이상, 뼈대(skin), 동작(LINEAR/STEP), JPEG/PNG 기본색 텍스처. 그 밖의 glTF 기능은 읽지 않음.
import * as THREE from 'three';

const TYPES = { 5121: Uint8Array, 5123: Uint16Array, 5125: Uint32Array, 5126: Float32Array };
const SIZES = { SCALAR: 1, VEC2: 2, VEC3: 3, VEC4: 4, MAT4: 16 };

function loadImage(bytes, type) {
  return new Promise((ok, fail) => {
    const url = URL.createObjectURL(new Blob([bytes], { type }));
    const im = new Image();
    im.onload = () => { URL.revokeObjectURL(url); ok(im); };
    im.onerror = () => { URL.revokeObjectURL(url); fail(new Error('texture')); };
    im.src = url;
  });
}

/** @returns {Promise<{ scene: THREE.Group, clips: THREE.AnimationClip[], meshes: THREE.Mesh[] }>} */
export async function loadGLB(url) {
  const res = await fetch(url).catch(() => new Promise(r => setTimeout(r, 500)).then(() => fetch(url)));   // 잠깐 끊기면 한 번 더
  if (!res.ok) throw new Error(`${url} ${res.status}`);
  const buf = await res.arrayBuffer(), dv = new DataView(buf);
  if (dv.getUint32(0, true) !== 0x46546c67) throw new Error(`${url}: GLB 아님`);
  const jsonLen = dv.getUint32(12, true);
  const j = JSON.parse(new TextDecoder().decode(new Uint8Array(buf, 20, jsonLen)));
  const bin = 28 + jsonLen;
  const accessor = i => {
    const a = j.accessors[i], v = j.bufferViews[a.bufferView];
    return { array: new TYPES[a.componentType](buf, bin + (v.byteOffset || 0) + (a.byteOffset || 0), a.count * SIZES[a.type]), size: SIZES[a.type], normalized: !!a.normalized };
  };
  const attribute = i => { const a = accessor(i); return new THREE.BufferAttribute(a.array, a.size, a.normalized); };

  const textures = await Promise.all((j.images || []).map(async im => {
    const v = j.bufferViews[im.bufferView];
    const t = new THREE.Texture(await loadImage(new Uint8Array(buf, bin + (v.byteOffset || 0), v.byteLength), im.mimeType));
    t.flipY = false; t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4;
    t.wrapS = t.wrapT = THREE.RepeatWrapping; t.needsUpdate = true;
    return t;
  }));
  const materials = (j.materials || []).map(m => {
    const p = m.pbrMetallicRoughness || {};
    const cut = m.alphaMode === 'MASK' ? { alphaTest: m.alphaCutoff ?? 0.5, alphaToCoverage: true } : {};      // 사람 머리카락 끝
    return new THREE.MeshStandardMaterial({ ...cut,
      map: p.baseColorTexture ? textures[j.textures[p.baseColorTexture.index].source] : null,
      roughness: p.roughnessFactor ?? 1, metalness: p.metallicFactor ?? 1, side: m.doubleSided ? THREE.DoubleSide : THREE.FrontSide,
    });
  });

  const joints = new Set((j.skins || []).flatMap(s => s.joints));
  const meshes = [];
  const nodes = j.nodes.map((n, i) => {
    const o = joints.has(i) ? new THREE.Bone() : new THREE.Object3D();
    o.name = n.name || `node${i}`;
    if (n.matrix) { o.matrix.fromArray(n.matrix); o.matrix.decompose(o.position, o.quaternion, o.scale); }
    if (n.translation) o.position.fromArray(n.translation);
    if (n.rotation) o.quaternion.fromArray(n.rotation);
    if (n.scale) o.scale.fromArray(n.scale);
    return o;
  });
  j.nodes.forEach((n, i) => (n.children || []).forEach(c => nodes[i].add(nodes[c])));
  const skeletons = (j.skins || []).map(s => {
    const m = accessor(s.inverseBindMatrices).array;
    return new THREE.Skeleton(s.joints.map(k => nodes[k]), s.joints.map((_, k) => new THREE.Matrix4().fromArray(m, k * 16)));
  });
  j.nodes.forEach((n, i) => {
    if (n.mesh === undefined) return;
    for (const p of j.meshes[n.mesh].primitives) {
      const g = new THREE.BufferGeometry(), at = p.attributes;
      g.setAttribute('position', attribute(at.POSITION));
      g.setAttribute('normal', attribute(at.NORMAL));
      g.setAttribute('uv', attribute(at.TEXCOORD_0));
      if (at.COLOR_0 !== undefined) g.setAttribute('color', attribute(at.COLOR_0));      // 발바닥 젤리 색
      g.setIndex(attribute(p.indices));
      let mesh;
      if (n.skin !== undefined) {
        g.setAttribute('skinIndex', attribute(at.JOINTS_0));
        g.setAttribute('skinWeight', attribute(at.WEIGHTS_0));
        mesh = new THREE.SkinnedMesh(g, materials[p.material]);
        mesh.bind(skeletons[n.skin], new THREE.Matrix4());
      } else mesh = new THREE.Mesh(g, materials[p.material]);
      meshes.push(mesh); nodes[i].add(mesh);
    }
  });
  const clips = (j.animations || []).map(a => new THREE.AnimationClip(a.name, -1, a.channels.map(c => {
    const s = a.samplers[c.sampler], t = accessor(s.input).array, v = accessor(s.output).array, node = nodes[c.target.node];
    const K = c.target.path === 'rotation' ? THREE.QuaternionKeyframeTrack : THREE.VectorKeyframeTrack;
    const prop = { rotation: 'quaternion', translation: 'position', scale: 'scale' }[c.target.path];
    return new K(`${node.uuid}.${prop}`, t, v, s.interpolation === 'STEP' ? THREE.InterpolateDiscrete : THREE.InterpolateLinear);
  })));
  const scene = new THREE.Group();
  for (const i of j.scenes[j.scene || 0].nodes) scene.add(nodes[i]);
  return { scene, clips, meshes };
}
