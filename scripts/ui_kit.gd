extends RefCounted
## Palette, fonts, theme and shared map data for Zenith Protocol.

const BG := Color("04070d")
const PANEL := Color("09101b")
const PANEL2 := Color("0e1828")
const LINE := Color("1d3246")
const TEAL := Color("4fd8d0")
const TEAL_DIM := Color("1f5f63")
const ORANGE := Color("ff7a1f")
const AMBER := Color("ffb347")
const TEXT := Color("e9e3d3")
const MUTED := Color("b6c3d1")
const RED := Color("ff4a3d")
const GREEN := Color("6be38b")
const GOLD := Color("ffd27a")

# Stylised dot-matrix land mass: [row, first column, last column].
# Row r covers latitude 80 - 5r, column c covers longitude -180 + 5c.
const LAND := [
	[0,16,22],[0,24,32],[0,39,41],[0,54,58],
	[1,12,21],[1,23,32],[1,47,48],[1,56,64],
	[2,3,8],[2,9,22],[2,25,31],[2,39,42],[2,43,71],
	[3,3,8],[3,9,23],[3,26,28],[3,31,33],[3,38,42],[3,43,71],
	[4,5,8],[4,9,23],[4,27,27],[4,37,42],[4,43,69],
	[5,10,24],[5,35,36],[5,38,44],[5,45,68],
	[6,11,25],[6,35,35],[6,36,44],[6,45,64],
	[7,11,23],[7,35,44],[7,45,63],[7,64,64],
	[8,11,21],[8,34,36],[8,38,41],[8,41,45],[8,45,60],[8,61,61],[8,64,64],
	[9,12,20],[9,35,38],[9,43,46],[9,46,60],[9,63,63],
	[10,13,19],[10,34,42],[10,43,60],
	[11,14,16],[11,33,43],[11,43,47],[11,49,60],
	[12,15,18],[12,20,20],[12,33,44],[12,44,47],[12,50,53],[12,55,58],[12,60,60],
	[13,17,19],[13,33,44],[13,50,52],[13,55,57],[13,60,60],
	[14,19,20],[14,21,24],[14,33,46],[14,51,51],[14,56,57],
	[15,20,26],[15,34,45],[15,56,59],
	[16,20,26],[16,38,44],[16,55,59],
	[17,20,29],[17,38,44],[17,57,64],
	[18,20,29],[18,38,44],[18,62,66],
	[19,21,28],[19,38,44],[19,45,46],[19,61,65],
	[20,22,28],[20,38,43],[20,45,45],[20,59,66],
	[21,22,27],[21,39,42],[21,58,66],
	[22,21,26],[22,39,42],[22,59,66],
	[23,21,25],[23,59,61],[23,63,66],[23,70,70],
	[24,21,23],[24,65,65],[24,71,71],
	[25,21,22],[25,69,70],
	[26,21,22],
	[27,22,22],
]

static var _fonts := {}

static func font(kind: String) -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var f := SystemFont.new()
	match kind:
		"title":
			f.font_names = PackedStringArray(["Futura", "Avenir Next Condensed", "Helvetica Neue"])
			f.font_weight = 500
		"mono":
			f.font_names = PackedStringArray(["Menlo", "SF Mono", "Monaco", "Courier New"])
		_:
			f.font_names = PackedStringArray(["Avenir Next", "Helvetica Neue"])
			f.font_weight = 600
	_fonts[kind] = f
	return f

static func spaced(kind: String, spacing: int) -> Font:
	var key := "%s_%d" % [kind, spacing]
	if _fonts.has(key):
		return _fonts[key]
	var fv := FontVariation.new()
	fv.base_font = font(kind)
	fv.spacing_glyph = spacing
	_fonts[key] = fv
	return fv

static func glow(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, c.a)

static func sb(bg: Color, border: Color, bw := 1, radius := 3, pad := 8.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	s.anti_aliasing = true
	return s

static func label(text: String, size := 17, color := TEXT, kind := "ui") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

static func header(text: String, color := ORANGE) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var sq := ColorRect.new()
	sq.color = glow(color, 1.4)
	sq.custom_minimum_size = Vector2(8, 8)
	sq.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(sq)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", spaced("title", 2))
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", color)
	h.add_child(l)
	var line := ColorRect.new()
	line.color = Color(color, 0.25)
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(line)
	return h

static func button(text: String, cb: Callable, accent := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", spaced("title", 1))
	b.add_theme_font_size_override("font_size", 16)
	if accent:
		b.add_theme_stylebox_override("normal", sb(Color("231307"), ORANGE))
		b.add_theme_stylebox_override("hover", sb(Color("3a1d08"), Color("ffa060")))
		b.add_theme_color_override("font_color", Color("ffd2b0"))
	b.pressed.connect(func():
		Sfx.play("click")
		cb.call())
	return b

static func bar(fill: Color, h := 12.0) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, h)
	p.max_value = 100.0
	p.add_theme_stylebox_override("fill", sb(fill, glow(fill, 1.3), 0, 2, 0))
	return p

static func make_theme() -> Theme:
	var th := Theme.new()
	th.default_font = font("ui")
	th.default_font_size = 17

	th.set_stylebox("normal", "Button", sb(Color("0d1826"), Color("275a62")))
	th.set_stylebox("hover", "Button", sb(Color("13283a"), TEAL))
	th.set_stylebox("pressed", "Button", sb(Color("2a1606"), ORANGE))
	th.set_stylebox("disabled", "Button", sb(Color("0a1019"), Color("233142")))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", TEXT)
	th.set_color("font_hover_color", "Button", Color.WHITE)
	th.set_color("font_pressed_color", "Button", ORANGE)
	th.set_color("font_disabled_color", "Button", Color("6a7a8e"))
	th.set_color("font_focus_color", "Button", TEXT)

	th.set_stylebox("panel", "PanelContainer", sb(PANEL, LINE, 1, 4, 10.0))
	th.set_stylebox("panel", "Panel", sb(PANEL, LINE, 1, 4, 10.0))
	th.set_stylebox("background", "ProgressBar", sb(Color("050a12"), LINE, 1, 2, 0.0))
	th.set_stylebox("fill", "ProgressBar", sb(TEAL_DIM, TEAL, 0, 2, 0.0))

	th.set_stylebox("panel", "TabContainer", sb(PANEL, LINE, 1, 4, 14.0))
	var ts := sb(PANEL2, ORANGE, 0, 3, 14.0)
	ts.border_width_top = 2
	th.set_stylebox("tab_selected", "TabContainer", ts)
	th.set_stylebox("tab_unselected", "TabContainer", sb(Color("070c15"), LINE, 0, 3, 14.0))
	th.set_stylebox("tab_hovered", "TabContainer", sb(Color("0d1726"), LINE, 0, 3, 14.0))
	th.set_stylebox("tab_focus", "TabContainer", StyleBoxEmpty.new())
	th.set_color("font_selected_color", "TabContainer", ORANGE)
	th.set_color("font_unselected_color", "TabContainer", MUTED)
	th.set_color("font_hovered_color", "TabContainer", TEXT)
	th.set_font("font", "TabContainer", spaced("title", 2))
	th.set_font_size("font_size", "TabContainer", 14)

	th.set_stylebox("panel", "ItemList", sb(Color("050a12"), LINE, 1, 3, 6.0))
	th.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	th.set_stylebox("selected", "ItemList", sb(Color("17283a"), TEAL, 0, 2, 4.0))
	th.set_stylebox("selected_focus", "ItemList", sb(Color("17283a"), TEAL, 0, 2, 4.0))
	th.set_stylebox("hovered", "ItemList", sb(Color("0f1b29"), TEAL, 0, 2, 4.0))
	th.set_stylebox("cursor", "ItemList", StyleBoxEmpty.new())
	th.set_stylebox("cursor_unfocused", "ItemList", StyleBoxEmpty.new())
	th.set_color("font_color", "ItemList", TEXT)
	th.set_color("font_selected_color", "ItemList", ORANGE)
	th.set_color("font_hovered_color", "ItemList", Color.WHITE)
	th.set_font("font", "ItemList", font("mono"))
	th.set_font_size("font_size", "ItemList", 14)
	th.set_constant("v_separation", "ItemList", 8)

	th.set_color("default_color", "RichTextLabel", TEXT)
	th.set_font("normal_font", "RichTextLabel", font("ui"))
	th.set_font("mono_font", "RichTextLabel", font("mono"))
	th.set_font("bold_font", "RichTextLabel", font("title"))
	th.set_color("font_color", "Label", TEXT)

	for sbn in ["VScrollBar", "HScrollBar"]:
		th.set_stylebox("scroll", sbn, sb(Color("050a12"), Color(0, 0, 0, 0), 0, 3, 3.0))
		th.set_stylebox("grabber", sbn, sb(Color("1d4a52"), Color(0, 0, 0, 0), 0, 3, 3.0))
		th.set_stylebox("grabber_highlight", sbn, sb(TEAL_DIM, Color(0, 0, 0, 0), 0, 3, 3.0))
		th.set_stylebox("grabber_pressed", sbn, sb(ORANGE, Color(0, 0, 0, 0), 0, 3, 3.0))
	th.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	th.set_stylebox("panel", "TooltipPanel", sb(PANEL2, TEAL, 1, 3, 8.0))
	th.set_color("font_color", "TooltipLabel", TEXT)
	return th
