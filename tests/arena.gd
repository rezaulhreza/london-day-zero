extends Node3D
# combat test arena. --test=rag|fight|types
var raining := false; var mgr: InfectedManager; var sheet: Image; var n := 0; var cam3: Camera3D; var cols := 5
func _box(p: Vector3, s: Vector3, c: Color, surf := "stone") -> void:
	var b := StaticBody3D.new(); b.set_meta("surf", surf); var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = s; cs.shape = sh; b.add_child(cs); var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = s; m.mesh = bm; var mt := StandardMaterial3D.new(); mt.albedo_color = c; mt.roughness = .8; m.material_override = mt; b.add_child(m); b.position = p; add_child(b)
func _ready() -> void:
	get_window().size = Vector2i(1280, 800); Game.world = self
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(.32,.35,.4); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(.7,.8,1); env.environment.ambient_light_energy = .45; env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; add_child(env)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-.9,.6,0); l.light_energy = 1.4; l.shadow_enabled = true; add_child(l)
	_box(Vector3(0,-.5,0), Vector3(80,1,80), Color(.33,.34,.35)); _box(Vector3(0,1.5,-14), Vector3(30,3,.4), Color(.4,.3,.27))
	var r := NavigationRegion3D.new(); var nm := NavigationMesh.new(); nm.vertices = PackedVector3Array([Vector3(-39,.05,-13), Vector3(39,.05,-13), Vector3(39,.05,39), Vector3(-39,.05,39)]); nm.add_polygon(PackedInt32Array([0,1,2,3])); r.navigation_mesh = nm; add_child(r)
	mgr = InfectedManager.new(); add_child(mgr); var p := Player.new(); p.position = Vector3(0,.05,6); add_child(p); p.set_yaw(0)
	cam3 = Camera3D.new(); cam3.fov = 45; add_child(cam3); sheet = Image.create(cols*480, 1200, false, Image.FORMAT_RGB8)
	await get_tree().create_timer(.5).timeout
	await call("t_" + Game.auto.get("test", "rag")); sheet.save_jpg("user://arena_%s.jpg" % Game.auto.get("test", "rag"), .9); get_tree().quit()
func snap() -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(480, 300); sheet.blit_rect(im, Rect2i(0,0,480,300), Vector2i((n%cols)*480, (n/cols)*300)); n += 1
func wait(t: float) -> void: await get_tree().create_timer(t).timeout
func third(at: Vector3, from: Vector3) -> void: cam3.global_position = from; cam3.look_at(at); cam3.make_current()
func t_rag() -> void:
	Game.player.god = true; Game.player.frozen = true
	var z := mgr.spawn(0, Vector3(0,0,0), 0, "inf_m1", 5); z.st = Infected.S.IDLE; z.t = 99; third(Vector3(0,.8,-.6), Vector3(3.4,1.6,2.2)); await wait(.4)
	z.take_hit({dmg=20.0, point=Vector3(.05,1.65,.1), dir=Vector3(-1,0,-.5), force=4.0, kind="melee", who=null}); await wait(.07); await snap(); await wait(.12); await snap()
	await wait(1.2); z.take_hit({dmg=10.0, point=z.global_position+Vector3(.05,1.3,.1), dir=Vector3(0,0,-1), force=9.0, kind="push", who=null})
	for k in 6: await wait(.13); await snap()
	await wait(1.6); await snap(); print("state ", z.st, " t ", z.t, " spd ", z.rag.speed() if z.rag else -1)
	while z.st == Infected.S.RAGDOLL: await wait(.05)
	print("getup ", z.st); await snap()
	for k in 4: await wait(.36); await snap()
	print("after ", z.st); z.take_hit({dmg=300.0, point=z.global_position+Vector3(.02,1.65,.1), dir=Vector3(.2,0,-1), force=5.0, kind="bullet", who=null})
	for k in 4: await wait(.22); third(z.rag.pelvis().global_position if z.rag else z.global_position, z.global_position+Vector3(3,1.6,2)); await snap()
	await wait(2.5); await snap()
func t_types() -> void:
	Game.player.god = true; Game.player.frozen = true; Game.player.global_position = Vector3(0,.05,12)
	for k in 5: mgr.spawn(k, Vector3(-4+k*2,0,2), 0, "", k+3)
	third(Vector3(0,.9,2), Vector3(0,1.7,10)); await wait(.5); await snap()
	for z in Game.infected: z.wake(.1); z.target = Game.player; z.alert = 1; z.last_seen = Game.player.global_position; z._go(Infected.S.CHASE, 0)
	for k in 9: await wait(.35); third(Vector3(0,.9,5), Vector3(6,1.7,12)); await snap()
	for z in Game.infected: print(z.kind, " st ", z.st, " d ", z.dist, " v ", z.velocity.length(), " an ", z.anim.current_animation)
func t_fight() -> void:
	var p := Game.player; p.add("cricket_bat"); p.god = true; mgr.spawn(0, Vector3(-.2,0,3.9), 0, "inf_f2", 3); mgr.spawn(0, Vector3(1.6,0,1), 0, "inf_m3", 8); await wait(.6); await snap()
	p.swing(false); for k in 5: await wait(.09); await snap()
	await wait(.8); p.swing(true); for k in 4: await wait(.12); await snap()
	await wait(.8); p.add("pistol", 13); await wait(.7); await snap(); p.vm.aim = 1; Input.action_press("aim"); await wait(.6); await snap(); p.fire(); await wait(.03); await snap(); Input.action_release("aim")
	p.torch_has = true; p.toggle_torch(); p.add("pipe"); await wait(1.2); await snap(); p.pitch = -1.1; await wait(.4); await snap(); p.pitch = 0
	for z in Game.infected: print(z.st, " d ", z.dist, " hp ", z.hp)
	if Game.infected.size() > 0: p.grabbed(Game.infected[0]); Game.infected[0].st = Infected.S.GRAB; await wait(.8); await snap(); await wait(.5); await snap(); p.release_grab(true); await wait(.4); await snap()
