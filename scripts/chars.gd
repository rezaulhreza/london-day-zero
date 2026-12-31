class_name Chars
## Character factory: loads rigged meshes, applies shaders, shares one animation library.
static var lib: AnimationLibrary
static var info := {}
static var scenes := {}
static var mats := {}
static var noise: Texture2D
const INFECTED := ["inf_m1", "inf_m2", "inf_m3", "inf_m4", "inf_m5", "inf_f1", "inf_f2", "inf_f3", "inf_f4"]

static func setup() -> void:
	if lib: return
	noise = load("res://assets/ui/noise.png")
	info = JSON.parse_string(FileAccess.get_file_as_string("res://assets/chars/anims.json"))
	var a: Node = load("res://assets/chars/anims.glb").instantiate()
	var ap: AnimationPlayer = a.find_children("*", "AnimationPlayer")[0]
	lib = AnimationLibrary.new()
	for n in ap.get_animation_list():
		var an: Animation = ap.get_animation(n)
		var k := String(n)
		if not info.has(k): k += "_loop"; info[String(n)] = info[k]
		an.loop_mode = Animation.LOOP_LINEAR if info[k].loop else Animation.LOOP_NONE
		lib.add_animation(n, an)
	a.free()
	# the source clips for talking and folded arms stand with the feet far apart, and the scared clip holds the arms out sideways
	for n in ["h_talk", "h_fold"]: _relaxed_legs(lib.get_animation(n), lib.get_animation("h_idle"))
	lib.remove_animation("h_scared")
	lib.add_animation("h_scared", lib.get_animation("h_fold").duplicate(true))
static func _relaxed_legs(an: Animation, from: Animation) -> void:
	for i in an.get_track_count():
		var path := an.track_get_path(i)
		var b := String(path.get_concatenated_subnames())
		if not (b == "pelvis" or b.begins_with("thigh") or b.begins_with("calf") or b.begins_with("foot") or b.begins_with("ball")): continue
		var j := from.find_track(path, an.track_get_type(i))
		if j < 0: continue
		for k in range(an.track_get_key_count(i) - 1, -1, -1): an.track_remove_key(i, k)
		for k in from.track_get_key_count(j): an.track_insert_key(i, from.track_get_key_time(j, k) * an.length / from.length, from.track_get_key_value(j, k))

static func material(src: BaseMaterial3D, cname: String, tints: Dictionary, desat := 0.0) -> Material:
	var nm: String = src.resource_name
	var kind := 0
	if nm.begins_with("skin"): kind = 1
	elif nm.begins_with("hair") or nm.begins_with("brow"): kind = 2
	elif nm.begins_with("eyes"): kind = 3
	elif nm.begins_with("teeth"): kind = 4
	var k := nm.split("_")[0]
	var tint: Color = tints.get(k, Color.WHITE)
	var key := "%s|%s|%s|%s" % [cname, nm, tint, desat]
	if mats.has(key): return mats[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/char_hair.gdshader" if kind == 2 else "res://shaders/char.gdshader")
	m.set_shader_parameter("albedo_tex", src.albedo_texture)
	if src.normal_texture: m.set_shader_parameter("normal_tex", src.normal_texture); m.set_shader_parameter("has_normal", 1.0)
	m.set_shader_parameter("noise_tex", noise)
	m.set_shader_parameter("kind", kind); m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("desat", desat if kind == 0 else 0.0)
	mats[key] = m
	return m

## Returns {root, skel, anim, meshes}
static func make(cname: String, tints := {}, desat := 0.0) -> Dictionary:
	setup()
	if not scenes.has(cname): scenes[cname] = load("res://assets/chars/%s.glb" % cname)
	var r: Node3D = scenes[cname].instantiate()
	var sk: Skeleton3D = r.find_children("*", "Skeleton3D")[0]
	var ms := []
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D"):
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, material(m.mesh.surface_get_material(i), cname, tints, desat))
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		ms.append(m)
	var ap := AnimationPlayer.new()
	r.add_child(ap); ap.root_node = ap.get_path_to(r)
	ap.add_animation_library("", lib)
	ap.playback_default_blend_time = 0.25
	sk.motion_scale = sk.get_bone_global_rest(0).origin.y / 0.948
	return {root = r, skel = sk, anim = ap, meshes = ms}

static func set_param(ms: Array, p: String, v) -> void:
	for m in ms: m.set_instance_shader_parameter(p, v)
