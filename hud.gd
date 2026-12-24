extends Control
## Stick kemudi + tombol gaya PS.

var stick := 0.0
var held := {}          # nama -> true selama disentuh
var buttons := {}
var touches := {}
var stick_touch := -1
var stick_start := Vector2.ZERO
var knob: Control
var map: Control

signal pressed(name: String)

class Ring extends Control:
	var offset := Vector2.ZERO
	func _draw():
		var c = size / 2
		draw_circle(c, 100, Color(0.05, 0.07, 0.12, 0.55))
		draw_arc(c, 100, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
		for side in [-1.0, 1.0]:  # panah kiri kanan
			draw_colored_polygon(PackedVector2Array([c + Vector2(side * 92, 0), c + Vector2(side * 66, -18), c + Vector2(side * 66, 18)]), Color(1, 1, 1, 0.6))
		draw_circle(c + offset, 42, Color(0.2, 0.26, 0.38, 0.95))
		draw_arc(c + offset, 42, 0, TAU, 32, Color("ffd54f"), 3.0)

class MiniMap extends Control:
	var road := PackedVector2Array()
	var dots := []   # [posisi, warna, aku]
	var low := Vector2.ZERO
	var k := 1.0
	func setup(points: PackedVector2Array):
		var high = points[0]
		low = points[0]
		for p in points:
			low = low.min(p)
			high = high.max(p)
		k = minf((size.x - 20) / (high.x - low.x), (size.y - 20) / (high.y - low.y))
		road.clear()
		for p in points:
			road.append((p - low) * k + Vector2(10, 10))
		road.append(road[0])
	func _draw():
		if road.is_empty():
			return
		draw_polyline(road, Color(0, 0, 0, 0.6), 9.0)
		draw_polyline(road, Color(1, 1, 1, 0.85), 3.0)
		for d in dots:
			var at = (d[0] - low) * k + Vector2(10, 10)
			draw_circle(at, 8.0 if d[2] else 6.0, Color.WHITE if d[2] else Color.BLACK)
			draw_circle(at, 5.5 if d[2] else 4.5, d[1])

class Btn extends Control:
	var glyph := ""
	var text := ""
	var col := Color.WHITE
	var down := false
	func _draw():
		var c = size / 2
		var r = size.x / 2
		draw_circle(c, r, Color(col.r * 0.5, col.g * 0.5, col.b * 0.5, 0.9) if down else Color(0.05, 0.07, 0.12, 0.65))
		draw_arc(c, r - 2, 0, TAU, 40, col, 4.0)
		var g = c + Vector2(0, -12)
		match glyph:
			"cross":
				draw_line(g + Vector2(-16, -16), g + Vector2(16, 16), col, 6.0)
				draw_line(g + Vector2(16, -16), g + Vector2(-16, 16), col, 6.0)
			"circle":
				draw_arc(g, 18, 0, TAU, 32, col, 6.0)
			"square":
				draw_rect(Rect2(g - Vector2(17, 17), Vector2(34, 34)), col, false, 6.0)
			"down":
				draw_polyline(PackedVector2Array([g + Vector2(0, 18), g + Vector2(20, -15), g + Vector2(-20, -15), g + Vector2(0, 18)]), col, 6.0)
			"triangle":
				draw_polyline(PackedVector2Array([g + Vector2(0, -20), g + Vector2(20, 15), g + Vector2(-20, 15), g + Vector2(0, -20)]), col, 6.0)
		var font = get_theme_default_font()
		draw_string(font, Vector2(0, c.y + 30), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color.WHITE)

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view = get_viewport_rect().size
	knob = Ring.new()
	knob.size = Vector2(220, 220)
	knob.position = Vector2(40, view.y - 250)
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(knob)
	map = MiniMap.new()
	map.size = Vector2(220, 170)
	map.position = Vector2(view.x - 240, 12)
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(map)
	var pause = Button.new()
	pause.text = "II"
	pause.position = Vector2(view.x / 2 - 30, 12)
	pause.size = Vector2(60, 52)
	pause.add_theme_font_size_override("font_size", 24)
	pause.pressed.connect(func(): pressed.emit("JEDA"))
	add_child(pause)
	# nama, lambang, warna, jarak dari pojok kanan bawah, ukuran
	for d in [["GAS", "triangle", Color("66bb6a"), Vector2(175, 185), 148], ["REM", "square", Color("ef5350"), Vector2(312, 150), 116],
			["MUNDUR", "down", Color("42a5f5"), Vector2(445, 150), 116], ["DRIFT", "circle", Color("f06292"), Vector2(290, 285), 108],
			["ITEM", "square", Color("ffca28"), Vector2(150, 310), 108], ["SKILL", "cross", Color("b388ff"), Vector2(150, 430), 108]]:
		var b = Btn.new()
		b.glyph = d[1]
		b.col = d[2]
		b.text = d[0]
		b.size = Vector2(d[4], d[4])
		b.position = view - d[3]
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(b)
		buttons[d[0]] = b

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

func _move(p: Vector2):
	var d = Vector2(clampf(p.x - stick_start.x, -70.0, 70.0), 0)  # hanya kiri-kanan
	stick = d.x / 70.0
	knob.offset = d
	knob.queue_redraw()

func _input(event):
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			for n in buttons:
				if buttons[n].get_global_rect().grow(10).has_point(event.position):
					touches[event.index] = n
					_press(n, true)
					return
			if event.position.x < get_viewport_rect().size.x * 0.45 and stick_touch == -1:
				stick_touch = event.index
				stick_start = event.position
				_move(event.position)
		else:
			if touches.has(event.index):
				_press(touches[event.index], false)
				touches.erase(event.index)
			if event.index == stick_touch:
				stick_touch = -1
				stick_start = Vector2.ZERO
				_move(Vector2.ZERO)
	elif event is InputEventScreenDrag and event.index == stick_touch:
		_move(event.position)
	elif event is InputEventScreenDrag and touches.has(event.index):
		# geser jempol antar pedal tanpa diangkat
		var old: String = touches[event.index]
		for n in ["GAS", "REM", "MUNDUR"]:
			if n != old and old in ["GAS", "REM", "MUNDUR"] and buttons[n].get_global_rect().has_point(event.position):
				_press(old, false)
				touches[event.index] = n
				_press(n, true)
				break
	elif event is InputEventKey and not event.echo:
		var keys = {KEY_C: "SKILL", KEY_X: "ITEM", KEY_Z: "DRIFT", KEY_DOWN: "REM", KEY_UP: "GAS", KEY_S: "MUNDUR"}
		if keys.has(event.keycode):
			_press(keys[event.keycode], event.pressed)
