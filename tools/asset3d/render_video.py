"""뼈대 넣은 강아지 GLB의 동작들을 이어 붙여 mp4로 찍는다 (보여 주기·확인용).

    blender -b -P tools/asset3d/render_video.py -- rigged.glb out.mp4 [Idle,Walk,Sit,...]
"""
import bpy, sys, math

argv = sys.argv[sys.argv.index('--') + 1:]
SRC, OUT = argv[0], argv[1]
NAMES = argv[2].split(',') if len(argv) > 2 else ['Idle', 'Wiggle', 'Walk', 'Gallop', 'Sit', 'Eating', 'Sniff', 'Lie', 'Sleep']
SEC = 2.2   # 동작 하나당 초

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
arm = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
sc = bpy.context.scene; fps = 30; sc.render.fps = fps
for tr in list(arm.animation_data.nla_tracks): arm.animation_data.nla_tracks.remove(tr)

# 동작을 NLA 스트립으로 차례로 이어 붙임 (반복 동작은 SEC초만큼 반복)
track = arm.animation_data.nla_tracks.new(); f = 1
for n in NAMES:
    act = bpy.data.actions.get(n)
    if not act: continue
    st = track.strips.new(n, int(f), act)
    ln = act.frame_range[1] - act.frame_range[0]
    st.repeat = max(1.0, SEC * fps / ln) if n not in ('Gallop_Jump', 'Jump_ToIdle', 'Attack') else 1.0
    st.blend_in = st.blend_out = 0
    f = st.frame_end + 1
sc.frame_start, sc.frame_end = 1, int(f - 1)

# 바닥, 조명, 카메라
bpy.ops.mesh.primitive_circle_add(vertices=64, radius=0.6, fill_type='NGON', location=(0, 0, 0))
floor = bpy.context.object; m = bpy.data.materials.new('floor'); m.diffuse_color = (0.93, 0.88, 0.82, 1); floor.data.materials.append(m)
sc.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE'
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.97, 0.93, 0.88, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.0
sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); sun.data.energy = 3.0; sun.rotation_euler = (math.radians(50), 0, math.radians(30)); sc.collection.objects.link(sun)
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 50
tgt = bpy.data.objects.new('tgt', None); tgt.location = (0, 0, 0.2); sc.collection.objects.link(tgt)
rig = bpy.data.objects.new('rig', None); sc.collection.objects.link(rig); cam.parent = rig
cam.location = (0, -1.55, 0.55); c = cam.constraints.new('TRACK_TO'); c.target = tgt
rig.rotation_euler = (0, 0, math.radians(-55)); rig.keyframe_insert('rotation_euler', frame=1)
rig.rotation_euler = (0, 0, math.radians(-55 + 110)); rig.keyframe_insert('rotation_euler', frame=sc.frame_end)

sc.render.resolution_x = sc.render.resolution_y = 720
# 프레임을 PNG로 찍고 ffmpeg로 mp4 (Blender 버전마다 영상 출력 설정이 달라서)
import os, subprocess, tempfile
tmp = tempfile.mkdtemp(); sc.render.image_settings.file_format = 'PNG'
sc.render.filepath = os.path.join(tmp, 'f_')
bpy.ops.render.render(animation=True)
subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-framerate', str(fps), '-i', os.path.join(tmp, 'f_%04d.png'),
                '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '20', OUT], check=True)
print('VIDEO', OUT, sc.frame_end, 'frames')
