extends Node
## Global state: settings, input, story flags, noise events, save data.
signal noise(pos: Vector3, radius: float, who: Node)
signal pad_changed
signal toast(text: String)
const SAVE := "user://save.json"
const CFG := "user://settings.cfg"
var cfg := {sens = 1.0, invert = false, dead = 0.15, assist = true, vib = 1.0, fov = 74.0, gore = 1.0, quality = 1, population = 1.0, master = 1.0, music = 0.8, voice = 1.0, subs = true, scale = 0.67, fps = 60, grain = true}
var flags := {}
var mode := "story"          # story, survival, explore, horde, hardcore
var mission := 1
var using_pad := false
var player: Player
var world: Node3D
var hud: CanvasLayer
var missions: Node
var infected: Array = []
var survivors: Array = []
var paused_by_ui := false
var trauma := 0.0
var stats := {kills = 0, time = 0.0, wave = 0}
var auto := {}               # command-line automation options

func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); auto[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_load_cfg(); _inputs()

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	apply_settings()

func _load_cfg() -> void:
	var c := ConfigFile.new()
	if c.load(CFG) == OK:
		for k in cfg: cfg[k] = c.get_value("s", k, cfg[k])
func save_cfg() -> void:
	var c := ConfigFile.new()
	for k in cfg: c.set_value("s", k, cfg[k])
	c.save(CFG)

func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(cfg.master, 0.001)))
	for b in [["Music", cfg.music], ["Voice", cfg.voice]]:
		var i := AudioServer.get_bus_index(b[0])
		if i >= 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(b[1], 0.001)))
	Engine.max_fps = int(cfg.fps)
	var v := get_viewport()
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_TEMPORAL if OS.get_name() == "macOS" and RenderingServer.get_rendering_device() else Viewport.SCALING_3D_MODE_FSR2
	if cfg.quality == 0: v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	v.scaling_3d_scale = cfg.scale
	v.mesh_lod_threshold = [3.0, 1.6, 1.0][cfg.quality]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][cfg.quality], true)
	v.positional_shadow_atlas_size = [1024, 2048, 4096][cfg.quality]
	if world and world.has_method("apply_quality"): world.apply_quality()

# ---------- input ----------
func _key(n: String, keys: Array, btns := [], axes := [], mouse := []) -> void:
	if not InputMap.has_action(n): InputMap.add_action(n, 0.3)
	for k in keys: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(n, e)
	for b in btns: var e := InputEventJoypadButton.new(); e.button_index = b; e.device = -1; InputMap.action_add_event(n, e)
	for a in axes: var e := InputEventJoypadMotion.new(); e.axis = a[0]; e.axis_value = a[1]; e.device = -1; InputMap.action_add_event(n, e)
	for m in mouse: var e := InputEventMouseButton.new(); e.button_index = m; InputMap.action_add_event(n, e)
func _inputs() -> void:
	_key("left", [KEY_A], [], [[0, -1.0]]); _key("right", [KEY_D], [], [[0, 1.0]]); _key("fwd", [KEY_W], [], [[1, -1.0]]); _key("back", [KEY_S], [], [[1, 1.0]])
	_key("look_l", [], [], [[2, -1.0]]); _key("look_r", [], [], [[2, 1.0]]); _key("look_u", [], [], [[3, -1.0]]); _key("look_d", [], [], [[3, 1.0]])
	_key("sprint", [KEY_SHIFT], [JOY_BUTTON_LEFT_STICK]); _key("push", [KEY_V], [JOY_BUTTON_RIGHT_STICK])
	_key("aim", [], [], [[4, 1.0]], [MOUSE_BUTTON_RIGHT]); _key("attack", [], [], [[5, 1.0]], [MOUSE_BUTTON_LEFT])
	_key("dodge", [KEY_ALT], [JOY_BUTTON_LEFT_SHOULDER]); _key("quick", [KEY_G], [JOY_BUTTON_RIGHT_SHOULDER])
	_key("jump", [KEY_SPACE], [JOY_BUTTON_A]); _key("crouch", [KEY_C, KEY_CTRL], [JOY_BUTTON_B])
	_key("interact", [KEY_E], [JOY_BUTTON_X]); _key("reload", [KEY_R], [JOY_BUTTON_X]); _key("switch", [KEY_TAB], [JOY_BUTTON_Y])
	_key("torch", [KEY_F], [JOY_BUTTON_DPAD_UP]); _key("heal", [KEY_H], [JOY_BUTTON_DPAD_DOWN])
	_key("eq_prev", [KEY_Z], [JOY_BUTTON_DPAD_LEFT], [], [MOUSE_BUTTON_WHEEL_UP]); _key("eq_next", [KEY_X], [JOY_BUTTON_DPAD_RIGHT], [], [MOUSE_BUTTON_WHEEL_DOWN])
	_key("inventory", [KEY_I], [JOY_BUTTON_TOUCHPAD, JOY_BUTTON_BACK]); _key("pause", [KEY_ESCAPE], [JOY_BUTTON_START])
	_key("lean_l", [KEY_Q]); _key("lean_r", [KEY_T])
func _input(e: InputEvent) -> void:
	var p := using_pad
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4): p = true
	elif e is InputEventKey or e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length() > 4): p = false
	if p != using_pad: using_pad = p; pad_changed.emit()
const GLYPH := {interact = ["□", "E"], reload = ["□", "R"], jump = ["✕", "SPACE"], crouch = ["○", "C"], "switch" = ["△", "TAB"], attack = ["R2", "LMB"], aim = ["L2", "RMB"], dodge = ["L1", "ALT"], quick = ["R1", "G"], push = ["R3", "V"], sprint = ["L3", "SHIFT"], torch = ["↑", "F"], heal = ["↓", "H"], inventory = ["TOUCHPAD", "I"], pause = ["OPTIONS", "ESC"], eq_next = ["→", "X"], eq_prev = ["←", "Z"]}
func glyph(a: String) -> String: return GLYPH[a][0 if using_pad else 1]

func rumble(weak: float, strong: float, t := 0.15) -> void:
	if cfg.vib <= 0.0 or not using_pad: return
	for d in Input.get_connected_joypads(): Input.start_joy_vibration(d, clampf(weak * cfg.vib, 0, 1), clampf(strong * cfg.vib, 0, 1), t)
func light(c: Color) -> void:
	if Input.has_method("set_joy_light"):
		for d in Input.get_connected_joypads(): Input.call("set_joy_light", d, c)

func make_noise(pos: Vector3, radius: float, who: Node = null) -> void: noise.emit(pos, radius, who)
func shake(a: float) -> void: trauma = minf(1.0, trauma + a)
func hard() -> float: return {hardcore = 1.5, horde = 1.1}.get(mode, 1.0)

# ---------- save ----------
## One slot for the story and one for each open mode, so a new survival run never erases the story.
func slot(m: String) -> String: return SAVE if m in ["story", "hardcore"] else "user://save_%s.json" % m
func save_game() -> void:
	if mode == "horde" or not player: return
	var f := FileAccess.open(slot(mode), FileAccess.WRITE)
	if f == null: toast.emit("The game could not be saved"); return
	f.store_string(JSON.stringify({mode = mode, mission = mission, flags = flags, player = player.serialize(), stats = stats, world = world.serialize() if world else {}}))
func latest() -> String:
	var best := ""
	for m in ["story", "survival", "explore"]:
		var s := slot(m)
		if FileAccess.file_exists(s) and (best == "" or FileAccess.get_modified_time(s) > FileAccess.get_modified_time(best)): best = s
	return best
func has_save(m := "") -> bool: return latest() != "" if m == "" else FileAccess.file_exists(slot(m))
func load_save(m := "") -> Dictionary:
	var s := latest() if m == "" else slot(m)
	if s == "" or not FileAccess.file_exists(s): return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(s))
	return d if d is Dictionary else {}
func wipe_save(m: String) -> void:
	if has_save(m): DirAccess.remove_absolute(ProjectSettings.globalize_path(slot(m)))
func reset_run() -> void:
	flags = {}; mission = 1; stats = {kills = 0, time = 0.0, wave = 0}; infected.clear(); survivors.clear(); trauma = 0
