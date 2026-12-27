"""소품 GLB 면 수 줄이기.  blender -b -P decimate_props.py -- in_dir out_dir 최대면수 이름1,이름2,..."""
import bpy, bmesh, sys, os
src, dst, cap, names = sys.argv[sys.argv.index('--') + 1:]
for n in names.split(','):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(src, n + '.glb'))
    for o in [o for o in bpy.context.scene.objects if o.type == 'MESH']:
        bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bm.to_mesh(o.data); bm.free()
        tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
        if tris > int(cap):
            m = o.modifiers.new('d', 'DECIMATE'); m.ratio = int(cap) / tris
    bpy.ops.export_scene.gltf(filepath=os.path.join(dst, n + '.glb'), export_format='GLB', export_apply=True)
