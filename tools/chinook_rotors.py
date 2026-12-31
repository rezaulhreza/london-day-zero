"""Splits the two rotors off the helicopter model, so that the game can spin them, and turns the body to face -Z.
usage: chinook_rotors.py  (run after process_assets.py chinook)"""
import bpy,bmesh,math
from mathutils import Vector,Matrix
P='assets/models/chinook/chinook.gltf'
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=P)
o=[o for o in bpy.data.objects if o.type=='MESH'][0]
H={'rotor_a':Vector((5.2,2.5,5.6)),'rotor_b':Vector((-5.2,-2.95,4.1))}
bm=bmesh.new(); bm.from_mesh(o.data); w=bmesh.new(); w.from_mesh(o.data)
# islands by welded position
key=lambda c:(round(c.x,3),round(c.y,3),round(c.z,3))
par={}
def find(a):
    while par[a]!=a: par[a]=par[par[a]]; a=par[a]
    return a
for v in bm.verts: par.setdefault(key(v.co),key(v.co))
for f in bm.faces:
    k=[key(v.co) for v in f.verts]
    for q in k[1:]: par[find(q)]=find(k[0])
I={}
for v in bm.verts: I.setdefault(find(key(v.co)),[]).append(v.co.copy())
pick={}; tips={'rotor_a':[],'rotor_b':[]}
for r,c in I.items():
    mn=Vector([min(p[i] for p in c) for i in range(3)]); mx=Vector([max(p[i] for p in c) for i in range(3)]); d=mx-mn
    for n,h in H.items():
        near=min((Vector((p.x,p.y))-Vector((h.x,h.y))).length for p in c); far=max(c,key=lambda p:(Vector((p.x,p.y))-Vector((h.x,h.y))).length)
        blade=max(d.x,d.y)>4.5 and near<1.6 and mx.z>h.z-1.6 and d.z<1.5 and (far-h).length>6.5
        hub=((mn+mx)/2-h).length<.6 and max(d.x,d.y)<1.6
        if blade or hub:
            pick[r]=n
            if blade: tips[n].append(far)
print({n:len(t) for n,t in tips.items()},len(pick))
bm.free(); w.free()
yaw=math.atan2(5.45,10.4); turn=Matrix.Rotation(-math.pi/2-yaw,4,'Z')
src=o.data; new={}
for n in H:
    m=o.copy(); m.data=src.copy(); m.name=n; bpy.context.collection.objects.link(m); new[n]=m
def keep(ob,f):
    b=bmesh.new(); b.from_mesh(ob.data); bmesh.ops.delete(b,geom=[x for x in b.faces if not f(find(key(x.verts[0].co)))],context='FACES'); b.to_mesh(ob.data); b.free()
for n,m in new.items(): keep(m,lambda r,n=n: pick.get(r)==n)
keep(o,lambda r: r not in pick)
for n,m in new.items():
    t=tips[n][:3]; nrm=(t[1]-t[0]).cross(t[2]-t[0]).normalized() if len(t)>2 else Vector((0,0,1))
    if nrm.z<0: nrm=-nrm
    q=Vector((0,0,1)).rotation_difference(nrm).to_matrix().to_4x4(); B=Matrix.Translation(H[n])@q
    m.data.transform(B.inverted()); m.matrix_world=turn@B; print(n,'axis',tuple(round(x,2) for x in nrm),'faces',len(m.data.polygons))
o.data.transform(turn); o.name='body'
c=[Vector(b) for b in o.bound_box]; print('body',[round(min(p[i] for p in c),1) for i in range(3)],[round(max(p[i] for p in c),1) for i in range(3)])
for ob in list(new.values())+[o]:
    b=[s for s in ob.material_slots]
    bpy.context.view_layer.objects.active=ob; bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.ops.object.material_slot_remove_unused()
bpy.ops.object.select_all(action='SELECT')
bpy.ops.wm.save_as_mainfile(filepath='blender/chinook.blend',compress=True)
bpy.ops.export_scene.gltf(filepath=P,export_format='GLTF_SEPARATE',export_image_format='AUTO',export_apply=True)
