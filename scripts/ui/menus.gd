class_name Menus
extends CanvasLayer
## Every menu: title, modes, settings, pause, inventory and map, choices, death and endings.
signal chosen(i: int)
var main: Node
var root: Control
var screen := ""
var stack := []
var bar: ProgressBar
var load_label: Label
var map_mode := false
var sel_item := ""
var cv: Control
var opened := 0.0

func _ready() -> void:
	layer = 20
	process_mode = PROCESS_MODE_ALWAYS
	for a in [["ui_up", JOY_BUTTON_DPAD_UP], ["ui_down", JOY_BUTTON_DPAD_DOWN], ["ui_left", JOY_BUTTON_DPAD_LEFT], ["ui_right", JOY_BUTTON_DPAD_RIGHT], ["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var e := InputEventJoypadButton.new()
		e.button_index = a[1]
		e.device = -1
		if not InputMap.action_has_event(a[0], e): InputMap.action_add_event(a[0], e)

func is_open() -> bool: return screen != ""

func _new(n: String, dim := .0) -> void:
	if root: root.queue_free()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = Style.theme()
	add_child(root)
	screen = n
	opened = 0.0
	cv = null
	if dim > 0:
		var c := ColorRect.new()
		c.color = Color(.01, .013, .018, dim)
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(c)
	Game.paused_by_ui = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close() -> void:
	if root: root.queue_free(); root = null
	screen = ""
	stack.clear()
	Game.paused_by_ui = false
	get_tree().paused = false
	if not Game.auto.has("test"): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _shade(w := 760.0) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(.01, .013, .018, .94))
	g.set_color(1, Color(.01, .013, .018, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	var r := TextureRect.new()
	r.texture = gt
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	r.offset_right = w * 1.6
	root.add_child(r)

func _col(x: float, y: float, w := 520.0, sep := 4) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.position = Vector2(x, y)
	v.custom_minimum_size.x = w
	v.add_theme_constant_override("separation", sep)
	root.add_child(v)
	return v

func _btn(v: Control, text: String, f: Callable, on := true) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = not on
	b.focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE
	b.pressed.connect(func(): Sfx.ui("click", -8); f.call())
	b.focus_entered.connect(func(): if opened > .1: Sfx.ui("click", -20, 1.4))
	b.mouse_entered.connect(func(): if on: b.grab_focus())
	v.add_child(b)
	return b

func _focus(b: Control) -> void: b.grab_focus.call_deferred()
func _head(t: String, y := 150.0) -> void:
	var l := Style.label(t, 68, Style.bold)
	l.position = Vector2(118, y)
	root.add_child(l)

func _hints(list: Array) -> void:
	var h := Control.new()
	h.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	h.position = Vector2(140, -70)
	root.add_child(h)
	h.draw.connect(func():
		var x := 0.0
		for q in list:
			x += Style.glyph(h, q[0], Vector2(x + 16, 0), 18) + 12
			x += Style.text(h, q[1], Vector2(x, 9), 25, Style.DIM) + 34)
	Game.pad_changed.connect(h.queue_redraw)

# ---------- loading and title ----------
func loading() -> void:
	_new("loading", 1.0)
	var l := Style.label("LONDON: DAY ZERO", 104, Style.bold)
	l.position = Vector2(118, 420)
	root.add_child(l)
	load_label = Style.label("Day 14. One evacuation left.", 32, Style.regular, Style.DIM)
	load_label.position = Vector2(124, 545)
	root.add_child(load_label)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.position = Vector2(124, 620)
	bar.custom_minimum_size = Vector2(520, 5)
	bar.add_theme_stylebox_override("background", Style.box(Color(1, 1, 1, .12)))
	bar.add_theme_stylebox_override("fill", Style.box(Style.RED))
	bar.max_value = 1.0
	root.add_child(bar)

func title() -> void:
	_new("title")
	_shade(800)
	var l := Style.label("LONDON:\nDAY ZERO", 132, Style.bold)
	l.add_theme_constant_override("line_spacing", -34)
	l.position = Vector2(118, 170)
	root.add_child(l)
	var v := _col(110, 560)
	var first: Button
	if Game.has_save():
		first = _btn(v, "Continue", func(): main.continue_run())
	var n := _btn(v, "New story", func(): start("story", title))
	if not first: first = n
	_btn(v, "Other modes", modes)
	_btn(v, "Settings", func(): settings(title))
	_btn(v, "Controls", func(): controls(title))
	_btn(v, "Quit", func(): get_tree().quit())
	_hints([["jump", "Select"], ["crouch", "Back"]])
	_focus(first)

## Ask before a new run replaces saved progress.
func start(m: String, back: Callable) -> void:
	if m == "horde" or not Game.has_save(m): main.start_run(m); return
	_new("confirm")
	_shade(1000)
	stack = [back]
	_head("Start again?")
	var l := Style.label("You have a saved game. A new run replaces it.", 32, Style.regular, Style.DIM)
	l.position = Vector2(140, 290)
	root.add_child(l)
	var v := _col(110, 380, 640)
	var k := _btn(v, "Keep my save", back)
	_btn(v, "Start a new run", func(): main.start_run(m))
	_hints([["jump", "Select"], ["crouch", "Back"]])
	_focus(k)

func modes() -> void:
	_new("modes")
	_shade(1000)
	_head("Other modes")
	var v := _col(110, 280, 640, 2)
	var d := Style.label("", 28, Style.regular, Style.DIM)
	var list := [
		["Hardcore story", "hardcore", "The full story. Infected hit harder. One death ends the run and deletes the save."],
		["Endless survival", "survival", "Start in the railway arch with a pipe. Scavenge, barricade and see how many nights you last."],
		["Horde", "horde", "Hold the Lamplighter pub against waves. Supplies arrive between waves."],
		["Free exploration", "explore", "Walk through the city with the story switched off. Fewer infected."]]
	var f: Button
	for q in list:
		var b := _btn(v, q[0], func(): start(q[1], modes))
		b.focus_entered.connect(func(): d.text = q[2])
		if not f: f = b
	_btn(v, "Back", title)
	d.position = Vector2(140, 640)
	d.custom_minimum_size.x = 640
	d.autowrap_mode = TextServer.AUTOWRAP_WORD
	root.add_child(d)
	_hints([["jump", "Select"], ["crouch", "Back"]])
	_focus(f)

# ---------- settings ----------
func settings(back: Callable) -> void:
	_new("settings", .0 if not get_tree().paused else .72)
	if not get_tree().paused: _shade(1150)
	stack = [back]
	_head("Settings", 90)
	var l := _col(110, 200, 660, 0)
	var r := _col(830, 200, 660, 0)
	var f := _opt(l, "Picture quality", "quality", [0, 1, 2], ["Performance", "Balanced", "High"])
	_opt(l, "Render scale", "scale", [.5, .58, .67, .77, 1.0], ["50%", "58%", "67%", "77%", "100%"])
	_opt(l, "Frame limit", "fps", [30, 60, 120], ["30", "60", "120"])
	_opt(l, "Infected population", "population", [.5, .75, 1.0, 1.25], ["Low", "Reduced", "Normal", "High"])
	_opt(l, "Gore", "gore", [0.0, .5, 1.0], ["Off", "Reduced", "Full"])
	_opt(l, "Film grain", "grain", [false, true], ["Off", "On"])
	_opt(l, "Field of view", "fov", [65.0, 70.0, 74.0, 80.0, 86.0, 92.0], ["65", "70", "74", "80", "86", "92"])
	_opt(r, "Look sensitivity", "sens", [.5, .7, .85, 1.0, 1.2, 1.4, 1.7, 2.0], ["1", "2", "3", "4", "5", "6", "7", "8"])
	_opt(r, "Invert look", "invert", [false, true], ["Off", "On"])
	_opt(r, "Stick dead zone", "dead", [.08, .12, .15, .2, .28], ["8%", "12%", "15%", "20%", "28%"])
	_opt(r, "Aim assist", "assist", [false, true], ["Off", "On"])
	_opt(r, "Vibration", "vib", [0.0, .5, 1.0], ["Off", "Half", "Full"])
	_opt(r, "Subtitles", "subs", [false, true], ["Off", "On"])
	_opt(r, "Volume", "master", [0.0, .2, .4, .6, .8, 1.0], ["0", "2", "4", "6", "8", "10"])
	_opt(r, "Music", "music", [0.0, .2, .4, .6, .8, 1.0], ["0", "2", "4", "6", "8", "10"])
	_opt(r, "Voices", "voice", [0.0, .2, .4, .6, .8, 1.0], ["0", "2", "4", "6", "8", "10"])
	var b := _btn(_col(110, 860, 300), "Back", back)
	b.focus_neighbor_top = f.get_path()
	_hints([["eq_prev", "Change"], ["eq_next", ""], ["crouch", "Back"]])
	_focus(f)

func _opt(v: Control, name_: String, key: String, vals: Array, texts: Array) -> Button:
	var b := Button.new()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = name_
	v.add_child(b)
	var val := Style.label("", 30, Style.medium)
	val.set_anchors_preset(Control.PRESET_FULL_RECT)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val.offset_right = -20
	b.add_child(val)
	var idx := func() -> int:
		var best := 0
		for i in vals.size():
			if absf(float(vals[i]) - float(Game.cfg[key])) < absf(float(vals[best]) - float(Game.cfg[key])): best = i
		return best
	var show_ := func(): val.text = "‹  %s  ›" % texts[idx.call()]
	show_.call()
	var step := func(d: int):
		Game.cfg[key] = vals[posmod(idx.call() + d, vals.size())]
		show_.call()
		Game.apply_settings()
		Game.save_cfg()
		Sfx.ui("click", -10)
	b.pressed.connect(func(): step.call(1))
	b.mouse_entered.connect(b.grab_focus)
	b.gui_input.connect(func(e: InputEvent):
		if e.is_action_pressed("ui_left"): step.call(-1); b.accept_event()
		elif e.is_action_pressed("ui_right"): step.call(1); b.accept_event())
	return b

func controls(back: Callable) -> void:
	_new("controls", .0 if not get_tree().paused else .72)
	if not get_tree().paused: _shade(1150)
	stack = [back]
	_head("Controls", 90)
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(c)
	c.draw.connect(func():
		var list := [["sprint", "Sprint"], ["crouch", "Crouch"], ["jump", "Jump, vault, climb"], ["dodge", "Dodge"], ["attack", "Attack or fire. Hold for a heavy swing"], ["aim", "Aim or block"], ["push", "Push away"], ["reload", "Reload"], ["interact", "Use, search, break free"], ["switch", "Next weapon"], ["quick", "Quick equipment"], ["torch", "Torch"], ["heal", "Quick heal"], ["inventory", "Bag and map"], ["pause", "Pause"]]
		for i in list.size():
			var p := Vector2(190 + (i / 8) * 720, 250 + (i % 8) * 68)
			Style.glyph(c, list[i][0], p, 23)
			Style.text(c, list[i][1], p + Vector2(76, 11), 30, Style.INK)
		Style.text(c, "Move with the left stick and look with the right stick." if Game.using_pad else "Move with W A S D and look with the mouse. Lean with Q and T.", Vector2(150, 830), 28, Style.DIM)
		if Game.using_pad: Style.text(c, "To lean: crouch, hold L2 and move the left stick to one side.", Vector2(150, 868), 28, Style.DIM))
	Game.pad_changed.connect(c.queue_redraw)
	_focus(_btn(_col(110, 920, 300), "Back", back))

# ---------- pause ----------
func pause() -> void:
	_new("pause", .55)
	get_tree().paused = true
	_shade(700)
	_head("Paused", 220)
	var v := _col(110, 350)
	var f := _btn(v, "Resume", close)
	_btn(v, "Load last checkpoint", func(): main.continue_run(), Game.has_save(Game.mode) and Game.mode != "hardcore")
	_btn(v, "Settings", func(): settings(pause))
	_btn(v, "Controls", func(): controls(pause))
	_btn(v, "Quit to title", func(): main.to_title())
	var l := Style.label(main.goal_text(), 30, Style.regular, Style.DIM)
	l.position = Vector2(140, 740)
	root.add_child(l)
	_hints([["jump", "Select"], ["crouch", "Resume"]])
	_focus(f)

# ---------- choices ----------
func choose(q: String, opts: Array) -> int:
	_new("choice", .35)
	get_tree().paused = true
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.custom_minimum_size.x = 700
	v.offset_left = -350
	v.offset_right = 350
	v.offset_top = 90
	root.add_child(v)
	var l := Style.label(q, 38, Style.bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(l)
	var f: Button
	for i in opts.size():
		var b := _btn(v, opts[i], func(): chosen.emit(i))
		if not f: f = b
	_focus(f)
	if Game.auto.has("test"): _auto_choose.call_deferred()
	var r: int = await chosen
	close()
	return r
func _auto_choose() -> void:
	await get_tree().create_timer(.3).timeout
	if screen == "choice": chosen.emit(int(Game.auto.get("choice", "0")))

# ---------- death and endings ----------
func dead(reason: String) -> void:
	_new("dead", .55)
	var hc := Game.mode == "hardcore"
	var l := Style.label("You died" if not hc else "You died. The run is over", 96, Style.bold)
	l.position = Vector2(118, 300)
	root.add_child(l)
	var m := int(Game.stats.time) / 60
	var d := Style.label(reason + ("\n%d killed. %d minutes survived." % [Game.stats.kills, m]), 32, Style.regular, Style.DIM)
	d.position = Vector2(126, 425)
	root.add_child(d)
	var v := _col(110, 560)
	var f: Button
	if not hc and Game.has_save(Game.mode) and Game.mode != "horde": f = _btn(v, "Load last checkpoint", func(): main.continue_run())
	var g := _btn(v, "Start again", func(): main.start_run(Game.mode))
	_btn(v, "Quit to title", func(): main.to_title())
	_focus(f if f else g)

func ending(head: String, body: String, rows: Array) -> void:
	_new("ending", .93)
	var l := Style.label(head, 96, Style.bold)
	l.position = Vector2(118, 200)
	root.add_child(l)
	var b := Style.label(body, 34, Style.regular, Color(Style.INK, .8))
	b.position = Vector2(124, 330)
	b.custom_minimum_size.x = 860
	b.autowrap_mode = TextServer.AUTOWRAP_WORD
	root.add_child(b)
	var v := _col(124, 520, 700, 6)
	for r in rows: v.add_child(Style.label(r[0], 32, Style.medium, r[1]))
	var c := _col(110, 900)
	_focus(_btn(c, "Quit to title", func(): main.to_title()))

# ---------- bag and map ----------
func inventory(map := false) -> void:
	var p := Game.player
	if not is_instance_valid(p) or not p.alive: return
	_new("inventory", .80)
	get_tree().paused = true
	map_mode = map
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(110, 90)
	root.add_child(tabs)
	var tb := _btn(tabs, "Bag", func(): inventory(false))
	var tm := _btn(tabs, "Map", func(): inventory(true))
	for q in [[tb, not map], [tm, map]]:
		q[0].add_theme_font_size_override("font_size", 52)
		if q[1]: q[0].add_theme_color_override("font_color", Style.INK)
	if map:
		cv = Control.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.draw.connect(_draw_map)
		root.add_child(cv)
		_hints([["dodge", "Bag"], ["crouch", "Close"]])
		_focus(tm)
		return
	var v := _col(110, 210, 640, 0)
	var info := Style.label("", 30, Style.regular, Style.DIM)
	info.position = Vector2(860, 560)
	info.custom_minimum_size.x = 620
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	root.add_child(info)
	var big := Style.label("", 44, Style.bold)
	big.position = Vector2(860, 490)
	root.add_child(big)
	var pic := TextureRect.new()
	pic.position = Vector2(860, 200)
	pic.size = Vector2(280, 280)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(pic)
	var f: Button
	var ids := p.items.keys()
	ids.sort_custom(func(a, b): return ["weapon", "med", "food", "use", "ammo", "key"].find(Items.DB[a].kind) < ["weapon", "med", "food", "use", "ammo", "key"].find(Items.DB[b].kind))
	for id in ids:
		var d: Dictionary = Items.DB[id]
		var b := _btn(v, d.n, func():
			if d.kind == "weapon": p.equip(id); close()
			elif p.use_item(id): p.heal_busy = 0; inventory(false)
			else: Sfx.ui("dry", -8))
		var c := Style.label("%d / %d" % [p.items[id], d.max] if d.kind != "key" else "", 28, Style.regular, Style.DIM)
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		c.offset_right = -20
		b.add_child(c)
		b.focus_entered.connect(func(): big.text = d.n; info.text = d.d; pic.texture = _icon(id))
		if not f: f = b
	if ids.is_empty():
		var e := Style.label("Your bag is empty.", 32, Style.regular, Style.DIM)
		v.add_child(e)
	var st := _col(860, 700, 620, 4)
	for q in [["Health", p.hp], ["Food", p.hunger], ["Water", p.thirst], ["Infection", p.infection], ["Torch battery", p.battery]]:
		var h := HBoxContainer.new()
		var a := Style.label(q[0], 27, Style.regular, Style.DIM)
		a.custom_minimum_size.x = 200
		h.add_child(a)
		var pb := ProgressBar.new()
		pb.show_percentage = false
		pb.value = q[1]
		pb.custom_minimum_size = Vector2(300, 8)
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pb.add_theme_stylebox_override("background", Style.box(Color(1, 1, 1, .12)))
		pb.add_theme_stylebox_override("fill", Style.box(Style.RED if q[0] == "Infection" or q[1] < 28 else Color(.8, .82, .8)))
		h.add_child(pb)
		st.add_child(h)
	_hints([["jump", "Use"], ["quick", "Map"], ["crouch", "Close"]])
	_focus(f if f else tb)

func _icon(id: String) -> Texture2D:
	var f := "res://assets/ui/icon_%s.png" % id
	return load(f) if ResourceLoader.exists(f) else null

func _draw_map() -> void:
	var sz := cv.size
	var k := minf((sz.x - 240) / 560.0, (sz.y - 330) / 260.0)
	var o := Vector2(sz.x * .5 - 5 * k, sz.y * .52 + 0 * k)
	var P := func(x: float, z: float) -> Vector2: return o + Vector2(x, z) * k
	var R := func(x0: float, z0: float, x1: float, z1: float, c: Color): cv.draw_rect(Rect2(P.call(x0, z0), Vector2(x1 - x0, z1 - z0) * k), c)
	R.call(-275, -125, 285, 130, Color(.09, .10, .11, .95))
	R.call(-150, -125, 0, 130, Color(.10, .16, .20))
	var bl := Color(.17, .18, .19)
	for b in [[2, -98, 46, -9], [62, -86, 146, -9], [160, -86, 244, -9], [2, 9, 46, 90], [62, 9, 146, 90], [160, 9, 244, 90], [2, 103, 283, 128], [2, -123, 283, -100], [-273, -123, -152, -14], [-273, 14, -152, 128], [260, -86, 283, -9], [260, 9, 283, 90]]: R.call(b[0], b[1], b[2], b[3], bl)
	var hi := Color(.27, .27, .27)
	for b in [[64, -30, 90, -10.5], [112, 62, 144.5, 88.5], [163, 74.5, 189, 88.5], [63.5, 104.5, 82, 118], [9, -60, 44, -13], [90, -112, 100, -100], [162, -67, 212, -20]]: R.call(b[0], b[1], b[2], b[3], hi)
	R.call(-152, -7, 2, 7, Color(.23, .24, .25))
	var names := [["Westminster Bridge", -75, -11], ["Bridge Road", 200, 3], ["Marsh Lane", 215, 98.5], ["The Cut", 215, -91], ["Marsh Gate station", 77, -19], ["Fairway", 128, 77], ["Albany Mansions", 176, 83], ["The Lamplighter", 73, 112], ["Army camp", 26, -36], ["Railway arch", 95, -105], ["Car park", 187, -42], ["River Thames", -75, 60], ["Parliament", -215, 60], ["Evacuation point", -225, 1]]
	for n in names: Style.text(cv, n[0], P.call(n[1], n[2]), 21, Style.DIM, null, 1)
	var w = Game.hud.where() if Game.hud else null
	if w != null:
		var q: Vector2 = P.call(w.x, w.z)
		cv.draw_circle(q, 9, Style.RED)
		cv.draw_arc(q, 15 + sin(opened * 4) * 3, 0, TAU, 32, Style.RED, 2, true)
	for s in Game.survivors:
		if is_instance_valid(s) and s.alive and s.id != "soldier" and s.mode != Survivor.M.POST: cv.draw_circle(P.call(s.global_position.x, s.global_position.z), 5, Color(.6, .8, .9))
	var pl := Game.player
	var c: Vector2 = P.call(pl.global_position.x, pl.global_position.z)
	var f := Vector2(-sin(pl.yaw), -cos(pl.yaw))
	var s := f.orthogonal()
	cv.draw_colored_polygon(PackedVector2Array([c + f * 15, c - f * 9 + s * 9, c - f * 4, c - f * 9 - s * 9]), Style.INK)
	Style.text(cv, Game.hud.obj if Game.hud else "", Vector2(130, sz.y - 120), 32, Style.INK)
	if pl.global_position.y < -3: Style.text(cv, "You are below street level", Vector2(130, sz.y - 160), 26, Style.AMBER)

func _process(dt: float) -> void:
	opened += dt
	if cv: cv.queue_redraw()

func _input(e: InputEvent) -> void:
	if opened < .12 or e.is_echo(): return
	match screen:
		"": 
			if not main.playing or not is_instance_valid(Game.player) or not Game.player.alive: return
			if Game.hud and not Game.hud.note.is_empty(): return
			if e.is_action_pressed("pause"): pause(); get_viewport().set_input_as_handled()
			elif e.is_action_pressed("inventory"): inventory(false); get_viewport().set_input_as_handled()
		"pause":
			if e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel"): close(); get_viewport().set_input_as_handled()
		"inventory":
			if e.is_action_pressed("inventory") or e.is_action_pressed("ui_cancel"): close(); get_viewport().set_input_as_handled()
			elif e.is_action_pressed("quick") and not map_mode: inventory(true)
			elif e.is_action_pressed("dodge") and map_mode: inventory(false)
		"settings", "controls":
			if e.is_action_pressed("ui_cancel") or e.is_action_pressed("pause"): stack[0].call(); get_viewport().set_input_as_handled()
		"modes":
			if e.is_action_pressed("ui_cancel"): title(); get_viewport().set_input_as_handled()
