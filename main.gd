extends Node
## PostMan Racing: menu, lobi multiplayer LAN, dan jalannya balapan.

const Track = preload("res://track.gd")
const Car = preload("res://car.gd")
const Hud = preload("res://hud.gd")
const Lego = preload("res://lego.gd")
const AudioLib = preload("res://audio.gd")
const Gfx = preload("res://gfx.gd")
const Report = preload("res://report.gd")
const Settings = preload("res://settings.gd")
const Menu = preload("res://menu.gd")

const PORT = 24567
const SEATS = 6
const ITEMS = ["ROKET", "OLI", "TURBO", "PERISAI"]
const NAMES = ["Udin", "Siti", "Budi", "Rina", "Joko", "Dewi"]

var state := "menu"     # menu, lobby, race, done
var laps := 3
var ai_level := 1
var track_id := 0
var me := 0             # urutan mobilku
var lobby := {}         # id peer -> [mobil, nama] (dipegang host)
var lobby_names: Array = []
var menu: Control
var preview: Node3D
var paused := false
var view_mode := 0      # kamera: dekat-sedang, jauh, rendah
const VIEWS = [Vector2(9.0, 5.5), Vector2(13.0, 8.5), Vector2(6.5, 3.2)]
var result_wait := 0.0
var mode := "biasa"      # biasa, turnamen, waktu
var cup_round := 0
var cup_set := 0         # 0: sirkuit 1-4, 1: sirkuit 5-8
var cup_points := {}     # nama -> poin
var reward_text := ""
var cup_roster: Array = []
const PRIZE = [150, 110, 80, 60, 45, 35]
const CUP_POINTS = [10, 7, 5, 3, 2, 1]
var cars: Array = []
var track: Node3D
var world: Node3D
var boxes := []         # {node, pos, wait}
var oils := []          # {node, pos, owner, age}
var rockets := []       # {node, s, side, target, owner, life}
var countdown := 0.0
var race_time := 0.0
var sync_wait := 0.0
var cam: Camera3D
var ui: CanvasLayer
var hud: Control
var info: Label
var big: Label
var sfx := {}
var music: AudioStreamPlayer
var leaving := false

func _ready():
	Settings.load_all()
	var audio = AudioLib.build(self)
	sfx = audio["sfx"]
	music = audio["music"]
	AudioLib._effect(self, sfx, "klik", [[0.0, 0.06, 660, 880]])
	AudioLib._effect(self, sfx, "klakson", [[0.0, 0.18, 392, 392], [0.22, 0.3, 392, 392]])
	apply_audio()
	cam = Camera3D.new()
	cam.fov = 60
	cam.far = 900.0
	add_child(cam)
	ui = CanvasLayer.new()
	add_child(ui)
	info = _label(Vector2(24, 16), 26)
	big = _label(Vector2.ZERO, 76)
	big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	menu = Menu.new()
	menu.game = self
	ui.add_child(menu)
	multiplayer.connected_to_server.connect(func():
		state = "lobby"
		_register.rpc_id(1, _mine())
		menu.lobby())
	multiplayer.connection_failed.connect(leave)
	multiplayer.server_disconnected.connect(leave)
	multiplayer.peer_disconnected.connect(_left)
	_load_world(Settings.data["sirkuit"])
	state = "menu"
	menu.home()
	Report.mark("menu siap")

func _label(pos: Vector2, size: int) -> Label:
	var l = Label.new()
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	ui.add_child(l)
	return l

func apply_audio():
	music.volume_db = -8.0 if Settings.data["musik"] else -80.0

# ---------- mobil pajangan di menu ----------
func set_preview(on: bool):
	if preview:
		preview.visible = on
		return
	if on:
		_make_preview()

func _make_preview():
	preview = Car.new()
	world.add_child(preview)
	preview.setup(Settings.data["mobil"], Settings.paint(Settings.data["mobil"]))
	preview.place(track, 6.0, 0.0)
	preview.fancy = false

func car_changed():
	if preview:
		preview.queue_free()
		preview = null
	_make_preview()
	if state == "lobby":
		if is_host():
			lobby[1] = _mine()
			_tell_lobby()
		else:
			_register.rpc_id(1, _mine())

func show_track(id: int):
	_load_world(id)

func _mine() -> Array:
	var car = Settings.data["mobil"]
	return [car, Settings.data["nama"], Settings.paint(car)]

func solo_start():
	paused = false
	var id = Settings.data["sirkuit"]
	if mode == "turnamen":
		id = cup_set * 4 + cup_round
	var roster = _roster({1: _mine()})
	if mode == "waktu":
		roster = [roster[0]]
	if mode == "turnamen":  # lawan dan mobilnya tetap selama turnamen
		if cup_round == 0:
			cup_roster = roster
		roster = cup_roster
	_begin(roster, id, Settings.data["putaran"], Settings.data["level"])

func start_mode(which: String):
	mode = which
	cup_round = 0
	cup_points = {}
	solo_start()

func next_round():
	cup_round += 1
	solo_start()

func host_start():
	mode = "biasa"
	_begin.rpc(_roster(lobby), Settings.data["sirkuit"], Settings.data["putaran"], Settings.data["level"])

func again():
	if is_online():
		_to_lobby.rpc()
	else:
		_to_menu()
		menu.tracks()

func resume():
	paused = false
	menu.hide()

# ---------- multiplayer ----------
func is_online() -> bool:
	return multiplayer.multiplayer_peer is ENetMultiplayerPeer

func is_host() -> bool:
	return not is_online() or multiplayer.is_server()

func host():
	var peer = ENetMultiplayerPeer.new()
	if peer.create_server(PORT, SEATS - 1) != OK:
		info.text = "Gagal membuat room"
		return
	multiplayer.multiplayer_peer = peer
	lobby = {1: _mine()}
	lobby_names = [Settings.data["nama"]]
	info.text = ""
	state = "lobby"
	menu.lobby()

func join(address: String):
	var peer = ENetMultiplayerPeer.new()
	if peer.create_client(address.strip_edges(), PORT) != OK:
		info.text = "IP salah"
		return
	multiplayer.multiplayer_peer = peer
	info.text = "Menghubungkan..."

# Ditunda satu frame: mengganti peer di tengah sinyal jaringan bisa force close
func leave():
	if leaving:
		return
	leaving = true
	_do_leave.call_deferred()

func _do_leave():
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	get_tree().reload_current_scene()

func _left(id: int):
	if not is_host():
		return
	lobby.erase(id)
	for c in cars:
		if c.owner_id == id:  # mobilnya diteruskan komputer
			c.owner_id = 0
	if state == "lobby":
		_tell_lobby()

func _tell_lobby():
	_lobby_names.rpc(lobby.values().map(func(v): return v[1]))

@rpc("authority", "call_local", "reliable")
func _lobby_names(names: Array):
	lobby_names = names
	menu.update_lobby(names)

@rpc("any_peer", "reliable")
func _register(data: Array):
	if not multiplayer.is_server():
		return
	var id = multiplayer.get_remote_sender_id()
	if state != "lobby":  # balapan sedang jalan
		if not lobby.has(id):
			multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	lobby[id] = [clampi(data[0], 0, Car.LIST.size() - 1), str(data[1]).left(12), clampi(data[2], 0, Car.PAINTS.size() - 1)]
	_tell_lobby()

func _roster(players: Dictionary) -> Array:
	var list = []
	for id in players:
		list.append({"id": id, "kind": players[id][0], "name": players[id][1], "paint": players[id][2]})
	# komputer pakai mobil yang belum dipilih, acak tiap balapan
	var spare = range(Car.LIST.size())
	for p in list:
		spare.erase(p["kind"])
	spare.shuffle()
	while list.size() < SEATS:
		var k = spare.pop_back() if not spare.is_empty() else randi() % Car.LIST.size()
		list.append({"id": 0, "kind": k, "name": NAMES[list.size()], "paint": 0})
	return list

# ---------- persiapan balapan ----------
func _load_world(id: int):
	if world:
		remove_child(world)
		world.queue_free()
	preview = null
	cars = []
	boxes = []
	oils = []
	rockets = []
	world = Node3D.new()
	add_child(world)
	track = Track.new()
	world.add_child(track)
	track.build(id)
	Gfx.apply(self)

@rpc("authority", "call_local", "reliable")
func _begin(roster: Array, id: int, lap_count: int, level: int):
	Report.mark("balapan mulai, sirkuit %d" % id)
	laps = lap_count
	ai_level = level
	paused = false
	result_wait = 0.0
	info.text = ""
	track_id = id
	_load_world(id)
	var my_id = multiplayer.get_unique_id() if is_online() else 1
	for i in roster.size():
		var r = roster[i]
		var c = Car.new()
		world.add_child(c)
		c.setup(r["kind"], r["paint"])
		c.index = i
		c.owner_id = r["id"]
		c.label = r["name"]
		c.lane = (i % 3 - 1) * 3.0
		# start berjajar dua di belakang garis
		c.place(track, track.size() - 3.0 - (i / 2) * 2.0, -3.0 if i % 2 == 0 else 3.0)
		if r["id"] == my_id:
			me = i
			if not is_online():  # upgrade tidak dipakai saat multiplayer supaya adil
				c.bonus = Settings.upgrades(r["kind"])
		cars.append(c)
	for c in cars:
		c.dusty = id not in [3, 7]
	for k in ([] if mode == "waktu" and not is_online() else [0.07, 0.19, 0.33, 0.45, 0.58, 0.7, 0.83, 0.93]):
		for side in [-4.0, 0.0, 4.0]:
			var p: Vector2 = track.at(track.size() * k, side)
			var node = Lego.brick(world, Vector3(p.x, 1.1, p.y), Vector3(1.2, 1.2, 1.2), Color("ffca28"), true, true)
			boxes.append({"node": node, "pos": p, "wait": 0.0})
	menu.hide()
	if hud:
		ui.remove_child(hud)
		hud.queue_free()
	hud = Hud.new()
	ui.add_child(hud)
	hud.pressed.connect(_pressed)
	hud.map.setup(track.points)
	for c in cars:
		c.fancy = Gfx.level() > 0
	state = "race"
	countdown = 3.5
	race_time = 0.0
	Gfx.apply(self)
	_snap_camera()

# ---------- skill & item ----------
func _pressed(n: String):
	if n == "JEDA":
		if state == "race":
			paused = true
			menu.pause_page()
		return
	if state != "race":
		return
	if n == "KAMERA":
		view_mode = (view_mode + 1) % VIEWS.size()
	elif n == "KLAKSON":
		_play("klakson")
	if countdown > 0.0:
		return
	if n == "RESET" and cars[me].finish_time <= 0.0:
		var c = cars[me]  # kembali ke tengah jalan, mulai dari diam
		var t: Vector2 = track.tangent(c.seg)
		c.pos = track.points[c.seg]
		c.yaw = atan2(t.x, t.y)
		c.speed = 0.0
		c.spin = 0.0
		c.show_now()
		c.reset_physics_interpolation()
		_snap_camera()
	if n == "SKILL" or n == "ITEM":
		if is_host():
			_use(me, n)
		else:
			_ask.rpc_id(1, n)

@rpc("any_peer", "reliable")
func _ask(n: String):
	if not multiplayer.is_server():
		return
	var id = multiplayer.get_remote_sender_id()
	for c in cars:
		if c.owner_id == id:
			_use(c.index, n)

# hanya dijalankan host; hasilnya disiarkan ke semua HP
func _use(i: int, what: String):
	var c = cars[i]
	if c.finish_time > 0.0 or c.spin > 0.0:
		return
	if what == "SKILL":
		if c.skill_cd > 0.0:
			return
		_send(_skill, [i])
		if Car.LIST[c.kind]["skill"] == "PETIR":
			var t = _ahead(i)
			if t >= 0:
				_hit(t)
	elif c.item != "":
		var item = c.item
		var target = _ahead(i)
		_send(_item, [i, item, target])

func _send(f: Callable, args: Array):
	if is_online():
		f.rpc.callv(args)
	else:
		f.callv(args)

func _ahead(i: int) -> int:
	var best = -1
	for c in cars:
		if c.index != i and c.progress > cars[i].progress and (best < 0 or c.progress < cars[best].progress):
			best = c.index
	return best

func _hit(i: int):
	var c = cars[i]
	if c.shield <= 0.0 and c.jump <= 0.0 and c.spin <= 0.0 and c.finish_time <= 0.0:
		_send(_spin_out, [i])

@rpc("authority", "call_local", "reliable")
func _skill(i: int):
	var c = cars[i]
	c.skill_cd = Car.SKILL_WAIT
	match Car.LIST[c.kind]["skill"]:
		"SERUDUK":
			c.ram = 2.5
			c.boost = 2.0
		"LOMPAT":
			c.jump = 1.2
			c.boost = 1.6
		"BENTENG":
			c.shield = 5.0
		"PETIR":
			c.boost = 0.8
	if i == me:
		_play("aksi")

@rpc("authority", "call_local", "reliable")
func _item(i: int, item: String, target: int):
	var c = cars[i]
	c.item = ""
	match item:
		"TURBO":
			c.boost = 2.2
		"PERISAI":
			c.shield = 6.0
		"OLI":
			var p: Vector2 = c.pos - c.forward() * 3.0
			var node = Lego.cyl(world, Vector3(p.x, 0.1, p.y), 1.5, 0.08, Color("311b92"))
			oils.append({"node": node, "pos": p, "age": 0.0})
		"ROKET":
			var node = Node3D.new()
			node.position = Vector3(c.pos.x, 1.0, c.pos.y)
			world.add_child(node)
			Lego.brick(node, Vector3.ZERO, Vector3(0.6, 0.6, 1.6), Color("e53935"), false, true)
			Lego.brick(node, Vector3(0, 0, -1.0), Vector3(0.4, 0.4, 0.4), Color("ffca28"), false, true)
			var side = (c.pos - track.points[c.seg]).dot(track.normals[c.seg])
			rockets.append({"node": node, "s": fposmod(c.progress, track.size()) + 1.0, "side": side, "target": target, "owner": i, "life": 5.0})
	if i == me:
		_play("batarang")

@rpc("authority", "call_local", "reliable")
func _spin_out(i: int):
	var c = cars[i]
	c.spin = 1.0
	c.boost = 0.0
	if i == me:
		_play("kena")

@rpc("authority", "call_local", "reliable")
func _give(i: int, box: int, item: String):
	boxes[box]["wait"] = 4.0
	boxes[box]["node"].visible = false
	if item != "":
		cars[i].item = item
		if i == me:
			_play("koin")

@rpc("authority", "call_local", "reliable")
func _finish(i: int, time: float):
	cars[i].finish_time = time
	if i == me:
		_play("menang")
		result_wait = 2.0
		_reward()

# ---------- sinkronisasi posisi ----------
@rpc("any_peer", "unreliable_ordered")
func _car_state(i: int, p: Vector2, yaw: float, speed: float, progress: float):
	if state != "race" and state != "done":
		return
	if i < 0 or i >= cars.size() or i == me:
		return
	var sender = multiplayer.get_remote_sender_id()
	if sender != 1 and sender != cars[i].owner_id:
		return
	var c = cars[i]
	c.pos = p
	c.yaw = yaw
	c.speed = speed
	c.progress = progress
	c.seg = track.nearest(p)

# ---------- jalannya balapan ----------
func _physics_process(delta: float):
	if state == "menu" or state == "lobby":
		_menu_camera(delta)
		return
	if paused and not is_online():
		return
	if result_wait > 0.0:
		result_wait -= delta
		if result_wait <= 0.0:
			_show_result()
	if state == "done":
		menu.set_results(_rows())
	if countdown > 0.0:
		var before = ceili(countdown)
		countdown -= delta
		if ceili(countdown) != before:
			_play("koin" if countdown > 0.0 else "bab")
		big.text = str(mini(3, ceili(countdown))) if countdown > 0.0 else ""
	else:
		race_time += delta
	var running = countdown <= 0.0
	for c in cars:
		var mine = c.index == me
		var local = mine or (c.owner_id == 0 and is_host())
		c.tick(delta)
		if local and running:
			if mine and c.finish_time <= 0.0:
				var steer = hud.stick * [0.75, 1.0, 1.35][Settings.data["peka"]] + Input.get_axis("ui_left", "ui_right")
				var halt = paused
				var gas: bool = hud.held.get("GAS", false) or hud.held.get("DRIFT", false)
				c.drive(delta, track, steer, halt or hud.held.get("REM", false), hud.held.get("DRIFT", false), 1.0, gas, hud.held.get("MUNDUR", false))
			else:
				_autopilot(c, delta)
			c.track_progress(track)
			for r in track.ramps:
				if c.jump <= 0.0 and c.speed > 12.0 and c.pos.distance_to(r) < 3.0:
					c.jump = 0.9
					c.boost = maxf(c.boost, 0.5)
					if mine:
						_play("lompat")
		elif not local and running:
			c.pos += c.forward() * c.speed * delta  # tebakan di antara paket jaringan
		c.animate(delta)
	if running:
		_bump()
		if is_host():
			_host_rules(delta)
		_move_things(delta)
	if is_online():
		sync_wait -= delta
		if sync_wait <= 0.0:
			sync_wait = 0.05
			for c in cars:
				if c.index == me or (c.owner_id == 0 and multiplayer.is_server()):
					_car_state.rpc(c.index, c.pos, c.yaw, c.speed, c.progress)
	_camera(delta)
	_hud()

func _autopilot(c, delta: float):
	var s = fposmod(c.progress, track.size())
	var aim: Vector2 = track.at(s + 5.0, c.lane * 0.8)
	var want = atan2(aim.x - c.pos.x, aim.y - c.pos.y)
	var steer = clampf(-angle_difference(c.yaw, want) * 2.5, -1.0, 1.0)
	# komputer: sedikit lebih lambat, menyusul kalau tertinggal
	var scale = [0.82, 0.91, 0.99][ai_level] + c.index * 0.008 + clampf((cars[me].progress - c.progress) * 0.002, -0.05, 0.08)
	var here := posmod(int(s), track.size())
	if absf(track.tangent(here).angle_to(track.tangent((here + 6) % track.size()))) > 0.9:
		scale *= 0.8  # pelan di tikungan tajam
	c.drive(delta, track, steer, false, false, scale)

func _bump():
	for i in cars.size():
		for j in range(i + 1, cars.size()):
			var a = cars[i]
			var b = cars[j]
			var d: Vector2 = b.pos - a.pos
			if d.length() < 2.2 and a.jump <= 0.0 and b.jump <= 0.0:
				var push = d.normalized() * (2.2 - d.length()) * 0.5
				a.pos -= push
				b.pos += push

func _host_rules(delta: float):
	for c in cars:
		if c.ram > 0.0:
			for o in cars:
				if o.index != c.index and c.pos.distance_to(o.pos) < 3.2:
					_hit(o.index)
		for k in boxes.size():
			if boxes[k]["wait"] <= 0.0 and c.pos.distance_to(boxes[k]["pos"]) < 2.0:
				_send(_give, [c.index, k, ITEMS[randi() % ITEMS.size()] if c.item == "" else ""])
		if c.owner_id == 0 and c.finish_time <= 0.0:
			if c.item != "" and randf() < delta * 0.6:
				_use(c.index, "ITEM")
			if c.skill_cd <= 0.0 and randf() < delta * 0.25:
				_use(c.index, "SKILL")
		if c.finish_time <= 0.0 and c.progress >= track.size() * laps:
			_send(_finish, [c.index, race_time])
	for o in oils.duplicate():
		for c in cars:
			if o["age"] > 0.5 and c.pos.distance_to(o["pos"]) < 2.0 and c.spin <= 0.0 and c.jump <= 0.0:
				_hit(c.index)
				_send(_remove_oil, [oils.find(o)])
				break

@rpc("authority", "call_local", "reliable")
func _remove_oil(k: int):
	if k >= 0 and k < oils.size():
		oils[k]["node"].queue_free()
		oils.remove_at(k)

func _move_things(delta: float):
	for b in boxes:
		b["node"].rotate_y(delta * 2.0)
		if b["wait"] > 0.0:
			b["wait"] -= delta
			b["node"].visible = b["wait"] <= 0.0
	for o in oils:
		o["age"] += delta
	for r in rockets.duplicate():
		r["s"] += delta * 62.0 / track.STEP
		r["side"] = move_toward(r["side"], 0.0, delta * 3.0)
		r["life"] -= delta
		var t = r["target"]
		if t >= 0:
			var c = cars[t]
			r["side"] = move_toward(r["side"], (c.pos - track.points[c.seg]).dot(track.normals[c.seg]), delta * 12.0)
		var p: Vector2 = track.at(r["s"], r["side"])
		var dir: Vector2 = track.tangent(posmod(int(r["s"]), track.size()))
		r["node"].position = Vector3(p.x, 1.0, p.y)
		r["node"].rotation.y = atan2(dir.x, dir.y)
		var gone = r["life"] <= 0.0
		for c in cars:
			if c.index != r["owner"] and c.pos.distance_to(p) < 2.4:
				gone = true
				if is_host():
					_hit(c.index)
		if gone:
			_burst(r["node"].position)
			r["node"].queue_free()
			rockets.erase(r)

func _burst(at: Vector3):
	for k in 12:
		var bit = Lego.brick(world, at, Vector3.ONE * 0.45, Color("ff7043") if k % 2 == 0 else Color("ffd54f"), false, true)
		bit.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var away = Vector3(cos(k * 0.53), 0.3 + (k % 3) * 0.4, sin(k * 0.53)) * 3.0
		var t = bit.create_tween()
		t.tween_property(bit, "position", at + away, 0.35)
		t.parallel().tween_property(bit, "scale", Vector3.ZERO, 0.35)
		t.tween_callback(bit.queue_free)

func _snap_camera():
	var c = cars[me]
	var f = c.forward()
	cam.h_offset = 0.0
	cam.position = Vector3(c.pos.x - f.x * VIEWS[view_mode].x, VIEWS[view_mode].y, c.pos.y - f.y * VIEWS[view_mode].x)
	cam.look_at(Vector3(c.pos.x + f.x * 5.0, 1.0, c.pos.y + f.y * 5.0))

func _camera(delta: float):
	var c = cars[me]
	var f = c.forward()
	var want = Vector3(c.pos.x - f.x * VIEWS[view_mode].x, VIEWS[view_mode].y, c.pos.y - f.y * VIEWS[view_mode].x)
	cam.position = cam.position.lerp(want, 1.0 - exp(-7.0 * delta))
	# pandangan melebar saat turbo, layar bergetar saat kena
	cam.fov = lerpf(cam.fov, 68.0 + c.speed * 0.25 + (14.0 if c.boost > 0.0 else 0.0), 1.0 - exp(-5.0 * delta))
	cam.h_offset = randf_range(-0.25, 0.25) if c.spin > 0.0 else 0.0
	cam.look_at(Vector3(c.pos.x + f.x * 5.0, 1.0, c.pos.y + f.y * 5.0))

func _order() -> Array:
	var list = cars.duplicate()
	list.sort_custom(func(a, b):
		if a.finish_time > 0.0 or b.finish_time > 0.0:
			return (a.finish_time if a.finish_time > 0.0 else INF) < (b.finish_time if b.finish_time > 0.0 else INF)
		return a.progress > b.progress)
	return list

func _hud():
	var c = cars[me]
	var lap = clampi(int(c.progress / track.size()) + 1, 1, laps)
	info.text = "FPS %d\nWaktu %02d:%02d\nPutaran %d/%d" % [Engine.get_frames_per_second(), int(race_time) / 60, int(race_time) % 60, lap, laps]
	hud.speedo.set_speed(int(absf(c.speed) * 6.0))
	if Engine.get_physics_frames() % 6 == 0:  # peta cukup 10 kali per detik
		hud.place.text = "%d/%d" % [_order().find(c) + 1, cars.size()]
		hud.map.dots = cars.map(func(o): return [o.pos, Color(Car.LIST[o.kind]["color"]), o.index == me])
		hud.map.queue_redraw()
	hud.set_text("ITEM", c.item if c.item != "" else "ITEM")
	hud.set_text("SKILL", Car.LIST[c.kind]["skill"] if c.skill_cd <= 0.0 else "%d dtk" % ceili(c.skill_cd))

# hadiah koin, rekor, dan poin turnamen setelah aku finis
func _reward():
	var list = _order()
	var place = list.find(cars[me])
	var online = is_online()
	Settings.put("balapan", Settings.data["balapan"] + 1)
	var lines = []
	var key = "v2-%d-%d" % [track_id, laps]
	var best = Settings.data["rekor"].get(key, 0.0)
	var time: float = cars[me].finish_time
	if best == 0.0 or time < best:
		Settings.data["rekor"][key] = time
		Settings.put("rekor", Settings.data["rekor"])
		lines.append("REKOR BARU: %.1f dtk!" % time)
	var coins = 30 if mode == "waktu" and not online else PRIZE[place]
	if mode != "waktu" and place == 0:
		Settings.put("menang", Settings.data["menang"] + 1)
	if mode == "turnamen" and not online:
		for k in list.size():
			cup_points[list[k].label] = cup_points.get(list[k].label, 0) + CUP_POINTS[k]
		if cup_round == 3:
			var top = cup_points.values().max()
			if cup_points[cars[me].label] == top:
				coins += 500
				lines.append("JUARA TURNAMEN! Bonus 500 koin")
	Settings.put("koin", Settings.data["koin"] + coins)
	lines.append("+%d koin (total %d)" % [coins, Settings.data["koin"]])
	reward_text = "\n".join(lines)

func _rows() -> Array:
	var lines = []
	var list = _order()
	for k in list.size():
		var c = list[k]
		lines.append("%d. %s%s  (%s)  %s" % [k + 1, c.label, "  ◄ KAMU" if c.index == me else "", Car.LIST[c.kind]["name"], "%.1f dtk" % c.finish_time if c.finish_time > 0.0 else "..."])
	if mode == "turnamen" and not is_online():
		var names = cup_points.keys()
		names.sort_custom(func(a, b): return cup_points[a] > cup_points[b])
		lines.append("\nKLASEMEN (balapan %d/4)" % (cup_round + 1))
		lines.append("  |  ".join(names.map(func(n): return "%s %d" % [n, cup_points[n]])))
	lines.append(reward_text)
	return lines

func _show_result():
	state = "done"
	paused = false
	hud.hide()
	menu.results(_rows())

func _menu_camera(delta: float):
	var t = Time.get_ticks_msec() / 1000.0
	cam.h_offset = 0.0
	if preview and preview.visible:
		preview.yaw += delta * 0.6
		preview.show_now()
		var at = preview.position
		var centered = menu.screen in ["help", "settings", "records", "credits", "cup"]
		cam.fov = 50
		cam.position = at + Vector3(0, 3.0, 8.5)
		cam.look_at(at + Vector3(0, 0.8, 0))
		cam.h_offset = 0.0 if centered else -2.4
	else:
		cam.fov = 70
		var mid: Vector2 = track.area.get_center()
		cam.position = Vector3(mid.x + sin(t / 9.0) * 90, 55, mid.y + cos(t / 9.0) * 90)
		cam.look_at(Vector3(mid.x, 0, mid.y))

func _to_menu():
	mode = "biasa"
	_load_world(Settings.data["sirkuit"])
	if hud:
		hud.hide()
	info.text = ""
	big.text = ""
	state = "menu"
	menu.home()

# semua HP kembali ke ruang tunggu tanpa konek ulang
@rpc("authority", "call_local", "reliable")
func _to_lobby():
	_load_world(Settings.data["sirkuit"])
	hud.hide()
	info.text = ""
	big.text = ""
	state = "lobby"
	menu.lobby()

func _play(n: String):
	if sfx.has(n) and Settings.data["suara"]:
		sfx[n].play()
