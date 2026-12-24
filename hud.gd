extends Control
## Tombol balap: panah belok di kiri, pedal dan jurus di kanan.

var stick := 0.0        # -1 kiri .. 1 kanan
var steering := false
var held := {}          # nama -> true selama disentuh
var buttons := {}
var touches := {}
var speedo: Control
var place: Label
var map: Control

signal pressed(name: String)

class Road extends Control:
	var line := PackedVector2Array()
	func _draw():
		if line.is_empty():
			return
		draw_polyline(line, Color(0, 0, 0, 0.6), 8.0)
		draw_polyline(line, Color(1, 1, 1, 0.85), 2.5)

class MiniMap extends Control:
	var dots := []   # [posisi, warna, aku]
	var low := Vector2.ZERO
	var k := 1.0
	var road: Control
	func setup(points: PackedVector2Array):
		var high = points[0]
		low = points[0]
		for p in points:
			low = low.min(p)
			high = high.max(p)
		k = minf((size.x - 20) / (high.x - low.x), (size.y - 20) / (high.y - low.y))
		road = Road.new()
		road.show_behind_parent = true
		road.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for p in points:
			road.line.append((p - low) * k + Vector2(10, 10))
		road.line.append(road.line[0])
		add_child(road)
	func _draw():
		for d in dots:
			var at = (d[0] - low) * k + Vector2(10, 10)
			draw_circle(at, 7.0 if d[2] else 5.0, Color.WHITE if d[2] else Color.BLACK)
			draw_circle(at, 5.0 if d[2] else 3.5, d[1])

class Speedo extends Control:
	var kmh := -1
	func set_speed(v: int):
		if v != kmh:
			kmh = v
			queue_redraw()
	func _draw():
		var c = Vector2(size.x / 2, 82)
		draw_circle(c, 74, Color(0.04, 0.05, 0.09, 0.7))
		draw_arc(c, 64, PI * 0.75, PI * 2.25, 40, Color(1, 1, 1, 0.25), 9.0)
		var f = clampf(kmh / 240.0, 0.0, 1.0)
		if f > 0.01:
			draw_arc(c, 64, PI * 0.75, PI * (0.75 + 1.5 * f), 40, Color("ffca28").lerp(Color("ff3d00"), f), 9.0)
		var a = PI * (0.75 + 1.5 * f)
		draw_line(c, c + Vector2(cos(a), sin(a)) * 54, Color("ff5252"), 4.0)
		draw_circle(c, 7, Color.WHITE)
		var font = get_theme_default_font()
		draw_string(font, Vector2(0, c.y + 40), str(kmh), HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, Color.WHITE)
		draw_string(font, Vector2(0, c.y + 57), "km/j", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(1, 1, 1, 0.7))

class Btn extends Control:
	var glyph := ""
	var text := ""
	var col := Color.WHITE
	var down := false
	func _draw():
		var c = size / 2
		var r = size.x / 2
		var fill = Color(col.r * 0.6, col.g * 0.6, col.b * 0.6, 0.85) if down else Color(0.12, 0.15, 0.22, 0.45)
		if glyph == "gas" and not down:
			fill = Color(0.12, 0.45, 0.95, 0.65)
		draw_circle(c, r, fill)
		draw_arc(c, r - 3, 0, TAU, 40, Color(1, 1, 1, 0.8), 4.0)
		var g = c + Vector2(0, -10 if text != "" else 0)
		var u = r / 60.0
		var w = Color.WHITE
		match glyph:
			"left", "right":
				var s = -1.0 if glyph == "left" else 1.0
				draw_polyline(PackedVector2Array([g + Vector2(-12 * s, -26) * u, g + Vector2(14 * s, 0) * u, g + Vector2(-12 * s, 26) * u]), w, 11.0 * u)
			"gas":
				for y in [-14.0, 12.0]:
					draw_polyline(PackedVector2Array([g + Vector2(-28, y + 14) * u, g + Vector2(0, y - 12) * u, g + Vector2(28, y + 14) * u]), w, 11.0 * u)
			"rem":  # cakram rem dan kaliper
				draw_arc(g, 24 * u, 0, TAU, 32, w, 7.0 * u)
				draw_circle(g, 8 * u, w)
				draw_arc(g, 36 * u, -0.9, 0.7, 16, Color("ff5252"), 10.0 * u)
			"drift":  # jejak ban
				for x in [-16.0, 16.0]:
					var line := PackedVector2Array()
					for k in 9:
						line.append(g + Vector2(x + sin(k * 0.75) * 9.0, -28 + k * 7.0) * u)
					draw_polyline(line, w, 9.0 * u)
			"down":
				draw_colored_polygon(PackedVector2Array([g + Vector2(-26, -4) * u, g + Vector2(26, -4) * u, g + Vector2(0, 26) * u]), w)
				draw_rect(Rect2(g + Vector2(-10, -28) * u, Vector2(20, 26) * u), w)
			"item":
				draw_rect(Rect2(g - Vector2(22, 22) * u, Vector2(44, 44) * u), Color("ffca28"), false, 7.0 * u)
				draw_string(get_theme_default_font(), g + Vector2(-20, 13) * u, "?", HORIZONTAL_ALIGNMENT_CENTER, 40 * u, int(36 * u), Color("ffca28"))
			"skill":  # tabung nitro
				draw_set_transform(g, 0.6)
				draw_rect(Rect2(Vector2(-13, -18) * u, Vector2(26, 46) * u), w)
				draw_circle(Vector2(0, -18) * u, 13 * u, w)
				draw_rect(Rect2(Vector2(-6, -40) * u, Vector2(12, 12) * u), Color("ffca28"))
				draw_set_transform(Vector2.ZERO)
			"camera":
				draw_rect(Rect2(g + Vector2(-32, -16) * u, Vector2(64, 42) * u), w, false, 7.0 * u)
				draw_arc(g + Vector2(0, 5) * u, 11 * u, 0, TAU, 20, w, 7.0 * u)
				draw_rect(Rect2(g + Vector2(-12, -28) * u, Vector2(24, 10) * u), w)
			"horn":
				draw_colored_polygon(PackedVector2Array([g + Vector2(-28, -10) * u, g + Vector2(-8, -10) * u, g + Vector2(14, -28) * u, g + Vector2(14, 28) * u, g + Vector2(-8, 10) * u, g + Vector2(-28, 10) * u]), w)
				for k in [14.0, 26.0]:
					draw_arc(g + Vector2(12, 0) * u, k * u, -0.8, 0.8, 10, w, 5.0 * u)
			"reset":
				draw_arc(g, 24 * u, 0.3, TAU - 0.7, 28, w, 8.0 * u)
				draw_colored_polygon(PackedVector2Array([g + Vector2(8, -30) * u, g + Vector2(34, -20) * u, g + Vector2(12, -4) * u]), w)
		if text != "":
			draw_string(get_theme_default_font(), Vector2(0, c.y + r * 0.66), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, w)

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view = get_viewport_rect().size
	speedo = Speedo.new()
	speedo.size = Vector2(160, 160)
	speedo.position = Vector2(view.x - 172, 6)
	speedo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(speedo)
	map = MiniMap.new()
	map.size = Vector2(190, 140)
	map.position = Vector2(view.x - 370, 8)
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(map)
	var pause = Button.new()
	pause.text = "II"
	pause.position = Vector2(view.x / 2 - 30, 12)
	pause.size = Vector2(60, 56)
	pause.add_theme_font_size_override("font_size", 24)
	pause.pressed.connect(func(): pressed.emit("JEDA"))
	add_child(pause)
	place = Label.new()
	place.position = Vector2(view.x / 2 + 48, 6)
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place.add_theme_font_size_override("font_size", 46)
	place.add_theme_color_override("font_color", Color("ffca28"))
	place.add_theme_color_override("font_outline_color", Color.BLACK)
	place.add_theme_constant_override("outline_size", 12)
	add_child(place)
	# nama, lambang, tulisan, posisi, ukuran
	var right := func(x: float, y: float) -> Vector2: return view - Vector2(x, y)
	for d in [["KIRI", "left", "", Vector2(30, view.y - 205), 165], ["KANAN", "right", "", Vector2(220, view.y - 205), 165],
			["GAS", "gas", "", right.call(205, 210), 180], ["REM", "rem", "", right.call(345, 150), 120],
			["MUNDUR", "down", "", right.call(465, 120), 96], ["DRIFT", "drift", "", right.call(150, 345), 118],
			["ITEM", "item", "ITEM", right.call(300, 290), 114], ["SKILL", "skill", "SKILL", right.call(145, 475), 112],
			["KAMERA", "camera", "", Vector2(30, view.y - 450), 82], ["KLAKSON", "horn", "", Vector2(124, view.y - 450), 82],
			["RESET", "reset", "", Vector2(30, view.y - 355), 82]]:
		var b = Btn.new()
		b.glyph = d[1]
		b.text = d[2]
		b.col = Color("42a5f5")
		b.size = Vector2(d[4], d[4])
		b.position = d[3]
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(b)
		buttons[d[0]] = b

# panah ditekan: setir berputar cepat tapi tidak menyentak
func _process(delta: float):
	var want := (1.0 if held.get("KANAN", false) else 0.0) - (1.0 if held.get("KIRI", false) else 0.0)
	if want != 0.0 or steering:
		stick = move_toward(stick, want, delta * (6.0 if want != 0.0 else 10.0))
		steering = want != 0.0 or stick != 0.0

func set_text(name_id: String, text: String):
	if buttons[name_id].text != text:
		buttons[name_id].text = text
		buttons[name_id].queue_redraw()

func _press(n: String, down: bool):
	held[n] = down
	buttons[n].down = down
	buttons[n].queue_redraw()
	if down:
		pressed.emit(n)

const GROUPS = [["KIRI", "KANAN"], ["GAS", "REM", "DRIFT", "MUNDUR"]]

func _at(p: Vector2) -> String:
	var best := ""
	var near := INF
	for n in buttons:  # kalau dua area bertumpuk, pilih tombol yang paling dekat
		var b = buttons[n]
		var d: float = p.distance_to(b.position + b.size / 2) - b.size.x / 2
		if d < 14.0 and d < near:
			near = d
			best = n
	return best

func _input(event):
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var n := _at(event.position)
			if n != "":
				touches[event.index] = n
				_press(n, true)
		elif touches.has(event.index):
			_press(touches[event.index], false)
			touches.erase(event.index)
	elif event is InputEventScreenDrag and touches.has(event.index):
		# geser jempol antar tombol tanpa diangkat
		var old: String = touches[event.index]
		var n := _at(event.position)
		for group in GROUPS:
			if n != old and old in group and n in group:
				_press(old, false)
				touches[event.index] = n
				_press(n, true)
	elif event is InputEventKey and not event.echo:
		var keys = {KEY_C: "SKILL", KEY_X: "ITEM", KEY_Z: "DRIFT", KEY_DOWN: "REM", KEY_UP: "GAS", KEY_S: "MUNDUR"}
		if keys.has(event.keycode):
			_press(keys[event.keycode], event.pressed)
