extends Node3D
# orthographic side / top sheets of the raw weapon models with a 10 cm grid
func _ready():
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(.55,.6,.65); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE; env.environment.ambient_light_energy = .7; add_child(env)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-.8,.5,0); add_child(l)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 4.6; cam.position = Vector3(3.4,-1.75,10); add_child(cam); cam.make_current()
	var i := 0
	for w in ["cricket_bat","crowbar_01","fire_axe","service_pistol","shotgun","l85","m67","rpg","molotov","vintage_flashlight"]:
		for v in 2:
			var n: Node3D = load("res://assets/models/%s/%s.gltf" % [w,w]).instantiate(); add_child(n)
			n.position = Vector3((i%5)*1.7, -(i/5)*2.2 - v*1.0, 0); 
			if w in ["l85"]: n.rotation = Vector3(0, v*PI/2, 0)
			elif w in ["rpg","vintage_flashlight","crowbar_01"]: n.rotation = Vector3(0, PI/2 + v*PI/2, 0)
			else: n.rotation = Vector3(v*PI/2,0,0)
			for k in 11:
				for ax in 2:
					var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.004,1,.001) if ax==0 else Vector3(1,.004,.001); m.mesh = b; var mt := StandardMaterial3D.new(); mt.shading_mode = 0; mt.albedo_color = Color(1,0,0) if k==5 else Color(.3,.3,.3); m.material_override = mt; add_child(m); m.position = n.position + (Vector3(-.5+k*.1,0,-1) if ax==0 else Vector3(0,-.5+k*.1,-1))
		i += 1
	for k in 20: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg("user://weap.jpg", .9); get_tree().quit()
