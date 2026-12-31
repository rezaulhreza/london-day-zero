"""Headless Blender asset pipeline: clean, rescale, orient, decimate, repaint, export glTF + .blend source.
usage: process_assets.py RAW PROJECT shard nshards [only,names]"""
import bpy,sys,os,math,mathutils,json,re
RAW,PRJ,SH,NS=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]); ONLY=sys.argv[5].split(',') if len(sys.argv)>5 else None
V=mathutils.Vector; OBJ=RAW+'/obj/'; PH=RAW+'/models/'
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
def meshes(): return [o for o in bpy.context.scene.objects if o.type=='MESH']
def load(p):
    bpy.ops.import_scene.gltf(filepath=p)
    for o in meshes():
        m=o.matrix_world.copy(); o.parent=None; o.matrix_world=m
        if o.data.users>1: o.data=o.data.copy()
    for o in list(bpy.context.scene.objects):
        if o.type!='MESH': bpy.data.objects.remove(o)
    for o in meshes():
        o.data.transform(o.matrix_world); o.matrix_world=mathutils.Matrix.Identity(4)
        for md in list(o.modifiers): o.modifiers.remove(md)
        if o.matrix_world.determinant()<0: o.data.flip_normals()
def bounds(os_):
    lo=V((1e9,)*3);hi=V((-1e9,)*3)
    for o in os_:
        for v in o.data.vertices:
            for i in range(3): lo[i]=min(lo[i],v.co[i]);hi[i]=max(hi[i],v.co[i])
    return lo,hi
def ctr(o): l,h=bounds([o]); return (l+h)/2
def drop(f):
    for o in meshes():
        if f(o): bpy.data.objects.remove(o)
def xf(os_,M):
    for o in os_: o.data.transform(M)
def join(os_,name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in os_: o.select_set(True)
    bpy.context.view_layer.objects.active=os_[0]
    if len(os_)>1: bpy.ops.object.join()
    o=bpy.context.view_layer.objects.active; o.name=o.data.name=name; return o
def finish(o,name,tris=None,size=None,axis=1,yaw=0,center='bottom',angle=42,sub='',keepn=False,texmax=1024):
    lo,hi=bounds([o]); 
    if size: xf([o],mathutils.Matrix.Scale(size/(hi[axis]-lo[axis]),4))
    if yaw: xf([o],mathutils.Matrix.Rotation(math.radians(yaw),4,'Z'))
    lo,hi=bounds([o]); c=(lo+hi)/2; 
    if center=='bottom': c.z=lo.z
    elif center=='keep': c=V((0,0,0))
    xf([o],mathutils.Matrix.Translation(-c)); n=sum(len(p.vertices)-2 for p in o.data.polygons); bpy.context.view_layer.objects.active=o
    if tris and n>tris*1.15:
        import bmesh; b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b,verts=b.verts,dist=(hi-lo).length*2e-5); b.to_mesh(o.data); b.free(); keepn=False
        m=o.modifiers.new('d','DECIMATE'); m.ratio=tris/n; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.object.modifier_apply(modifier='d')
    if not keepn:
        if o.data.has_custom_normals:
            with bpy.context.temp_override(object=o,active_object=o,selected_objects=[o]): bpy.ops.mesh.customdata_custom_splitnormals_clear()
        o.data.shade_smooth(); o.data.set_sharp_from_angle(angle=math.radians(angle))
    for i in bpy.data.images:
        if max(i.size)>texmax: i.scale(*(int(x*texmax/max(i.size)) for x in i.size))
    d=f'{PRJ}/assets/models/{sub or name}'; os.makedirs(d,exist_ok=True)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'{d}/{name}.gltf',export_format='GLTF_SEPARATE',use_selection=True,export_animations=False,export_yup=True,export_apply=True,export_image_format='AUTO')
    lo,hi=bounds([o]); print(f"OK {name} tris {sum(len(p.vertices)-2 for p in o.data.polygons)} dim {[round(x,2) for x in hi-lo]} mats {[m.name for m in o.data.materials if m][:9]}",flush=True)
def blend(n): bpy.ops.wm.save_as_mainfile(filepath=f'{PRJ}/blender/{n}.blend',compress=True)
def mat(name,col,rough=.5,metal=0,emit=None,alpha=1):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    if emit: b.inputs['Emission Color'].default_value=(*emit,1); b.inputs['Emission Strength'].default_value=1
    if alpha<1: b.inputs['Alpha'].default_value=alpha; m.surface_render_method='BLENDED'
    return m
def recol(pat,col=None,rough=None,metal=None):
    for m in bpy.data.materials:
        if re.search(pat,m.name,re.I) and m.use_nodes:
            for b in m.node_tree.nodes:
                if b.type=='BSDF_PRINCIPLED':
                    if col is not None:
                        for l in list(b.inputs['Base Color'].links): m.node_tree.links.remove(l)
                        b.inputs['Base Color'].default_value=(*col,1)
                    if rough is not None:
                        for l in list(b.inputs['Roughness'].links): m.node_tree.links.remove(l)
                        b.inputs['Roughness'].default_value=rough
                    if metal is not None: b.inputs['Metallic'].default_value=metal
def simple(src,tris=None,size=None,axis=1,yaw=0,flt=None,**k):
    def f(n):
        load(src)
        if flt: drop(flt)
        o=join(meshes(),n); finish(o,n,tris,size,axis,yaw,**k); blend(n)
    return f
def split(src,tris,size=None,minz=0,scale=None,maxn=9,**k):
    def f(n):
        load(src)
        if scale: xf(meshes(),mathutils.Matrix.Scale(scale,4))
        for i,o in enumerate(sorted(meshes(),key=lambda o:o.name)[:maxn]): finish(o,f'{n}_{i}',tris,sub=n,**k)
        blend(n)
    return f
def cars(n):
    load(OBJ+'cars.glb'); bodies={}
    for o in meshes():
        m=re.match(r'(\w+) [Bb]ody',o.name)
        if m: bodies.setdefault(m[1].lower(),[]).append(o)
    cen={k:sum((ctr(o) for o in v),V((0,0,0)))/len(v) for k,v in bodies.items()}
    for o in meshes():
        if o.name.startswith('Wheel'): c=ctr(o); bodies[min(cen,key=lambda k:(cen[k]-c).xy.length)].append(o)
        elif o.name.startswith('Cylinder'): bpy.data.objects.remove(o)
    for k,v in bodies.items():
        a=math.atan2(cen[k].y,cen[k].x); xf(v,mathutils.Matrix.Rotation(-a+math.pi/2,4,'Z')); o=join(v,'car_'+k); finish(o,'car_'+k,8000,sub='cars')
    blend(n)
def cab(n):
    """London black cab: sedan body reshaped to the upright taxi silhouette, with an illuminated roof sign."""
    load(OBJ+'cars.glb'); c=None; bs=[o for o in meshes() if o.name.lower().startswith('wagon')]; c=sum((ctr(o) for o in bs),V((0,0,0)))/len(bs)
    bc=[ctr(o) for o in meshes() if re.search('body_body',o.name.lower())]
    drop(lambda o:min((ctr(o)-q).xy.length for q in bc)<(ctr(o)-c).xy.length-.4 or o.name.startswith('Cylinder')); a=math.atan2(c.y,c.x); xf(meshes(),mathutils.Matrix.Rotation(-a+math.pi/2,4,'Z')); o=join(meshes(),n); lo,hi=bounds([o]); L=hi.y-lo.y; H=hi.z-lo.z; mid=(lo.y+hi.y)/2; cx=(lo.x+hi.x)/2
    for v in o.data.vertices:
        t=(v.co.z-lo.z)/H; 
        # taller glasshouse and higher waist, shorter bonnet
        if t>.42: v.co.z+=H*((t-.42)*.52)
        v.co.y=mid+(v.co.y-mid)*.94
        if t>.5: v.co.x=cx+(v.co.x-cx)*(1+.09*(t-.5)*2)
    lo2,hi2=bounds([o]); bpy.ops.mesh.primitive_cube_add(size=1); s=bpy.context.active_object; s.scale=(.42,.16,.13); bpy.ops.object.transform_apply(); bm=s.modifiers.new('b','BEVEL');bm.width=.045;bm.segments=3;bpy.ops.object.modifier_apply(modifier='b'); xf([s],mathutils.Matrix.Translation((cx,mid-L*.02,hi2.z+.03))); s.data.materials.append(mat('taxi_sign',(1,.55,.1),.4,0,(1,.45,.08)))
    if not s.data.uv_layers: s.data.uv_layers.new()
    recol('body',(.006,.006,.008),.18,.2); o=join([o,s],n); finish(o,n,11000); blend(n)
def ambulance(n):
    load(OBJ+'amb_de.glb'); import numpy as np; from PIL import Image,ImageDraw,ImageFont
    font=ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf',46); G=(0,110,60);Y=(225,222,30); 
    def paint(img,fn):
        w,h=img.size; a=np.array(img.pixels[:],'f4').reshape(h,w,4)[::-1]; im=Image.fromarray((np.clip(a,0,1)*255).astype('u1')); s=w/1024; im2=im.resize((1024,1024)); fn(im2,ImageDraw.Draw(im2)); im2=im2.resize((w,h)); img.pixels[:]=(np.asarray(im2).astype('f4')/255)[::-1].reshape(-1); img.update(); img.pack()
    def check(d,x0,y0,x1,y1,s=54):
        for i,x in enumerate(range(int(x0),int(x1),s)):
            for j,y in enumerate((y0,(y0+y1)/2)): d.rectangle([x,y,min(x+s,x1),y+(y1-y0)/2],fill=(G if (i+j)%2 else Y)+(255,))
    def txt(im,x,y,t,f=font,c=G):
        b=f.getbbox(t); L=Image.new('RGBA',(b[2]+4,b[3]+6),(255,255,255,0)); ImageDraw.Draw(L).text((0,0),t,font=f,fill=c+(255,)); L=L.transpose(Image.FLIP_TOP_BOTTOM); im.paste(L,(int(x),int(y)),L)
    def body(im,d):
        for x0 in (10,471):
            d.rectangle([x0+8,700,x0+440,872],fill=(238,240,240,255)); check(d,x0,664,x0+448,742); check(d,x0,872,x0+448,905,54); txt(im,x0+90,770,'AMBULANCE')
        d.rectangle([90,430+0,360,520],fill=(238,240,240,255)) if False else None
        d.rectangle([110,436,350,540],fill=(238,240,240,255)); check(d,14,62,316,108,50); check(d,512,62,816,108,50); check(d,14,250,316,284,50); check(d,512,250,816,284,50)
    def front(im,d):
        d.rectangle([0,90,168,180],fill=(238,240,240,255)); d.rectangle([600,90,760,180],fill=(238,240,240,255)); check(d,0,122,764,176,50); d.rectangle([480,770,840,850],fill=(238,240,240,255)); d.rectangle([265,232,430,288],fill=(238,240,240,255))
    for i in bpy.data.images:
        if i.name.startswith('Image_12'): paint(i,body)
        if i.name.startswith('Image_3'): paint(i,front)
    o=join(meshes(),n); finish(o,n,26000,5.9,0,90); blend(n)
def bus(n):
    load(OBJ+'bus_rt.glb'); o=join(meshes(),n); finish(o,n,42000,8.3,1,180,angle=35); blend(n)
def tube(src,t):
    def f(n): load(OBJ+src+'.glb'); o=join(meshes(),n); finish(o,n,t,16.4,1,angle=35); blend(n)
    return f
def police(n):
    load(OBJ+'pol_focus.glb'); o=join(meshes(),n); finish(o,n,34000,4.4,0,-90,angle=35); blend(n)
def burnt(n):
    load(OBJ+'burnt.glb')
    for i,o in enumerate(meshes()): finish(o,f'burnt_{i}',None,4.5,1,sub='burnt')
    blend(n)
def shop(n):
    load(OBJ+'terr_shop.glb'); o=join(meshes(),n); finish(o,n,None,9.6,2,angle=35,keepn=True); blend(n)
def pubbar(n):
    load(OBJ+'pubbar.glb'); o=join(meshes(),n); finish(o,n,9000); blend(n)
def bat(n):
    load(OBJ+'bat_a.glb'); o=join(meshes(),n); finish(o,n,None,.86,2,center='bottom'); blend(n)
J=dict(cars=cars,cab=cab,ambulance=ambulance,bus=bus,police=police,burnt=burnt,terr_shop=shop,pub_bar=pubbar,cricket_bat=bat,
 volvo_police=simple(OBJ+'pol_volvo.glb',18000,4.8,1),tube_s=tube('tube_s',46000),tube_59=tube('tube_59',40000),bigben=simple(OBJ+'bigben.glb',None,96,2,keepn=True),
 tel_box=simple(OBJ+'tel_b.glb',12000,2.5,2),tel_box_a=simple(OBJ+'tel_a.glb',9000,2.5,2),shotgun=simple(OBJ+'sg_c.glb',None,1.08,0,center='mid'),fire_axe=simple(OBJ+'fireaxe_c.glb',5000,.9,0,center='mid'),
 tent_a=simple(OBJ+'tent_a.glb',None,6.0,1,keepn=True),tent_c=simple(OBJ+'tent_c.glb',16000,9,0),hesco=simple(OBJ+'hesco.glb',2600,1.35,2),sandbags=simple(OBJ+'sandbags.glb',None,None),crowd=simple(OBJ+'crowd.glb',1800,2.3,1),barricade=split(OBJ+'barric.glb',None,scale=.0032),
 cones=split(OBJ+'cones.glb',900,maxn=12),trolley=simple(OBJ+'trolley.glb',None,1.0,2),pub_wall=simple(OBJ+'pubward.glb'),hosp_bed=simple(OBJ+'hbed.glb',7000,2.05,1),shop_shelf=simple(OBJ+'shelf.glb'),van=simple(OBJ+'van.glb',None,5.2,1),gates=simple(OBJ+'gates.glb',None,3.7,0),
 lamp_v=simple(OBJ+'lamp_v.glb',5000,4.6,2,flt=lambda o:(bounds([o])[1]-bounds([o])[0]).x>5),chinook=simple(OBJ+'chinook.glb',30000,None),trees=split(OBJ+'trees.glb',4200,scale=.0085),postbox=simple(OBJ+'postbox.glb',3500,1.65,2,texmax=1024))
CAP=dict(cardboard_box_01=1400,plastic_crate_01=2200,flood_lights=14000,concrete_road_barrier_02=2600,vintage_radio_transceiver=9000,electric_stove=6000,metal_trash_can=5000,wheelchair_01=8000,wine_bottles_01=5000,portable_generator=8000,mounted_fluorescent_lights=1500,exterior_aircon_unit=4000,vintage_suitcase=5000,shrub_02=14000,street_lamp_01=6000,metal_jerrycan=3500,vintage_flashlight=5000,CoffeeTable_01=3000,GothicBed_01=9000,bar_chair_round_01=3500,covered_car=9000,service_pistol=12000,CashRegister_01=5000,boombox=5000,nettle_plant=2600,shrub_04=3500,shrub_03=3500,weed_plant_02=1500,plastic_bottle_gallon=1500,wine_barrel_01=3500,street_rat=3500,round_wooden_table_01=3000,vintage_microwave=4000,wooden_bookshelf_worn=5000,old_military_crate=3500,modular_street_seating=6000)
SPL={'weed_plant_02','nettle_plant','fern_02','shrub_02','shrub_03','shrub_04','metal_trash_can','modular_fire_escape','vintage_suitcase','old_military_crate','wooden_crate_01','modular_street_seating','exterior_aircon_unit','flood_lights','wine_bottles_01','russian_food_cans_01','long_life_food','medical_box','metal_toolbox'}
for d in sorted(os.listdir(PH)):
    p=f'{PH}{d}/{d}.gltf'; J[d]=split(p,CAP.get(d),keepn=d not in CAP) if d in SPL else simple(p,CAP.get(d),keepn=d not in CAP)
J.update(l85=simple(OBJ+'l85.glb',9000,.785,2,center='mid'),m67=simple(OBJ+'m67.glb',2200,.095,2),rpg=simple(OBJ+'rpg.glb',9000,None,center='mid'),molotov=simple(OBJ+'molotov.glb',2500,.30,2),c4=simple(OBJ+'c4.glb',3000,.26,1),gas_bottle=split(OBJ+'gasb.glb',2500,scale=5.6))
J['steel_frame_shelves_01']=simple(PH+'steel_frame_shelves_01/steel_frame_shelves_01.gltf',None,2.14,2,keepn=True)
for i,(n,f) in enumerate(J.items()):
    if (ONLY and n not in ONLY) or (not ONLY and i%NS!=SH): continue
    reset()
    try: f(n)
    except Exception as e:
        import traceback; print('FAIL',n,repr(e)[:200],traceback.format_exc().splitlines()[-3][:160],flush=True)
