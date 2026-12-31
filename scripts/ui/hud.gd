class_name Hud
extends CanvasLayer
## In-game display: prompts, vitals, objective marker, subtitles, notes, damage feedback and screen grade.
var cv: Control
var grade: ColorRect
var gm: ShaderMaterial
var p_text := ""
var p_prog := 0.0
var p_hold := false
var struggling := false
var s_prog := 0.0
var toasts := []
var sub := {}
var obj := ""
var obj_pos = null           # Vector3, Node3D, Callable or null
var obj_t := 0.0
var card := {}
var dmg := []
var hurt := 0.0
var fade := 1.0
var fade_to := 1.0
var fade_sp := 1.0
var wpn_t := 0.0
var wpn_last := ""
var clock := -1.0            # seconds after midnight, shown when positive
var info := ""
var note := {}
var note_tex: Texture2D
var hint := {}
var on := true
var t := 0.0
var marks := []              # extra waypoints: [Callable/Node3D, label]

func _ready() -> void:
	layer = 10
	Game.hud = self
	process_mode = PROCESS_MODE_ALWAYS
	grade = ColorRect.new()
	grade.set_anchors_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gm = ShaderMaterial.new()
	gm.shader = load("res://shaders/screen.gdshader")
	gm.set_shader_parameter("splat", load("res://assets/ui/noise.png"))
	grade.material = gm
	add_child(grade)
	cv = Control.new()
	cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.draw.connect(_draw_hud)
	add_child(cv)
	Game.toast.connect(func(s): toasts.append([s, 4.2]))
	Sfx.subtitle.connect(func(w, s, d): sub = {who = w, text = s, t = d})

func prompt(text: String, prog := 0.0, hold := false) -> void: p_text = text; p_prog = prog; p_hold = hold
func damage(ang: float, d: float) -> void: dmg.append([ang, 1.3]); hurt = minf(1.0, hurt + d * .035)
func struggle(o: bool) -> void: struggling = o; s_prog = 0
func struggle_p(v: float) -> void: s_prog = v
func objective(s: String, where = null) -> void:
	if s != obj and s != "": Sfx.ui("click", -10, .8)
	obj = s; obj_pos = where; obj_t = 0
func title_card(big: String, small: String, dur := 5.0) -> void: card = {big = big, small = small, t = 0.0, d = dur}
func fade_out(d := 1.0) -> void: fade_to = 1.0; fade_sp = 1.0 / maxf(d, .01)
func fade_in(d := 1.0) -> void: fade_to = 0.0; fade_sp = 1.0 / maxf(d, .01)
func tip(actions: Array, text: String, d := 7.0) -> void: hint = {a = actions, text = text, t = d, d = d}
func read(img: String, text: String, title: String) -> void:
	note = {text = text, title = title, t = 0.0}
	note_tex = load("res://assets/ui/%s.jpg" % img)
	Game.player.frozen = true
func close_note() -> void:
	if note.is_empty(): return
	note = {}
	Game.player.frozen = false
	Sfx.ui("paper", -8, 1.1)

func where() -> Variant: return _pos(obj_pos)
func _pos(w) -> Variant:
	if typeof(w) == TYPE_OBJECT and not is_instance_valid(w): return null
	if w is Callable: return w.call() if w.is_valid() else null
	if w is Node3D: return w.global_position + Vector3(0, 1.2 if w is CharacterBody3D else .2, 0)
	return w

func _process(dt: float) -> void:
	t += dt
	fade = move_toward(fade, fade_to, dt * fade_sp)
	if not get_tree().paused:
		hurt = maxf(0, hurt - dt * .7)
		obj_t += dt
		wpn_t = maxf(0, wpn_t - dt)
		if not sub.is_empty():
			sub.t -= dt
			if sub.t <= 0: sub = {}
		if not card.is_empty():
			card.t += dt
			if card.t > card.d: card = {}
		if not hint.is_empty():
			hint.t -= dt
			if hint.t <= 0: hint = {}
		for q in toasts: q[1] -= dt
		toasts = toasts.filter(func(q): return q[1] > 0)
		for q in dmg: q[1] -= dt
		dmg = dmg.filter(func(q): return q[1] > 0)
	if not note.is_empty():
		note.t += dt
		if note.t > .25 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("crouch") or Input.is_action_just_pressed("jump")): close_note()
	var p := Game.player
	var ok: bool = is_instance_valid(p) and p != null
	gm.set_shader_parameter("hurt", hurt)
	gm.set_shader_parameter("low", clampf((38.0 - p.hp) / 38.0, 0, 1) if ok else 0.0)
	gm.set_shader_parameter("sick", clampf((p.infection - 45.0) / 55.0, 0, 1) if ok else 0.0)
	gm.set_shader_parameter("grain", 1.0 if Game.cfg.grain else 0.0)
	gm.set_shader_parameter("fade", fade)
	cv.queue_redraw()

func _draw_hud() -> void:
	var sz := cv.size
	var c := sz * .5
	if not note.is_empty(): _draw_note(sz); return
	_draw_sub(sz)
	_draw_card(sz)
	var p := Game.player
	if not is_instance_valid(p) or p == null or not on or p.cam_scripted or fade > .6 or get_tree().paused: return
	# centre dot
	if p.alive and p.ads < .5: cv.draw_circle(c, 2.2, Color(1, 1, 1, .55)); cv.draw_arc(c, 3.4, 0, TAU, 16, Color(0, 0, 0, .35), 1.2, true)
	for q in dmg:
		var a: float = -PI / 2 - q[0]
		cv.draw_arc(c, 150, a - .32, a + .32, 20, Color(.85, .12, .08, minf(1, q[1]) * .85), 9, true)
	# interaction
	if p_text != "" and not struggling:
		var y := c.y + 120
		var tw := Style.medium.get_string_size(p_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var gp := Vector2(c.x - tw * .5 - 20, y)
		Style.glyph(cv, "interact", gp)
		if p_hold:
			cv.draw_arc(gp, 28, 0, TAU, 40, Color(1, 1, 1, .2), 3, true)
			if p_prog > 0: cv.draw_arc(gp, 28, -PI / 2, -PI / 2 + TAU * minf(p_prog, 1), 40, Style.INK, 4, true)
		Style.text(cv, p_text, Vector2(gp.x + 40, y + 10), 30, Style.INK)
	if struggling:
		var y := c.y + 150
		var k := 1.0 + .12 * sin(t * 26)
		Style.glyph(cv, "interact", Vector2(c.x, y), 30 * k)
		Style.text(cv, "Break free", Vector2(c.x, y + 74), 34, Style.INK, Style.bold, 1)
		cv.draw_rect(Rect2(c.x - 130, y + 92, 260, 6), Color(0, 0, 0, .5))
		cv.draw_rect(Rect2(c.x - 130, y + 92, 260 * clampf(s_prog, 0, 1), 6), Style.RED)
	_draw_vitals(p, sz)
	_draw_weapon(p, sz)
	_draw_objective(p, sz)
	var ty := sz.y * .60
	for i in range(toasts.size() - 1, maxi(-1, toasts.size() - 5), -1):
		var a := clampf(toasts[i][1], 0, 1)
		cv.draw_rect(Rect2(52, ty - 24, 3, 30), Color(1, 1, 1, .55 * a))
		Style.text(cv, toasts[i][0], Vector2(66, ty), 28, Color(Style.INK, a))
		ty -= 42
	if not hint.is_empty():
		var a := minf(clampf(hint.t, 0, 1), clampf((hint.d - hint.t) * 2, 0, 1))
		var tw := Style.medium.get_string_size(hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var x: float = c.x - tw * .5 - hint.a.size() * 28.0
		for g in hint.a: x += Style.glyph(cv, g, Vector2(x, sz.y * .76), 21, a) + 14
		Style.text(cv, hint.text, Vector2(x - 8, sz.y * .76 + 10), 30, Color(Style.INK, a))
	if clock > 0: Style.text(cv, "%02d:%02d:%02d" % [int(clock) / 3600, int(clock) / 60 % 60, int(clock) % 60], Vector2(c.x, 76), 46, Style.INK if clock < 5 * 3600 + 39 * 60 else Color(.95, .35, .28), Style.bold, 1)
	if info != "": Style.text(cv, info, Vector2(c.x, 112 if clock > 0 else 70), 30, Style.DIM, null, 1)

func _bar(x: float, y: float, w: float, h: float, v: float, col: Color) -> void:
	cv.draw_rect(Rect2(x - 1, y - 1, w + 2, h + 2), Color(0, 0, 0, .45))
	cv.draw_rect(Rect2(x, y, w, h), Color(1, 1, 1, .13))
	cv.draw_rect(Rect2(x, y, w * clampf(v, 0, 1), h), col)

func _draw_vitals(p: Player, sz: Vector2) -> void:
	var x := 54.0
	var y := sz.y - 62
	_bar(x, y, 250, 8, p.hp / 100.0, Style.RED if p.hp < 38 else Color(.86, .87, .84, .92))
	if p.stamina < 97: _bar(x, y + 14, 250, 4, p.stamina / 100.0, Style.AMBER if p.exhausted else Color(.62, .74, .80, .8))
	var st := []
	if p.bleed > 0: st.append(["Bleeding", Style.RED])
	if p.infection > 8: st.append(["Infection %d%%" % int(p.infection), Style.RED if p.infection > 60 else Color(.72, .78, .42)])
	if p.leg > .15: st.append(["Leg hurt", Style.AMBER])
	if p.hunger < 28: st.append(["Starving" if p.hunger < 6 else "Hungry", Style.AMBER])
	if p.thirst < 28: st.append(["Dehydrated" if p.thirst < 6 else "Thirsty", Style.AMBER])
	var sx := x
	for s in st: sx += Style.text(cv, s[0], Vector2(sx, y - 16), 26, s[1]) + 22
	if p.torch_on and p.battery < 60:
		_bar(x + 270, y, 60, 8, p.battery / 100.0, Style.AMBER if p.battery < 20 else Color(.9, .86, .66, .85))
		Style.text(cv, "Torch", Vector2(x + 270, y - 16), 24, Style.DIM)

func _draw_weapon(p: Player, sz: Vector2) -> void:
	var w := p.wpn()
	if w != wpn_last: wpn_last = w; wpn_t = 5.0
	var d := p.W()
	if p.aiming or p.reload_t >= 0 or not p.atk.is_empty(): wpn_t = maxf(wpn_t, 2.0)
	var a := clampf(wpn_t, .0 if w == "fists" else .45, 1.0)
	if w == "fists" and wpn_t <= 0: return
	var x := sz.x - 54
	var y := sz.y - 54
	if d.kind in ["gun", "rpg"]:
		var r: int = p.items.get(d.ammo, 0)
		var m: int = p.mags.get(w, 0)
		var rw := Style.text(cv, "%d" % r, Vector2(x, y), 32, Color(Style.INK, .6), null, 2)
		Style.text(cv, "%d" % m, Vector2(x - rw - 14, y), 52, Style.RED if m == 0 else Style.INK, Style.bold, 2)
		y -= 54
	elif d.kind == "throw":
		Style.text(cv, "%d" % p.items.get(w, 0), Vector2(x, y), 52, Style.INK, Style.bold, 2)
		y -= 54
	elif d.get("dur", -1) > 0:
		var v: float = p.dura.get(w, d.dur) / d.dur
		_bar(x - 120, y - 6, 120, 5, v, Style.RED if v < .2 else Color(1, 1, 1, .6 * a))
		y -= 22
	Style.text(cv, d.n, Vector2(x, y), 28, Color(Style.INK, a), null, 2)

func _draw_objective(p: Player, sz: Vector2) -> void:
	if obj == "": return
	var a := 1.0 if obj_t < 7 else lerpf(1.0, .5, clampf(obj_t - 7, 0, 1))
	var k := clampf(obj_t * 2.5, 0, 1)
	cv.draw_rect(Rect2(52, 52, 3, 34), Color(Style.RED, k))
	Style.text(cv, obj, Vector2(68 - (1 - k) * 20, 82), 36, Color(Style.INK, a * k))
	_marker(p, sz, _pos(obj_pos), a, true)
	for m in marks: _marker(p, sz, _pos(m), .5, false)

func _marker(p: Player, sz: Vector2, w, a: float, main: bool) -> void:
	if w == null: return
	var d: float = p.global_position.distance_to(w)
	if d < 2.2: return
	var c := sz * .5
	var s := p.cam.unproject_position(w)
	var behind := p.cam.is_position_behind(w)
	s *= sz / Vector2(cv.get_viewport_rect().size)
	if behind: s = c - (s - c); s.y = sz.y
	var m := Vector2(90, 120)
	var out := behind or s.x < m.x or s.x > sz.x - m.x or s.y < m.y or s.y > sz.y - m.y
	s = s.clamp(m, sz - m - Vector2(0, 60))
	var r := 7.0 if main else 4.5
	var q := PackedVector2Array([s + Vector2(0, -r), s + Vector2(r, 0), s + Vector2(0, r), s + Vector2(-r, 0)])
	cv.draw_colored_polygon(q, Color(1, 1, 1, .75 * a))
	q.append(q[0])
	cv.draw_polyline(q, Color(0, 0, 0, .5 * a), 1.5, true)
	if out:
		var dir := (s - c).normalized()
		cv.draw_line(s + dir * 13, s + dir * 24, Color(1, 1, 1, .7 * a), 3, true)
	if main: Style.text(cv, "%d m" % int(d), s + Vector2(0, 32), 23, Color(1, 1, 1, .7 * a), null, 1)

func _wrap(s: String, w: float, size: int, f: Font) -> Array:
	var out := []
	var cur := ""
	for word in s.split(" "):
		var n := cur + (" " if cur != "" else "") + word
		if f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w and cur != "": out.append(cur); cur = word
		else: cur = n
	out.append(cur)
	return out

func _draw_sub(sz: Vector2) -> void:
	if sub.is_empty() or not Game.cfg.subs: return
	var col: Color = {"NIA": Color(.60, .80, .90), "FRANK": Color(.92, .74, .50), "PRIYA": Color(.86, .70, .84), "TOM": Color(.72, .86, .62), "ROURKE": Color(.80, .82, .62)}.get(sub.who, Color(.78, .80, .82))
	var ls := _wrap(sub.text, 1120, 38, Style.medium)
	var y := sz.y - 118.0 - (ls.size() - 1) * 46
	Style.text(cv, String(sub.who).capitalize(), Vector2(sz.x * .5, y - 42), 26, col, Style.bold, 1)
	for l in ls: Style.text(cv, l, Vector2(sz.x * .5, y), 38, Style.INK, null, 1); y += 46

func _draw_card(sz: Vector2) -> void:
	if card.is_empty(): return
	var a := minf(clampf(card.t, 0, 1), clampf(card.d - card.t, 0, 1))
	var y := sz.y * .43
	Style.text(cv, card.small, Vector2(sz.x * .5, y - 66), 32, Color(Style.INK, a * .7), null, 1)
	Style.text(cv, card.big, Vector2(sz.x * .5, y + 20), 92, Color(Style.INK, a), Style.bold, 1)

func _draw_note(sz: Vector2) -> void:
	cv.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, .74 * minf(1, note.t * 5)))
	var h := sz.y * .72
	var ts := note_tex.get_size()
	var w := h * ts.x / ts.y
	var k := 1.0 - pow(1.0 - minf(1.0, note.t * 4), 3)
	cv.draw_set_transform(Vector2(sz.x * .33, sz.y * .47 + (1 - k) * 60), -.025)
	cv.draw_rect(Rect2(Vector2(-w * .5 + 8, -h * .5 + 12), Vector2(w, h)), Color(0, 0, 0, .5))
	cv.draw_texture_rect(note_tex, Rect2(Vector2(-w, -h) * .5, Vector2(w, h)), false)
	cv.draw_set_transform(Vector2.ZERO)
	var y := sz.y * .32
	for l in _wrap(note.text, sz.x * .32, 34, Style.regular): Style.text(cv, l, Vector2(sz.x * .59, y), 34, Color(Style.INK, k), Style.regular); y += 46
	Style.glyph(cv, "interact", Vector2(sz.x * .59 + 21, sz.y * .86))
	Style.text(cv, "Put down", Vector2(sz.x * .59 + 56, sz.y * .86 + 10), 28, Style.DIM)
