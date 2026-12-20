"""소품 GLB에서 TRELLIS가 그림자를 바닥판으로 만든 부분(맨 아래 얇은 면)을 지운다.

    blender -b -P tools/asset3d/clean_floor.py -- in.glb out.glb [두께비율=0.02]

러그·매트처럼 원래 납작한 물건에는 쓰지 말 것 (물건 전체가 지워짐).
"""
import bpy, bmesh, sys
a = sys.argv[sys.argv.index('--') + 1:]; SRC, DST = a[0], a[1]; T = float(a[2]) if len(a) > 2 else 0.02
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
for o in [o for o in bpy.context.scene.objects if o.type == 'MESH']:
    bm = bmesh.new(); bm.from_mesh(o.data); mw = o.matrix_world
    zs = [(mw @ v.co).z for v in bm.verts]; z0, H = min(zs), max(zs) - min(zs)
    kill = [f for f in bm.faces if all((mw @ v.co).z < z0 + T * H for v in f.verts)]
    bmesh.ops.delete(bm, geom=kill, context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    bm.to_mesh(o.data); bm.free(); print('removed', len(kill), 'faces from', o.name)
bpy.ops.export_scene.gltf(filepath=DST, export_format='GLB')
