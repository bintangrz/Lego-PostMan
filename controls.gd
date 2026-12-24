extends Control
## Stick + tombol gaya PS, sama dengan dunia utama.

signal pressed(name: String)

const Main = preload("res://main.gd")
var online := false
var buttons = {}
var btn_styles = {}
var btn_pressed_styles = {}
var btn_touches = {}
var stick := Vector2.ZERO
var stick_id := -1
var stick_start := Vector2.ZERO
var stick_base
var stick_max := 64.0

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Bersihkan kontrol lama bila _start dipanggil ulang
	for k in buttons.keys():
		if is_instance_valid(buttons[k]):
			buttons[k].queue_free()
	buttons.clear()
	btn_styles.clear()
	btn_pressed_styles.clear()
	btn_touches.clear()
	if is_instance_valid(stick_base):
		stick_base.queue_free()

	# --- Kiri Bawah: Analog Stick ala DualShock / PS ---
	var sring = Main.PSStickRing.new()
	sring.custom_minimum_size = Vector2(210, 210)
	sring.size = Vector2(210, 210)
	sring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sring.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	sring.offset_left = 44
	sring.offset_right = 254
	sring.offset_top = -244
	sring.offset_bottom = -34
	add_child(sring)
	stick_base = sring
	stick_max = 64.0

	# --- Kanan Bawah: Diamond Button ala PlayStation ---
	var pad = Control.new()
	pad.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	pad.offset_left = -360
	pad.offset_right = -24
	pad.offset_top = -360
	pad.offset_bottom = -24
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pad)

	var defs = [
		# name, glyph, sublabel, offset_in_pad, size, color
		["GANTI", "triangle", "GANTI", Vector2(126, 56), Vector2(88, 88), Color("66bb6a")],
		["PUKUL", "square", "PUKUL", Vector2(34, 148), Vector2(88, 88), Color("f06292")],
		["TENDANG", "circle", "TENDANG", Vector2(218, 148), Vector2(88, 88), Color("ef5350")],
		["LOMPAT", "cross", "LOMPAT", Vector2(126, 240), Vector2(88, 88), Color("42a5f5")],
	]
	for d in defs:
		var name_id: String = d[0]
		if name_id == "GANTI" and online:
			continue
		var col: Color = d[5]
		var sz: Vector2 = d[4]
		var btn = Panel.new()
		btn.position = d[3]
		btn.size = sz
		btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var nst = _make_box(Color(0.06, 0.08, 0.14, 0.62), Color(col.r, col.g, col.b, 0.85), int(sz.x * 0.5), 3, 6)
		var pst = _make_box(Color(col.r * 0.45, col.g * 0.45, col.b * 0.45, 0.9), col.lightened(0.25), int(sz.x * 0.5), 4, 2)
		btn.add_theme_stylebox_override("panel", nst)

		var glyph = Main.PSGlyph.new()
		glyph.kind = d[1]
		glyph.col = col.lightened(0.18)
		glyph.stroke = 5.0
		glyph.size = Vector2(sz.x, sz.y * 0.72)
		glyph.position = Vector2(0, 6)
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(glyph)

		var sub = Label.new()
		sub.text = d[2]
		sub.position = Vector2(0, sz.y * 0.62)
		sub.size = Vector2(sz.x, 22)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_size_override("font_size", 11)
		sub.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
		sub.add_theme_constant_override("outline_size", 3)
		sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(sub)

		pad.add_child(btn)
		buttons[name_id] = btn
		btn_styles[name_id] = nst
		btn_pressed_styles[name_id] = pst

	# --- Tombol Bahu R1: AKSI (tuas / bangun / cambuk / batarang) ---
	var r1 = Panel.new()
	r1.position = Vector2(210, -24)
	r1.size = Vector2(114, 56)
	r1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r1_col = Color("ffca28")
	var r1_n = _make_box(Color(0.08, 0.10, 0.16, 0.72), Color(r1_col.r, r1_col.g, r1_col.b, 0.9), 20, 3, 6)
	var r1_p = _make_box(Color(0.55, 0.40, 0.05, 0.92), Color("ffe082"), 20, 4, 2)
	r1.add_theme_stylebox_override("panel", r1_n)
	var r1_lbl = Label.new()
	r1_lbl.text = "R1  AKSI"
	r1_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r1_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r1_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r1_lbl.add_theme_font_size_override("font_size", 16)
	r1_lbl.add_theme_color_override("font_color", Color("ffe082"))
	r1_lbl.add_theme_constant_override("outline_size", 4)
	r1_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	r1_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r1.add_child(r1_lbl)
	pad.add_child(r1)
	buttons["AKSI"] = r1
	btn_styles["AKSI"] = r1_n
	btn_pressed_styles["AKSI"] = r1_p

func _make_box(bg: Color, border: Color, radius: int = 14, bw: int = 2, shadow: int = 0) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.shadow_size = shadow
	s.shadow_color = Color(0, 0, 0, 0.4)
	return s

func _set_btn_pressed(n: String, down: bool):
	if not buttons.has(n):
		return
	var btn: Control = buttons[n]
	btn.add_theme_stylebox_override("panel", btn_pressed_styles[n] if down else btn_styles[n])
	btn.pivot_offset = btn.size * 0.5
	btn.scale = Vector2(0.9, 0.9) if down else Vector2.ONE

func _input(event):
	if event is InputEventScreenTouch:
		if event.pressed:
			for n in buttons:
				var r = buttons[n].get_global_rect().grow(14.0)
				if r.has_point(event.position):
					btn_touches[event.index] = n
					_set_btn_pressed(n, true)
					pressed.emit(n)
					return
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.48 and stick_id == -1:
				stick_id = event.index
				if is_instance_valid(stick_base) and stick_base.get_global_rect().grow(55.0).has_point(event.position):
					stick_start = stick_base.get_global_rect().get_center()
				else:
					stick_start = event.position
				stick = ((event.position - stick_start) / stick_max).limit_length(1.0)
				if is_instance_valid(stick_base):
					stick_base.active = true
					stick_base.knob_offset = stick * stick_max
					stick_base.queue_redraw()
		else:
			if btn_touches.has(event.index):
				_set_btn_pressed(btn_touches[event.index], false)
				btn_touches.erase(event.index)
			if event.index == stick_id:
				stick_id = -1
				stick = Vector2.ZERO
				if is_instance_valid(stick_base):
					stick_base.active = false
					stick_base.knob_offset = Vector2.ZERO
					stick_base.queue_redraw()
	elif event is InputEventScreenDrag and event.index == stick_id:
		stick = ((event.position - stick_start) / stick_max).limit_length(1.0)
		if is_instance_valid(stick_base):
			stick_base.knob_offset = stick * stick_max
			stick_base.queue_redraw()

