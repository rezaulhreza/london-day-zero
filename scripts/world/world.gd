class_name LondonWorld
extends Node3D
## Builds and runs the compressed Westminster and Waterloo level: layout, weather, lighting, navigation, world state.
signal lightning
var refs := {}
var spots := {}
var flicker := []
var beacons := []
var fires := []
var env: Environment
var sky: ShaderMaterial
var sun: DirectionalLight3D
var rain: GPUParticles3D
var rain_hf: GPUParticlesCollisionHeightField3D
var preset := ""
var P := {}
var k_st: Kit
var k_ug: Kit
var k_we: Kit
var nav: NavigationRegion3D
var next_flash := 14.0
var flash_v := 0.0
var infected: InfectedManager
var t := 0.0
var zone_now := ""
var amb := {}
const NAV := "res://assets/nav/london.res"
const PRESETS := {
	storm = {sun = Color(.68, .76, .92), se = .16, dir = Vector3(-38, 40, 0), hz = Color(.15, .17, .21), zn = Color(.045, .055, .075), glow = Color(.10, .06, .03), amb = 1.7, ac = Color(.36, .41, .48), fog = Color(.105, .116, .132), fd = .0115, vf = .013, rain = 1.0, wet = 1.0, exp = 2.5, thunder = true, lamps = .9},
	day = {sun = Color(.95, .97, 1.0), se = .55, dir = Vector3(-48, 60, 0), hz = Color(.50, .54, .58), zn = Color(.27, .31, .36), glow = Color(.10, .09, .07), amb = 1.35, ac = Color(.60, .66, .73), fog = Color(.42, .46, .50), fd = .0075, vf = .006, rain = .22, wet = .75, exp = 1.75, thunder = false, lamps = .35},
	dusk = {sun = Color(1.0, .62, .38), se = .34, dir = Vector3(-11, 82, 0), hz = Color(.34, .27, .24), zn = Color(.08, .09, .13), glow = Color(.75, .30, .10), amb = 1.5, ac = Color(.46, .38, .38), fog = Color(.21, .175, .16), fd = .0095, vf = .012, rain = .30, wet = .85, exp = 2.2, thunder = false, lamps = 1.0},
	night = {sun = Color(.50, .62, .95), se = .12, dir = Vector3(-52, -30, 0), hz = Color(.075, .09, .12), zn = Color(.02, .026, .04), glow = Color(.14, .06, .02), amb = 2.0, ac = Color(.20, .25, .36), fog = Color(.052, .064, .085), fd = .0125, vf = .015, rain = .55, wet = 1.0, exp = 2.7, thunder = false, lamps = 1.2},
	final = {sun = Color(.55, .66, .88), se = .15, dir = Vector3(-14, 95, 0), hz = Color(.17, .20, .245), zn = Color(.05, .062, .085), glow = Color(.16, .13, .12), amb = 1.6, ac = Color(.35, .40, .46), fog = Color(.13, .147, .168), fd = .0165, vf = .020, rain = 1.0, wet = 1.0, exp = 2.2, thunder = true, lamps = 1.0},
}
const AREAS := [
	["flat", AABB(Vector3(163, 0, 74.5), Vector3(26, 14, 14)), .28, .16], ["shop", AABB(Vector3(112, 0, 62), Vector3(32.5, 4.4, 26.5)), .55, .22], ["pub", AABB(Vector3(63.5, 0, 104.5), Vector3(18.5, 3.8, 13.5)), .32, .16], ["arch", AABB(Vector3(96, 0, -112), Vector3(8, 6, 11.6)), .5, .3],
	["station", AABB(Vector3(64, -2.0, -30), Vector3(26, 8, 19.4)), .75, .32], ["tube", AABB(Vector3(38, -18, -78), Vector3(131, 17.0, 48.1)), .92, .45], ["park", AABB(Vector3(161, -4.6, -68), Vector3(52, 4.2, 48.5)), .85, .38],
]

func _ready() -> void:
	name = "World"; Game.world = self
	var t0 := Time.get_ticks_msec()
	var tick := func(n: String): if Game.auto.has("times"): print("  ", n, " ", Time.get_ticks_msec() - t0)
	k_st = Kit.new(); k_st.name = "Street"; add_child(k_st); k_st.rng.seed = 1940
	k_ug = Kit.new(); k_ug.name = "Under"; add_child(k_ug); k_ug.rng.seed = 77
	k_we = Kit.new(); k_we.name = "West"; add_child(k_we); k_we.rng.seed = 5
	_layout()
	tick.call("layout")
	_dress()
	tick.call("dress")
	_camp(); _pub_yard(); _rooftop()
	tick.call("camp")
	Interiors.albany(self, k_st); Interiors.fairway(self, k_st); Interiors.pub(self, k_st); Interiors.arch_house(self, k_st); Interiors.viaduct(k_st)
	tick.call("interiors")
	Tube.entrance(self, k_st); Tube.below(self, k_ug); Tube.carpark(self, k_ug)
	tick.call("tube")
	Streets.bridge(k_st); Streets.west(k_we); Streets.skyline(k_we); _bridge_dress(); _lz()
	tick.call("bridge+west")
	k_st.finish(); k_ug.finish(); k_we.finish()
	tick.call("finish")
	_env(); _nav(); _door_links()
	tick.call("env+nav")
	infected = InfectedManager.new(); infected.name = "Infected"; add_child(infected)
	set_preset("storm"); apply_quality()
	if Game.auto.has("times"): print("world built in ", Time.get_ticks_msec() - t0, " ms")

# ---------- layout ----------
func _layout() -> void:
	var k := k_st; var X := Vector3.RIGHT; var Z := Vector3.BACK
	Streets.road(k, 0, -7, 270, 7, true)
	Streets.road(k, 48, -100, 60, -7, false); Streets.road(k, 48, 7, 60, 104, false)
	Streets.road(k, 148, -88, 158, -7, false); Streets.road(k, 148, 7, 158, 92, false)
	Streets.road(k, 246, -88, 258, -7, false); Streets.road(k, 246, 7, 258, 92, false)
	Streets.road(k, 60, 92, 270, 101, true); Streets.road(k, 60, -98, 270, -88, true); Streets.road(k, 0, 92, 48, 101, true)
	# pavements: rings round the blocks
	for b in [[60, 7, 148, 92], [158, 7, 246, 92], [60, -88, 148, -7], [158, -88, 246, -7]]:
		var a: float = b[0]
		var z0: float = b[1]
		var c: float = b[2]
		var z1: float = b[3]
		Streets.pavement(k, a, z0, c, z0 + 3.5, 8 + 1 + 2)
		Streets.pavement(k, a, z1 - 3.5, c, z1, 4 + 1 + 2)
		Streets.pavement(k, a, z0 + 3.5, a + 3.5, z1 - 3.5, 2)
		Streets.pavement(k, c - 3.5, z0 + 3.5, c, z1 - 3.5, 1)
	Streets.pavement(k, 0, 101, 262, 104.5, 8); Streets.pavement(k, 258, -100, 261.5, 104, 2); Streets.pavement(k, 60, -100.4, 258, -98, 4)
	# embankment
	Streets.pavement(k, -.5, 7, 48, 92, 8 + 1); Streets.pavement(k, -.5, -112, 48, -7, 4 + 1)
	for s in [[7.0, 112.0], [-112.0, -7.0]]:
		var z0: float = s[0]
		var L: float = s[1] - z0
		k.box("block", Vector3(-1.4, -9, z0), Vector3(.9, 10.1, L)); k.box("kerb", Vector3(-1.5, 1.1, z0), Vector3(1.1, .16, L), 63, false)
		var q := z0 + 8.0
		while q < z0 + L - 4:
			if absf(q) > 16: Streets.triple_lamp(k, Vector3(-.95, 1.2, q))
			q += 17.0
	k.hull(Vector3(-1.2, 0, -112), Vector3(.5, 4, 99)); k.hull(Vector3(-1.2, 0, 13), Vector3(.5, 4, 99))
	# river
	var wm := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(170, 1100); pm.subdivide_depth = 4; wm.mesh = pm; wm.material_override = Kit.mat("water"); wm.position = Vector3(-75, -6, 0); wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; k_we.add_child(wm)
	var victorian := ["stock", "red", "stucco", "london", "dark"]
	# block 1
	Streets.row(k, Vector3(144.5, 0, 10.5), -X, 81, ["red", "stock", "stone"], Vector2i(4, 5), 10.5, .85)
	Streets.row(k, Vector3(63.5, 0, 21), Z, 25, victorian, Vector2i(3, 4), 10.5, .7); Streets.row(k, Vector3(144.5, 0, 46), -Z, 25, victorian, Vector2i(3, 4), 10.5, .7)
	Streets.row(k, Vector3(74, 0, 46), X, 60, ["dark", "stock"], Vector2i(3, 4), 10.5, .0); k.floor_("mud", 74, 21, 134, 35.5, .1)
	k.floor_("tarmac", 63.5, 46, 144.5, 52, .11); k.floor_("tarmac", 100, 52, 144.5, 62, .11); k.floor_("mud", 74, 62, 112, 78, .1)
	Streets.row(k, Vector3(100, 0, 52), -X, 36.5, ["dark", "red"], Vector2i(3, 3), 10, .1); Streets.row(k, Vector3(63.5, 0, 62), Z, 16.0, victorian, Vector2i(3, 4), 10.5, .6); Streets.row(k, Vector3(63.5, 0, 88.5), X, 48.5, ["london", "red", "stock"], Vector2i(3, 4), 10.5, .75)
	# block 2
	Streets.row(k, Vector3(242.5, 0, 10.5), -X, 81, ["stone", "red", "stucco"], Vector2i(4, 5), 10.5, .8); Streets.row(k, Vector3(161.5, 0, 21), Z, 53.3, victorian, Vector2i(3, 4), 10.5, .6); Streets.row(k, Vector3(242.5, 0, 78), -Z, 57, ["council", "stock"], Vector2i(4, 5), 10.5, .4)
	Streets.row(k, Vector3(189.2, 0, 88.5), X, 53.3, ["stock", "red", "council"], Vector2i(3, 4), 10.5, .5); k.floor_("mud", 172, 21, 232, 78, .1); k.box("brick_r", Vector3(161.5, 0, 74.3), Vector3(1.5, 12.6, 14.2))
	for i in 7: k.prop("trees_%d" % (i % 6), Vector3(178 + i * 7.4, .1, 34 + (i * 13) % 34), i * 2.1, 1.3, 0)
	# south rows
	Streets.row(k, Vector3(262, 0, 104.5), -X, 177, victorian, Vector2i(3, 4), 10.5, .45); Streets.row(k, Vector3(63.5, 0, 104.5), -X, 63.5, ["stock", "red"], Vector2i(3, 4), 10.5, .3)
	# block 5
	Streets.row(k, Vector3(90, 0, -10.5), X, 54.5, ["stone", "red", "stock"], Vector2i(4, 5), 10.5, .85); Streets.row(k, Vector3(144.5, 0, -84.5), -X, 81, victorian, Vector2i(3, 4), 10.5, .6); Streets.row(k, Vector3(63.5, 0, -74), Z, 44, victorian, Vector2i(3, 4), 10.5, .6); Streets.row(k, Vector3(144.5, 0, -21), -Z, 53, victorian, Vector2i(3, 4), 10.5, .5)
	k.box("brick_d", Vector3(63.5, 0, -30), Vector3(.52, 9, 19.5))
	# block 6 with the car park ramp
	Streets.row(k, Vector3(161.5, 0, -10.5), X, 81, ["red", "stone", "council"], Vector2i(4, 5), 10.5, .8); Streets.row(k, Vector3(161.5, 0, -74), Z, 30, ["council"], Vector2i(4, 4), 10.5, .2); Streets.row(k, Vector3(161.5, 0, -38), Z, 17, ["council"], Vector2i(4, 4), 10.5, .2)
	Streets.row(k, Vector3(242.5, 0, -84.5), -X, 81, victorian, Vector2i(3, 4), 10.5, .5); Streets.row(k, Vector3(242.5, 0, -21), -Z, 53, ["stock", "council"], Vector2i(3, 4), 10.5, .5)
	k.wall(Vector3(161.5, 3.42, -44), Z, 6, 11.0, .35, [{u = .5, w = 5.0, y = 1.2, h = 2.1, k = "office"}, {u = .5, w = 5.0, y = 4.6, h = 2.1, k = "office"}, {u = .5, w = 5.0, y = 8.0, h = 2.1, k = "office"}], "conc", "", false); k.box("felt", Vector3(161.6, 14.2, -44), Vector3(10.4, .2, 6)); k.hull(Vector3(161.5, 3.5, -44), Vector3(10.5, 10.5, 6))
	k.box("paint_y", Vector3(161.45, 2.85, -43.9), Vector3(.12, .28, 5.8), 63, false)
	# east side and north west
	Streets.row(k, Vector3(261.5, 0, -100), Z, 204, victorian + ["council"], Vector2i(3, 5), 10.5, .4)
	Streets.row(k, Vector3(44.5, 0, 88.5), -Z, 78, ["stone"], Vector2i(4, 5), 14, .1); Streets.row(k, Vector3(14, 0, -66), X, 30.5, ["stone"], Vector2i(5, 5), 14, .0); Streets.row(k, Vector3(44.5, 0, -66), -Z, 34, ["stone"], Vector2i(5, 5), 12, .0)
	k.hull(Vector3(-1, 0, -112), Vector3(33, 8, .5)); for i in 8: k.prop("hesco", Vector3(1 + i * 1.5, .12, -108), .1 * i, 1.0, 1)
	for i in 9: k.prop("trees_%d" % (i % 6), Vector3(7 + (i % 2) * 2.5, .1, 20 + i * 8.0), i * 1.7, k.rng.randf_range(1.25, 1.8), 0); k.hull(Vector3(6.8 + (i % 2) * 2.5, 0, 19.8 + i * 8.0), Vector3(.4, 3, .4))
	for i in 4: k.prop("trees_%d" % (i % 6), Vector3(5, .1, -66 - i * 9.0), i * 1.7, 1.5, 0)
	# crossings, lights, signs
	for c in Streets.CROSSINGS: Streets.zebra(k, c[0], c[1], c[2], c[3])
	for c in [[61.0, 8.0, PI / 2], [61, -8, 0], [47, 8, PI], [47, -8, -PI / 2], [147, 8, PI], [159, -8, 0], [147, -8, -PI / 2], [159, 8, PI / 2], [245, 8, PI], [259, -8, 0]]: Streets.traffic_light(k, Vector3(c[0], .12, c[1]), c[2])
	for c in [["st_bridge", 64.6, 10.42, PI], ["st_bridge", 143, 10.42, PI], ["st_bridge", 163, -10.42, 0.0], ["st_york", 63.42, 24, -PI / 2], ["st_baylis", 144.58, 24, PI / 2], ["st_marsh", 66, 88.58, 0.0], ["st_marsh", 192, 88.58, 0.0], ["st_marsh", 86, 104.42, PI], ["st_baylis", 161.42, 26, -PI / 2]]: Streets.street_sign(k, c[0], Vector3(c[1], 3.05, c[2]), c[3])
	var lx := 12.0
	while lx < 262:
		if absf(lx - 54) > 8 and absf(lx - 153) > 7:
			Streets.lamp(k, Vector3(lx, .12, 7.9)); Streets.lamp(k, Vector3(lx + 9, .12, -7.9), PI)
		lx += 24.0
	for z in [20.0, 44.0, 66.0]: Streets.lamp(k, Vector3(60.9, .12, z), PI / 2); Streets.lamp(k, Vector3(147.1, .12, z), -PI / 2); Streets.lamp(k, Vector3(245.1, .12, z), -PI / 2)
	for z in [-26.0, -52.0, -76.0]: Streets.lamp(k, Vector3(60.9, .12, z), PI / 2); Streets.lamp(k, Vector3(158.9, .12, z), PI / 2); Streets.lamp(k, Vector3(245.1, .12, z), -PI / 2)
	for x in [74.0, 100.0, 126.0, 172.0, 200.0, 228.0]: Streets.lamp(k, Vector3(x, .12, 101.9), PI); Streets.lamp(k, Vector3(x + 8, .12, -98.8), PI)

# ---------- dressing ----------
const CARS := [
	# Bridge Road: a frozen evacuation queue heading west
	["bus", 34, 3.6, -1.57, 0.0], ["cab", 24, 3.4, -1.50, 0], ["bus", 86, 3.2, -1.42, 0], ["cab", 78, 3.7, -1.6, 0], ["car_hatchback", 97, 3.5, -1.57, 0], ["car_sedan", 103, .4, -1.2, 0], ["cab", 110, 3.6, -1.62, 0], ["car_estate", 0, 0, 0, 0], ["police", 126, -.6, -.5, 0], ["ambulance", 134, 3.0, -1.9, 0], ["bus", 176, 3.5, -1.55, 0], ["cab", 187, 3.5, -1.58, 0], ["car_minivan", 193, .2, -1.8, 0], ["car_wagon", 201, 3.7, -1.57, 0], ["burnt_0", 212, 1.2, -.9, 0], ["van", 222, 3.4, -1.6, 0],
	["car_suv", 70, -3.6, 1.57, 0], ["burnt_1", 118, -4.4, 1.9, 0], ["car_compact", 168, -4.7, 1.57, 0], ["cab", 230, -3.4, 1.5, 0], ["car_sport", 142, -5.2, 1.6, 0], ["volvo_police", 53, -1.4, .35, 0],
	# York Row
	["car_hatchback", 58.6, 22, 3.14, 0], ["cab", 58.4, 33, 3.1, 0], ["van", 50, 40, 0, 0], ["car_coupe", 49.6, 62, .03, 0], ["car_minivan", 58.6, 70, 3.14, 0], ["ambulance", 55, 84, 2.5, 0], ["car_wagon", 58.5, -24, 3.14, 0], ["bus", 51.2, -40, .06, 0], ["car_sedan", 58.6, -58, 3.14, 0], ["cab", 50, -76, 0, 0],
	# Baylis Street
	["car_suv", 149.8, 26, 0, 0], ["car_sedan", 149.7, 33, .02, 0], ["cab", 156.2, 44, 3.14, 0], ["van", 153.4, 60, 1.1, 0], ["car_compact", 156.4, 78, 3.12, 0], ["car_pickup", 149.6, -30, 0, 0], ["car_hatchback", 156.4, -56, 3.14, 0], ["burnt_1", 152, -70, .6, 0],
	# Marsh Lane, outside the flat
	["cab", 170, 93.9, 1.57, 0], ["car_hatchback", 179.4, 93.8, 1.56, 0], ["car_sedan", 187, 99.4, -1.57, 0], ["police", 160.5, 96.6, .9, 0], ["car_wagon", 196, 93.9, 1.6, 0], ["van", 212, 99, -1.5, 0], ["ambulance", 142, 97.2, 1.75, 0], ["car_minivan", 127, 99.4, -1.57, 0], ["car_coupe", 116, 93.8, 1.57, 0], ["cab", 104, 99.4, -1.6, 0], ["car_suv", 91, 93.8, 1.55, 0], ["burnt_0", 235, 96, .8, 0],
	# The Cut
	["car_sport", 76, -89.4, -1.57, 0], ["cab", 88, -96.8, 1.57, 0], ["bus", 122, -94.6, 1.62, 0], ["car_sedan", 170, -89.3, -1.57, 0], ["van", 200, -96.4, 1.57, 0], ["car_hatchback", 214, -89.4, -1.57, 0],
	["car_hatchback", 256.4, 30, 3.14, 0], ["car_sedan", 247.8, 52, 0, 0], ["burnt_0", 252, -30, 1.2, 0], ["car_minivan", 247.8, -60, 0, 0],
	["van", 134, 57.5, 1.62, 0],
]
func _dress() -> void:
	var k := k_st
	for c in CARS:
		if c[0] == "car_estate": continue
		Streets.car(self, k, c[0], Vector3(c[1], .0, c[2]), c[3], c[4])
	# overturned vehicles
	var o := Streets.car(self, k, "car_hatchback", Vector3(62.5, .92, 97.8), .5, 0.0); o.queue_free()
	_flip("car_sedan", Vector3(74, 0, 96.4), .5); _flip("car_coupe", Vector3(152, 0, -44), 1.9); _flip("cab", Vector3(156, 0, 3.2), 1.0, PI * .5)
	# street furniture
	for c in [[68, 8.6], [131, 8.6], [178, 8.6], [205, -8.6], [96, -8.6], [146.4, 60], [84, 102.4]]: k.prop("tel_box", Vector3(c[0], .12, c[1]), 0.0 if c[1] < 0 else PI, 1, 1, "metal")
	for c in [[73, 8.3], [186, 102], [147, 38], [61, 58], [170, -8.3], [101, -98.7]]: Streets.postbox(k, Vector3(c[0], .12, c[1]))
	for i in 9: Streets.bollard(k, Vector3(64 + i * 1.5, .12, 47.2)) if i < 3 else Streets.bollard(k, Vector3(134 + i, .12, -8.0))
	for i in 26: k.prop("metal_trash_can_%d" % (i % 2), Vector3(k.rng.randf_range(64, 144), .12, k.rng.randf_range(46.4, 47.2) if i % 3 else 51.2), k.rng.randf() * 6, 1.0, 1, "metal")
	for c in [[66, 88, 6], [92, 88, 5], [118, 103.6, 8], [150, 90, 5], [170, 89.4, 7], [205, 89.5, 6], [230, 103.6, 7], [70, 50.8, 9], [90, 47, 8], [120, 47, 7], [80, 9.8, 6], [115, 9.8, 6], [190, 9.8, 7], [225, -9.8, 6], [100, -9.8, 6], [62.6, 30, 6], [62.6, 76, 5], [145.4, 40, 6], [160.4, 52, 6], [62.6, -60, 7], [200, -99.4, 7]]: Streets.bags(k, Vector3(c[0], .12, c[1]), c[2])
	# weeds take the kerbs and walls after two weeks of summer rain
	for q in [[60.4, 7.3, 147, 7.3, 26], [158.6, 7.3, 245, 7.3, 22], [60.4, -7.3, 147, -7.3, 22], [158.6, -7.3, 245, -7.3, 22], [63.4, 88.3, 111, 88.3, 18], [189.5, 88.3, 242, 88.3, 16], [84, 104.2, 260, 104.2, 40], [64, 51.7, 100, 51.7, 24], [74, 46.3, 134, 46.3, 26], [63.3, 20, 63.3, 88, 20], [144.7, 20, 144.7, 46, 12], [161.3, 20, 161.3, 74, 18], [60, -100.2, 256, -100.2, 40], [112.3, 61.6, 137, 61.6, 14]]: Streets.weeds(k, Vector3(q[0], .1, q[1]), Vector3(q[2], .1, q[3]), q[4])
	for c in [[20, -6, 140, 6, 46], [150, -6, 250, 6, 34], [62, 92, 250, 101, 60], [49, 10, 59, 100, 30], [49, -95, 59, -10, 26], [149, 10, 157, 90, 24], [149, -86, 157, -10, 20], [64, 47, 144, 51, 26], [64, -97, 250, -89, 30]]: Streets.papers(k, c[0], c[1], c[2], c[3], .02, c[4])
	for c in [[166, 97, 2.6], [158, 95, 2.0], [144, 95, 3.0], [128, 91, 2.2], [120, 6, 3.0], [96, -2, 2.4], [60, 3, 2.8], [72, 49, 2.6], [104, 49, 2.0], [130, 49.6, 3.0], [84, -9, 2.2], [77, -8.8, 2.4], [152, 50, 2.6], [54, 60, 2.6], [40, 1, 2.4], [30, -24, 3.0], [182, -2, 2.6]]: Streets.blood_floor(k, Vector3(c[0], .02 if absf(c[1]) < 7 or c[0] < 60 or c[1] > 92 else .12, c[1]), c[2])
	for i in 40:
		var a: Array = [[62.0, 8.0, 146.0, 10.0], [62.0, 101.6, 250.0, 104.0], [161.0, 88.8, 244.0, 91.6], [46.0, -9.0, 100.0, -7.6], [20.0, -6.0, 120.0, 6.0]][i % 5]
		var flat := k.rng.randf() < .6
		k.prop("vintage_suitcase_%d" % [0, 2, 3, 4][i % 4], Vector3(k.rng.randf_range(a[0], a[2]), .14 if i % 5 != 4 else .02, k.rng.randf_range(a[1], a[3])), k.rng.randf() * 6, k.rng.randf_range(.9, 1.2), 0, "wood", Vector3(PI / 2 if flat else 0.0, 0, 0))
	for i in 22: k.prop("cones_0", Vector3(k.rng.randf_range(20, 240), .01, k.rng.randf_range(-6, 6)), k.rng.randf() * 6, .62, 0, "wood", Vector3(PI / 2 if i % 3 == 0 else 0.0, 0, 0))
	# posters and graffiti
	var n := 0
	for c in [[166.5, 88.62, 0.0], [175.6, 88.62, 0.0], [184.2, 88.62, 0.0], [113.0, 88.62, 0.0], [143.4, 88.62, 0.0], [82.4, 104.4, PI], [92, -10.36, 0.0], [64.9, -10.0, 0.0], [89.6, -10.0, 0.0], [63.4, 47.2, -PI / 2], [100.12, 53.5, PI / 2], [100.12, 54.2, PI / 2], [111.9, 53, PI / 2]]:
		for q in 3: Streets.poster(k, ["poster_gov", "poster_missing_%d" % (n % 4), "sign_quarantine"][(n + q) % 3], Vector3(c[0], 1.55, c[1]) + Basis(Vector3.UP, c[2]) * Vector3(q * .52, k.rng.randf_range(-.12, .12), .0), c[2], .44, .62, k.rng.randf_range(-.07, .07))
		n += 1
	Streets.poster(k, "graf_bridge", Vector3(125, 2.0, 46.02), 0, 5.2, 2.6); Streets.poster(k, "graf_dead", Vector3(80, 2.0, 51.98), PI, 4.6, 2.3); Streets.poster(k, "graf_god", Vector3(112.1 - .22, 2.1, 57.5), -PI / 2, 4.2, 2.1); Streets.poster(k, "graf_quiet", Vector3(164.6, 2.0, 88.64), 0, 2.6, 1.3)
	# barricades and military lines
	for q in 9: k.prop("concrete_road_barrier_02", Vector3(49 + q * 1.25 if q < 4 else 0.0, 0, 12.4), 0.05 * q, 1, 1) if q < 4 else null
	for q in 5: k.prop("concrete_road_barrier_02", Vector3(14.0 + (q % 2) * .3, 0, -6 + q * 1.7), PI / 2 + .04 * q, 1, 1)
	for q in 4: k.prop("hesco", Vector3(16.2, 0, 1.6 + q * 1.5), .05 * q, 1, 1)
	for q in 5: k.prop("concrete_road_barrier_02", Vector3(254.5, 0, -5 + q * 2.2), PI / 2, 1, 1)
	for c in [["barricade_3", 146.6, 97, 1.3], ["barricade_5", 84, 95.5, .4], ["barricade_2", 82.6, 97.2, 1.8], ["barricade_3", 142.6, 50.8, 1.57], ["barricade_4", 65.0, 48.0, 1.5], ["barricade_3", 57, 88, .2], ["barricade_5", 151, 12, .1], ["barricade_3", 155, 12.6, -.2], ["barricade_3", 100, -92, 1.4]]: k.prop(c[0], Vector3(c[1], .06, c[2]), c[3], 1.0, 1)
	for c in [[106, 91], [207, 102.4], [62, 14], [133, -9.4]]: k.prop("modular_street_seating_0", Vector3(c[0], .12, c[1]), 0, 1, 0)
	for c in [[92, 50.8, .2], [105, 47, 3.0], [118, 51.2, .1], [138, 53, 1.2]]: k.prop("wooden_crate_01_%d" % (int(c[0]) % 3), Vector3(c[0], .12, c[1]), c[2], 1, 1)
	Interiors.mov(self, "trolley", Vector3(121, .14, 90), .8, 14, "metal"); Interiors.mov(self, "metal_trash_can_0", Vector3(98, .14, 48.3), 0, 8, "metal"); Interiors.mov(self, "wheelchair_01", Vector3(139, .02, 93.4), 2.0, 16, "metal"); Interiors.mov(self, "metal_trash_can_1", Vector3(116, .14, 49.6), 0, 8, "metal"); Interiors.mov(self, "plastic_monobloc_chair_01", Vector3(90, .14, 102.6), 1.0, 4)
	# loot in the open
	for c in [["water", 138.6, 98.8], ["bandage", 132.4, 5.4], ["battery", 72.4, 90.2], ["ammo_pistol", 128.2, .8], ["beans", 205, 90.4], ["crisps", 116.4, 48], ["painkillers", 54, 80.8], ["planks", 107, 50.6], ["bandage", 139.6, 96.0], ["ammo_pistol", 52.6, 1.2], ["water", 96, 101.8], ["battery", 151, 47]]: Interiors.pick(self, c[0], Vector3(c[1], .14 if absf(c[2]) > 7.2 and (c[2] < 92 or c[2] > 101) else .03, c[2]), c[1])
	refs.pistol = Interiors.pick(self, "pistol", Vector3(127.6, .06, 1.7), .8, 1, Vector3(0, 0, PI / 2)); refs.crowbar_st = Interiors.pick(self, "crowbar", Vector3(136.4, .2, 55.2), 1.2, 1, Vector3(PI / 2, 0, 0))
	# lights that still work: emergency beacons, two lamps on a separate feed, fires
	beacon(Vector3(126, 1.5, -.6), Color(.1, .25, 1.0)); beacon(Vector3(160.5, 1.5, 96.6), Color(.1, .25, 1.0)); beacon(Vector3(142, 2.6, 97.2), Color(.12, .3, 1.0)); beacon(Vector3(53, 1.6, -1.4), Color(.1, .25, 1.0))
	for c in [[172, 101.9, 1], [100, 101.9, 0], [36, 7.9, 0], [108, 7.9, 1], [180, 7.9, 0], [60.9, 44, 1], [147.1, 66, 0], [84, 7.9, 0], [158.9, -26, 1], [134, -98.8, 0], [200, 101.9, 0]]: street_light(Vector3(c[0], 5.0, c[1]), c[2] == 1)
	for c in [[212, 1.2, 1.6], [152, -70, 1.4], [235, 96, 1.5], [118, -4.4, 1.2], [90.5, 47.6, .55], [30, -8.8, .6]]: fire(Vector3(c[0], .35 if c[2] > 1 else .1, c[1]), c[2])
	for i in 7: k.box("#141212:.9", Vector3(90.1 + (i % 3) * .3, .12, 47.2 + (i / 3) * .3), Vector3(.26, .12, .2), 63, false)
	spots.street = Vector3(176, .2, 90.6); spots.alley = Vector3(142, .2, 49); spots.yard = Vector3(139, .2, 60); spots.bridge_road = Vector3(100, .1, 0); spots.station_front = Vector3(77.5, .2, -9.0); spots.ramp_top = Vector3(160, .2, -41); spots.york = Vector3(54, .1, 60); spots.pub_street = Vector3(76, .1, 98)
	k.at(Vector3.ZERO)
func _flip(n: String, p: Vector3, yaw: float, roll := PI) -> void:
	var k := k_st; var d := k.dim(n); var s := Vector3(d[2][0], d[2][1], d[2][2]); var i := Streets.car(self, k, n, Vector3(0, -40, 0), 0); var B := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll); var up := s.y if roll > 2 else s.x * .5; i.transform = Transform3D(B, p + Vector3(0, up, 0) - (B * Vector3(0, s.y * .5, 0) if roll < 2 else Vector3.ZERO))
	k.hull_x(Transform3D(B, p + Vector3(0, s.y * .5 if roll > 2 else s.x * .5, 0)), s * Vector3(.95, .9, .95), "metal")

# ---------- army medical camp and checkpoint on the embankment ----------
func _camp() -> void:
	var k := k_st; var y := .12
	for i in 22: k.prop("hesco", Vector3(10.5 + i * 1.5, y, -60.5), .02 * (i % 5), 1.0, 1)
	for i in 24: if absf(i - 8) > 1.5: k.prop("hesco", Vector3(9.0, y, -60 + i * 1.5), PI / 2 + .03 * (i % 4), 1.0, 1)
	for i in 21: if absf(i - 10) > 2: k.prop("hesco", Vector3(10.5 + i * 1.5, y, -13.5), .02 * (i % 5), 1.0, 1)
	for i in 30: if absf(i - 16) > 1.6: k.prop("hesco", Vector3(43.6, y, -60 + i * 1.5), PI / 2 + .03 * (i % 4), 1.0, 1)
	k.prop("tent_c", Vector3(18, y, -50), 0, 1, 0); k.prop("tent_c", Vector3(32, y, -50), 0, 1, 0); k.prop("tent_a", Vector3(16, y, -34), PI / 2, 1, 0); k.prop("tent_a", Vector3(34, y, -25), -PI / 2, 1, 0); k.prop("tent_a", Vector3(16, y, -23), PI / 2, 1, 0)
	for t in [[18, -50], [32, -50]]:
		for s in [-1, 1]:
			for q in 3: k.prop("hosp_bed", Vector3(t[0] + s * 2.4, y, t[1] - 2.2 + q * 2.1), PI / 2 * s, 1, 1, "metal")
		for i in 5: k.prop("medical_box_0", Vector3(t[0] - .4 + i * .22, y + .02, t[1] - 2.9 + k.rng.randf() * .4), i * 1.1, 1, 0)
	for i in 8: k.prop("hosp_bed", Vector3(24 + (i % 4) * 2.4, y, -39 - (i / 4) * 3.2), .1 * i, 1, 1, "metal")
	# covered bodies in a row
	for i in 9:
		var p := Vector3(36.5 + (i % 3) * 1.5, y, -44 + (i / 3) * 2.6)
		k.lathe("#8f918c:.9", p + Vector3(0, 0, 0), [[.02, 0], [.02, .01]], 4, false)
		k.xf = Transform3D(Basis(Vector3.UP, .06 * i) * Basis(Vector3.RIGHT, PI / 2), p + Vector3(0, .13, -.85)); k.lathe("stucco", Vector3.ZERO, [[.0, 0], [.13, .06], [.15, .22], [.22, .45], [.24, .8], [.20, 1.15], [.16, 1.5], [.14, 1.68], [0, 1.76]], 9, false, Color(.75, .76, .74)); k.xf = Transform3D()
	k.prop("ambulance", Vector3(27, 0.12, -20), 2.7, 1, 1, "metal"); k.prop("portable_generator", Vector3(22, y, -29), .3, 1, 1, "metal"); k.prop("sandbags", Vector3(27, y, -2.0 - 6.0), 0, .55, 0); for i in 6: k.prop("old_military_crate_%d" % i, Vector3(38.5 + (i % 2) * 1.1, y, -33 + i * .9), i * .5, 1, 1)
	for c in [[13, -57], [40, -57], [13, -16.5], [40, -17], [24, -30]]: _flood(Vector3(c[0], y, c[1]), Vector3(26, 0, -38))
	Streets.papers(k, 11, -58, 42, -15, y, 40); for i in 5: Streets.blood_floor(k, Vector3(16 + i * 4.6, y, -46 + (i % 3) * 7), 2.4)
	k.quad("img/sign_evac", Vector3(23.2, 2.6, -12.6), Vector3(29.0, 2.6, -12.6), Vector3(29.0, 3.7, -12.6), Vector3(23.2, 3.7, -12.6), Rect2(0, 0, 1, 1)); k.box("metal", Vector3(22.9, .1, -12.75), Vector3(.12, 3.7, .12)); k.box("metal", Vector3(29.1, .1, -12.75), Vector3(.12, 3.7, .12))
	refs.meds = Interiors.pick(self, "antibiotics", Vector3(32, y + .86, -51.6), .3, 1); k.prop("WoodenTable_01", Vector3(32, y, -51.6), 0, 1, 1); k.prop("WoodenTable_01", Vector3(18, y, -51.6), 0, 1, 1); Interiors.pick(self, "medkit", Vector3(18.1, y + .86, -51.6), .3); Interiors.pick(self, "l85", Vector3(27.4, .14, -9.4), .7, 1, Vector3(0, 0, PI / 2)); Interiors.pick(self, "ammo_l85", Vector3(28.6, .14, -9.0), .3, 30); Interiors.pick(self, "m67", Vector3(26.2, .16, -9.4), .3, 2)
	Interiors.box3(self, "old_military_crate_0", Vector3(37.6, y, -27.2), .2, "army crate", [["ammo_l85", 30], ["m67", 1], ["bandage", 2]]); Interiors.box3(self, "metal_office_desk", Vector3(16, y, -33.4), PI / 2, "desk", [["ammo_pistol", 13], ["painkillers", 1]]); spots.camp = Vector3(26, .2, -16); spots.camp_mid = Vector3(27, .2, -44)
func _flood(p: Vector3, at_: Vector3, e := 5.0) -> void:
	var k := k_st if p.x > -140 else k_we; k.rod("#b0a020:.5:.3", p, p + Vector3(0, 3.0, 0), .035, 6); for a in 3: k.rod("#b0a020:.5:.3", p + Vector3(0, .7, 0), p + Vector3(cos(a * 2.1) * .75, 0, sin(a * 2.1) * .75), .025, 5)
	var B := Basis.looking_at((at_ - p - Vector3(0, 3, 0)).normalized()); var x := k.xf; k.xf = Transform3D(B, p + Vector3(0, 3.1, 0)); for s in [-.26, .26]: k.box("#1b1c1d:.5", Vector3(s - .22, -.16, -.08), Vector3(.44, .34, .16), 63, false); k.quad("#eaf2ff:.3:0:6", Vector3(s + .19, -.13, -.085), Vector3(s - .19, -.13, -.085), Vector3(s - .19, .15, -.085), Vector3(s + .19, .15, -.085))
	k.xf = x; var l := SpotLight3D.new(); l.light_color = Color(.86, .93, 1.0); l.light_energy = e; l.spot_range = 30; l.spot_angle = 46; l.spot_attenuation = 1.0; l.light_volumetric_fog_energy = 1.4; l.distance_fade_enabled = true; l.distance_fade_begin = 90; l.distance_fade_length = 25; l.transform = Transform3D(B, p + Vector3(0, 3.1, 0) - B.z * .2); l.set_meta("e", e); l.add_to_group("floods"); add_child(l)

# ---------- yard behind the pub, with an alley back to Marsh Lane ----------
func _pub_yard() -> void:
	var k := k_st
	var X := Vector3.RIGHT
	var Z := Vector3.BACK
	k.xf = Transform3D()
	k.floor_("road_b", 63.5, 118, 85, 124, .1, .3)
	for q in [[30.0, 95.6], [104.4, 262.0]]: k.floor_("pave", q[0], -112.0, q[1], -100.4, .118, .3) # arch recesses
	k.floor_("road_b", 82, 104.5, 85, 118, .1, .3)
	k.wall(Vector3(85, 0, 114.9), Z, 9.1, 4.2, .3, [], "brick_d", "", false)
	var u := []
	for f in 2:
		for i in 5: u.append({u = 1.8 + i * 4.1, w = 1.2, y = 1.5 + f * 3.2, h = 1.7, k = "fake", lintel = 2})
	k.wall(Vector3(85, 0, 124), -X, 21.5, 8.6, .35, u, "brick_y", "", false)
	k.wall(Vector3(63.5, 0, 124), -Z, 6, 4.2, .3, [], "brick_d", "", false)
	k.box("trim", Vector3(84.95, 4.2, 114.9), Vector3(.4, .09, 9.1), 63, false)
	k.box("trim", Vector3(63.15, 4.2, 118), Vector3(.4, .09, 6), 63, false)
	k.prop("wooden_crate_01_0", Vector3(71.2, .1, 119.0), .2, 1, 1)
	k.prop("wooden_crate_01_2", Vector3(72.3, .1, 118.8), 1.1, 1, 1)
	k.prop("wine_barrel_01", Vector3(74.4, .1, 118.8), .4, 1, 1)
	k.prop("wine_barrel_01", Vector3(75.3, .1, 118.7), 1.7, 1, 1)
	k.prop("metal_trash_can_0", Vector3(81.2, .1, 118.7), .3, 1, 1, "metal")
	k.prop("gas_bottle_0", Vector3(70.0, .1, 118.6), .9, 1, 0, "metal")
	Streets.bags(k, Vector3(66.2, .1, 119.4), 7)
	Streets.bags(k, Vector3(84.2, .1, 112.6), 3)
	Streets.weeds(k, Vector3(64, .1, 123.7), Vector3(84.5, .1, 123.7), 16)
	Streets.papers(k, 65, 118.5, 84.5, 123.5, .1, 12)
	Streets.blood_floor(k, Vector3(76, .11, 121.4), 1.8)
	street_light(Vector3(77.2, 3.3, 118.5), true)
	Interiors.pick(self, "bandage", Vector3(72.3, 1.0, 118.8), .4)

# ---------- workshop roof with an iron fire escape ----------
func _rooftop() -> void:
	var k := k_st; var X := Vector3.RIGHT; var Z := Vector3.BACK; var H := 6.6; k.xf = Transform3D()
	k.wall(Vector3(112, 0, 52.02), -X, 12, H + 1.0, .3, [{u = 7.2, w = 3.6, y = .1, h = 3.0, k = "shut", sill = false, tint = Color(.35, .3, .28)}, {u = 1.0, w = 1.9, y = 3.9, h = 1.7, k = "office"}, {u = 4.0, w = 1.9, y = 3.9, h = 1.7, k = "office"}, {u = 7.2, w = 3.6, y = 3.9, h = 1.7, k = "office"}], "brick_d", "", false); k.wall(Vector3(112, 0, 62), -Z, 10, H + 1.0, .3, [{u = .6, w = 1.4, y = H, h = 1.0, k = "gap", sill = false}], "brick_d", "", false)
	k.hull(Vector3(100, 0, 52), Vector3(12, H, 10)); k.quad("felt", Vector3(100, H, 62), Vector3(112, H, 62), Vector3(112, H, 52), Vector3(100, H, 52)); k.box("brick_d", Vector3(111.7, H, 54.4), Vector3(.3, 1.0, 5.6)); k.box("brick_d", Vector3(111.7, H, 61.4), Vector3(.3, 1.0, .6)); k.box("brick_d", Vector3(100, H, 52.0), Vector3(12, 1.0, .3)); k.box("trim", Vector3(100, H + 1.0, 51.95), Vector3(12, .08, .4), 63, false)
	# stairs run along the east side wall, from the yard up to a landing
	for f in 2:
		var y0 := .11 + f * 3.25; var z0 := 61.0 if f == 0 else 54.6; var dir := -Z if f == 0 else Z; var xx := 112.75 if f == 0 else 114.05
		Interiors.stairs(k, Vector3(xx, y0, z0 if f == 0 else 55.6), dir, 1.0, 4.6 if f == 0 else 4.4, 3.25, 14, "metal", "metal"); var e := dir * (4.6 if f == 0 else 4.4)
		for s in [-.5, .5]: Interiors.handrail(k, Vector3(xx + s, y0, z0 if f == 0 else 55.6), Vector3(xx + s, y0 + 3.25, 0) + Vector3(0, 0, (z0 if f == 0 else 55.6) + e.z), 5)
	k.floor_("metal", 112.2, 54.2, 114.6, 56.4 - .4, 3.36, .08); k.floor_("metal", 112.0, 60.0, 114.6, 61.4, 6.61, .08); Interiors.handrail(k, Vector3(114.6, 6.61, 61.4), Vector3(112, 6.61, 61.4), 3); Interiors.handrail(k, Vector3(114.6, 6.61, 60.0), Vector3(114.6, 6.61, 61.4), 2); Interiors.handrail(k, Vector3(112.2, 3.36, 54.2), Vector3(114.6, 3.36, 54.2), 3); Interiors.handrail(k, Vector3(114.6, 3.36, 54.2), Vector3(114.6, 3.36, 55.6), 2)
	for c in [[114.6, 54.2], [114.6, 61.4], [112.2, 54.2]]: k.rod("iron", Vector3(c[0], .1, c[1]), Vector3(c[0], 6.6 if c[1] > 60 else 3.36, c[1]), .05, 6)
	k.prop("sandbags", Vector3(105.5, H, 56.8), 0, .42, 1); k.prop("old_military_crate_1", Vector3(102, H, 60), .4, 1, 1); k.prop("plastic_monobloc_chair_01", Vector3(103.4, H, 54.2), 2.6, 1, 0); k.prop("exterior_aircon_unit_0", Vector3(109.6, H, 60.4), PI, 1, 1, "metal"); Streets.blood_floor(k, Vector3(107, H, 56), 2.0)
	Interiors.pick(self, "rpg", Vector3(105.4, H + .12, 54.6), 1.2, 1, Vector3(0, 0, PI / 2)); Interiors.pick(self, "ammo_rpg", Vector3(102.0, H + .5, 60.0), .4, 1); Interiors.pick(self, "ammo_shotgun", Vector3(103.6, H + .03, 55.4), .4, 6); Interiors.note(self, "note_roof", "orders", "All units on the rooftops: cover the approach until 05:40. After that the bridge is the only way out. The aircraft will not come back.", Vector3(104.4, H + .03, 57.6), .4, true); spots.roof = Vector3(108, H + .1, 57)

# ---------- Westminster Bridge and the landing zone ----------
func _bridge_dress() -> void:
	var k := k_st
	for c in [["bus", -30, 3.6, -1.60], ["cab", -18, 3.4, -1.5], ["cab", -41, -3.2, -1.9], ["bus", -62, -2.6, -1.35], ["police", -52, 2.8, -.8], ["car_hatchback", -74, 3.6, -1.57], ["car_suv", -82, 1.0, -1.1], ["ambulance", -92, 3.4, -1.7], ["bus", -108, 3.4, -1.52], ["burnt_0", -99, -3.8, 1.9], ["cab", -120, .6, -2.2], ["volvo_police", -132, -2.6, -.6], ["car_minivan", -24, -4.0, -1.5], ["car_sedan", -6, 3.2, -1.62], ["police", -8, -3.4, -2.2]]:
		var y := Streets.deck_y(c[1]); var sl := atan2(Streets.deck_y(c[1] + 1) - Streets.deck_y(c[1] - 1), 2.0); var x := k.xf; k.xf = Transform3D(Basis(Vector3.BACK, sl), Vector3(c[1], y + .01, c[2])); Streets.car(self, k, c[0], Vector3.ZERO, c[3]); k.xf = x
	for c in [[-52, 2.8, 1.5], [-132, -2.6, 2.3], [-92, 3.4, 2.65], [-8, -3.4, 1.5]]: beacon(Vector3(c[0], Streets.deck_y(c[0]) + c[2], c[1]), Color(.10, .24, 1.0))
	for i in 34:
		var x := k.rng.randf_range(-140, -4); var z := k.rng.randf_range(-12, 12); var y := Streets.deck_y(x) + (.15 if absf(z) > 7.2 else .02); if i % 3 == 0: Streets.blood_floor(k, Vector3(x, y, z), k.rng.randf_range(1.4, 3.0))
		else: k.prop("vintage_suitcase_%d" % [0, 2, 3, 4][i % 4], Vector3(x, y + .02, z), k.rng.randf() * 6, 1.1, 0, "wood", Vector3(PI / 2 if i % 2 else 0.0, 0, 0))
	for i in 5: Streets.papers(k, -140 + i * 28, -7, -114 + i * 28, 7, Streets.deck_y(-126 + i * 28), 10)
	for q in 5: k.prop("concrete_road_barrier_02", Vector3(-46.5 + .2 * q, Streets.deck_y(-46), -7 + q * 1.7), PI / 2, 1, 1)
	for q in 4: k.prop("concrete_road_barrier_02", Vector3(-114 + .2 * q, Streets.deck_y(-114), 1.6 + q * 1.7), PI / 2 + .1, 1, 1)
	fire(Vector3(-99, Streets.deck_y(-99) + .4, -3.8), 1.6); fire(Vector3(-71.5, Streets.deck_y(-71) + .2, -9.4), .7)
	for c in [["ammo_pistol", -44, 1.6], ["bandage", -90, -1.0], ["ammo_shotgun", -60, 4.0], ["ammo_l85", -112, -1], ["m67", -113, 4]]: Interiors.pick(self, c[0], Vector3(c[1], Streets.deck_y(c[1]) + .04, c[2]), 1.0, 8 if c[0].begins_with("ammo") else 1)
	spots.bridge_east = Vector3(12, .1, 0); spots.bridge_mid = Vector3(-75, 2.5, 0); spots.bridge_west = Vector3(-148, .1, 0)
func _lz() -> void:
	var k := k_we
	for i in 9: if i < 3 or i > 5: k.prop("hesco", Vector3(-153, 0, -6 + i * 1.5), PI / 2, 1, 1)
	for i in 22: k.prop("hesco", Vector3(-256 + i * 1.5, 0, -24), 0, 1, 1); if i < 20: k.prop("hesco", Vector3(-258, 0, -22 + i * 1.5), PI / 2, 1, 1)
	for i in 3: k.prop("hesco", Vector3(-156, 0, 3.0 + i * 1.5), PI / 2, 1, 1); k.prop("hesco", Vector3(-156, 0, -6.0 + i * 1.5), PI / 2, 1, 1)
	refs.chinook = k.inst("chinook", Vector3(-238, .02, 0), 0); refs.rotors = [refs.chinook.find_child("rotor_a", true, false), refs.chinook.find_child("rotor_b", true, false)]; k.hull(Vector3(-240.6, .4, -8), Vector3(5.2, 4, 16), "metal"); for m: MeshInstance3D in refs.chinook.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 0
	for c in [[-222, 11], [-222, -11], [-250, 11], [-250, -12], [-160, 7.6], [-160, -7.6]]: _flood(Vector3(c[0], .02, c[1]), Vector3(-238, 0, 0) if c[0] < -200 else Vector3(-140, 1, 0), 6.0)
	k.prop("tent_c", Vector3(-222, .02, 20), .2, 1, 0); k.prop("sandbags", Vector3(-206, .02, 0), PI / 2, .5, 0); for i in 6: k.prop("old_military_crate_%d" % i, Vector3(-228 + i * 1.0, .02, -15), i * .4, 1, 1)
	for i in 12: var a := TAU * i / 12; k.box("#ff3a20:.4:0:5", Vector3(-238 + cos(a) * 17, .02, sin(a) * 17), Vector3(.12, .06, .12), 63, false)
	spots.lz = Vector3(-224, .1, 0); spots.board = Vector3(-234.8, .1, 9.4)

# ---------- small builders ----------
func probe(p: Vector3, s: Vector3, a: float, c := Color(.75, .85, 1.0)) -> void:
	var r := ReflectionProbe.new(); r.size = s + Vector3(0, .35, 0); r.interior = true; r.box_projection = true; r.ambient_mode = ReflectionProbe.AMBIENT_COLOR; r.ambient_color = c; r.ambient_color_energy = a * 1.9 + .03; r.intensity = .8; r.max_distance = maxf(s.x, s.z) * 1.2; r.update_mode = ReflectionProbe.UPDATE_ONCE; r.mesh_lod_threshold = 4; r.blend_distance = .08; r.position = p; r.enable_shadows = false; add_child(r); r.add_to_group("probes")
func street_light(p: Vector3, bad: bool) -> void:
	var l := SpotLight3D.new(); l.light_color = Color(1.0, .74, .46); l.light_energy = 5.0; l.spot_range = 13; l.spot_angle = 62; l.spot_attenuation = .9; l.rotation.x = -PI / 2; l.position = p; l.light_volumetric_fog_energy = 1.6; l.distance_fade_enabled = true; l.distance_fade_begin = 70; l.distance_fade_length = 20; l.set_meta("e", 5.0); l.add_to_group("lamps"); add_child(l); if bad: flicker.append(l)
func beacon(p: Vector3, c: Color) -> void:
	var o := []
	for s in 2:
		var l := OmniLight3D.new(); l.light_color = c if s == 0 or c.r > .3 else Color(.12, .32, 1.0); l.light_energy = 0; l.omni_range = 17; l.omni_attenuation = 1.1; l.light_volumetric_fog_energy = .7; l.position = p + Vector3(.45 * (s * 2 - 1), .25, 0); l.distance_fade_enabled = true; l.distance_fade_begin = 85; l.distance_fade_length = 25; add_child(l); o.append(l)
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(2.4, 2.4); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; mt.albedo_texture = load("res://assets/ui/soft.png"); mt.albedo_color = Color(c.r, c.g, c.b, .0); mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mt.disable_receive_shadows = true; mt.no_depth_test = false; mt.disable_fog = true; q.material = mt; m.mesh = q; m.position = p + Vector3(0, .15, 0); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); beacons.append([o[0], o[1], mt, randf() * 3])
func fire(p: Vector3, s: float) -> void: var f := FirePatch.new(); f.life = -1; f.size = s; f.position = p; add_child(f); fires.append(f)
func candle(p: Vector3) -> void:
	k_st.at(Vector3.ZERO); k_st.lathe("#d8cfae:.5", p, [[.035, 0], [.033, .11], [.0, .112]], 8, false); k_st.lathe("#ffb050:.5:0:9", p + Vector3(0, .115, 0), [[.0, 0], [.009, .014], [.0, .045]], 6, false); var l := OmniLight3D.new(); l.light_color = Color(1.0, .60, .26); l.light_energy = 1.3; l.omni_range = 6.5; l.omni_attenuation = 1.3; l.position = p + Vector3(0, .28, 0); l.distance_fade_enabled = true; l.distance_fade_begin = 34; l.distance_fade_length = 8; l.set_meta("e", 1.3); l.add_to_group("candles"); add_child(l)
class Shutter extends AnimatableBody3D:
	var is_open := true; var h := 3.6
	func set_open(o: bool, quick := false) -> void:
		if o == is_open and not quick: return
		is_open = o; var to := position; to.y = get_meta("y") + (h + .1 if o else 0.0)
		if quick: position = to; reset_physics_interpolation(); return
		Sfx.at("door_metal", global_position, 6, .6, 9, 70); Game.make_noise(global_position, 30, self); var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); tw.tween_property(self, "position", to, 2.4)
	func blocks() -> bool: return not is_open
	func bang(_w: Node, _d: float) -> void: Sfx.at("door_metal_bang", global_position, 2)
func shutter(p: Vector3, w: float, open: bool, yaw := 0.0) -> Shutter:
	var s := Shutter.new(); s.sync_to_physics = false; s.collision_layer = 1; s.collision_mask = 0; s.set_meta("door", s); s.set_meta("surf", "metal"); s.set_meta("y", p.y); s.position = p; s.rotation.y = yaw; add_child(s); var k := Kit.new(); s.add_child(k); k.box("sheet", Vector3(-w / 2, 0, -.05), Vector3(w, s.h, .1), 63, false, Color(.75, .78, .8)); k.finish(); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(w, s.h, .12); c.shape = b; c.position.y = s.h / 2; s.add_child(c); s.set_open(open, true); return s
func rest() -> void:
	Game.player.hp = minf(100, Game.player.hp + 45); Game.player.stamina = 100; Game.save_game(); Game.toast.emit("Rested. Progress saved."); Game.player.changed.emit()

# ---------- environment ----------
func _env() -> void:
	env = Environment.new(); var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	sky = ShaderMaterial.new(); sky.shader = load("res://shaders/sky.gdshader"); sky.set_shader_parameter("noise_tex", load("res://assets/ui/noise.png")); var s := Sky.new(); s.sky_material = sky; s.radiance_size = Sky.RADIANCE_SIZE_128; s.process_mode = Sky.PROCESS_MODE_QUALITY; env.sky = s; env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_agx_contrast = 1.35 if "tonemap_agx_contrast" in env else 1.0
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_sky_affect = .8; env.fog_aerial_perspective = .0; env.fog_sun_scatter = .05
	env.volumetric_fog_enabled = true; env.volumetric_fog_length = 60; env.volumetric_fog_detail_spread = 1.8; env.volumetric_fog_ambient_inject = .35; env.volumetric_fog_sky_affect = .9; env.volumetric_fog_anisotropy = .35; env.volumetric_fog_temporal_reprojection_enabled = true; env.volumetric_fog_temporal_reprojection_amount = .92
	env.ssao_enabled = true; env.ssao_radius = 1.4; env.ssao_intensity = 2.2; env.ssao_power = 1.6; env.ssao_light_affect = .12
	env.glow_enabled = true; env.glow_intensity = .42; env.glow_bloom = .04; env.glow_hdr_threshold = 1.5; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if false else Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = true; env.adjustment_saturation = .84; env.adjustment_contrast = 1.05
	sun = DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 75; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.light_angular_distance = 2.0; sun.shadow_blur = 1.6; sun.light_specular = .3; sun.light_volumetric_fog_energy = .5; add_child(sun)
	# rain
	rain = GPUParticles3D.new(); rain.amount = 2600; rain.lifetime = .8; rain.preprocess = .8; rain.visibility_aabb = AABB(Vector3(-16, -16, -16), Vector3(32, 32, 32)); rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(13, 1.5, 13); pm.direction = Vector3(.10, -1, .05); pm.spread = 1.5; pm.initial_velocity_min = 15; pm.initial_velocity_max = 19; pm.gravity = Vector3(0, -6, 0); pm.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT; pm.particle_flag_align_y = true; pm.scale_min = .7; pm.scale_max = 1.3; rain.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(.011, .52); var mt := StandardMaterial3D.new(); mt.albedo_texture = load("res://assets/ui/streak.png"); mt.albedo_color = Color(.72, .80, .92, .30); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.roughness = .3; mt.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; mt.billboard_keep_scale = true; mt.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; mt.disable_receive_shadows = true; mt.backlight_enabled = true; mt.backlight = Color(.5, .55, .6); q.material = mt; rain.draw_pass_1 = q; rain.fixed_fps = 0; rain.interpolate = false; rain.local_coords = false; add_child(rain)
	rain_hf = GPUParticlesCollisionHeightField3D.new(); rain_hf.size = Vector3(34, 34, 34); rain_hf.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512; rain_hf.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED; add_child(rain_hf)
func set_preset(n: String, dur := 0.0) -> void:
	preset = n; P = PRESETS[n].duplicate()
	sun.light_color = P.sun; sun.light_energy = P.se; sun.rotation_degrees = P.dir; sky.set_shader_parameter("horizon", P.hz); sky.set_shader_parameter("zenith", P.zn); sky.set_shader_parameter("glow_col", P.glow); sky.set_shader_parameter("glow_dir", Vector3(-sin(deg_to_rad(P.dir.y)) * -1.0, .06, cos(deg_to_rad(P.dir.y))))
	env.ambient_light_sky_contribution = 0.0; env.ambient_light_color = P.ac; env.ambient_light_energy = P.amb; env.background_energy_multiplier = 1.0; env.fog_light_color = P.fog; env.fog_density = P.fd; env.fog_light_energy = 1.0; env.volumetric_fog_density = P.vf; env.volumetric_fog_albedo = Color(.84, .87, .91); env.tonemap_exposure = P.exp
	RenderingServer.global_shader_parameter_set("wetness", P.wet); RenderingServer.global_shader_parameter_set("rain_amt", P.rain); rain.amount_ratio = P.rain
	for l in get_tree().get_nodes_in_group("lamps"): l.set_meta("e", 5.0 * P.lamps); l.light_energy = 5.0 * P.lamps
	for r in get_tree().get_nodes_in_group("probes"): r.update_mode = ReflectionProbe.UPDATE_ALWAYS; r.update_mode = ReflectionProbe.UPDATE_ONCE
func apply_quality() -> void:
	var q: int = Game.cfg.quality; env.volumetric_fog_enabled = q > 0; env.ssao_enabled = q > 0; env.ssr_enabled = q > 1; env.ssr_max_steps = 40; env.ssr_fade_in = .2; env.ssr_fade_out = 1.6; rain.amount = [1200, 2600, 4200][q]; sun.directional_shadow_max_distance = [45, 75, 110][q]; sun.shadow_blur = [1.0, 1.6, 1.8][q]
	for l in get_tree().get_nodes_in_group("floods"): l.shadow_enabled = q > 1
func power(on: bool) -> void:
	for g in ["platlight", "tunlight"]: for l in refs[g]: l.visible = on; l.light_energy = l.get_meta("e") if on else 0.0; l.get_meta("tube").emission_energy_multiplier = 3.0 if on else 0.0
	for l in refs.emerg: l.visible = not on
	for r in get_tree().get_nodes_in_group("probes"): r.update_mode = ReflectionProbe.UPDATE_ALWAYS; r.update_mode = ReflectionProbe.UPDATE_ONCE
func area(p: Vector3) -> Array:
	for a in AREAS: if (a[1] as AABB).has_point(p): return a
	return ["bridge" if p.x < -2 and p.x > -150 else "street", null, .35, .05]
func _process(dt: float) -> void:
	if refs.has("rotors"):
		for r in refs.rotors.size(): refs.rotors[r].rotate_object_local(Vector3.UP, dt * (23.5 if r == 0 else -23.5))
	t += dt; var cam := get_viewport().get_camera_3d(); if not cam: return
	var c := cam.global_position; var a := area(c); var under := c.y < -.8 and a[1] != null
	if a[0] != zone_now: zone_now = a[0]; Sfx.set_space(a[2], a[3]); _amb(a[0])
	k_we.visible = not under and (c.x < 120 or a[1] == null); k_ug.visible = c.y < 3.2 and c.x > 30 and c.z < 0; k_st.visible = not under or c.y > -10.5; sun.visible = not under
	env.fog_enabled = true; env.fog_density = move_toward(env.fog_density, P.fd if a[1] == null else P.fd * (.0 if not under else .35), dt * .02); env.fog_light_energy = 1.0 if not under else .02; env.volumetric_fog_density = move_toward(env.volumetric_fog_density, P.vf if a[1] == null else (.004 if not under else .011), dt * .02); env.volumetric_fog_ambient_inject = .35 if a[1] == null else .0
	rain.emitting = not under and P.rain > .02; rain.visible = rain.emitting; rain.global_position = c + Vector3(0, 9.5, 0) - cam.global_basis.z * 5.0 * Vector3(1, 0, 1); var hp := (c / 5.0).round() * 5.0; hp.y = 12.0; if rain_hf.global_position != hp: rain_hf.global_position = hp
	for l in flicker:
		if not l.visible: continue
		var q := sin(t * 23.0 + l.position.x) + sin(t * 7.3 + l.position.z) + sin(t * 47.0); var on := 1.0 if q > -.55 else .06; l.light_energy = l.get_meta("e") * on; if l.has_meta("tube"): l.get_meta("tube").emission_energy_multiplier = 3.0 * on
	for b in beacons:
		var f := fmod(t * 1.7 + b[3], 1.0); var i0 := 1.0 if fmod(f, .16) < .08 and f < .4 else 0.0; var i1 := 1.0 if fmod(f, .16) < .08 and f > .5 and f < .9 else 0.0; b[0].light_energy = i0 * 7; b[1].light_energy = i1 * 7; b[2].albedo_color.a = (i0 + i1) * .8
	for l in get_tree().get_nodes_in_group("candles"): l.light_energy = l.get_meta("e") * (.86 + .1 * sin(t * 9 + l.position.x * 7) + .06 * sin(t * 21 + l.position.z * 5))
	if P.get("thunder", false):
		next_flash -= dt
		if next_flash < 0:
			next_flash = randf_range(16, 42); flash_v = 1.0; var d := randf_range(.6, 3.0); lightning.emit(); get_tree().create_timer(d, false).timeout.connect(func(): Sfx.ui("thunder", -3.0 - d * 2.0 - (9 if zone_now != "street" and zone_now != "bridge" else 0), randf_range(.8, 1.05), "Amb"))
	if flash_v > 0:
		flash_v = maxf(0, flash_v - dt * 2.4); var fl := flash_v * (.5 + .5 * sin(flash_v * 34)); sun.light_energy = P.se + fl * 2.6; env.ambient_light_energy = P.amb + (fl * 1.4 if a[1] == null else 0.0)
func _amb(z: String) -> void:
	var want: Dictionary = {street = {amb_rain = -9.0, amb_wind = -17.0, amb_city = -20.0}, bridge = {amb_rain = -8.0, amb_wind = -9.0, amb_river = -14.0}, flat = {amb_rain_in = -13.0, amb_room = -22.0}, shop = {amb_rain_in = -13.0, amb_hum = -24.0}, pub = {amb_rain_in = -14.0, amb_room = -22.0}, arch = {amb_rain_in = -12.0, amb_room = -20.0}, station = {amb_rain_in = -17.0, amb_tunnel = -17.0}, tube = {amb_tunnel = -9.0, amb_drip = -13.0}, park = {amb_tunnel = -14.0, amb_drip = -11.0, amb_hum = -22.0}}[z]
	for n in want: if not amb.has(n): var pl := Sfx.loop2d(self, n, -60); if pl: amb[n] = pl
	for n in amb:
		var db: float = want.get(n, -70.0)
		if n.begins_with("amb_rain") and n in want: db += linear_to_db(clampf(P.rain + .05, .05, 1.0)) * .7
		create_tween().tween_property(amb[n], "volume_db", db, 1.4)

# ---------- navigation ----------
## Doorways are narrower than the mesh can resolve, so each door carries a link across it.
func _door_links() -> void:
	NavigationServer3D.map_set_link_connection_radius(get_world_3d().navigation_map, .9)
	for n in get_children():
		if n is Door: n.link = link(n.global_transform * Vector3(n.w * .5, .1, .75), n.global_transform * Vector3(n.w * .5, .1, -.75))
	link(Vector3(125.2, -13.95, -69.4), Vector3(126.9, -14.95, -71.8)); link(Vector3(114.05, 3.45, 55.3), Vector3(114.05, 6.7, 60.5))
func link(a: Vector3, b: Vector3) -> NavigationLink3D:
	var l := NavigationLink3D.new()
	l.start_position = a
	l.end_position = b
	l.enter_cost = .3
	nav.add_child(l)
	return l
## The navigation server builds its map on a worker thread; wait until it can answer.
func nav_ready() -> void:
	var m := get_world_3d().navigation_map
	for i in 600:
		if NavigationServer3D.map_get_path(m, spots.wake, spots.wake + Vector3(-1, 0, 0), true).size() > 0: return
		await get_tree().physics_frame
	push_error("navigation map did not build")
func _nav() -> void:
	nav = NavigationRegion3D.new(); add_child(nav); NavigationServer3D.map_set_cell_size(get_world_3d().navigation_map, .2); NavigationServer3D.map_set_cell_height(get_world_3d().navigation_map, .15)
	if ResourceLoader.exists(NAV) and not Game.auto.has("bake"): nav.navigation_mesh = load(NAV); return
	var m := NavigationMesh.new(); m.cell_size = .2; m.cell_height = .15; m.agent_radius = .2; m.agent_height = 1.65; m.agent_max_climb = .45; m.agent_max_slope = 46; m.region_min_size = 3; m.edge_max_error = 1.2; m.edge_max_length = 14; m.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS; m.geometry_collision_mask = 1; m.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_EXPLICIT; m.geometry_source_group_name = "nav"; m.filter_baking_aabb = AABB(Vector3(-262, -16, -114), Vector3(526, 24, 240)); m.sample_partition_type = NavigationMesh.SAMPLE_PARTITION_LAYERS
	var t0 := Time.get_ticks_msec(); var src := NavigationMeshSourceGeometryData3D.new(); NavigationServer3D.parse_source_geometry_data(m, src, self)
	# cut the mesh at every doorway: only the door's own link crosses it, so a locked door blocks the route
	for n in get_children():
		if not n is Door: continue
		var r := PackedVector3Array()
		for c in [[-.05, -.12], [n.w + .05, -.12], [n.w + .05, .12], [-.05, .12]]: r.append(n.global_transform * Vector3(c[0], 0, c[1]))
		src.add_projected_obstruction(r, n.global_position.y - .3, 2.4, true)
	NavigationServer3D.bake_from_source_geometry_data(m, src); nav.navigation_mesh = m
	DirAccess.make_dir_recursive_absolute("res://assets/nav"); ResourceSaver.save(m, NAV, ResourceSaver.FLAG_COMPRESS); print("nav baked in ", Time.get_ticks_msec() - t0, " ms, polys ", m.get_polygon_count())

# ---------- persistence ----------
static func pid(n: Node3D) -> String: return "%d_%d_%d" % [roundi(n.position.x * 10), roundi(n.position.y * 10), roundi(n.position.z * 10)]
func serialize() -> Dictionary:
	var d := {preset = preset, doors = {}, cont = [], pick = [], glass = []}
	for n in get_children():
		if n is Door: d.doors[pid(n)] = [n.target, n.broken, n.planks, n.locked, n.hp]
		elif n is Usables.Container3 and n.searched: d.cont.append(pid(n))
		elif n is Usables.Pickup and not n.is_queued_for_deletion(): d.pick.append(pid(n))
		elif n is Usables.Glass and not n.broken: d.glass.append(pid(n))
	return d
func restore(d: Dictionary) -> void:
	if d.is_empty(): return
	for n in get_children():
		if n is Door and d.doors.has(pid(n)): n.restore(d.doors[pid(n)])
		elif n is Usables.Container3: n.searched = d.cont.has(pid(n))
		elif n is Usables.Pickup and not d.pick.has(pid(n)): n.queue_free()
		elif n is Usables.Glass and not d.glass.has(pid(n)): n.queue_free()
	set_preset(d.preset)
