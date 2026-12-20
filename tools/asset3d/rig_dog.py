"""TRELLIS로 만든 강아지 GLB에 네발 뼈대와 동작을 넣어 다시 GLB로 저장한다 (Blender 백그라운드 실행).

    blender -b -P tools/asset3d/rig_dog.py -- in.glb out.glb [--flip] [--height 0.45]

- Mixamo는 사람(두 발) 전용이라 강아지에 못 쓴다. 그래서 메시 모양을 보고 뼈 위치를 스스로 잡는다.
  (다리 4개 = 바닥 근처 꼭짓점을 앞뒤·좌우로 나눈 덩어리, 머리 = 앞쪽 위, 꼬리 = 뒤쪽 위)
- 가중치는 뼈까지 거리로 직접 계산한다 (TRELLIS 메시는 구멍이 있어 Blender 자동 가중치가 자주 실패함).
- 동작 이름은 지우 브랜치 stage.html 의 ANIMS 와 같다:
  Idle Walk Gallop Gallop_Jump Jump_ToIdle Sleep Eating Sniff Wiggle Squat Attack
  Idle_HitReact_Left Idle_HitReact_Right  (+ Sit, Lie)
- 앞뒤가 반대로 잡히면 --flip.
"""
import bpy, bmesh, sys, math
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index('--') + 1:]
SRC, DST = argv[0], argv[1]
FLIP = '--flip' in argv
HEIGHT = float(argv[argv.index('--height') + 1]) if '--height' in argv else 0.45   # 미터 (three.js 단위)
FPS = 30

# ---------- 불러오기 · 정리 ----------
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = FPS
bpy.ops.import_scene.gltf(filepath=SRC)
meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
for o in bpy.context.scene.objects: o.select_set(o.type == 'MESH')
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1: bpy.ops.object.join()
dog = bpy.context.view_layer.objects.active
dog.parent = None
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for o in [o for o in bpy.context.scene.objects if o.type != 'MESH']: bpy.data.objects.remove(o)
dog.name = 'Dog'

# TRELLIS가 그림자를 바닥판으로 같이 만든 경우가 있어서, 맨 아래의 얇은 면(바닥판·발바닥)은 지운다
bm = bmesh.new(); bm.from_mesh(dog.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
zs = [v.co.z for v in bm.verts]; z0, H0 = min(zs), max(zs) - min(zs)
kill = [f for f in bm.faces if all(v.co.z < z0 + 0.02 * H0 for v in f.verts)]
if kill: bmesh.ops.delete(bm, geom=kill, context='FACES')
loose = [v for v in bm.verts if not v.link_faces]
if loose: bmesh.ops.delete(bm, geom=loose, context='VERTS')
bm.to_mesh(dog.data); bm.free()
print('floor faces removed', len(kill))

def verts():
    return [dog.matrix_world @ v.co for v in dog.data.vertices]

V = verts()
mn = Vector((min(v.x for v in V), min(v.y for v in V), min(v.z for v in V)))
mx = Vector((max(v.x for v in V), max(v.y for v in V), max(v.z for v in V)))
# 바닥에 붙이고 높이를 HEIGHT로
s = HEIGHT / (mx.z - mn.z)
c = (mn + mx) / 2
dog.data.transform(Matrix.Scale(s, 4) @ Matrix.Translation((-c.x, -c.y, -mn.z)))
V = verts()

# 몸 길이 방향: X/Y 중 다리(바닥 근처 점)가 더 넓게 퍼진 축
low = [v for v in V if v.z < 0.12 * HEIGHT]
spread = lambda pts, a: (max(getattr(p, a) for p in pts) - min(getattr(p, a) for p in pts))
axis = 'x' if spread(low, 'x') > spread(low, 'y') else 'y'
# 머리 쪽: 위쪽(0.6H 이상) 점이 더 많이 몰린 끝
top = [v for v in V if v.z > 0.6 * HEIGHT]
mid = sum(getattr(v, axis) for v in low) / len(low)
head_sign = 1 if sum(1 for v in top if getattr(v, axis) > mid) > sum(1 for v in top if getattr(v, axis) < mid) else -1
if FLIP: head_sign = -head_sign
# 머리가 -Y(Blender 앞쪽)를 보도록 돌림 → glTF에서는 +Z 앞
cur = Vector((head_sign, 0, 0)) if axis == 'x' else Vector((0, head_sign, 0))
ang = math.atan2(cur.y, cur.x) - math.atan2(-1, 0)
dog.data.transform(Matrix.Rotation(-ang, 4, 'Z'))
V = verts()

# 이제 앞 = -Y, 옆 = X, 위 = Z
low = [v for v in V if v.z < 0.12 * HEIGHT]
cy = sum(v.y for v in low) / len(low); cx = sum(v.x for v in low) / len(low)
def foot(front, left):
    pts = [v for v in low if ((v.y < cy) == front) and ((v.x < cx) == left)]
    if not pts: pts = [v for v in low if (v.y < cy) == front]
    p = sum(pts, Vector()) / len(pts); return Vector((p.x, p.y, 0.0))
FEET = {('F', 'L'): foot(True, True), ('F', 'R'): foot(True, False), ('B', 'L'): foot(False, True), ('B', 'R'): foot(False, False)}
front_y = (FEET['F', 'L'].y + FEET['F', 'R'].y) / 2
back_y = (FEET['B', 'L'].y + FEET['B', 'R'].y) / 2

# 몸통 높이: 다리 사이 공간 위쪽 (몸 중앙 단면의 가장 낮은 점)
bodyslice = [v for v in V if abs(v.y - (front_y + back_y) / 2) < 0.08 * HEIGHT and abs(v.x - cx) < 0.15 * HEIGHT]
belly = min(v.z for v in bodyslice) if bodyslice else 0.35 * HEIGHT
back_top = max(v.z for v in bodyslice) if bodyslice else 0.6 * HEIGHT
spine_z = (belly + back_top) / 2
# 머리: 앞발보다 앞쪽 & 몸통 위
headpts = [v for v in V if v.y < front_y and v.z > back_top * 0.95] or [v for v in V if v.z > 0.7 * HEIGHT]
head_c = sum(headpts, Vector()) / len(headpts)
head_top = max(v.z for v in headpts)
# 꼬리: 뒷발보다 뒤 & 몸통 위
tailpts = [v for v in V if v.y > back_y + 0.02 * HEIGHT and v.z > spine_z]
tail_tip = max(tailpts, key=lambda v: (v.y - back_y) + (v.z - spine_z)) if tailpts else Vector((cx, back_y + 0.1 * HEIGHT, back_top))

# ---------- 뼈대 ----------
arm_data = bpy.data.armatures.new('DogRig'); arm = bpy.data.objects.new('DogRig', arm_data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
eb = arm_data.edit_bones
SIDE = Vector((1, 0, 0))
def bone(name, h, t, parent=None, connect=False):
    b = eb.new(name); b.head = h; b.tail = t
    d = (t - h).normalized(); z = d.cross(SIDE)
    if z.length < 1e-4: z = Vector((0, 0, 1))
    b.align_roll(z.normalized())
    if parent: b.parent = eb[parent]; b.use_connect = connect
    return b
hip = Vector((cx, back_y, spine_z)); chest = Vector((cx, front_y, spine_z)); midp = (hip + chest) / 2
bone('root', Vector((cx, (hip.y + chest.y) / 2, 0)), Vector((cx, (hip.y + chest.y) / 2 - 0.1 * HEIGHT, 0)))
bone('hips', hip, midp, 'root')
bone('chest', midp, chest, 'hips', True)
neck_top = Vector((cx, (chest.y + head_c.y) / 2, (spine_z + head_c.z) / 2 + 0.05 * HEIGHT))
bone('neck', chest, neck_top, 'chest', True)
bone('head', neck_top, Vector((cx, head_c.y - 0.12 * HEIGHT, (head_c.z + head_top) / 2)), 'neck', True)
tail_base = Vector((cx, hip.y + 0.06 * HEIGHT, spine_z + 0.08 * HEIGHT))
tail_mid = (tail_base + tail_tip) / 2 + Vector((0, 0, 0.03 * HEIGHT))
bone('tail1', tail_base, tail_mid, 'hips')
bone('tail2', tail_mid, Vector(tail_tip), 'tail1', True)
for (fb, lr), f in FEET.items():
    top_z = spine_z - 0.05 * HEIGHT
    shoulder = Vector((f.x * 0.85 + cx * 0.15, f.y, top_z))
    knee = Vector((f.x, f.y + (0.02 if fb == 'F' else -0.03) * HEIGHT, (top_z + 0.02 * HEIGHT) / 2))
    par = 'chest' if fb == 'F' else 'hips'
    bone(f'leg_{fb}{lr}_up', shoulder, knee, par)
    bone(f'leg_{fb}{lr}_low', knee, Vector((f.x, f.y, 0.01 * HEIGHT)), f'leg_{fb}{lr}_up', True)
BONES = {b.name: (b.head.copy(), b.tail.copy()) for b in eb}
bpy.ops.object.mode_set(mode='OBJECT')

# ---------- 가중치 (뼈까지 거리) ----------
def seg_dist(p, a, b):
    ab = b - a; t = max(0, min(1, (p - a).dot(ab) / ab.length_squared)); return (a + ab * t - p).length
groups = {n: dog.vertex_groups.new(name=n) for n in BONES if n != 'root'}
leg_top = spine_z - 0.02 * HEIGHT
NECK_DIR = (neck_top - chest).normalized()
for v in dog.data.vertices:
    p = v.co
    # 머리(귀 포함)는 통째로 머리 뼈에 (머리가 찢어지지 않게), 목과의 경계는 부드럽게 섞음
    # 경계면 = 목 뼈에 수직이고 목 끝(neck_top)을 지나는 면. 그 너머(머리 뒤통수·귀 포함)는 머리
    band = 0.08 * HEIGHT
    sd = (p - neck_top).dot(NECK_DIR) / band + 0.5
    wh = min(1, max(0, sd)) if p.y < chest.y else 0.0
    wh = wh * wh * (3 - 2 * wh)
    if wh > 0.995:
        groups['head'].add([v.index], 1.0, 'REPLACE'); continue
    cand = []
    for n, (a, b) in BONES.items():
        if n == 'root': continue
        if n.startswith('leg'):
            if p.z > leg_top: continue
            # 같은 다리 쪽(앞뒤·좌우)만
            fb, lr = n[4], n[5]
            if (p.y < cy) != (fb == 'F') or (p.x < cx) != (lr == 'L'): continue
        if n.startswith('tail') and p.y < hip.y: continue
        if n in ('head', 'neck') and p.y > chest.y + 0.05 * HEIGHT: continue
        cand.append((seg_dist(p, a, b), n))
    if wh > 0.005: cand = [c for c in cand if c[1] != 'head']
    cand.sort(); cand = cand[:2]
    w = [1 / (d + 0.01 * HEIGHT) ** 4 for d, _ in cand]; tot = sum(w)
    for (d, n), wi in zip(cand, w): groups[n].add([v.index], (1 - wh) * wi / tot if wh > 0.005 else wi / tot, 'REPLACE')
    if wh > 0.005: groups['head'].add([v.index], wh, 'REPLACE')
dog.parent = arm
mod = dog.modifiers.new('Armature', 'ARMATURE'); mod.object = arm

# ---------- 동작 ----------
pb = arm.pose.bones
for b in pb: b.rotation_mode = 'XYZ'
LEGS = ['FL', 'FR', 'BL', 'BR']
def pose(t, f):
    """f(t) -> {bone: (rx, ry, rz)} 와 root 위치"""
    for b in pb: b.rotation_euler = (0, 0, 0); b.location = (0, 0, 0)
    r = f(t)
    for n, v in r.items():
        if n == 'root_loc': pb['root'].location = v; continue
        pb[n].rotation_euler = (-v[0], v[1], v[2])   # +x = 앞으로 숙임 (코가 아래로)
def make(name, frames, f, loop=True):
    act = bpy.data.actions.new(name); arm.animation_data_create(); arm.animation_data.action = act
    for i in range(frames + 1):
        t = i / frames
        pose(t, f)
        for b in pb:
            b.keyframe_insert('rotation_euler', frame=i + 1); b.keyframe_insert('location', frame=i + 1)
    act.use_fake_user = True
    tr = arm.animation_data.nla_tracks.new(); tr.name = name
    tr.strips.new(name, 1, act); arm.animation_data.action = None
    return act
S, C, PI = math.sin, math.cos, math.pi
def legs(t, amp, phase, lift=0.0):
    r = {}
    for k in LEGS:
        ph = phase[k]; a = S(2 * PI * (t + ph))
        r[f'leg_{k}_up'] = (amp * a, 0, 0)
        r[f'leg_{k}_low'] = (-lift * max(0, C(2 * PI * (t + ph))), 0, 0)
    return r
WALK = {'FL': 0, 'BR': 0, 'FR': 0.5, 'BL': 0.5}
GAL = {'FL': 0, 'FR': 0.1, 'BL': 0.5, 'BR': 0.6}
H = HEIGHT
make('Idle', 60, lambda t: {'chest': (0.03 * S(2 * PI * t), 0, 0), 'head': (0.05 * S(2 * PI * t), 0, 0.05 * S(2 * PI * t)), 'tail1': (0, 0, 0.35 * S(4 * PI * t)), 'tail2': (0, 0, 0.3 * S(4 * PI * t + 0.6))})
make('Walk', 30, lambda t: {**legs(t, 0.45, WALK, 0.6), 'hips': (0, 0, 0.06 * S(2 * PI * t)), 'head': (0.06 * S(4 * PI * t), 0, 0), 'tail1': (0, 0, 0.4 * S(2 * PI * t)), 'root_loc': (0, 0, 0.015 * H * abs(S(2 * PI * t)))})
make('Gallop', 18, lambda t: {**legs(t, 0.55, GAL, 0.8), 'hips': (0.12 * S(2 * PI * t), 0, 0), 'chest': (-0.12 * S(2 * PI * t), 0, 0), 'tail1': (0.3, 0, 0.2 * S(2 * PI * t)), 'root_loc': (0, 0, 0.06 * H * max(0, S(2 * PI * t)))})
def jump(t):
    up = S(PI * t)
    return {**{f'leg_{k}_up': ((0.6 if k[0] == 'F' else -0.6) * up, 0, 0) for k in LEGS}, 'chest': (-0.2 * up, 0, 0), 'tail1': (0.5 * up, 0, 0), 'root_loc': (0, 0, 0.35 * H * up)}
make('Gallop_Jump', 24, jump, False)
make('Jump_ToIdle', 20, lambda t: {**{f'leg_{k}_up': ((0.3 if k[0] == 'F' else -0.3) * (1 - t), 0, 0) for k in LEGS}, 'root_loc': (0, 0, -0.04 * H * S(PI * t))}, False)
def sleep(t):
    b = 0.02 * S(2 * PI * t)
    return {**{f'leg_{k}_up': ((-1.3 if k[0] == 'F' else 1.2), 0, 0) for k in LEGS}, **{f'leg_{k}_low': ((1.5 if k[0] == 'F' else -1.4), 0, 0) for k in LEGS},
            'head': (0.2, 0, 0), 'neck': (0.2, 0, 0), 'chest': (b, 0, 0), 'tail1': (0, 0, 1.0), 'root_loc': (0, 0, -(spine_z - 0.12 * H) * 0.75)}
make('Sleep', 90, sleep)
make('Lie', 60, lambda t: {**sleep(t), 'head': (-0.1, 0, 0), 'neck': (-0.1, 0, 0)})
make('Sit', 60, lambda t: {'hips': (-0.55, 0, 0), 'chest': (0.2, 0, 0), 'leg_BL_up': (-0.9, 0, 0), 'leg_BR_up': (-0.9, 0, 0), 'leg_BL_low': (1.6, 0, 0), 'leg_BR_low': (1.6, 0, 0),
                          'leg_FL_up': (0.35, 0, 0), 'leg_FR_up': (0.35, 0, 0), 'head': (0.3 + 0.04 * S(2 * PI * t), 0, 0), 'tail1': (0, 0, 0.3 * S(4 * PI * t)), 'root_loc': (0, 0, -0.18 * H)})
make('Eating', 30, lambda t: {'neck': (0.45, 0, 0), 'head': (0.3 + 0.1 * S(4 * PI * t), 0, 0), 'chest': (0.15, 0, 0), 'leg_FL_up': (-0.15, 0, 0), 'leg_FR_up': (-0.15, 0, 0), 'tail1': (0, 0, 0.4 * S(2 * PI * t))})
make('Sniff', 40, lambda t: {'neck': (0.35, 0, 0.2 * S(2 * PI * t)), 'head': (0.25 + 0.06 * S(8 * PI * t), 0, 0), 'chest': (0.08, 0, 0), 'tail1': (0, 0, 0.2 * S(2 * PI * t))})
make('Wiggle', 20, lambda t: {'hips': (0, 0, 0.25 * S(2 * PI * t)), 'chest': (0, 0, -0.2 * S(2 * PI * t)), 'tail1': (0, 0, 0.8 * S(4 * PI * t)), 'tail2': (0, 0, 0.6 * S(4 * PI * t + 0.5)), 'head': (0, 0, 0.15 * S(2 * PI * t))})
make('Squat', 40, lambda t: {'hips': (-0.3, 0, 0), 'chest': (0.15, 0, 0), 'leg_BL_up': (-0.6, 0, 0), 'leg_BR_up': (-0.6, 0, 0), 'leg_BL_low': (1.0, 0, 0), 'leg_BR_low': (1.0, 0, 0), 'leg_FL_up': (0.2, 0, 0), 'leg_FR_up': (0.2, 0, 0), 'tail1': (0.6, 0, 0), 'root_loc': (0, 0, -0.1 * H)})
make('Attack', 20, lambda t: {'chest': (0.25 * S(PI * t), 0, 0), 'neck': (-0.3 * S(PI * t), 0, 0), 'head': (-0.2 * S(2 * PI * t), 0, 0), 'leg_FL_up': (-0.5 * S(PI * t), 0, 0), 'leg_FR_up': (-0.5 * S(PI * t), 0, 0), 'tail1': (0, 0, 0.6 * S(4 * PI * t))}, False)
for side, sg in (('Left', 1), ('Right', -1)):
    make(f'Idle_HitReact_{side}', 20, lambda t, sg=sg: {'chest': (0, 0, sg * 0.35 * S(PI * t)), 'head': (0, 0, sg * 0.4 * S(PI * t)), 'hips': (0, 0, -sg * 0.15 * S(PI * t))}, False)

# ---------- 저장 ----------
for b in pb: b.rotation_euler = (0, 0, 0); b.location = (0, 0, 0)
bpy.ops.object.select_all(action='DESELECT'); arm.select_set(True); dog.select_set(True)
bpy.ops.export_scene.gltf(filepath=DST, export_format='GLB', use_selection=True, export_animations=True,
                          export_animation_mode='NLA_TRACKS', export_skins=True, export_apply=False)
print('RIGGED', DST, 'axis', axis, 'flip', FLIP, 'feet', {k: tuple(round(x, 3) for x in v) for k, v in FEET.items()})
