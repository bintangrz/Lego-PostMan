extends Node3D

const PORT = 24567
const SPAWN = [Vector3(-2, 1, 14), Vector3(2, 1, 14)]

var players = []
var me = 0
var online = false
var playing = false
var packages = []
var got = 0
var bridge_built = false
var raptor
var bait
var bait_time = 0.0
var cam
var ui
var menu
var info
var ip_box
var stick_id = -1
var stick_start = Vector2.ZERO
var stick = Vector2.ZERO
var buttons = {}

func _ready():
	_world()
	_menu()
	multiplayer.peer_connected.connect(func(_id):
		if multiplayer.is_server(): _start(0))
	multiplayer.connected_to_server.connect(func(): _start(1))
	multiplayer.connection_failed.connect(_quit_game)
	multiplayer.server_disconnected.connect(_quit_game)
	multiplayer.peer_disconnected.connect(func(_id): _quit_game())

func _quit_game():
	multiplayer.multiplayer_peer = null
	get_tree().reload_current_scene()

# ---------- dunia balok ----------
func _mat(color):
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.25
	return m

func _brick(parent, pos, size, color, studs = true):
	var mesh = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _mat(color)
	mesh.position = pos
	parent.add_child(mesh)
	if studs:
		var stud = CylinderMesh.new()
		stud.top_radius = 0.18
		stud.bottom_radius = 0.18
		stud.height = 0.12
		for x in int(size.x):
			for z in int(size.z):
				var s = MeshInstance3D.new()
				s.mesh = stud
				s.material_override = mesh.material_override
				s.position = Vector3(x - size.x / 2 + 0.5, size.y / 2 + 0.06, z - size.z / 2 + 0.5)
				mesh.add_child(s)
	return mesh

func _solid(pos, size, color):
	var body = StaticBody3D.new()
	body.position = pos
	add_child(body)
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	_brick(body, Vector3.ZERO, size, color)

func _world():
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	var sky = Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = sky
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	_brick(self, Vector3(0, -2.5, 0), Vector3(120, 1, 120), Color("1e88e5"), false)
	_solid(Vector3(0, -0.5, 8), Vector3(24, 1, 18), Color("43a047"))
	_solid(Vector3(0, -0.5, -14), Vector3(24, 1, 18), Color("2e7d32"))
	for p in [Vector3(-10, 0, 14), Vector3(10, 0, 8), Vector3(-9, 0, 2), Vector3(9, 0, -9), Vector3(-10, 0, -18), Vector3(6, 0, -21)]:
		_solid(p + Vector3(0, 1, 0), Vector3(1, 2, 1), Color("6d4c41"))
		for i in 3:
			_brick(self, p + Vector3(0, 2.3 + i * 0.6, 0), Vector3(4 - i, 0.6, 4 - i), Color("66bb6a"))
	_brick(self, Vector3(0, 0.6, 16), Vector3(1, 1.2, 1), Color("e53935"))
	for p in [Vector3(7, 0.5, 6), Vector3(-7, 0.5, -12), Vector3(7, 0.5, -18)]:
		var box = _brick(self, p, Vector3(1, 1, 1), Color("ffb300"))
		packages.append(box)
	raptor = _dino()
	raptor.position = Vector3(0, 0, -18)
	for i in 2:
		players.append(_person(i))
	cam = Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 13, 26)
	cam.rotation_degrees.x = -42

func _person(i):
	var p = CharacterBody3D.new()
	p.position = SPAWN[i]
	add_child(p)
	var col = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.8
	col.shape = shape
	p.add_child(col)
	var shirt = Color("d32f2f") if i == 0 else Color("fb8c00")
	for x in [-0.22, 0.22]:
		_brick(p, Vector3(x, -0.6, 0), Vector3(0.36, 0.6, 0.4), Color("283593"), false)
	_brick(p, Vector3(0, 0.05, 0), Vector3(0.9, 0.7, 0.5), shirt, false)
	_brick(p, Vector3(0, 0.65, 0), Vector3(0.55, 0.5, 0.5), Color("fdd835"), false)
	_brick(p, Vector3(0, 0.98, 0), Vector3(0.65, 0.18, 0.65), shirt, false)
	for x in [-0.12, 0.12]:
		_brick(p, Vector3(x, 0.7, 0.26), Vector3(0.08, 0.08, 0.02), Color.BLACK, false)
	return p

func _dino():
	var d = Node3D.new()
	add_child(d)
	var c = Color("8d6e63")
	_brick(d, Vector3(0, 1.2, 0), Vector3(1, 1, 2), c)
	_brick(d, Vector3(0, 2.0, 1.2), Vector3(0.8, 0.8, 1), c)
	_brick(d, Vector3(0, 1.3, -1.6), Vector3(0.4, 0.4, 1.4), c, false)
	for x in [-0.35, 0.35]:
		_brick(d, Vector3(x, 0.4, 0), Vector3(0.3, 0.8, 0.4), c, false)
		_brick(d, Vector3(x, 2.15, 1.72), Vector3(0.15, 0.15, 0.05), Color.RED, false)
	return d

# ---------- menu & tombol ----------
func _button(text, action):
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(460, 80)
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(action)
	menu.add_child(b)

func _menu():
	ui = CanvasLayer.new()
	add_child(ui)
	info = Label.new()
	info.position = Vector2(30, 20)
	info.add_theme_font_size_override("font_size", 30)
	info.add_theme_constant_override("outline_size", 8)
	info.add_theme_color_override("font_outline_color", Color.BLACK)
	ui.add_child(info)
	info.text = "LEGO POSTMAN"
	menu = VBoxContainer.new()
	menu.position = Vector2(410, 150)
	ui.add_child(menu)
	_button("Main Sendiri", func(): _start(0))
	_button("Buat Room (HP 1)", _host)
	ip_box = LineEdit.new()
	ip_box.placeholder_text = "IP HP 1, contoh 192.168.43.1"
	ip_box.custom_minimum_size.y = 70
	menu.add_child(ip_box)
	_button("Gabung (HP 2)", _join)

func _host():
	var peer = ENetMultiplayerPeer.new()
	if peer.create_server(PORT, 1) != OK:
		info.text = "Gagal membuat room"
		return
	multiplayer.multiplayer_peer = peer
	online = true
	var ips = Array(IP.get_local_addresses()).filter(func(a): return a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."))
	info.text = "Menunggu HP 2... IP kamu: " + ", ".join(ips)
	menu.hide()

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
	var names = ["AKSI", "GANTI"] if not online else ["AKSI"]
	for i in names.size():
		var l = Label.new()
		l.text = names[i]
		l.size = Vector2(170, 170)
		l.position = get_viewport().get_visible_rect().size - Vector2(220 + i * 200, 220)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 34)
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 0.45)
		style.set_corner_radius_all(85)
		l.add_theme_stylebox_override("normal", style)
		ui.add_child(l)
		buttons[names[i]] = l

func _input(event):
	if not playing: return
	if event is InputEventScreenTouch:
		if event.pressed:
			for n in buttons:
				if buttons[n].get_global_rect().has_point(event.position):
					if n == "AKSI": _action()
					else: me = 1 - me
					return
			if event.position.x < get_viewport().get_visible_rect().size.x / 2:
				stick_id = event.index
				stick_start = event.position
		elif event.index == stick_id:
			stick_id = -1
			stick = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == stick_id:
		stick = ((event.position - stick_start) / 100.0).limit_length(1.0)

# ---------- aturan main ----------
func _action():
	var p = players[me].position
	if me == 0:
		_throw_bait.rpc(p + players[0].basis.z * 6)
	elif abs(p.x) < 4 and p.z < 2 and p.z > -8:
		_build.rpc()

@rpc("any_peer", "call_local", "reliable")
func _throw_bait(pos):
	if bait: bait.queue_free()
	bait = _brick(self, Vector3(pos.x, 0.3, pos.z), Vector3(1, 0.5, 1), Color("ec407a"))
	bait_time = 5.0

@rpc("any_peer", "call_local", "reliable")
func _build():
	if bridge_built: return
	bridge_built = true
	_solid(Vector3(0, -0.5, -3), Vector3(4, 1, 4), Color("a1887f"))

@rpc("any_peer", "call_local", "reliable")
func _collect(i):
	if packages[i].visible:
		packages[i].hide()
		got += 1

@rpc("authority", "call_local", "reliable")
func _respawn(i):
	players[i].position = SPAWN[i]

@rpc("any_peer", "unreliable_ordered")
func _sync_player(i, pos, angle):
	players[i].position = pos
	players[i].rotation.y = angle

@rpc("authority", "unreliable_ordered")
func _sync_dino(pos, angle):
	raptor.position = pos
	raptor.rotation.y = angle

func _physics_process(delta):
	if not playing: return
	var p = players[me]
	var move = stick + Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var speed = 7.0 if me == 0 else 5.5
	p.velocity = Vector3(move.x * speed, p.velocity.y - 25 * delta, move.y * speed)
	p.move_and_slide()
	if move.length() > 0.1:
		p.rotation.y = atan2(move.x, move.y)
	if p.position.y < -3:
		p.position = SPAWN[me]
		p.velocity = Vector3.ZERO
	if online:
		_sync_player.rpc(me, p.position, p.rotation.y)
	if bait:
		bait_time -= delta
		if bait_time <= 0:
			bait.queue_free()
			bait = null
	if not online or multiplayer.is_server():
		_move_dino(delta)
	for i in packages.size():
		if packages[i].visible and p.position.distance_to(packages[i].position) < 1.5:
			_collect.rpc(i)
	cam.position = cam.position.lerp(p.position + Vector3(0, 11, 11), 5 * delta)
	if got == 3 and p.position.distance_to(Vector3(0, 1, 16)) < 2:
		info.text = "MENANG! Semua paket terkirim!"
	else:
		var role = "Pak Pos (AKSI: lempar umpan)" if me == 0 else "Montir (AKSI: rakit jembatan di tepi sungai)"
		info.text = "%s\nPaket %d/3%s" % [role, got, " - bawa ke kotak pos merah!" if got == 3 else ""]

func _move_dino(delta):
	var target = Vector3(0, 0, -18)
	if bait and bait.position.z < -5:
		target = bait.position
	else:
		var best = 10.0
		for q in players:
			var d = raptor.position.distance_to(q.position)
			if q.position.z < -5 and d < best:
				best = d
				target = q.position
	target.y = 0
	var dir = target - raptor.position
	if dir.length() > 0.5:
		raptor.position += dir.normalized() * 4.0 * delta
		raptor.rotation.y = atan2(dir.x, dir.z)
	for i in 2:
		if raptor.position.distance_to(players[i].position) < 1.8:
			_respawn.rpc(i)
	if online:
		_sync_dino.rpc(raptor.position, raptor.rotation.y)
