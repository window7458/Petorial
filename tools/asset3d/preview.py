"""뼈대 넣은 GLB의 동작들을 옆모습으로 찍어 한 장으로 붙인다 (확인용).

    blender -b -P tools/asset3d/preview.py -- rigged.glb out.png [동작이름,동작이름,...]
"""
import bpy, sys, os, math
from mathutils import Vector

argv = sys.argv[sys.argv.index('--') + 1:]
SRC, OUT = argv[0], argv[1]
NAMES = argv[2].split(',') if len(argv) > 2 else ['Idle', 'Walk', 'Gallop', 'Sit', 'Lie', 'Sleep', 'Eating', 'Wiggle']

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
arm = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
sc = bpy.context.scene
sc.render.engine = 'BLENDER_WORKBENCH'
sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = 'TEXTURE'
sc.render.resolution_x = sc.render.resolution_y = 360
sc.render.film_transparent = False
w = bpy.data.worlds.new('w'); sc.world = w
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = 0.8
cam.location = (1.6, -0.9, 0.35); cam.rotation_euler = (math.radians(84), 0, math.radians(60))
tmp = os.path.splitext(OUT)[0] + '_tmp'
os.makedirs(tmp, exist_ok=True)
shots = []
for n in NAMES:
    act = bpy.data.actions.get(n)
    if not act: continue
    arm.animation_data_create(); arm.animation_data.action = act
    for tr in arm.animation_data.nla_tracks: tr.mute = True
    f0, f1 = act.frame_range
    sc.frame_set(int(f0 + (f1 - f0) * 0.3))
    p = f'{tmp}/{n}.png'; sc.render.filepath = p; bpy.ops.render.render(write_still=True); shots.append((n, p))
# 붙이기 (Blender 내장 이미지 API)
W = 360; cols = 4; rows = math.ceil(len(shots) / cols)
big = bpy.data.images.new('grid', W * cols, W * rows)
px = [1.0] * (W * cols * W * rows * 4)
for i, (n, p) in enumerate(shots):
    im = bpy.data.images.load(p); src = list(im.pixels)
    cx, cy = (i % cols) * W, (rows - 1 - i // cols) * W
    for y in range(W):
        o = ((cy + y) * W * cols + cx) * 4
        px[o:o + W * 4] = src[y * W * 4:(y + 1) * W * 4]
big.pixels = px; big.filepath_raw = OUT; big.file_format = 'PNG'; big.save()
print('PREVIEW', OUT, [n for n, _ in shots])
