extends Control
## Semua layar menu PostMan Racing.

const Car = preload("res://car.gd")
const Track = preload("res://track.gd")
const Gfx = preload("res://gfx.gd")
const Report = preload("res://report.gd")
const Settings = preload("res://settings.gd")

const LEVELS = ["SANTAI", "NORMAL", "GILA"]
const SENS = ["HALUS", "SEDANG", "PEKA"]
const GOLD = Color("ffca28")

var game          # main.gd
var box: VBoxContainer
var screen := ""
var lobby_label: Label

class TrackShape extends Control:
	var road := PackedVector2Array()
	var color := Color.WHITE
	func _draw():
		var low = road[0]
		var high = road[0]
		for p in road:
			low = low.min(p)
			high = high.max(p)
		var k = minf((size.x - 24) / (high.x - low.x), (size.y - 24) / (high.y - low.y))
		var line := PackedVector2Array()
		for p in road:
			line.append((p - (low + high) / 2) * k + size / 2)
		line.append(line[0])
		draw_polyline(line, Color(0, 0, 0, 0.7), 12.0, true)
		draw_polyline(line, color, 5.0, true)
		draw_circle(line[0], 7.0, Color.WHITE)

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = _theme()

func _flat(bg: Color, border: Color, radius := 16, width := 3) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(10)
	s.shadow_size = 6
	s.shadow_color = Color(0, 0, 0, 0.35)
	return s

func _theme() -> Theme:
	var t = Theme.new()
	t.set_stylebox("normal", "Button", _flat(Color(0.08, 0.11, 0.22, 0.92), Color(1, 1, 1, 0.25)))
	t.set_stylebox("hover", "Button", _flat(Color(0.13, 0.18, 0.34, 0.95), GOLD))
	t.set_stylebox("pressed", "Button", _flat(Color(0.55, 0.36, 0.04, 0.96), GOLD))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("normal", "LineEdit", _flat(Color(0.05, 0.07, 0.15, 0.95), Color(1, 1, 1, 0.3), 12, 2))
	t.set_stylebox("panel", "PanelContainer", _flat(Color(0.03, 0.05, 0.12, 0.84), Color(1, 0.79, 0.16, 0.6), 22))
	t.set_color("font_color", "Button", Color.WHITE)
	t.set_font_size("font_size", "Button", 23)
	t.set_font_size("font_size", "Label", 19)
	t.set_font_size("font_size", "LineEdit", 20)
	return t

func _text(parent: Node, text: String, size_px := 19, color := Color.WHITE, center := true) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", int(size_px / 5.0) + 2)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l

func _button(parent: Node, text: String, action: Callable, primary := false) -> Button:
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 58)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if primary:
		b.add_theme_stylebox_override("normal", _flat(Color("e65100"), GOLD))
		b.add_theme_stylebox_override("hover", _flat(Color("f57c00"), Color.WHITE))
		b.add_theme_font_size_override("font_size", 28)
	b.add_theme_color_override("font_disabled_color", Color("b0bec5"))
	b.pressed.connect(func():
		game._play("klik")
		action.call())
	parent.add_child(b)
	return b

func _row(parent: Node) -> HBoxContainer:
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	parent.add_child(h)
	return h

# Panel baru: di kiri (mobil terlihat di kanan) atau di tengah
func _page(name_id: String, title: String, width := 440, centered := false) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	screen = name_id
	lobby_label = null
	show()
	var panel = PanelContainer.new()
	panel.custom_minimum_size.x = width
	add_child(panel)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	if title != "":
		_text(box, title, 30, GOLD)
	_place.call_deferred(panel, centered)

func _place(panel: Control, centered: bool) -> void:
	if not is_instance_valid(panel):
		return
	panel.reset_size()
	var view = get_viewport_rect().size
	panel.position = Vector2((view.x - panel.size.x) / 2 if centered else 36.0, (view.y - panel.size.y) / 2)

func home() -> void:
	game.set_preview(true)
	_page("home", "")
	_text(box, "POSTMAN", 62, GOLD)
	_text(box, "★ OFF-ROAD RACING ★", 22, Color("4fc3f7"))
	_button(box, "BALAPAN CEPAT", func():
		game.mode = "biasa"
		tracks(), true)
	var m = _row(box)
	_button(m, "TURNAMEN", cup_page)
	_button(m, "LOMBA WAKTU", func():
		game.mode = "waktu"
		tracks())
	_button(box, "MULTIPLAYER", multiplayer_page)
	var g = _row(box)
	_button(g, "GARASI", garage)
	_button(g, "BENGKEL", shop)
	var k = _row(box)
	_button(k, "REKOR", records)
	_button(k, "KREDIT", credits)
	_button(k, "KELUAR", func(): get_tree().quit())
	var h = _row(box)
	_button(h, "PENGATURAN", settings_page)
	_button(h, "CARA MAIN", help_page)
	_text(box, "%s  •  %s  •  %d koin" % [Settings.data["nama"], Car.LIST[Settings.data["mobil"]]["name"], Settings.data["koin"]], 17)

func garage() -> void:
	game.set_preview(true)
	_page("garage", "GARASI")
	var d = Car.LIST[Settings.data["mobil"]]
	var h = _row(box)
	_button(h, "<", func(): _car(-1))
	var n = _text(h, d["name"], 34, Color(d["color"]).lightened(0.25))
	n.custom_minimum_size.x = 210
	_button(h, ">", func(): _car(1))
	_text(box, "%s  (%d/%d)" % [d["type"], Settings.data["mobil"] + 1, Car.LIST.size()], 17, Color("4fc3f7"))
	_stat("Kecepatan", d["speed"], 24.0, 30.0)
	_stat("Akselerasi", d["accel"], 6.0, 20.0)
	_stat("Belok", d["turn"], 1.4, 2.5)
	_text(box, "SKILL: " + d["skill"], 24, GOLD)
	var desc = _text(box, d["desc"], 17)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 400
	var paint = Settings.paint(Settings.data["mobil"])
	_button(box, "WARNA: %s" % ("ASLI" if paint == 0 else "#%d" % paint), func():
		var all = Settings.data["warna"]
		all[Settings.data["mobil"]] = (paint + 1) % Car.PAINTS.size()
		Settings.put("warna", all)
		game.car_changed()
		garage())
	_button(box, "PAKAI MOBIL INI", _back, true)

func _car(step: int) -> void:
	Settings.put("mobil", posmod(Settings.data["mobil"] + step, Car.LIST.size()))
	game.car_changed()
	garage()

func _stat(label: String, value: float, low: float, high: float) -> void:
	var h = _row(box)
	_text(h, label, 18, Color.WHITE, false).custom_minimum_size.x = 120
	var bar = ProgressBar.new()
	bar.show_percentage = false
	bar.value = (value - low) / (high - low) * 100.0
	bar.custom_minimum_size = Vector2(260, 18)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", _flat(Color(1, 1, 1, 0.12), Color.TRANSPARENT, 8, 0))
	bar.add_theme_stylebox_override("fill", _flat(GOLD, Color.TRANSPARENT, 8, 0))
	h.add_child(bar)

func _back() -> void:
	if game.state == "lobby":
		game.car_changed()
		lobby()
	else:
		home()

func tracks() -> void:
	game.set_preview(false)
	var online = game.state == "lobby"
	_page("tracks", "PILIH SIRKUIT", 1100, true)
	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	for i in Track.LIST.size():
		var info = Track.LIST[i]
		var chosen = i == Settings.data["sirkuit"]
		var b = _button(grid, "", func():
			Settings.put("sirkuit", i)
			game.show_track(i)
			tracks())
		b.custom_minimum_size = Vector2(250, 160)
		if chosen:
			b.add_theme_stylebox_override("normal", _flat(Color(0.2, 0.28, 0.5, 0.97), GOLD, 16, 5))
		var shape = TrackShape.new()
		for p in info["points"]:
			shape.road.append(Vector2(p[0], p[1]))
		shape.color = Color(info["curb"])
		shape.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shape.offset_bottom = -44
		shape.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(shape)
		var l = _text(b, info["name"], 19, GOLD if chosen else Color.WHITE)
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.offset_top = -40
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var opt = _row(box)
	_button(opt, "PUTARAN: %d" % Settings.data["putaran"], func():
		Settings.put("putaran", {1: 3, 3: 5, 5: 1}.get(Settings.data["putaran"], 3))
		tracks())
	_button(opt, "LAWAN: " + LEVELS[Settings.data["level"]], func():
		Settings.put("level", (Settings.data["level"] + 1) % 3)
		tracks())
	var go = _row(box)
	_button(go, "KEMBALI", lobby if online else home)
	_button(go, "MULAI BALAPAN!", game.host_start if online else func(): game.start_mode(game.mode), true)

func multiplayer_page() -> void:
	game.set_preview(true)
	_page("multi", "MULTIPLAYER")
	_text(box, "Semua HP harus di WiFi / hotspot yang sama", 17)
	_button(box, "BUAT ROOM", game.host, true)
	var ip = LineEdit.new()
	ip.placeholder_text = "IP HP pembuat room"
	ip.custom_minimum_size.y = 56
	box.add_child(ip)
	_button(box, "GABUNG ROOM", func(): game.join(ip.text))
	_button(box, "KEMBALI", home)

func lobby() -> void:
	game.set_preview(true)
	_page("lobby", "RUANG TUNGGU")
	if game.is_host():
		var ips = Array(IP.get_local_addresses()).filter(func(a): return a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."))
		_text(box, "IP: " + ", ".join(ips), 22, Color("4fc3f7"))
	lobby_label = _text(box, "", 20)
	update_lobby(game.lobby_names)
	_button(box, "GANTI MOBIL", garage)
	if game.is_host():
		_button(box, "PILIH SIRKUIT & MULAI", tracks, true)
	else:
		_text(box, "Menunggu pembuat room memulai...", 18, GOLD)
	_button(box, "KELUAR ROOM", game.leave)

func update_lobby(names: Array) -> void:
	if lobby_label and is_instance_valid(lobby_label):
		lobby_label.text = "Pemain (%d/%d):\n%s" % [names.size(), game.SEATS, "\n".join(names)]

func settings_page() -> void:
	_page("settings", "PENGATURAN")
	var nama = LineEdit.new()
	nama.text = Settings.data["nama"]
	nama.placeholder_text = "Nama pembalap"
	nama.max_length = 12
	nama.custom_minimum_size.y = 54
	nama.text_changed.connect(func(t): Settings.put("nama", t.strip_edges() if t.strip_edges() != "" else "Pembalap"))
	box.add_child(nama)
	_button(box, Gfx.label(), func():
		Gfx.cycle(game)
		settings_page())
	for item in [["musik", "MUSIK"], ["suara", "EFEK SUARA"]]:
		_button(box, "%s: %s" % [item[1], "NYALA" if Settings.data[item[0]] else "MATI"], func():
			Settings.put(item[0], not Settings.data[item[0]])
			game.apply_audio()
			settings_page())
	_button(box, "KEMUDI: " + SENS[Settings.data["peka"]], func():
		Settings.put("peka", (Settings.data["peka"] + 1) % 3)
		settings_page())
	var rep = _button(box, "SALIN LAPORAN CRASH", func(): DisplayServer.clipboard_set(Report.text()))
	rep.pressed.connect(func(): rep.text = "TERSALIN, tempel di chat")
	_button(box, "KEMBALI", home, true)

func help_page() -> void:
	_page("help", "CARA MAIN", 620, true)
	var lines = [
		"Panah kiri dan kanan untuk belok.",
		"GAS: tahan untuk melaju. MUNDUR: berjalan ke belakang.",
		"DRIFT: tahan saat belok (ikut nge-gas); dilepas setelah agak lama = dorongan.",
		"REM: berhenti cepat sebelum tikungan tajam.",
		"Tombol kecil kiri: ganti kamera, klakson, kembali ke jalan.",
		"SKILL: jurus khas mobil, terisi ulang tiap 14 detik.",
		"ITEM: ambil kotak kuning, lalu tekan untuk dipakai.",
		"ROKET kejar lawan, OLI bikin selip, TURBO ngebut, PERISAI kebal.",
		"Papan kayu di lintasan = lompat dan dapat dorongan.",
	]
	for t in lines:
		_text(box, t, 19, Color.WHITE, false)
	_button(box, "MENGERTI", home, true)

func pause_page() -> void:
	_page("pause", "JEDA", 440, true)
	if game.is_online():
		_text(box, "Balapan bersama tetap berjalan", 17)
	_button(box, "LANJUT", game.resume, true)
	if not game.is_online():
		_button(box, "ULANGI", game.solo_start)
	_button(box, "KELUAR", game.leave)

func results(rows: Array) -> void:
	_page("results", "HASIL BALAPAN", 620, true)
	var table = _text(box, "\n".join(rows), 20)
	table.name = "tabel"
	if game.mode == "turnamen" and not game.is_online():
		if game.cup_round < 3:
			_button(box, "BALAPAN BERIKUTNYA", game.next_round, true)
	elif game.is_host():
		_button(box, "BALAP LAGI", game.again, true)
	else:
		_text(box, "Menunggu pembuat room...", 18, GOLD)
	_button(box, "KELUAR", game.leave)

func set_results(rows: Array) -> void:
	var t = box.get_node_or_null("tabel") if screen == "results" else null
	if t:
		t.text = "\n".join(rows)

func cup_page() -> void:
	_page("cup", "TURNAMEN", 620, true)
	var cups = ["PIALA NUSANTARA", "PIALA PETUALANG"]
	_button(box, "< %s >" % cups[game.cup_set], func():
		game.cup_set = 1 - game.cup_set
		cup_page())
	var names = []
	for i in 4:
		names.append(Track.LIST[game.cup_set * 4 + i]["name"])
	_text(box, "  •  ".join(names), 17)
	_text(box, "Poin dijumlahkan. Juara dapat bonus 500 koin.", 18)
	_button(box, "PUTARAN: %d" % Settings.data["putaran"], func():
		Settings.put("putaran", {1: 3, 3: 5, 5: 1}.get(Settings.data["putaran"], 3))
		cup_page())
	_button(box, "LAWAN: " + LEVELS[Settings.data["level"]], func():
		Settings.put("level", (Settings.data["level"] + 1) % 3)
		cup_page())
	_button(box, "MULAI TURNAMEN", func(): game.start_mode("turnamen"), true)
	_button(box, "KEMBALI", home)

func shop() -> void:
	game.set_preview(true)
	_page("shop", "BENGKEL")
	var car = Settings.data["mobil"]
	_text(box, "%s  •  %d koin" % [Car.LIST[car]["name"], Settings.data["koin"]], 21)
	var levels = Settings.upgrades(car)
	for i in 3:
		var lv: int = levels[i]
		var price = 100 * (lv + 1)
		var title: String = ["MESIN", "GAS", "BAN"][i]
		var b = _button(box, "%s  %s  %s" % [title, "■".repeat(lv) + "□".repeat(5 - lv), "MAKS" if lv >= 5 else "%d koin" % price], func():
			var all = Settings.data["upgrade"]
			var now: Array = Settings.upgrades(car).duplicate()
			now[i] += 1
			all[car] = now
			Settings.put("upgrade", all)
			Settings.put("koin", Settings.data["koin"] - price)
			shop())
		b.disabled = lv >= 5 or Settings.data["koin"] < price
	_text(box, "Upgrade berlaku di mode satu pemain", 16)
	_button(box, "KEMBALI", home, true)

func records() -> void:
	_page("records", "REKOR", 640, true)
	_text(box, "Balapan: %d    Menang: %d    Koin: %d" % [Settings.data["balapan"], Settings.data["menang"], Settings.data["koin"]], 20, Color("4fc3f7"))
	var table = GridContainer.new()
	table.columns = 2
	table.add_theme_constant_override("h_separation", 30)
	box.add_child(table)
	for i in Track.LIST.size():
		var parts = []
		for n in [1, 3, 5]:
			var t = Settings.data["rekor"].get("v2-%d-%d" % [i, n], 0.0)
			parts.append("%dx: %s" % [n, "-" if t == 0.0 else "%.1f" % t])
		_text(table, "%s\n%s" % [Track.LIST[i]["name"], "   ".join(parts)], 17).custom_minimum_size.x = 280
	_button(box, "KEMBALI", home, true)

func credits() -> void:
	_page("credits", "KREDIT", 620, true)
	_text(box, "PostMan Racing\n\nPemandangan: Kenney dan KayKit (Kay Lousberg), lisensi CC0\nMesin game: Godot Engine", 19)
	_button(box, "KEMBALI", home, true)
