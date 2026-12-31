"""Normalise weapon models for first person use.  usage: weapons.py <project>
Convention (Godot): muzzle/edge -Z, up +Y, origin at the centre of the right-hand grip; melee shafts run along +Y."""
import bpy, sys, os, math
from mathutils import Matrix, Vector
P = sys.argv[1]; os.chdir(P); OUT = "assets/weapons"; os.makedirs(OUT, exist_ok=True); os.makedirs("blender/weapons", exist_ok=True)
C = Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))      # godot -> blender
def T(x,y,z): return Matrix.Translation((x,y,z))
R = lambda ax, d: Matrix.Rotation(math.radians(d), 4, ax)
def load(w):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f"assets/models/{w}/{w}.gltf"); return meshes()
def meshes(): return [o for o in bpy.data.objects if o.type == 'MESH']
def bake(M):
    for o in meshes():
        mw = o.matrix_world.copy(); o.parent = None; o.data.transform(C @ M @ C.inverted() @ mw); o.matrix_world = Matrix()
    for o in list(bpy.data.objects):
        if o.type != 'MESH': bpy.data.objects.remove(o)
def split(fn):
    """delete or regroup loose islands; fn(lo,hi godot) -> group name or None"""
    o = meshes()[0]; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.mesh.separate(type='LOOSE'); g = {}
    for q in meshes():
        c = [C.inverted() @ (q.matrix_world @ Vector(v)) for v in q.bound_box]; lo = [min(p[i] for p in c) for i in range(3)]; hi = [max(p[i] for p in c) for i in range(3)]
        k = fn(lo, hi)
        if k is None: bpy.data.objects.remove(q)
        else: g.setdefault(k, []).append(q)
    join(g)
def join(g):
    for k, L in g.items():
        bpy.ops.object.select_all(action='DESELECT'); [q.select_set(True) for q in L]; bpy.context.view_layer.objects.active = L[0]
        if len(L) > 1: bpy.ops.object.join()
        L[0].name = k; L[0].data.name = k
def bymat(m):
    o = meshes()[0]; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.mesh.separate(type='MATERIAL'); g = {}
    for q in meshes(): g.setdefault(m.get(q.data.materials[0].name, "body"), []).append(q)
    join(g)
def out(n):
    os.makedirs(f"{OUT}/{n}", exist_ok=True); bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(f"blender/weapons/{n}.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{n}/{n}.gltf", export_format='GLTF_SEPARATE', export_image_format='AUTO', export_tangents=False)
def pivot(name, x, y, z):
    o = bpy.data.objects[name]; p = C @ Vector((x, y, z)); o.data.transform(Matrix.Translation(-p)); o.location = p

load("service_pistol"); split(lambda lo, hi: None if hi[1] > .14 or (hi[1]-lo[1] < .035 and hi[0]-lo[0] < .02 and hi[1] < .035 and lo[0] > .0) else ("mag" if hi[0] < -.085 else "body"))
bake(R('Y', 90) @ T(.047, -.045, 0))                                             # +X muzzle -> -Z
m = bpy.data.objects["mag"]; bpy.context.view_layer.update()                    # seat the magazine in the grip
cs = [C.inverted() @ Vector(v) for v in m.bound_box]; cx = sum((c for c in cs), Vector()) / 8; m.data.transform(C @ T(0, -.002 - cx.y, .012 - cx.z) @ C.inverted()); out("pistol")
load("shotgun"); bymat({"barrel_low": "barrels", "forearm_low": "barrels"}); bake(R('Y', 90) @ T(.20, -.042, 0)); pivot("barrels", 0, .010, -.145); out("shotgun")
load("l85"); bymat({"poly1": "mag", "poly2": "mag", "casing": "mag", "bullet": "mag", "primer": "mag"}); bake(T(0, 0, 0) @ R('X', 90) @ T(0, -.05, -.062)); out("l85")
load("rpg"); bymat({"rocket": "rocket"}); bpy.data.objects["rocket"].data.transform(C @ T(-.082, -.158, -.44) @ C.inverted()); bake(T(.027, .125, .40)); out("rpg")
load("m67"); split(lambda lo, hi: None if hi[0] > .0 else "body"); bake(T(.034, -.034, -.012)); out("m67")
load("molotov"); bake(T(0, -.09, 0)); out("molotov")
load("fire_axe"); bake(R('Y', 180) @ Matrix(((0,0,-1,0),(-1,0,0,0),(0,1,0,0),(0,0,0,1))).inverted().to_4x4() @ T(0,0,0) if False else Matrix(((0,1,0,0),(-1,0,0,0),(0,0,-1,0),(0,0,0,1))) @ T(-.16, .01, .045)); out("fire_axe")
load("cricket_bat"); bake(R('X', 180) @ T(0, -.655, 0)); out("cricket_bat")
load("crowbar_01"); bake(R('Y', 180) @ T(0, -.10, 0)); out("crowbar")

# ---- built models -------------------------------------------------------------------
def mat(n, tex, tint=(1,1,1,1), metal=1.0, rough=None):
    m = bpy.data.materials.new(n); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]; b.inputs["Metallic"].default_value = metal
    if tex:
        d = nt.nodes.new("ShaderNodeTexImage"); d.image = bpy.data.images.load(os.path.abspath(f"assets/tex/{tex}_d.jpg")); nt.links.new(d.outputs[0], b.inputs["Base Color"])
        n_ = nt.nodes.new("ShaderNodeTexImage"); n_.image = bpy.data.images.load(os.path.abspath(f"assets/tex/{tex}_n.jpg")); n_.image.colorspace_settings.name = "Non-Color"; nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(n_.outputs[0], nm.inputs[1]); nt.links.new(nm.outputs[0], b.inputs["Normal"])
        if rough is None:
            r = nt.nodes.new("ShaderNodeTexImage"); r.image = bpy.data.images.load(os.path.abspath(f"assets/tex/{tex}_r.jpg")); r.image.colorspace_settings.name = "Non-Color"; s = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(r.outputs[0], s.inputs[0]); nt.links.new(s.outputs[1], b.inputs["Roughness"])
    else: b.inputs["Base Color"].default_value = tint
    if rough is not None: b.inputs["Roughness"].default_value = rough
    return m
def lathe(name, prof, m, seg=32, axis='Y', uv=(1., 1.), knurl=()):
    """prof: [(radius, height)], hard edge where a point is repeated"""
    vs, fs, uvs = [], [], []; L = 0; acc = [0]
    for a, b in zip(prof, prof[1:]): L += math.hypot(b[0]-a[0], b[1]-a[1]); acc.append(L)
    for (r, h) in prof:
        for s in range(seg + 1): a = s / seg * math.tau; vs.append((r*math.cos(a), h, r*math.sin(a)))
    W = seg + 1
    for i in range(len(prof) - 1):
        if prof[i] == prof[i+1]: continue
        for s in range(seg): f = (i*W+s, (i+1)*W+s, (i+1)*W+s+1, i*W+s+1); fs.append(f); uvs += [((s + (k in (2, 3))) / seg * uv[0], acc[i + (k in (1, 2))] * uv[1]) for k in range(4)]
    me = bpy.data.meshes.new(name); M = C @ (R('X', -90) if axis == 'Z' else Matrix()); me.from_pydata([M @ Vector(v) for v in vs], [], fs); u = me.uv_layers.new()
    for i, c in enumerate(uvs): u.data[i].uv = c
    for p in me.polygons: p.use_smooth = True
    me.materials.append(m); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); return o
bpy.ops.wm.read_factory_settings(use_empty=True)
rm = mat("pipe", "rusty_metal_02"); r = .0168; pf = [(r-.004, -.12), (r-.004, -.12), (r, -.119), (r, -.119)]
for i in range(9): pf += [(r-.0012, -.117+i*.0035), (r, -.11525+i*.0035)]
pf += [(r, -.08), (r, .555)]; [pf.extend([(r-.0012, .557+i*.0035), (r, .55875+i*.0035)]) for i in range(5)]
pf += [(.0225, .575), (.0225, .575), (.0245, .579), (.0245, .606), (.0245, .606), (.0225, .610), (.0225, .610), (r-.004, .610), (r-.004, .610), (r-.004, .59), (0, .59)]
a = lathe("body", pf, rm, uv=(1, 3)); a2 = lathe("cap", [(0, -.118), (r-.004, -.118)], rm); join({"body": [a, a2]}); out("pipe")
bpy.ops.wm.read_factory_settings(use_empty=True)
al = mat("torch_body", None, (.018, .019, .021, 1), .85, .38); rb = mat("torch_grip", None, (.03, .03, .032, 1), .7, .55); gl = mat("torch_glass", None, (.9, .92, .95, 1), 0, .08); rf = mat("torch_reflector", None, (.8, .8, .78, 1), 1, .12)
b = [(0, -.115), (.015, -.115), (.0165, -.113), (.0165, -.113), (.0165, -.095), (.0155, -.094), (.0155, -.094)]; b1 = lathe("t1", b, al)
kn = [(.0155, -.094)]
for i in range(34): kn += [(.0163, -.092+i*.004), (.0163, -.0905+i*.004), (.0155, -.0895+i*.004)]
b2 = lathe("t2", kn, rb); z = kn[-1][1]
b3 = lathe("t3", [(.0155, z), (.0155, z+.018), (.0175, z+.022), (.0175, z+.03), (.026, z+.052), (.0275, z+.056), (.0275, z+.056), (.0275, z+.082), (.0262, z+.085), (.0262, z+.085), (.0235, z+.085), (.0235, z+.085), (.0235, z+.080)], al)
b4 = lathe("t4", [(.0235, z+.080), (.019, z+.066), (.010, z+.052), (.004, z+.048)], rf); sw = lathe("t5", [(.0, .0205), (.0045, .0205), (.005, .019), (.005, .015)], rb, 16); sw.data.transform(C @ T(0, 0, -z-.012) @ C.inverted())
for q in (b1, b2, b3, b4): q.data.transform(C @ R('X', 0) @ C.inverted())
join({"body": [b1, b2, b3, b4, sw]}); lathe("lens", [(0, z+.081), (.0235, z+.081)], gl)
for q in meshes():
    if q.name == "lens": q.data.transform(C @ R('X', -90) @ C.inverted())
    else: q.data.transform(C @ R('X', -90) @ C.inverted()) if q.name == "body" else None
out("torch"); print("weapons ok")
