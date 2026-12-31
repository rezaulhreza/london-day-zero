class_name Style
## Shared look of the interface: fonts, colours, button glyphs.
const INK := Color(.93, .94, .92)
const DIM := Color(.93, .94, .92, .58)
const RED := Color(.80, .20, .15)
const AMBER := Color(.93, .68, .28)
const PANEL := Color(.035, .042, .05, .90)
static var regular: Font = load("res://assets/fonts/BarlowCondensed-Regular.ttf")
static var medium: Font = load("res://assets/fonts/BarlowCondensed-Medium.ttf")
static var bold: Font = load("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
static var theme_: Theme

static func box(c: Color, m := 0.0, left := 0, lc := RED) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.content_margin_left = m + 8
	s.content_margin_right = m
	s.content_margin_top = m * .35
	s.content_margin_bottom = m * .35
	s.border_width_left = left
	s.border_color = lc
	return s

static func theme() -> Theme:
	if theme_: return theme_
	var t := Theme.new()
	t.default_font = medium
	t.default_font_size = 30
	for st in ["normal", "disabled", "pressed"]: t.set_stylebox(st, "Button", box(Color(0, 0, 0, 0), 16))
	t.set_stylebox("hover", "Button", box(Color(1, 1, 1, .05), 16))
	t.set_stylebox("focus", "Button", box(Color(1, 1, 1, .09), 16, 4))
	t.set_color("font_color", "Button", DIM)
	for c in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]: t.set_color(c, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, .22))
	t.set_color("font_color", "Label", INK)
	theme_ = t
	return t

static func label(text: String, size := 30, f: Font = null, c := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", f if f else medium)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	return l

static func text(ci: CanvasItem, s: String, p: Vector2, size: int, c: Color, f: Font = null, align := 0) -> float:
	var fo: Font = f if f else medium
	var w := fo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var o := p - Vector2([0.0, w * .5, w][align], 0)
	ci.draw_string_outline(fo, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0, 0, 0, .42 * c.a))
	ci.draw_string(fo, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
	return w

## Draws a controller or keyboard button for an action, centred on p. Returns its width.
static func glyph(ci: CanvasItem, action: String, p: Vector2, r := 21.0, a := 1.0) -> float:
	var g: String = Game.glyph(action)
	if Game.using_pad and g in ["□", "✕", "○", "△"]:
		ci.draw_circle(p, r, Color(.06, .07, .08, .85 * a))
		ci.draw_arc(p, r, 0, TAU, 32, Color(1, 1, 1, .5 * a), 1.6, true)
		var k := r * .46
		match g:
			"□": ci.draw_rect(Rect2(p - Vector2(k, k) * .92, Vector2(k, k) * 1.84), Color(.93, .60, .78, a), false, 2.6)
			"✕": ci.draw_line(p - Vector2(k, k), p + Vector2(k, k), Color(.56, .70, .95, a), 2.8, true); ci.draw_line(p + Vector2(-k, k), p + Vector2(k, -k), Color(.56, .70, .95, a), 2.8, true)
			"○": ci.draw_arc(p, k * 1.08, 0, TAU, 28, Color(.93, .42, .40, a), 2.6, true)
			"△": ci.draw_polyline(PackedVector2Array([p + Vector2(0, -k * 1.15), p + Vector2(k * 1.1, k * .75), p + Vector2(-k * 1.1, k * .75), p + Vector2(0, -k * 1.15)]), Color(.45, .82, .70, a), 2.6, true)
		return r * 2
	var arrows := {"↑": Vector2(0, -1), "↓": Vector2(0, 1), "→": Vector2(1, 0), "←": Vector2(-1, 0)}
	if arrows.has(g):
		var d: Vector2 = arrows[g]
		for q in [Vector2(0, -1), Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0)]:
			var c: Vector2 = p + q * r * .58
			ci.draw_rect(Rect2(c - Vector2.ONE * r * .29, Vector2.ONE * r * .58), Color(1, 1, 1, (.95 if q == d else .25) * a))
		return r * 2
	var fs := int(r * 1.05)
	var w := maxf(r * 1.9, bold.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + r * .9)
	var rc := Rect2(p - Vector2(w * .5, r * .92), Vector2(w, r * 1.84))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(.06, .07, .08, .85 * a)
	sb.set_corner_radius_all(int(r * .32))
	sb.set_border_width_all(2)
	sb.border_color = Color(1, 1, 1, .5 * a)
	ci.draw_style_box(sb, rc)
	var tw := bold.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ci.draw_string(bold, p + Vector2(-tw * .5, fs * .35), g, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, a))
	return w
