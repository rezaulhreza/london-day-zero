class_name Kit extends Node3D
## Mesh kit: merges architectural quads per material and chunk, collects static props into multimeshes and builds box collision.
class Buf:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var t := PackedFloat32Array(); var u := PackedVector2Array(); var c := PackedColorArray(); var i := PackedInt32Array()
const CH := 44.0
var bufs := {}; var cols := {}; var props := {}; var xf := Transform3D(); var col := Color.WHITE; var rng := RandomNumberGenerator.new(); var dims := {}; var body_cache := {}; var nocol := false
static var M := {}
## name -> [texture, metres per tile, tint, options]
const MATS := {
	brick_y = ["yellow_bricks", 2.2, Color(.70, .66, .58), {grime = .55}], brick_r = ["red_brick_03", 2.0, Color(.80, .70, .66), {grime = .5}], brick_d = ["dark_brick_wall", 2.0, Color(.80, .78, .76), {grime = .4}], brick_w = ["worn_brick_wall", 2.4, Color(.75, .72, .70), {grime = .5}], brick_l = ["yellow_brick", 1.8, Color(.78, .76, .70), {grime = .55}],
	stucco = ["worn_plaster_wall", 3.0, Color(.92, .90, .85), {grime = .6}], stone = ["white_sandstone_bricks_03", 2.4, Color(.72, .69, .63), {grime = .6}], block = ["stone_block_wall", 2.6, Color(.62, .57, .47), {grime = .55}], trim = ["concrete_wall_008", 2.4, Color(.95, .92, .86), {grime = .55}], conc = ["concrete_wall_006", 3.0, Color(.80, .80, .79), {grime = .6}], conc_c = ["cracked_concrete_wall", 3.0, Color(.8, .8, .78), {grime = .5}],
	road = ["worn_asphalt", 4.5, Color(.98, .98, 1.0), {puddle = 1.0, grime = .25}], road_b = ["road_damaged", 4.0, Color(.95, .95, .95), {puddle = 1.0, grime = .2}], tarmac = ["asphalt_02", 3.0, Color(.9, .9, .9), {puddle = .8}], pave = ["concrete_pavers_02", 2.4, Color(.72, .71, .68), {puddle = .55, grime = .3}], cobble = ["cobblestone_floor_08", 2.2, Color(.62, .60, .57), {puddle = .7}], kerb = ["concrete_wall_008", 1.6, Color(.72, .70, .67), {}], gravel = ["gravel_floor", 2.2, Color(.6, .58, .55), {puddle = .3}], mud = ["brown_mud_leaves_01", 2.4, Color(.6, .58, .52), {puddle = .8}],
	slate = ["roof_slates_02", 2.4, Color(.55, .56, .60), {}], lead = ["grey_roof_01", 3.0, Color(.6, .62, .64), {puddle = .5}], felt = ["tarred_gravel", 2.6, Color(.55, .55, .55), {puddle = .8}],
	i_wall = ["beige_wall_001", 2.6, Color(.68, .65, .56), {o = 0, grime = .25}], i_paper = ["decrepit_wallpaper", 2.6, Color(.80, .76, .66), {o = 0, grime = .15}], i_paint = ["peeling_painted_wall", 2.8, Color(.75, .76, .72), {o = 0, grime = .2}], i_plaster = ["damaged_plaster", 3.0, Color(.80, .78, .72), {o = 0, grime = .25}], i_ceil = ["worn_plaster_wall", 3.0, Color(.80, .79, .75), {o = 0, grime = .2}], i_wood = ["old_wood_floor", 2.2, Color(.72, .66, .60), {o = 0, grime = .2}], i_wood2 = ["wood_floor_worn", 2.2, Color(.62, .55, .48), {o = 0}], i_carpet = ["dirty_carpet", 2.0, Color(1.5, 1.3, 1.2), {o = 0}], i_lino = ["old_linoleum_flooring_01", 1.8, Color(.72, .72, .68), {o = 0}], i_tile = ["long_white_tiles", 1.4, Color(.82, .83, .80), {o = 0, grime = .4}], i_ftile = ["floor_tiles_06", 2.0, Color(.68, .67, .64), {o = 0, grime = .35}], i_conc = ["concrete_floor_worn_001", 3.0, Color(.62, .62, .61), {o = 0, grime = .3}], i_garage = ["garage_floor", 4.0, Color(.62, .62, .62), {o = .45, puddle = .8}], tube_tile = ["interior_tiles", 1.2, Color(.86, .85, .78), {o = .25, grime = .55}], tube_floor = ["square_tiles_03", 1.8, Color(.62, .61, .58), {o = .35, grime = .4, puddle = .5}], i_brick = ["brick_4", 2.0, Color(.72, .68, .64), {o = .3, grime = .5}],
	door = ["peeling_painted_wall", 2.4, Color(.72, .98, .98), {o = 0, grime = .3}],
	panel = ["wood_cabinet_worn_long", 1.6, Color(.50, .42, .36), {o = 0}], wood_d = ["dark_wood", 1.4, Color(.62, .55, .50), {o = 0}], wood = ["wooden_planks", 1.6, Color(.70, .64, .56), {o = .6}], ply = ["plywood", 1.8, Color(.72, .66, .56), {o = .7}], wpaint = ["wood_peeling_paint_weathered", 1.6, Color(.75, .75, .72), {o = .5}], wdark = ["wood_peeling_paint_weathered", 1.6, Color(.20, .24, .22), {o = .8}],
	metal = ["metal_plate", 1.6, Color(.55, .56, .57), {metal = 1.0, o = .8}], rust = ["rusty_metal_02", 1.8, Color(.8, .78, .75), {metal = .7}], iron = ["rusty_painted_metal", 1.8, Color(.16, .17, .17), {metal = .3}], iron_g = ["rusty_painted_metal", 1.8, Color(.24, .40, .33), {metal = .3, grime = .4}], sheet = ["box_profile_metal_sheet", 2.4, Color(.62, .64, .66), {metal = .6}], marble = ["marble_01", 1.6, Color(.75, .74, .72), {o = .2}], white = ["worn_plaster_wall", 3.0, Color(1.0, .98, .95), {o = .7, grime = .3}]}

static func mat(n: String) -> Material:
	if M.has(n): return M[n]
	var m: Material
	if n == "window": m = ShaderMaterial.new(); m.shader = load("res://shaders/window.gdshader"); m.set_shader_parameter("noise_tex", load("res://assets/ui/noise.png")); m.set_shader_parameter("wood", load("res://assets/tex/wooden_planks_d.jpg"))
	elif n == "water": m = ShaderMaterial.new(); m.shader = load("res://shaders/water.gdshader"); m.set_shader_parameter("nrm", load("res://assets/ui/water_n.png"))
	elif n == "glass": m = ShaderMaterial.new(); m.shader = load("res://shaders/glass.gdshader"); m.set_shader_parameter("noise_tex", load("res://assets/ui/noise.png"))
	elif n.begins_with("#"):
		# flat: #rrggbb[:rough[:metal[:emission]]]
		var a := n.split(":"); m = StandardMaterial3D.new(); m.albedo_color = Color(a[0]); m.roughness = float(a[1]) if a.size() > 1 else .7; m.metallic = float(a[2]) if a.size() > 2 else 0.0; m.vertex_color_use_as_albedo = true
		if a.size() > 3: m.emission_enabled = true; m.emission = Color(a[0]); m.emission_energy_multiplier = float(a[3])
	elif n.begins_with("img/"): m = StandardMaterial3D.new(); m.albedo_texture = _img(n.substr(4)); m.roughness = .62; m.vertex_color_use_as_albedo = true
	elif n.begins_with("dec/"): m = StandardMaterial3D.new(); m.albedo_texture = _img(n.substr(4)); m.roughness = .7; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	elif n.begins_with("lit/"): m = StandardMaterial3D.new(); m.albedo_texture = _img(n.substr(4)); m.roughness = .4; m.emission_enabled = true; m.emission_texture = m.albedo_texture; m.emission_energy_multiplier = 1.3; m.emission = Color.BLACK
	elif n == "paint_w" or n == "paint_y": m = StandardMaterial3D.new(); m.albedo_color = Color(.62, .61, .57, .8) if n == "paint_w" else Color(.60, .44, .08, .85); m.albedo_texture = load("res://assets/ui/grime.png") if false else null; m.roughness = .35; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	else:
		var d: Array = MATS[n]; var o: Dictionary = d[3]; m = ShaderMaterial.new(); m.shader = load("res://shaders/surface.gdshader"); var t: String = d[0]
		m.set_shader_parameter("alb", load("res://assets/tex/%s_d.jpg" % t)); m.set_shader_parameter("nrm", load("res://assets/tex/%s_n.jpg" % t)); m.set_shader_parameter("arm", load("res://assets/tex/%s_r.jpg" % t)); m.set_shader_parameter("noise_tex", load("res://assets/ui/noise.png"))
		m.set_shader_parameter("size", d[1]); m.set_shader_parameter("tint", d[2]); m.set_shader_parameter("outdoor", float(o.get("o", 1.0))); m.set_shader_parameter("puddle", o.get("puddle", 0.0)); m.set_shader_parameter("grime", o.get("grime", .35)); m.set_shader_parameter("metal", o.get("metal", 0.0))
	M[n] = m; return m
static func _img(n: String) -> Texture2D:
	for e in ["jpg", "png"]: if ResourceLoader.exists("res://assets/ui/%s.%s" % [n, e]): return load("res://assets/ui/%s.%s" % [n, e])
	return null
static func surf_of(m: String) -> String:
	if m in ["i_carpet"]: return "carpet"
	if m.begins_with("wood") or m in ["door", "i_wood", "i_wood2", "ply", "panel", "wpaint", "wdark"]: return "wood"
	if m in ["metal", "rust", "iron", "iron_g", "sheet"]: return "metal"
	if m in ["mud", "gravel"]: return "gravel"
	return "stone"

func at(p: Vector3, yaw := 0.0) -> Kit: xf = Transform3D(Basis(Vector3.UP, yaw), p); return self
func _key(p: Vector3) -> Vector3i: return Vector3i(floori(p.x / CH), 0 if p.y > -3.0 else -1, floori(p.z / CH))
func quad(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv := Rect2(), tint := Color.WHITE) -> void:
	a = xf * a; b = xf * b; c = xf * c; d = xf * d; var k := [m, _key((a + c) * .5)]; var q: Buf = bufs.get(k)
	if q == null: q = Buf.new(); bufs[k] = q
	var t := (b - a); var w := t.length(); t /= maxf(w, .0001); var n := (b - a).cross(d - a).normalized(); var h := (d - a).length(); var i := q.v.size()
	q.v.append_array([a, b, c, d]); q.n.append_array([n, n, n, n]); for x in 4: q.t.append_array([t.x, t.y, t.z, 1.0]); q.c.append(tint * col)
	if uv.size == Vector2.ZERO: var o := Vector2(a.dot(t), -a.y if absf(n.y) < .7 else a.dot(n.cross(t)) * -1.0); q.u.append_array([o, o + Vector2(w, 0), o + Vector2(w, -h), o + Vector2(0, -h)])
	else: q.u.append_array([Vector2(uv.position.x, uv.end.y), uv.end, Vector2(uv.end.x, uv.position.y), uv.position])
	q.i.append_array([i, i + 3, i + 2, i, i + 2, i + 1])
## faces: bit 1 +x, 2 -x, 4 +y, 8 -y, 16 +z, 32 -z
func box(m: String, p: Vector3, s: Vector3, faces := 63, solid := true, tint := Color.WHITE) -> void:
	var x0 := p.x; var x1 := p.x + s.x; var y0 := p.y; var y1 := p.y + s.y; var z0 := p.z; var z1 := p.z + s.z
	if faces & 16: quad(m, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Rect2(), tint)
	if faces & 32: quad(m, Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), Rect2(), tint)
	if faces & 1: quad(m, Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Rect2(), tint)
	if faces & 2: quad(m, Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), Rect2(), tint)
	if faces & 4: quad(m, Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Rect2(), tint)
	if faces & 8: quad(m, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Rect2(), tint)
	if solid: hull(p, s, surf_of(m))
## collision only
func hull(p: Vector3, s: Vector3, surf := "stone", layer := 1) -> void:
	if nocol: return
	var c := xf * (p + s * .5); var k := [surf, _key(c), layer]
	if not cols.has(k): cols[k] = []
	cols[k].append([Transform3D(xf.basis, c), s])
func hull_x(t: Transform3D, s: Vector3, surf := "stone", layer := 1) -> void:
	var g := xf * t; var k := [surf, _key(g.origin), layer]
	if not cols.has(k): cols[k] = []
	cols[k].append([g, s])
func floor_(m: String, x0: float, z0: float, x1: float, z1: float, y: float, th := .3, solid := true) -> void:
	quad(m, Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0)); if solid: hull(Vector3(x0, y - th, z0), Vector3(x1 - x0, th, z1 - z0), surf_of(m))
func ceil_(m: String, x0: float, z0: float, x1: float, z1: float, y: float) -> void: quad(m, Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1))
## vertical cylinder or lathe profile [[r, y], ...]
func lathe(m: String, p: Vector3, prof: Array, seg := 10, solid := true, tint := Color.WHITE) -> void:
	var rm := 0.0
	for i in prof.size() - 1:
		for s in seg:
			var a := TAU * s / seg; var b := TAU * (s + 1) / seg; var r0: float = prof[i][0]; var r1: float = prof[i + 1][0]; rm = maxf(rm, maxf(r0, r1))
			quad(m, p + Vector3(cos(b) * r0, prof[i][1], sin(b) * r0), p + Vector3(cos(a) * r0, prof[i][1], sin(a) * r0), p + Vector3(cos(a) * r1, prof[i + 1][1], sin(a) * r1), p + Vector3(cos(b) * r1, prof[i + 1][1], sin(b) * r1), Rect2(), tint)
	if solid: hull(p + Vector3(-rm * .8, prof[0][1], -rm * .8), Vector3(rm * 1.6, prof[-1][1] - prof[0][1], rm * 1.6), surf_of(m))
## round bar between two points
func rod(m: String, a: Vector3, b: Vector3, r: float, seg := 6, tint := Color.WHITE) -> void:
	var d := (b - a).normalized(); var u := d.cross(Vector3.UP if absf(d.y) < .9 else Vector3.RIGHT).normalized(); var v := d.cross(u)
	for s in seg: var p := (u * cos(TAU * s / seg) + v * sin(TAU * s / seg)) * r; var q := (u * cos(TAU * (s + 1) / seg) + v * sin(TAU * (s + 1) / seg)) * r; quad(m, a + p, a + q, b + q, b + p, Rect2(), tint)

## Wall with openings. Travels from o along dir (yaw applied by xf); the outside is dir x up. ops: {u, w, y, h, k}
func wall(o: Vector3, dir: Vector3, L: float, H: float, t: float, ops: Array, mo: String, mi := "", solid := true, tint := Color.WHITE) -> void:
	var d := dir.normalized(); var n := d.cross(Vector3.UP); var g := {}; var us := []
	for op in ops:
		if not g.has(op.u): g[op.u] = []; us.append(op.u)
		g[op.u].append(op)
	us.sort(); var x := 0.0
	for u in us:
		if u < x - .001: push_error("wall openings overlap at %s, u %.2f" % [k_at(o), u])
		if u > x + .001: _panel(o, d, n, x, u, 0, H, t, mo, mi, solid, tint)
		var w: float = g[u][0].w; g[u].sort_custom(func(a, b): return a.y < b.y); var y := 0.0
		for op in g[u]:
			if op.y > y + .001: _panel(o, d, n, u, u + w, y, op.y, t, mo, mi, solid, tint)
			_opening(o, d, n, op, t, mo, mi, tint); y = op.y + op.h
			if op.y <= .11 and op.k in ["gap", "door"]:
				# threshold: the floors on each side stop at the wall, so carry the ground through it
				var a0: Vector3 = o + d * u + Vector3(0, op.y - .004, 0)
				var b0: Vector3 = a0 + d * w - n * t
				var lo := Vector3(minf(a0.x, b0.x), a0.y - .16, minf(a0.z, b0.z))
				quad("i_conc", a0, a0 + d * w, a0 + d * w - n * t, a0 - n * t)
				hull(lo, Vector3(absf(b0.x - a0.x), .16, absf(b0.z - a0.z)))
		if y < H - .001: _panel(o, d, n, u, u + w, y, H, t, mo, mi, solid, tint)
		x = u + w
	if x < L - .001: _panel(o, d, n, x, L, 0, H, t, mo, mi, solid, tint)
func k_at(o: Vector3) -> Vector3: return xf * o
func _panel(o: Vector3, d: Vector3, n: Vector3, u0: float, u1: float, y0: float, y1: float, t: float, mo: String, mi: String, solid: bool, tint: Color) -> void:
	var a := o + d * u0 + Vector3(0, y0, 0); var b := o + d * u1 + Vector3(0, y0, 0); var h := Vector3(0, y1 - y0, 0); if mo != "": quad(mo, a, b, b + h, a + h, Rect2(), tint)
	if mi != "": var i := -n * t; quad(mi, b + i, a + i, a + i + h, b + i + h)
	if solid: var c := (a + b) * .5 + h * .5 - n * t * .5; hull_x(Transform3D(Basis(d, Vector3.UP, n), c), Vector3(u1 - u0, y1 - y0, t), surf_of(mi if mi != "" else mo))
func _opening(o: Vector3, d: Vector3, n: Vector3, op: Dictionary, t: float, mo: String, mi: String, tint: Color) -> void:
	var k: String = op.get("k", "fake"); var fake := k in ["fake", "shop", "office", "gothic", "shut", "fdoor"]; var r: float = op.get("r", .17) if fake else t; var a = o + d * op.u + Vector3(0, op.y, 0); var b = a + d * op.w; var h := Vector3(0, op.h, 0); var i := -n * r; var sm: String = op.get("rev", mo if mo != "" else mi)
	# the four sides of the opening face into it
	quad(sm, a, a + i, a + i + h, a + h, Rect2(), tint * .8)
	quad(sm, b + i, b, b + h, b + h + i, Rect2(), tint * .8)
	quad(sm, a + h + i, b + h + i, b + h, a + h, Rect2(), tint * .6)
	if op.y > .02 or not fake: quad(sm if fake else op.get("sillm", "trim"), a, b, b + i, a + i, Rect2(), tint)
	if fake and mi != "": quad("sheet" if k == "shut" else mi, b - n * t, a - n * t, a - n * t + h, b - n * t + h, Rect2(), op.get("tint", tint) if k == "shut" else tint) # closed from the inside too
	if fake:
		var T := {fake = 0.0, shop = .3, office = .6, gothic = .9}
		if T.has(k): quad("window", a + i, b + i, b + i + h, a + i + h, Rect2(0, 0, 1, 1), Color(rng.randf(), op.w / 8.0, op.h / 8.0, T[k]))
		elif k == "shut": quad("sheet", a + i, b + i, b + i + h, a + i + h, Rect2(), op.get("tint", Color(.8, .8, .82)))
		elif k == "fdoor": _fdoor(a + i, d, n, op.w, op.h, op.get("tint", [Color(.10, .13, .20), Color(.30, .05, .04), Color(.05, .12, .08), Color(.03, .03, .035), Color(.45, .42, .36)][rng.randi() % 5]))
		var c = (a + b) * .5 + h * .5 - n * (r + .1); hull_x(Transform3D(Basis(d, Vector3.UP, n), c), Vector3(op.w, op.h, .2), "wood" if k == "fdoor" else "stone")
	if op.get("sill", k in ["fake", "office", "glass"]): var c0 = a - d * .09 - Vector3(0, .11, 0); obox("trim", c0, d, n, op.w + .18, .11, .10, r)
	if op.get("lintel", 0) == 1: obox("trim", a + h - d * .10, d, n, op.w + .20, .24, .035, .05)
	elif op.get("lintel", 0) == 2:
		# surround
		obox("trim", a + h - d * .16, d, n, op.w + .32, .26, .06, .05); obox("trim", a - d * .16, d, n, .16, op.h, .045, .05); obox("trim", b, d, n, .16, op.h, .045, .05); obox("trim", a + h - d * .24 + Vector3(0, .26, 0), d, n, op.w + .48, .09, .16, .05)
## box in wall space: from corner c along d, height hh, projecting pr outwards and bk inwards
func obox(m: String, c: Vector3, d: Vector3, n: Vector3, w: float, hh: float, pr: float, bk: float, tint := Color.WHITE) -> void:
	var a := c + n * pr; var b := a + d * w; var h := Vector3(0, hh, 0); var i := -n * (pr + bk); quad(m, a, b, b + h, a + h, Rect2(), tint); quad(m, a + h, b + h, b + h + i, a + h + i, Rect2(), tint); quad(m, a + i, b + i, b, a, Rect2(), tint * .7); quad(m, a + i, a, a + h, a + h + i, Rect2(), tint); quad(m, b, b + i, b + i + h, b + h, Rect2(), tint)
func _fdoor(a: Vector3, d: Vector3, n: Vector3, w: float, h: float, c: Color) -> void:
	var ph := minf(h, 2.12); var fan := h - ph; if fan > .2: quad("window", a + Vector3(0, ph + .06, 0), a + d * w + Vector3(0, ph + .06, 0), a + d * w + Vector3(0, h, 0), a + Vector3(0, h, 0), Rect2(0, 0, 1, 1), Color(rng.randf(), w / 8, fan / 8, .6)); obox("white", a + Vector3(0, ph, 0), d, n, w, .07, .03, 0)
	var g := Color(c.r * 1.6, c.g * 1.6, c.b * 1.6); quad("wpaint", a, a + d * w, a + d * w + Vector3(0, ph, 0), a + Vector3(0, ph, 0), Rect2(), g)
	for q in [[.12, .18, .32, .62], [.56, .18, .32, .62], [.12, .98, .32, .92], [.56, .98, .32, .92]]: var c0: Vector3 = a + d * (w * q[0]) + Vector3(0, q[1], 0); var ww: float = w * q[2]; for e in [[0, 0, ww, .035], [0, q[3] - .035, ww, .035]]: obox("wpaint", c0 + d * e[0] + Vector3(0, e[1], 0), d, n, e[2], e[3], .018, 0, g * .8)
	obox("#b08a40:.3:.9", a + d * w * .47 + Vector3(0, 1.32, 0), d, n, .06, .10, .035, 0); obox("#b08a40:.3:.9", a + d * w * .35 + Vector3(0, 1.0, 0), d, n, w * .3, .05, .012, 0)

# ---------- props ----------
static var scenes := {}
static var warmers: Array[Thread] = []
static var warm_n := [0, 0, 0]
static var warm_total := 0
static var kept := [[], [], []]
## Load every model and surface texture on worker threads. Files are split by folder, so threads never share a dependency.
static func warm() -> void:
	if warm_total: return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/dims.json"))
	var jobs := [[], [], []]
	for m in MATS:
		for e in ["d", "n", "r"]:
			var p := "res://assets/tex/%s_%s.jpg" % [MATS[m][0], e]
			if not jobs[0].has(p): jobs[0].append(p)
	var folders := {}
	for n in d:
		if not folders.has(d[n][0]): folders[d[n][0]] = 1 + folders.size() % 2
		jobs[folders[d[n][0]]].append("res://assets/models/%s/%s.gltf" % [d[n][0], n])
	for i in 3:
		warm_total += jobs[i].size()
		var t := Thread.new()
		t.start(_warm_job.bind(i, jobs[i]))
		warmers.append(t)
static func _warm_job(i: int, l: Array) -> void:
	for p in l:
		kept[i].append(load(p))
		warm_n[i] += 1
static func warm_progress() -> float: return float(warm_n[0] + warm_n[1] + warm_n[2]) / maxf(1, warm_total)
static func warm_done() -> bool:
	if warm_progress() < 1.0: return false
	for t in warmers: if t.is_started(): t.wait_to_finish()
	warmers.clear()
	return true
func dim(n: String) -> Array:
	if dims.is_empty(): dims = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/dims.json"))
	return dims[n]
static func scene(n: String, d := {}) -> PackedScene:
	if not scenes.has(n):
		var k := Kit.new(); var dir: String = k.dim(n)[0]; k.free(); scenes[n] = load("res://assets/models/%s/%s.gltf" % [dir, n])
	return scenes[n]
## static prop. solid: 0 none, 1 box, 2 low box; collected into multimeshes
func prop(n: String, p: Vector3, yaw := 0.0, sc := 1.0, solid := 1, surf := "wood", tilt := Vector3.ZERO) -> void:
	var t := xf * Transform3D(Basis.from_euler(Vector3(tilt.x, yaw, tilt.z)).scaled(Vector3.ONE * sc), p); var k := [n, _key(t.origin)]; if not props.has(k): props[k] = []
	props[k].append(t)
	if solid: var d := dim(n); var s := Vector3(d[2][0], d[2][1], d[2][2]); var o := Vector3(d[1][0], d[1][1], d[1][2]); hull_x(Transform3D(Basis.from_euler(Vector3(tilt.x, yaw, tilt.z)), p + Basis.from_euler(Vector3(tilt.x, yaw, tilt.z)) * ((o + s * .5) * sc)), s * sc * Vector3(.96, 1, .96), surf)
func inst(n: String, p: Vector3, yaw := 0.0, sc := 1.0) -> Node3D:
	## unique instance
	var i: Node3D = scene(n).instantiate(); add_child(i); i.transform = xf * Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), p); return i
static func meshes_of(n: String) -> Array:
	var out := []; var i: Node3D = scene(n).instantiate()
	for m: MeshInstance3D in i.find_children("*", "MeshInstance3D", true, false):
		var t := m.transform; var q := m.get_parent()
		while q and q != i: t = (q as Node3D).transform * t; q = q.get_parent()
		out.append([m.mesh, t])
	i.free(); return out
func scatter(names: Array, x0: float, z0: float, x1: float, z1: float, y: float, n: int, sc := Vector2(.8, 1.2), solid := 0) -> void:
	for i in n: prop(names[rng.randi() % names.size()], Vector3(rng.randf_range(x0, x1), y, rng.randf_range(z0, z1)), rng.randf() * TAU, rng.randf_range(sc.x, sc.y), solid)

func finish() -> void:
	var T := [Time.get_ticks_msec()]
	for k in bufs: mat(k[0])
	T.append(Time.get_ticks_msec())
	for k in bufs:
		var q: Buf = bufs[k]; var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = q.v; a[Mesh.ARRAY_NORMAL] = q.n; a[Mesh.ARRAY_TANGENT] = q.t; a[Mesh.ARRAY_TEX_UV] = q.u; a[Mesh.ARRAY_COLOR] = q.c; a[Mesh.ARRAY_INDEX] = q.i
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(0, mat(k[0])); var mi := MeshInstance3D.new(); mi.mesh = m; mi.name = "k_" + String(k[0]).validate_node_name() + str(mi.get_instance_id()); if k[0] in ["paint_w", "paint_y"] or String(k[0]).begins_with("dec/"): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 90
		mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC; add_child(mi)
	T.append(Time.get_ticks_msec())
	for k in cols:
		var b := StaticBody3D.new(); b.set_meta("surf", k[0]); b.collision_layer = k[2]; b.collision_mask = 0; b.add_to_group("nav")
		for c in cols[k]: var s := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = c[1]; s.shape = bx; s.transform = c[0]; b.add_child(s)
		add_child(b)
	T.append(Time.get_ticks_msec())
	for k in props:
		var d := dim(k[0]); var r := Vector3(d[2][0], d[2][1], d[2][2]).length()
		for e in meshes_of(k[0]):
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = e[0]; mm.instance_count = props[k].size(); for i in mm.instance_count: mm.set_instance_transform(i, props[k][i] * e[1])
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.visibility_range_end = clampf(r * 45 + CH * .7, 45, 260); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if r > .5 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	T.append(Time.get_ticks_msec())
	if Game.auto.has("times"): print("    kit mats/bufs/cols/props ", T[1] - T[0], " ", T[2] - T[1], " ", T[3] - T[2], " ", T[4] - T[3], "  n ", bufs.size(), " ", props.size())
	bufs.clear(); cols.clear(); props.clear()
