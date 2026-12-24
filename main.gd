extends Node
## PostMan Racing: menu, lobi multiplayer LAN, dan jalannya balapan.

const Track = preload("res://track.gd")
const Car = preload("res://car.gd")
const Hud = preload("res://hud.gd")
const Lego = preload("res://lego.gd")
const AudioLib = preload("res://audio.gd")
const Gfx = preload("res://gfx.gd")
const Report = preload("res://report.gd")

const PORT = 24567
const SEATS = 6
const LAPS = 3
const ITEMS = ["ROKET", "OLI", "TURBO", "PERISAI"]
const NAMES = ["Udin", "Siti", "Budi", "Rina", "Joko", "Dewi"]

var state := "menu"     # menu, lobby, race, done
var my_car := 0         # pilihan mobil
var track_id := 0
var me := 0             # urutan mobilku
var lobby := {}         # id peer -> pilihan mobil (dipegang host)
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
var panel: VBoxContainer
var hud: Control
var info: Label
var big: Label
var ip_box: LineEdit
var sfx := {}
var music: AudioStreamPlayer
var leaving := false

func _ready():
	var audio = AudioLib.build(self)
	sfx = audio["sfx"]
	music = audio["music"]
	cam = Camera3D.new()
	cam.fov = 70
	add_child(cam)
	ui = CanvasLayer.new()
	add_child(ui)
	info = _label(Vector2(24, 16), 26)
	big = _label(Vector2.ZERO, 76)
	big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel = VBoxContainer.new()
	panel.add_theme_constant_override("separation", 8)
	ui.add_child(panel)
	multiplayer.connected_to_server.connect(func():
		state = "lobby"
		_register.rpc_id(1, my_car)
		_show_lobby(1))
	multiplayer.connection_failed.connect(_lost)
	multiplayer.server_disconnected.connect(_lost)
	multiplayer.peer_disconnected.connect(_left)
	_load_world(0)
	_show_menu()
	Report.mark("menu siap")

# ---------- tampilan ----------
func _label(pos: Vector2, size: int) -> Label:
	var l = Label.new()
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	ui.add_child(l)
	return l

func _button(parent: Control, text: String, action: Callable) -> Button:
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(560, 58)
	b.add_theme_font_size_override("font_size", 23)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _clear_panel():
	for c in panel.get_children():
		panel.remove_child(c)
		c.queue_free()
	panel.show()

func _center_panel():
	panel.reset_size()
	panel.position = (get_viewport().get_visible_rect().size - panel.get_combined_minimum_size()) / 2 + Vector2(0, 30)

func _car_text() -> String:
	var d = Car.LIST[my_car]
	return "MOBIL: %s  (skill %s)" % [d["name"], d["skill"]]

func _car_button():
	var d = _label(Vector2.ZERO, 18)
	ui.remove_child(d)
	d.text = Car.LIST[my_car]["desc"]
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b = _button(panel, _car_text(), func(): pass)
	b.pressed.connect(func():
		my_car = (my_car + 1) % Car.LIST.size()
		b.text = _car_text()
		d.text = Car.LIST[my_car]["desc"]
		if state == "lobby":
			if multiplayer.is_server():
				lobby[1] = my_car
			else:
				_register.rpc_id(1, my_car))
	panel.add_child(d)

func _track_button():
	var b = _button(panel, "SIRKUIT: " + Track.LIST[track_id]["name"], func(): pass)
	b.pressed.connect(func():
		track_id = (track_id + 1) % Track.LIST.size()
		b.text = "SIRKUIT: " + Track.LIST[track_id]["name"]
		_load_world(track_id))

func _show_menu():
	state = "menu"
	big.text = ""
	info.text = "POSTMAN RACING"
	_clear_panel()
	_car_button()
	_track_button()
	_button(panel, "BALAPAN SENDIRI", func(): _begin(_roster({1: my_car}), track_id))
	_button(panel, "BUAT ROOM (banyak HP)", _host)
	ip_box = LineEdit.new()
	ip_box.placeholder_text = "IP HP pembuat room, contoh 192.168.43.1"
	ip_box.custom_minimum_size.y = 50
	panel.add_child(ip_box)
	_button(panel, "GABUNG ROOM", _join)
	var g = _button(panel, Gfx.label(), func(): pass)
	g.pressed.connect(func(): g.text = Gfx.cycle(self))
	var r = _button(panel, "SALIN LAPORAN CRASH", func(): pass)
	r.pressed.connect(func():
		DisplayServer.clipboard_set(Report.text())
		r.text = "TERSALIN, tempel di chat")
	_center_panel()

func _show_lobby(count: int):
	_clear_panel()
	_car_button()
	if multiplayer.is_server():
		var ips = Array(IP.get_local_addresses()).filter(func(a): return a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."))
		info.text = "ROOM DIBUKA  IP: " + ", ".join(ips)
		_track_button()
		_button(panel, "MULAI BALAPAN (%d HP)" % count, _host_start).name = "mulai"
	else:
		info.text = "Terhubung. Tunggu pembuat room menekan MULAI."
	_button(panel, "KELUAR ROOM", _lost)
	_center_panel()

# ---------- multiplayer ----------
func _online() -> bool:
	return multiplayer.multiplayer_peer is ENetMultiplayerPeer

func _is_host() -> bool:
	return not _online() or multiplayer.is_server()

func _host():
	var peer = ENetMultiplayerPeer.new()
	if peer.create_server(PORT, SEATS - 1) != OK:
		info.text = "Gagal membuat room"
		return
	multiplayer.multiplayer_peer = peer
	lobby = {1: my_car}
	state = "lobby"
	_show_lobby(1)

func _join():
	var peer = ENetMultiplayerPeer.new()
	if peer.create_client(ip_box.text.strip_edges(), PORT) != OK:
		info.text = "IP salah"
		return
	multiplayer.multiplayer_peer = peer
	info.text = "Menghubungkan..."

# Ditunda satu frame: mengganti peer di tengah sinyal jaringan bisa force close
func _lost():
	if leaving:
		return
	leaving = true
	_do_lost.call_deferred()

func _do_lost():
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	get_tree().reload_current_scene()

func _left(id: int):
	if not _is_host():
		return
	lobby.erase(id)
	for c in cars:
		if c.owner_id == id:  # mobilnya diteruskan komputer
			c.owner_id = 0
	if state == "lobby":
		_update_count()

func _update_count():
	var b = panel.get_node_or_null("mulai")
	if b:
		b.text = "MULAI BALAPAN (%d HP)" % lobby.size()

@rpc("any_peer", "reliable")
func _register(kind: int):
	if not multiplayer.is_server():
		return
	var id = multiplayer.get_remote_sender_id()
	if state != "lobby":  # balapan sedang jalan
		if not lobby.has(id):
			multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	lobby[id] = clampi(kind, 0, Car.LIST.size() - 1)
	_update_count()

func _roster(players: Dictionary) -> Array:
	var list = []
	for id in players:
		list.append({"id": id, "kind": players[id], "name": NAMES[list.size()]})
	while list.size() < SEATS:
		list.append({"id": 0, "kind": list.size() % Car.LIST.size(), "name": NAMES[list.size()]})
	return list

func _host_start():
	_begin.rpc(_roster(lobby), track_id)

# ---------- persiapan balapan ----------
func _load_world(id: int):
	if world:
		remove_child(world)
		world.queue_free()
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
func _begin(roster: Array, id: int):
	Report.mark("balapan mulai, sirkuit %d" % id)
	track_id = id
	_load_world(id)
	var my_id = multiplayer.get_unique_id() if _online() else 1
	for i in roster.size():
		var r = roster[i]
		var c = Car.new()
		world.add_child(c)
		c.setup(r["kind"])
		c.index = i
		c.owner_id = r["id"]
		c.label = r["name"]
		c.lane = (i % 3 - 1) * 3.0
		# start berjajar dua di belakang garis
		c.place(track, track.size() - 3.0 - (i / 2) * 2.0, -3.0 if i % 2 == 0 else 3.0)
		if r["id"] == my_id:
			me = i
			c.label = "KAMU"
		cars.append(c)
	for k in [0.18, 0.43, 0.68, 0.9]:
		for side in [-4.0, 0.0, 4.0]:
			var p: Vector2 = track.at(track.size() * k, side)
			var node = Lego.brick(world, Vector3(p.x, 1.1, p.y), Vector3(1.2, 1.2, 1.2), Color("ffca28"), true, true)
			boxes.append({"node": node, "pos": p, "wait": 0.0})
	panel.hide()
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
	if state != "race" or countdown > 0.0:
		return
	if n == "SKILL" or n == "ITEM":
		if _is_host():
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
		if c.kind == 3:
			var t = _ahead(i)
			if t >= 0:
				_hit(t)
	elif c.item != "":
		var item = c.item
		var target = _ahead(i)
		_send(_item, [i, item, target])

func _send(f: Callable, args: Array):
	if _online():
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
	match c.kind:
		0:
			c.ram = 2.5
			c.boost = 2.0
		1:
			c.jump = 1.2
			c.boost = 1.6
		2:
			c.shield = 5.0
		3:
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
		_show_result.call_deferred()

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
		var t = Time.get_ticks_msec() / 9000.0
		cam.position = Vector3(20 + sin(t) * 70, 45, -40 + cos(t) * 70)
		cam.look_at(Vector3(10, 0, -45))
		return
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
		var local = mine or (c.owner_id == 0 and _is_host())
		c.tick(delta)
		if local and running:
			if mine and c.finish_time <= 0.0:
				var steer = hud.stick + Input.get_axis("ui_left", "ui_right")
				c.drive(delta, track, steer, hud.held.get("REM", false), hud.held.get("DRIFT", false))
			else:
				_autopilot(c, delta)
			c.track_progress(track)
		elif not local and running:
			c.pos += c.forward() * c.speed * delta  # tebakan di antara paket jaringan
		c.animate(delta)
	if running:
		_bump()
		if _is_host():
			_host_rules(delta)
		_move_things(delta)
	if _online():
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
	var scale = 0.9 + c.index * 0.008 + clampf((cars[me].progress - c.progress) * 0.002, -0.05, 0.08)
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
		if c.finish_time <= 0.0 and c.progress >= track.size() * LAPS:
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
				if _is_host():
					_hit(c.index)
		if gone:
			_burst(r["node"].position)
			r["node"].queue_free()
			rockets.erase(r)

func _burst(at: Vector3):
	for k in 12:
		var bit = Lego.brick(world, at, Vector3.ONE * 0.45, Color("ff7043") if k % 2 == 0 else Color("ffd54f"), false, true)
		var away = Vector3(cos(k * 0.53), 0.3 + (k % 3) * 0.4, sin(k * 0.53)) * 3.0
		var t = bit.create_tween()
		t.tween_property(bit, "position", at + away, 0.35)
		t.parallel().tween_property(bit, "scale", Vector3.ZERO, 0.35)
		t.tween_callback(bit.queue_free)

func _snap_camera():
	var c = cars[me]
	var f = c.forward()
	cam.position = Vector3(c.pos.x - f.x * 9.0, 5.5, c.pos.y - f.y * 9.0)
	cam.look_at(Vector3(c.pos.x + f.x * 5.0, 1.0, c.pos.y + f.y * 5.0))

func _camera(delta: float):
	var c = cars[me]
	var f = c.forward()
	var want = Vector3(c.pos.x - f.x * 9.0, 5.5, c.pos.y - f.y * 9.0)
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
	var lap = clampi(int(c.progress / track.size()) + 1, 1, LAPS)
	info.text = "POSISI %d/%d    PUTARAN %d/%d    %02d:%02d" % [_order().find(c) + 1, cars.size(), lap, LAPS, int(race_time) / 60, int(race_time) % 60]
	hud.map.dots = cars.map(func(o): return [o.pos, Color(Car.LIST[o.kind]["color"]), o.index == me])
	hud.map.queue_redraw()
	hud.set_text("ITEM", c.item if c.item != "" else "ITEM")
	hud.set_text("SKILL", Car.LIST[c.kind]["skill"] if c.skill_cd <= 0.0 else "%d dtk" % ceili(c.skill_cd))

func _show_result():
	state = "done"
	hud.hide()
	_clear_panel()
	var table = _label(Vector2.ZERO, 26)
	ui.remove_child(table)
	table.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(table)
	var timer = Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	table.add_child(timer)
	var fill = func():
		var lines = ["HASIL BALAPAN"]
		var list = _order()
		for k in list.size():
			var c = list[k]
			lines.append("%d. %s (%s)  %s" % [k + 1, c.label, Car.LIST[c.kind]["name"], "%.1f dtk" % c.finish_time if c.finish_time > 0.0 else "..."])
		table.text = "\n".join(lines)
	timer.timeout.connect(fill)
	fill.call()
	if _is_host():
		_button(panel, "BALAP LAGI / GANTI SIRKUIT", func():
			if _online():
				_to_lobby.rpc()
			else:
				_to_menu())
	_button(panel, "KELUAR", _lost)
	_center_panel()

func _to_menu():
	_load_world(track_id)
	hud.hide()
	_show_menu()

# semua HP kembali ke lobi tanpa konek ulang
@rpc("authority", "call_local", "reliable")
func _to_lobby():
	_load_world(track_id)
	hud.hide()
	big.text = ""
	state = "lobby"
	_show_lobby(lobby.size())

func _play(n: String):
	if sfx.has(n):
		sfx[n].play()
