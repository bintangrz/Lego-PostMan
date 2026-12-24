extends Node3D
## Level cerita 1: Makam Raja Ombak (ruang 1: mulut gua, ruang 2: air pasang).

const Lego = preload("res://lego.gd")
const AudioLib = preload("res://audio.gd")
const Gfx = preload("res://gfx.gd")
const PORT = 24568  # beda dari dunia bebas
const WATER_LOW = -0.2
const DROWN = 1.3
const RISE = 0.035     # tenggelam setelah +- 42 detik
const WHEEL_TIME = 8.0
const PADS = [Vector3(-6, 0, -20), Vector3(6, 0, -20)]
const FIRE = Vector3(-5, 0, 7)
const BRAZIERS = [Vector3(-4, 0, -7), Vector3(4, 0, -7)]

var players = []
var me = 0
var online = false
var playing = false
var room = 1
var torch = [false, false]
var lit = [false, false]
var water_y = WATER_LOW
var progress = 0.0
var solved = false
var done = false
var elapsed = 0.0
var clock = 0.0
var cam: Camera3D
var water: MeshInstance3D
var door1: Node3D
var door2: Node3D
var wheels = []
var flames = []
var sfx = {}
var ui: CanvasLayer
var menu: VBoxContainer
var info: Label
var ip_box: LineEdit
var buttons = {}
var stick_id = -1
var stick_start = Vector2.ZERO
var stick = Vector2.ZERO

func _ready():
	set_meta("keep_lights", true)  # obor adalah bagian permainan
	sfx = AudioLib.build(self)["sfx"]
	_replace_music()
	_build_world()
	for i in 2:
		players.append(_actor(i))
	cam = Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 11, 18)
	cam.rotation_degrees.x = -48
	_build_ui()
	Gfx.apply(self)
	multiplayer.peer_connected.connect(func(_id):
		if multiplayer.is_server(): _start(0))
	multiplayer.connected_to_server.connect(func(): _start(1))
	multiplayer.connection_failed.connect(_leave)
	multiplayer.server_disconnected.connect(_leave)
	multiplayer.peer_disconnected.connect(func(_id): _leave())

func _leave():
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	get_tree().change_scene_to_file("res://main.tscn")

# Musik makam: dengung rendah dan nada jarang, menggantikan musik dunia bebas
func _replace_music():
	for c in get_children():
		if c is AudioStreamPlayer and c.autoplay:
			c.autoplay = false
			c.stop()
			var data = PackedByteArray()
			data.resize(12 * AudioLib.RATE * 2)
			for k in 4:
				AudioLib._tone(data, k * 3.0, 3.0, 55.0, 55.0 - k, 0.22, true)
			var notes = [220.0, 261.6, 207.7, 196.0, 220.0, 164.8]
			for k in notes.size():
				AudioLib._tone(data, k * 2.0 + 0.5, 1.4, notes[k], notes[k], 0.1, true)
			var w = AudioLib._wave(data)
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_end = data.size() / 2
			c.stream = w
			c.play()

func _play(n):
	if sfx.has(n): sfx[n].play()

# ---------- dunia ----------
func _flame(pos, visible_now):
	var f = Node3D.new()
	f.position = pos
	add_child(f)
	Lego.brick(f, Vector3.ZERO, Vector3(0.45, 0.45, 0.45), Color("ff9800"), false, true)
	Lego.brick(f, Vector3(0, 0.33, 0), Vector3(0.25, 0.3, 0.25), Color("ffeb3b"), false, true)
	var l = OmniLight3D.new()
	l.light_color = Color("ffab40")
	l.light_energy = 2.0
	l.omni_range = 9.0
	l.position.y = 0.5
	f.add_child(l)
	f.visible = visible_now
	flames.append(f)
	return f

func _build_world():
	var env = WorldEnvironment.new()
	var e = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("05070c")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("4a5a80")
	e.ambient_light_energy = 0.5
	e.glow_enabled = true
	env.environment = e
	add_child(env)
	var moon = DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-60, 25, 0)
	moon.light_color = Color("8fa8d8")
	moon.light_energy = 0.35
	moon.shadow_enabled = true
	add_child(moon)
	var rock = Color("4b4a52")
	var floor_c = Color("6b6258")
	# lantai: ruang 1 dengan jurang di z 0..-2.5, lalu ruang 2
	Lego.solid(self, Vector3(0, -0.5, 5), Vector3(18, 1, 10), floor_c)
	Lego.solid(self, Vector3(0, -0.5, -6.25), Vector3(18, 1, 7.5), floor_c)
	for x in [-9.0, 9.0]:
		Lego.solid(self, Vector3(x, 1.5, -10), Vector3(1, 6, 40), rock, false)
	for z in [-10.0, -30.0]:
		for x in [-5.75, 5.75]:
			Lego.solid(self, Vector3(x, 0.25, z), Vector3(6.5, 3, 1), rock.darkened(0.1), false)
	Lego.solid(self, Vector3(0, 1.5, 10.5), Vector3(18, 3, 1), rock, false).visible = false
	# lantai ruang 2
	Lego.solid(self, Vector3(0, -0.5, -20), Vector3(17, 1, 20), floor_c.darkened(0.1))
	Lego.solid(self, Vector3(0, -0.5, -33), Vector3(17, 1, 6), floor_c)  # lorong keluar
	var rng = RandomNumberGenerator.new()
	rng.seed = 11
	for i in 60:
		var side = -1.0 if i % 2 == 0 else 1.0
		var h = rng.randf_range(0.5, 2.6)
		Lego.brick(self, Vector3(side * rng.randf_range(7.8, 8.4), h / 2, rng.randf_range(-29.0, 9.0)), Vector3(1, h, 1), rock.lightened(rng.randf_range(0.0, 0.15)))
	for i in 40:
		var p = Vector3(rng.randf_range(-7.0, 7.0), 0.05, rng.randf_range(-29.0, 9.0))
		if p.z < 0.5 and p.z > -3.0: continue
		Lego.brick(self, p, Vector3(rng.randf_range(0.15, 0.5), 0.1, rng.randf_range(0.15, 0.5)), rock.lightened(0.2), false)
	for x in [-6.5, -2.0, 2.5, 6.0]:  # batu runcing di dasar jurang
		Lego.prism(self, Vector3(x, -3.0, -1.25), Vector3(1.2, 2.0, 1.2), rock.lightened(0.25))
	# api sumber obor dan dua tungku
	Lego.brick(self, FIRE + Vector3(0, 0.35, 0), Vector3(1.2, 0.7, 1.2), rock.lightened(0.2))
	_flame(FIRE + Vector3(0, 1.0, 0), true)
	for b in BRAZIERS:
		Lego.brick(self, b + Vector3(0, 0.6, 0), Vector3(0.5, 1.2, 0.5), Color("37474f"), false)
		Lego.brick(self, b + Vector3(0, 1.3, 0), Vector3(1.1, 0.25, 1.1), Color("455a64"), false)
		_flame(b + Vector3(0, 1.65, 0), false)
	door1 = Lego.solid(self, Vector3(0, 0.75, -10), Vector3(5, 2.5, 0.8), Color("8d7b5a"))
	door2 = Lego.solid(self, Vector3(0, 0.75, -30), Vector3(5, 2.5, 0.8), Color("8d7b5a"))
	Lego.brick(door1, Vector3(0, 0.2, 0.45), Vector3(1.0, 1.0, 0.15), Color("ffca28"), false, true)
	for i in 2:
		Lego.brick(self, PADS[i] + Vector3(0, 0.04, 0), Vector3(2.6, 0.08, 2.6), Color("1565c0") if i == 0 else Color("ef6c00"), false, true)
		var w = Node3D.new()
		w.position = PADS[i] + Vector3(-2.0 if i == 0 else 2.0, 1.3, 0)
		w.rotation.z = PI / 2
		add_child(w)
		Lego.torus(w, Vector3.ZERO, 0.7, 0.95, Color("a1662f"))
		for k in 3:
			var spoke = Lego.brick(w, Vector3.ZERO, Vector3(1.6, 0.14, 0.14), Color("a1662f"), false)
			spoke.rotation.y = k * PI / 3
		wheels.append(w)
		var l = OmniLight3D.new()
		l.position = PADS[i] + Vector3(0, 2.5, 0)
		l.light_color = Color("90caf9") if i == 0 else Color("ffcc80")
		l.omni_range = 6.0
		add_child(l)
	water = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(17, 19)
	water.mesh = plane
	var wm = StandardMaterial3D.new()
	wm.albedo_color = Color(0.1, 0.45, 0.7, 0.6)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.roughness = 0.2
	water.material_override = wm
	water.position = Vector3(0, WATER_LOW, -20)
	add_child(water)

func _spawn(i):
	var x = -1.2 if i == 0 else 1.2
	if room == 2: return Vector3(x, 0.1, -12.5)
	return Vector3(x, 0.1, 6)

func _actor(i):
	var p = CharacterBody3D.new()
	add_child(p)
	p.position = _spawn(i)
	var col = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.8
	col.shape = shape
	col.position.y = 0.9
	p.add_child(col)
	p.floor_snap_length = 0.3
	var fig = Lego.minifig(p, "explorer" if i == 0 else "hero")
	p.set_meta("fig", fig)
	p.set_meta("last", p.position)
	# cahaya kecil supaya pemain terlihat, plus obor yang dibawa
	var glow = OmniLight3D.new()
	glow.position = Vector3(0, 2.2, 0.8)
	glow.omni_range = 4.0
	glow.light_energy = 0.7
	p.add_child(glow)
	var held = _flame(Vector3.ZERO, false)
	held.reparent(p, false)
	held.position = Vector3(0.7, 1.7, 0.2)
	held.scale = Vector3.ONE * 0.7
	Lego.brick(held, Vector3(0, -0.6, 0), Vector3(0.16, 0.8, 0.16), Color("5d4037"), false)
	p.set_meta("held", held)
	return p

# ---------- tampilan ----------
func _button(parent, text, action):
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(440, 62)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _build_ui():
	ui = CanvasLayer.new()
	add_child(ui)
	info = Label.new()
	info.position = Vector2(30, 20)
	info.add_theme_font_size_override("font_size", 26)
	info.add_theme_constant_override("outline_size", 8)
	info.add_theme_color_override("font_outline_color", Color.BLACK)
	info.text = "MAKAM RAJA OMBAK"
	ui.add_child(info)
	menu = VBoxContainer.new()
	menu.add_theme_constant_override("separation", 10)
	ui.add_child(menu)
	_button(menu, "MAIN SENDIRI", func(): _start(0))
	_button(menu, "BUAT ROOM (HP 1)", _host)
	ip_box = LineEdit.new()
	ip_box.placeholder_text = "IP HP 1, contoh 192.168.43.1"
	ip_box.custom_minimum_size.y = 56
	menu.add_child(ip_box)
	_button(menu, "GABUNG (HP 2)", _join)
	var g = _button(menu, Gfx.label(), func(): pass)
	g.pressed.connect(func(): g.text = Gfx.cycle(self))
	_button(menu, "KEMBALI KE DUNIA BEBAS", _leave)
	menu.position = (get_viewport().get_visible_rect().size - Vector2(440, 430)) / 2

func _host():
	var peer = ENetMultiplayerPeer.new()
	if peer.create_server(PORT, 1) != OK:
		info.text = "Gagal membuat room"
		return
	multiplayer.multiplayer_peer = peer
	online = true
	var ips = Array(IP.get_local_addresses()).filter(func(a): return a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."))
	info.text = "Menunggu HP 2 (buka level ini juga)... IP: " + ", ".join(ips)

func _join():
	var peer = ENetMultiplayerPeer.new()
	if peer.create_client(ip_box.text.strip_edges(), PORT) != OK:
		info.text = "IP salah"
		return
	multiplayer.multiplayer_peer = peer
	online = true
	info.text = "Menghubungkan..."

func _start(index):
	me = index
	playing = true
	menu.hide()
	var size = get_viewport().get_visible_rect().size
	var names = ["LOMPAT", "AKSI", "KELUAR"]
	if not online: names.insert(2, "GANTI")
	for n in names:
		var l = Label.new()
		l.text = n
		l.size = Vector2(150, 150) if n != "KELUAR" else Vector2(150, 60)
		l.position = {"LOMPAT": size - Vector2(180, 180), "AKSI": size - Vector2(350, 180),
			"GANTI": size - Vector2(180, 350), "KELUAR": Vector2(size.x - 170, 20)}[n]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 26)
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.2, 0.25, 0.35, 0.7)
		style.set_corner_radius_all(75)
		l.add_theme_stylebox_override("normal", style)
		ui.add_child(l)
		buttons[n] = l

func _input(event):
	if not playing: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE: _jump()
		elif event.keycode == KEY_Z: _action()
	if event is InputEventScreenTouch:
		if event.pressed:
			for n in buttons:
				if buttons[n].get_global_rect().has_point(event.position):
					if n == "LOMPAT": _jump()
					elif n == "AKSI": _action()
					elif n == "GANTI": me = 1 - me
					else: _leave()
					return
			if event.position.x < get_viewport().get_visible_rect().size.x / 2:
				stick_id = event.index
				stick_start = event.position
		elif event.index == stick_id:
			stick_id = -1
			stick = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == stick_id:
		stick = ((event.position - stick_start) / 90.0).limit_length(1.0)

# ---------- aturan ----------
func _jump():
	if not done and players[me].is_on_floor():
		players[me].velocity.y = 8.0
		_play("lompat")

func _near(a, b, r = 2.0):
	return Vector2(a.x - b.x, a.z - b.z).length() < r

func _action():
	var p = players[me].position
	if _near(p, FIRE):
		_take_torch.rpc(me)
	elif torch[me]:
		for k in 2:
			if not lit[k] and _near(p, BRAZIERS[k]):
				_light.rpc(k)

@rpc("any_peer", "call_local", "reliable")
func _take_torch(i):
	torch[i] = true
	players[i].get_meta("held").visible = true
	_play("aksi")

@rpc("any_peer", "call_local", "reliable")
func _light(k):
	if lit[k]: return
	lit[k] = true
	flames[1 + k].visible = true
	_play("bangun")
	if lit[0] and lit[1]:
		_open(door1)
		_play("batu")

func _open(door):
	create_tween().tween_property(door, "position:y", -2.6, 1.6)

@rpc("any_peer", "call_local", "reliable")
func _enter_room2():
	if room == 2: return
	room = 2
	for i in 2:
		players[i].position = _spawn(i)
		players[i].velocity = Vector3.ZERO
	create_tween().tween_property(door1, "position:y", 0.75, 0.6)
	_play("batu")

@rpc("authority", "call_local", "reliable")
func _drown():
	water_y = WATER_LOW
	progress = 0.0
	for i in 2:
		players[i].position = _spawn(i)
		players[i].velocity = Vector3.ZERO
	_play("kena")

@rpc("authority", "call_local", "reliable")
func _solve():
	solved = true
	_open(door2)
	_play("artifact")

@rpc("authority", "unreliable_ordered")
func _sync_room(w, pr):
	water_y = w
	progress = pr

@rpc("any_peer", "unreliable_ordered")
func _sync_player(i, pos, angle):
	players[i].position = pos
	players[i].rotation.y = angle

@rpc("any_peer", "call_local", "reliable")
func _finish():
	if done: return
	done = true
	_play("menang")
	var box = VBoxContainer.new()
	ui.add_child(box)
	_button(box, "MAIN LAGI", func():
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		get_tree().reload_current_scene())
	_button(box, "KEMBALI KE DUNIA BEBAS", _leave)
	box.position = (get_viewport().get_visible_rect().size - Vector2(440, 140)) / 2

func _physics_process(delta):
	clock += delta
	for f in flames:
		for c in f.get_children():
			if c is OmniLight3D: c.light_energy = 2.0 + sin(clock * 11.0 + f.position.x) * 0.35
	if not playing: return
	if not done: elapsed += delta
	else: stick = Vector2.ZERO
	for i in 2:
		var p = players[i]
		if online and i != me: continue
		var move = Vector2.ZERO
		if i == me and not done:
			move = (stick + Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")).limit_length(1.0)
		p.velocity = Vector3(move.x * 6.0, p.velocity.y - 25.0 * delta, move.y * 6.0)
		p.move_and_slide()
		if move.length() > 0.1:
			p.rotation.y = atan2(move.x, move.y)
		if p.position.y < -4:
			p.position = _spawn(i)
			p.velocity = Vector3.ZERO
			_play("kena")
	var mine = players[me]
	if online:
		_sync_player.rpc(me, mine.position, mine.rotation.y)
	if room == 1 and lit[0] and lit[1] and mine.position.z < -11.5:
		_enter_room2.rpc()
	if room == 2 and not online or room == 2 and multiplayer.is_server():
		_run_tide(delta)
	if solved and not done and mine.position.z < -31:
		_finish.rpc()
	water.position.y = water_y + sin(clock * 2.0) * 0.03
	for i in 2:
		if room == 2 and not solved and _near(players[0].position, PADS[0], 1.6) != _near(players[1].position, PADS[0], 1.6) \
				and _near(players[0].position, PADS[1], 1.6) != _near(players[1].position, PADS[1], 1.6):
			wheels[i].rotate_x(delta * 2.0)
	_animate(delta)
	cam.position = cam.position.lerp(mine.position * Vector3(0.7, 0, 1) + Vector3(0, 11, 10), 4.0 * delta)
	_hud()

func _run_tide(delta):
	if solved:
		water_y = move_toward(water_y, WATER_LOW, delta * 1.2)
	else:
		var held = 0
		for pad in PADS:
			if _near(players[0].position, pad, 1.6) or _near(players[1].position, pad, 1.6):
				held += 1
		if held == 2:
			progress += delta
		water_y += RISE * delta
		if progress >= WHEEL_TIME:
			_solve.rpc()
		elif water_y >= DROWN:
			_drown.rpc()
	if online:
		_sync_room.rpc(water_y, progress)

func _animate(delta):
	for p in players:
		var moved = p.position - p.get_meta("last")
		p.set_meta("last", p.position)
		Lego.animate(p.get_meta("fig"), delta, {
			"walk": Vector2(moved.x, moved.z).length() / max(delta, 0.001) / 6.0,
			"air": abs(moved.y) > 0.02, "vy": moved.y / max(delta, 0.001), "time": clock})

func _hud():
	var goal
	if done:
		goal = "Ruang 1 dan 2 selesai! Waktu %d detik. Ruang 3 segera hadir." % int(elapsed)
	elif solved:
		goal = "Pintu terbuka! Lari ke depan!"
	elif room == 2:
		goal = "Air naik! Tempatkan DUA pemain di lingkaran roda.\nRoda %d%%   Air %d%%" % [
			int(progress / WHEEL_TIME * 100), int((water_y - WATER_LOW) / (DROWN - WATER_LOW) * 100)]
	elif lit[0] and lit[1]:
		goal = "Pintu batu terbuka. Masuk!"
	elif torch[me]:
		goal = "Lompati jurang, nyalakan 2 tungku (AKSI). Menyala %d/2" % (int(lit[0]) + int(lit[1]))
	else:
		goal = "Gelap sekali. Ambil api di sebelah kiri (AKSI)."
	info.text = goal
