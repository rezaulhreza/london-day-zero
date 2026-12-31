extends Node3D
# contact sheet of first-person poses. args: --set=hold|act
func _ready():
	get_window().size = Vector2i(1280, 800); Engine.max_fps = 0
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(.35,.38,.42); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(.8,.85,1); env.environment.ambient_light_energy = .5; add_child(env)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-.8,.5,0); l.light_energy = 1.3; add_child(l)
	var cam := Camera3D.new(); cam.fov = 68; cam.near = .03; add_child(cam); cam.make_current()
	var v := ViewModel.new(); cam.add_child(v)
	var S := []
	if Game.auto.get("set", "hold") == "hold":
		for w in ["pipe","crowbar","cricket_bat","fire_axe","pistol","shotgun","l85","rpg","m67","molotov","fists"]: S.append([w,""])
		for w in ["pistol","shotgun","l85","rpg"]: S.append([w,"aim"])
		S.append(["pipe","torch"])
	elif Game.auto.get("set") == "close":
		for w in ["pipe","cricket_bat","pistol","shotgun","l85","fists"]: S.append([w,"c0"]); S.append([w,"c1"])
		S.append(["pipe","t0"]); S.append(["pipe","t1"]); S.append(["pistol","aim"]); S.append(["shotgun","aim"])
	elif Game.auto.get("set") == "gun":
		var gw: String = Game.auto.w
		for q in ["", "aim", "sprint", "turn", "down"]: S.append([gw, q])
		for q in 7: S.append([gw, "reload", (.20 + q * .085) * (1.7 if gw == "pistol" else 2.4)])
	elif Game.auto.get("set") == "rel":
		for q in [.3, .6, .9, 1.1, 1.3, 1.5, 1.7, 2.0]: S.append(["shotgun", "reload", q])
		for q in [.3, .6, .9, 1.2]: S.append(["pistol", "reload", q])
	else: S = [["cricket_bat","right",.2],["cricket_bat","right",.33],["cricket_bat","right",.45],["fire_axe","over",.3],["fire_axe","over",.42],["fire_axe","over",.52],["pipe","left",.22],["pipe","left",.3],["pipe","block"],["fists","punch_r",.1],["fists","block"],["fists","push"],["fists","grab"],["pistol","reload",.6],["shotgun","reload",1.0],["pipe","heal"]]
	var sheet := Image.create(1920, 1200, false, Image.FORMAT_RGB8); var i := 0
	for s in S:
		v.equip(s[0]); v.low = 0; v.aim = 0; v.block = 0; v.torch_on = false; v.grab_on = false; v.push_t = -1; v.rel_t = -1; v.use_t = -1; v.clip_on = false; v.grab = 0
		for k in 60: v.update(.033, Vector2.ZERO, 0)
		match s[1]:
			"aim": v.aim = 1
			"sprint": v.sprint = 1; for k in 40: v.update(.016, Vector2.ZERO, 5.5)
			"turn": for k in 12: v.update(.016, Vector2(8, 5), 2)
			"down": v.low = .45; v.update(.016, Vector2.ZERO, 0)
			"torch": v.torch_on = true
			"block": v.block = 1
			"push": v.push_t = 0; for k in 10: v.update(.016, Vector2.ZERO, 0)
			"grab": v.grab_on = true
			"reload": v.reload(1.7 if s[0]=="pistol" else 2.4); for k in int(s[2]/.016): v.update(.016, Vector2.ZERO, 0)
			"heal": v.use_t = 0; for k in 30: v.update(.016, Vector2.ZERO, 0)
			"right","left","over","punch_r": v.swing(s[1], Items.W[s[0]]); for k in int(s[2]/.008): v.update(.008, Vector2.ZERO, 0)
		if s[1] in ["aim","torch","block","grab"]: for k in 60: v.update(.033, Vector2.ZERO, 0)
		cam.position = Vector3.ZERO; v.top_level = true; v.global_transform = Transform3D(); cam.rotation = Vector3.ZERO; cam.fov = 68
		if s[1].length() == 2:
			if s[1][0] == "t": v.torch_on = true
			if s[0] == "fists": v.block = 1
			for k in 60: v.update(.033, Vector2.ZERO, 0)
			var c: Vector3 = (v.lh if s[1][0] == "t" else v.rh) * Vector3(0,.07,0); cam.fov = 50; cam.position = c + (Vector3(-.28,.1,-.05) if s[1][1] == "0" else Vector3(.12,.2,-.25)); cam.look_at(c)
		for k in 3: await get_tree().process_frame
		var im := get_viewport().get_texture().get_image(); im = im.get_region(Rect2i(160, 200, 960, 600)) if Game.auto.get("set") == "gun" else im; im.resize(480, 300); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0,0,480,300), Vector2i((i%4)*480, (i/4)*300)); i += 1
	sheet.save_jpg("user://vm_%s%s.jpg" % [Game.auto.get("set","hold"), Game.auto.get("w", "")], .9); get_tree().quit()
