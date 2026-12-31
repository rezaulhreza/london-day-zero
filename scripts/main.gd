extends Node3D
## Entry point: loads the city, shows the title over the live world, starts, restores and ends runs.
static var boot := {}
var menus: Menus
var hud: Hud
var world: LondonWorld
var music: Music
var missions: Missions
var cam: Camera3D
var playing := false
var cam_t := 0.0
var shot := 0
const SHOTS := [
	[Vector3(-14, 3.2, 4.6), Vector3(-34, 3.6, 3.4), Vector3(-190, 14, 10)],
	[Vector3(118, 2.0, -5.0), Vector3(106, 2.2, -4.2), Vector3(40, 5, 2)],
	[Vector3(150, 2.0, 97.6), Vector3(138, 2.1, 97.0), Vector3(70, 6, 100)],
]

func _ready() -> void:
	name = "Main"
	process_mode = PROCESS_MODE_ALWAYS
	get_tree().paused = false
	menus = Menus.new()
	menus.main = self
	add_child(menus)
	menus.loading()
	if Game.auto.has("smoke") and not get_tree().root.has_node("Smoke"): get_tree().root.add_child.call_deferred(load("res://tests/smoke.gd").new())
	if Game.auto.has("idle") and ResourceLoader.exists("res://tests/idle.gd"): add_child(load("res://tests/idle.gd").new())
	if Game.auto.has("bot") and ResourceLoader.exists("res://tests/bot.gd"): add_child(load("res://tests/bot.gd").new())
	await get_tree().process_frame
	await get_tree().process_frame
	Kit.warm()
	while not Kit.warm_done():
		menus.bar.value = Kit.warm_progress() * .85
		await get_tree().process_frame
	menus.bar.value = .88
	await get_tree().process_frame
	await get_tree().process_frame
	Chars.setup()
	world = LondonWorld.new()
	world.process_mode = PROCESS_MODE_PAUSABLE
	add_child(world)
	menus.bar.value = .96
	await get_tree().process_frame
	music = Music.new()
	add_child(music)
	hud = Hud.new()
	add_child(hud)
	hud.on = false
	await world.nav_ready()
	menus.bar.value = 1.0
	if Game.auto.has("mode"): boot = {mode = Game.auto.mode, mission = int(Game.auto.get("mission", "1"))}
	var b := boot
	boot = {}
	if b.is_empty(): _title()
	else: _begin(b)

func _title() -> void:
	Game.reset_run()
	world.set_preset("final")
	cam = Camera3D.new()
	cam.fov = 58
	cam.far = 900
	add_child(cam)
	cam.make_current()
	_frame()
	music.set_cue("title")
	menus.title()
	hud.fade_in(2.5)

func _frame() -> void:
	var s: Array = SHOTS[shot]
	var k := smoothstep(0.0, 1.0, cam_t / 26.0)
	cam.global_position = (s[0] as Vector3).lerp(s[1], k) + Vector3(0, sin(cam_t * .7) * .02, 0)
	cam.look_at(s[2])

func _process(dt: float) -> void:
	if cam and not playing:
		cam_t += dt
		if cam_t > 24 and hud.fade_to == 0.0: hud.fade_out(1.6)
		if cam_t > 26:
			cam_t = 0
			shot = (shot + 1) % SHOTS.size()
			hud.fade_in(1.6)
		_frame()
	if playing and not get_tree().paused: Game.stats.time += dt

func goal_text() -> String: return ("Current goal: " + hud.obj) if hud and hud.obj != "" else ""

func _reload(b: Dictionary) -> void:
	boot = b
	get_tree().paused = false
	Sfx.hush()
	Game.player = null
	Game.hud = null
	Game.world = null
	get_tree().reload_current_scene.call_deferred()

func start_run(m: String) -> void:
	Game.wipe_save(m)
	if playing: _reload({mode = m, mission = 1})
	else: _begin({mode = m, mission = 1})
func continue_run() -> void:
	var m := Game.mode if playing else ""
	if Game.load_save(m).is_empty(): to_title(); return
	if playing: _reload({save = m})
	else: _begin({save = m})
func to_title() -> void: _reload({})

func _begin(b: Dictionary) -> void:
	hud.fade = 1.0
	hud.fade_to = 1.0
	Game.reset_run()
	var d := {}
	if b.has("save"): d = Game.load_save(b.save)
	Game.mode = d.get("mode", b.get("mode", "story"))
	Game.mission = int(d.get("mission", b.get("mission", 1)))
	if not d.is_empty():
		Game.flags = d.flags
		Game.stats = d.stats
	playing = true
	var p := Player.new()
	p.process_mode = PROCESS_MODE_PAUSABLE
	p.position = world.spots.wake
	world.add_child(p)
	p.died.connect(_dead)
	if cam: cam.queue_free(); cam = null
	p.cam.make_current()
	menus.close()
	hud.on = true
	music.set_cue("auto")
	missions = Missions.new()
	missions.main = self
	missions.process_mode = PROCESS_MODE_PAUSABLE
	add_child(missions)
	missions.begin(d)

func _dead() -> void:
	if not playing: return
	music.sting()
	if missions: missions.over = true
	await get_tree().create_timer(2.2).timeout
	hud.fade_out(1.6)
	await get_tree().create_timer(1.8).timeout
	if Game.mode == "hardcore": Game.wipe_save(Game.mode)
	hud.fade = .75
	hud.fade_to = .75
	menus.dead(missions.death_text() if missions else "")

func finish(kind: String, head: String, body: String, rows: Array) -> void:
	playing = false
	Game.wipe_save(Game.mode)
	music.set_cue("end")
	menus.ending(head, body, rows)
	hud.layer = menus.layer + 1 # the closing words stay readable
	Game.flags.ending = kind
