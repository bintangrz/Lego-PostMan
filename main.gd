extends Node3D
## LEGO PostMan — petualangan open world ala LEGO Indiana Jones & LEGO Batman.
## Dua karakter LEGO: Rojali (petualang, cambuk) & Kelelawar (pahlawan kota, batarang).
## Kumpulkan 3 artefak di Rimba-Kuil & Kota Malam, lalu bangun Monumen LEGO di Alun-Alun.

const Lego = preload("res://lego.gd")
const WorldScript = preload("res://world.gd")
const AudioLib = preload("res://audio.gd")
const Gfx = preload("res://gfx.gd")
const Batch = preload("res://batch.gd")
const Report = preload("res://report.gd")
const PORT = 24567

var world
var players = []
var enemies = []
var studs = {}
var stud_total = 0
var artifacts_got = 0
var lever_pulled = false
var me = 0
var active = 0
var online = false
var playing = false
var won = false
var clock = 0.0
var cooldown = 0.0
var kick_cd = 0.0
var act_cd = 0.0
var cam: Camera3D
var ui: CanvasLayer
var menu_root: Control
var menu_card: PanelContainer
var hud_panel: PanelContainer
var mission_panel: PanelContainer
var boss_panel: PanelContainer
var boss_bar: ProgressBar
var boss_name_lbl: Label
var hint_panel: PanelContainer
var pause_btn: Button
var pause_root: Control
var pause_list: VBoxContainer
var intro_root: Control
var intro_title: Label
var intro_sub: Label
var intro_active := false
var intro_t := 0.0
var intro_shot := -1
var look_goal_t := 0.0
var shake_t := 0.0
var shake_amp := 0.0
var hud_hero_lbl: Label
var hud_hero_badge: PanelContainer
var hud_hearts: Array = []
var hud_stud_lbl: Label
var hud_art_slots: Array = []
var mission_chap_lbl: Label
var mission_goal_lbl: Label
var mission_dist_lbl: Label
var guide_arrow: Node3D
var goal_ring: MeshInstance3D
var trail_nodes: Array = []
var cam_focus := Vector3.ZERO
var cam_look := Vector3.ZERO
var cam_base_pos := Vector3.ZERO
var _last_hud_hp := -1
var _last_hud_hero := -1
var _last_hud_studs := -1
var _last_hud_arts := -1
var _st_hero_exp: StyleBoxFlat
var _st_hero_bat: StyleBoxFlat
var _st_heart_on: StyleBoxFlat
var _st_heart_off: StyleBoxFlat
var _st_art_on: StyleBoxFlat
var _st_art_off: StyleBoxFlat
var _trail_mat: StandardMaterial3D
var _trail_mesh: PrismMesh
var ctrl_root: Control
var title_lbl: Label
var sub_lbl: Label
var guide_lbl: Label
var keys_lbl: Label
var menu: VBoxContainer
var info: Label
var hint_lbl: Label
var toast_lbl: Label
var boss_lbl: Label
var win_lbl: Label
var ip_box: LineEdit
var toast_t = 0.0
var stick_id = -1
var stick_start = Vector2.ZERO
var stick = Vector2.ZERO
var stick_base: Control
var stick_knob: Control
var stick_home := Vector2.ZERO
var stick_max := 64.0
var buttons = {}
var btn_touches = {}
var btn_styles = {}
var btn_pressed_styles = {}
var btn_icons = {}
var btn_labels = {}
var sfx = {}
var music: AudioStreamPlayer
var stage_banner: Label
var stage_sub: Label
var waypoint_lbl: Label
var guide_beam: MeshInstance3D
var stage_key := ""
var stage_title := ""
var stage_goal := ""
var stage_target := Vector3.ZERO
var stage_has_target := false
var banner_t := 0.0

func _ready():
	world = WorldScript.new()
	add_child(world)
	world.build()
	Batch.merge(world)
	_setup_audio()
	_setup_studs()
	for i in 2:
		players.append(_make_actor(i))
	_spawn_enemies()
	_setup_camera()
	_setup_ui()
	_setup_extras()
	Gfx.apply(self)
	multiplayer.peer_connected.connect(func(_id):
		if multiplayer.is_server():
			_start(0))
	multiplayer.connected_to_server.connect(func(): _start(1))
	multiplayer.connection_failed.connect(_quit_game)
	multiplayer.server_disconnected.connect(_quit_game)
	multiplayer.peer_disconnected.connect(func(_id): _quit_game())
	# Pulang dari makam: koneksi masih hidup, langsung main lagi
	if _connected():
		online = true
		_start.call_deferred(0 if multiplayer.is_server() else 1)
	elif get_tree().root.has_meta("pulang"):
		_start.call_deferred(0)
	if get_tree().root.has_meta("pulang"):
		get_tree().root.remove_meta("pulang")

func _connected() -> bool:
	var peer = multiplayer.multiplayer_peer
	return peer is ENetMultiplayerPeer and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED \
		and (not multiplayer.is_server() or not multiplayer.get_peers().is_empty())

# Pindah ke makam bersama-sama, tanpa konek ulang
@rpc("any_peer", "call_local", "reliable")
func _go_tomb():
	Report.mark("pindah ke makam")
	get_tree().change_scene_to_file.call_deferred("res://tomb.tscn")

# Tombol level cerita dan setting grafik (menu utama + jeda)
func _setup_extras():
	var story = _corner_button(menu_root, "LEVEL CERITA:\nMAKAM RAJA OMBAK", Vector2(20, 20))
	story.pressed.connect(func():
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		_go_tomb())
	var go = _corner_button(ctrl_root, "MASUK MAKAM >>", Vector2.ZERO)
	go.custom_minimum_size = Vector2(230, 56)
	go.set_anchors_preset(Control.PRESET_CENTER_TOP)
	go.offset_left = -115
	go.offset_right = 115
	go.offset_top = 96
	go.offset_bottom = 152
	go.pressed.connect(func(): _go_tomb.rpc())
	var g1 = _corner_button(menu_root, Gfx.label(), Vector2(20, 120))
	var g2 = _corner_button(pause_list, Gfx.label(), Vector2.ZERO)
	var lap = _corner_button(menu_root, "SALIN LAPORAN CRASH", Vector2(20, 220))
	lap.pressed.connect(func():
		DisplayServer.clipboard_set(Report.text())
		lap.text = "TERSALIN, tempel di chat")
	for g in [g1, g2]:
		g.pressed.connect(func():
			var t = Gfx.cycle(self)
			g1.text = t
			g2.text = t)

func _corner_button(parent: Control, text: String, pos: Vector2) -> Button:
	var b = Button.new()
	b.text = text
	b.position = pos
	b.custom_minimum_size = Vector2(280, 76)
	b.add_theme_font_size_override("font_size", 20)
	parent.add_child(b)
	return b

var leaving := false

# Ditunda satu frame: mengganti peer di tengah sinyal jaringan membuat game force close
func _quit_game():
	if leaving:
		return
	leaving = true
	_do_quit.call_deferred()

func _do_quit():
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	get_tree().reload_current_scene()

func _setup_audio():
	var a = AudioLib.build(self)
	sfx = a["sfx"]
	music = a["music"]

func _play(sound: String):
	if sfx.has(sound):
		sfx[sound].play()

func _setup_studs():
	for id in world.studs.keys():
		var s = world.studs[id]
		studs[id] = {"node": s["node"], "value": s["value"], "taken": false, "home": s["pos"]}

func _make_actor(index: int) -> CharacterBody3D:
	var p = CharacterBody3D.new()
	p.position = world.spawn_pos + Vector3(-1.2 if index == 0 else 1.2, 0.0, 0)
	add_child(p)
	var col = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.8
	col.shape = shape
	col.position.y = 0.9
	p.add_child(col)
	p.floor_max_angle = deg_to_rad(52)
	p.floor_snap_length = 0.35
	var fig = Lego.minifig(p, "explorer" if index == 0 else "hero")
	fig["base_scale"] = Vector3(1.12, 1.12, 1.12)
	fig["root"].scale = fig["base_scale"]
	p.set_meta("fig", fig)
	p.set_meta("punch", 0.0)
	p.set_meta("punch_side", -1.0)
	p.set_meta("kick", 0.0)
	p.set_meta("kick_side", -1.0)
	p.set_meta("hurt", 0.0)
	p.set_meta("last", p.position)
	p.set_meta("hp", 3)
	p.set_meta("invuln", 0.0)
	p.set_meta("knock", Vector3.ZERO)
	p.set_meta("safe", p.position)
	return p

func _spawn_enemies():
	for s in world.enemy_spawns:
		_add_enemy(s["kind"], s["pos"], s["radius"], false)
	_add_enemy("clown", world.boss_spawn, 8.0, true)
	guide_beam = world.add_beam(Vector3.ZERO, Color("ffd54f"), 7.0)
	guide_beam.visible = false
	_setup_guide_markers()

func _setup_guide_markers():
	# Panah 3D emas mengambang di atas karakter penunjuk arah tujuan
	guide_arrow = Node3D.new()
	guide_arrow.visible = false
	add_child(guide_arrow)
	var body = MeshInstance3D.new()
	var bmesh = BoxMesh.new()
	bmesh.size = Vector3(0.32, 0.16, 0.95)
	body.mesh = bmesh
	body.material_override = Lego.mat(Color("ffd54f"), true)
	body.position = Vector3(0, 0, -0.25)
	guide_arrow.add_child(body)
	var tip = MeshInstance3D.new()
	var tmesh = PrismMesh.new()
	tmesh.size = Vector3(0.78, 0.72, 0.22)
	tip.mesh = tmesh
	tip.material_override = Lego.mat(Color("fff176"), true)
	tip.rotation_degrees = Vector3(-90, 0, 0)
	tip.position = Vector3(0, 0, 0.48)
	guide_arrow.add_child(tip)

	# Cincin tanah berdenyut tepat di titik tujuan
	goal_ring = MeshInstance3D.new()
	var rmesh = CylinderMesh.new()
	rmesh.top_radius = 1.65
	rmesh.bottom_radius = 1.65
	rmesh.height = 0.08
	rmesh.radial_segments = 28
	goal_ring.mesh = rmesh
	var rmat = StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.86, 0.25, 0.65)
	rmat.emission_enabled = true
	rmat.emission = Color("ffd54f")
	rmat.emission_energy_multiplier = 2.0
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	goal_ring.material_override = rmat
	goal_ring.visible = false
	add_child(goal_ring)

func _rebuild_guide_trail(target: Vector3):
	for n in trail_nodes:
		if is_instance_valid(n):
			n.queue_free()
	trail_nodes.clear()
	if not stage_has_target or not playing or stage_key == "free":
		return
	var start = players[_cur()].position
	# Gunakan titik perantara yang rapi agar jejak mengikuti jembatan / kota
	var pts: Array = [start]
	match stage_key:
		"lever":
			if start.z > 2.0:
				pts.append(Vector3(-18.0, 0.0, 0.0))
				pts.append(Vector3(-18.0, 0.0, -14.0))
		"idol":
			if start.z > -36.0:
				pts.append(Vector3(-38.0, 0.0, -33.0))
		"ramp":
			if start.x < 10.0:
				pts.append(Vector3(16.0, 0.0, 0.0))
				pts.append(Vector3(38.0, 0.0, -19.5))
		"monument":
			if start.x > 14.0:
				pts.append(Vector3(14.0, 0.0, -5.0))
			elif start.x < -14.0:
				pts.append(Vector3(-18.0, 0.0, 0.0))
				pts.append(Vector3(-8.0, 0.0, -5.0))
	pts.append(target)
	var step := 3.6
	var count := 0
	if _trail_mat == null:
		_trail_mat = StandardMaterial3D.new()
		_trail_mat.albedo_color = Color("ffd54f")
		_trail_mat.emission_enabled = true
		_trail_mat.emission = Color("ffca28")
		_trail_mat.emission_energy_multiplier = 1.6
	if _trail_mesh == null:
		_trail_mesh = PrismMesh.new()
		_trail_mesh.size = Vector3(0.48, 0.56, 0.14)
	for si in pts.size() - 1:
		var a: Vector3 = pts[si]
		var b: Vector3 = pts[si + 1]
		var seg_len = Vector2(b.x - a.x, b.z - a.z).length()
		var n = clampi(int(seg_len / step), 1, 12)
		for k in range(1, n):
			if count >= 20:
				return
			var f = float(k) / float(n)
			var gp = a.lerp(b, f)
			var m = MeshInstance3D.new()
			m.mesh = _trail_mesh
			m.material_override = _trail_mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.position = Vector3(gp.x, 0.28, gp.z)
			m.rotation.x = -PI * 0.5
			m.rotation.y = atan2(b.x - a.x, b.z - a.z)
			add_child(m)
			trail_nodes.append(m)
			count += 1

func _shake(power := 0.22, dur := 0.18):
	shake_amp = maxf(shake_amp, power)
	shake_t = maxf(shake_t, dur)

func _spawn_float_text(world_pos: Vector3, text: String, col: Color):
	if not is_instance_valid(cam):
		return
	if cam.is_position_behind(world_pos):
		return
	var sp = cam.unproject_position(world_pos)
	var l = Label.new()
	l.text = text
	l.position = sp - Vector2(40, 20)
	l.size = Vector2(80, 32)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl_root.add_child(l)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 46.0, 0.65)
	tw.tween_property(l, "modulate:a", 0.0, 0.65)
	tw.chain().tween_callback(l.queue_free)

func _finish_intro():
	if not intro_active:
		return
	intro_active = false
	intro_root.visible = false
	ctrl_root.visible = true
	hud_panel.visible = true
	mission_panel.visible = true
	pause_btn.visible = true
	stage_key = ""
	toast("Ikuti panah emas menuju Jembatan Rimba!")

func _toggle_pause():
	if not playing or intro_active:
		return
	var show = not pause_root.visible
	pause_root.visible = show
	if show:
		_refresh_pause_list()

func _peek_goal():
	pause_root.visible = false
	if stage_has_target:
		look_goal_t = 2.2
		toast("Menuju: " + stage_title)

func _refresh_pause_list():
	for c in pause_list.get_children():
		c.queue_free()
	var chapters = [
		["bridge", "1. Bangun Jembatan Rimba (Barat)", _build_done("bridge")],
		["lever", "2. Tarik Tuas Gerbang Kuil", lever_pulled],
		["idol", "3. Ambil Idola Emas di Kuil", _art_taken(0)],
		["ramp", "4. Bangun Tangga Menara Kota Malam", _build_done("ramp")],
		["diamond", "5. Ambil Berlian di Puncak Menara", _art_taken(1)],
		["boss", "6. Kalahkan Si Badut di Kota Malam", not _boss_alive()],
		["mask", "7. Pecahkan Peti Emas & Ambil Topeng Kuno", _art_taken(2)],
		["monument", "8. Bangun Monumen LEGO di Alun-Alun", won],
	]
	for ch in chapters:
		var lbl = Label.new()
		var done: bool = ch[2]
		var is_cur: bool = (ch[0] == stage_key)
		var mark = "[OK] " if done else (">>> " if is_cur else "[  ] ")
		lbl.text = mark + ch[1]
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color("66bb6a") if done else (Color("ffd54f") if is_cur else Color("b0bec5")))
		pause_list.add_child(lbl)

func _add_enemy(kind: String, pos: Vector3, radius: float, boss: bool):
	var node = Node3D.new()
	add_child(node)
	node.position = pos
	var style = "mummy" if kind == "mummy" else ("clown" if kind == "clown" else "thug")
	var colors = {}
	if kind == "mummy":
		colors = {"legs": Color("bdbdbd"), "torso": Color("eeeeee"), "arms": Color("eeeeee"), "skin": Color("aed581")}
	elif kind == "clown":
		colors = {"legs": Color("6a1b9a"), "torso": Color("7b1fa2"), "arms": Color("7b1fa2"), "skin": Color("f5f5f5")}
	else:
		colors = {"legs": Color("263238"), "torso": Color("5c6bc0"), "arms": Color("5c6bc0"), "skin": Color("f2c14e")}
	var fig = Lego.minifig(node, style, colors)
	if boss:
		fig["base_scale"] = Vector3(1.55, 1.55, 1.55)
		fig["root"].scale = fig["base_scale"]
	var hp = 6 if boss else 2
	enemies.append({
		"node": node, "fig": fig,
		"home": pos, "radius": radius, "kind": kind, "hp": hp, "max_hp": hp,
		"alive": true, "boss": boss, "respawn": 0.0, "last": pos, "angle": 0.0, "hit": 0.0,
		"atk": 0.0, "atk_cd": 0.6 + fmod(pos.x * 0.13 + pos.z * 0.07 + 1.0, 0.9), "atk_dur": 0.5,
		"atk_kind": "punch", "struck": false, "knock": Vector3.ZERO,
		"side": -1.0, "strafe": 1.0 if int(absf(pos.x + pos.z)) % 2 == 0 else -1.0,
		"alt": false, "last_atk": 0.0
	})

func _setup_camera():
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 400.0
	add_child(cam)
	cam.position = world.spawn_pos + Vector3(0, 12.5, 10.5)
	cam.look_at(world.spawn_pos + Vector3(0, 1.5, 0), Vector3.UP)
	cam.current = true

## Ikon vektor ala tombol PlayStation (bebas masalah font Android).
class PSGlyph extends Control:
	var kind := "cross"
	var col := Color.WHITE
	var stroke := 4.5
	func _draw():
		var c = size * 0.5
		var r = minf(size.x, size.y) * 0.34
		match kind:
			"triangle":
				var pts = PackedVector2Array([
					c + Vector2(0, -r * 1.05),
					c + Vector2(r * 1.02, r * 0.82),
					c + Vector2(-r * 1.02, r * 0.82),
					c + Vector2(0, -r * 1.05)
				])
				draw_polyline(pts, col, stroke, true)
			"circle":
				draw_arc(c, r * 0.96, 0.0, TAU, 36, col, stroke, true)
			"cross":
				var d = r * 0.82
				draw_line(c + Vector2(-d, -d), c + Vector2(d, d), col, stroke, true)
				draw_line(c + Vector2(d, -d), c + Vector2(-d, d), col, stroke, true)
			"square":
				var rect = Rect2(c - Vector2(r * 0.82, r * 0.82), Vector2(r * 1.64, r * 1.64))
				draw_rect(rect, col, false, stroke)

## Basis analog stick ala DualShock / PS.
class PSStickRing extends Control:
	var knob_offset := Vector2.ZERO
	var active := false
	func _draw():
		var c = size * 0.5
		var r = minf(size.x, size.y) * 0.46
		# Bayangan luar lembut
		draw_circle(c + Vector2(0, 4), r + 6.0, Color(0, 0, 0, 0.25))
		# Cincin dasar transparan
		draw_circle(c, r, Color(0.06, 0.09, 0.16, 0.48))
		draw_arc(c, r, 0.0, TAU, 48, Color(0.95, 0.97, 1.0, 0.42 if active else 0.26), 3.0, true)
		draw_arc(c, r * 0.66, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.10), 1.5, true)
		# Tanda arah (atas/bawah/kiri/kanan)
		var ar = r * 0.82
		var tri = 7.0
		var tc = Color(1.0, 1.0, 1.0, 0.52 if active else 0.34)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -ar - tri), c + Vector2(tri * 0.8, -ar + 3), c + Vector2(-tri * 0.8, -ar + 3)]), tc)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, ar + tri), c + Vector2(tri * 0.8, ar - 3), c + Vector2(-tri * 0.8, ar - 3)]), tc)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-ar - tri, 0), c + Vector2(-ar + 3, tri * 0.8), c + Vector2(-ar + 3, -tri * 0.8)]), tc)
		draw_colored_polygon(PackedVector2Array([c + Vector2(ar + tri, 0), c + Vector2(ar - 3, tri * 0.8), c + Vector2(ar - 3, -tri * 0.8)]), tc)
		# Knob thumbstick di tengah / mengikuti jari
		var kc = c + knob_offset
		var kr = r * 0.42
		draw_circle(kc + Vector2(0, 5), kr + 2.0, Color(0, 0, 0, 0.36))
		draw_circle(kc, kr, Color(0.14, 0.18, 0.26, 0.92))
		draw_arc(kc, kr, 0.0, TAU, 36, Color(1.0, 0.84, 0.35, 0.85 if active else 0.48), 3.0, true)
		draw_circle(kc, kr * 0.72, Color(0.22, 0.27, 0.37, 0.95))
		draw_arc(kc, kr * 0.52, 0.0, TAU, 28, Color(0.08, 0.11, 0.18, 0.7), 2.5, true)

func _make_box(bg: Color, border: Color, radius: int = 14, bw: int = 2, shadow: int = 0, bottom_bw: int = -1) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_corner_radius_all(radius)
	s.set_border_width_all(bw)
	if bottom_bw >= 0:
		s.border_width_bottom = bottom_bw
	s.shadow_size = shadow
	s.shadow_color = Color(0, 0, 0, 0.45)
	return s

func _button(text, action, primary := false, accent := Color("1e88e5")):
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 56 if primary else 50)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 24 if primary else 21)
	b.focus_mode = Control.FOCUS_NONE
	if primary:
		b.add_theme_color_override("font_color", Color("211900"))
		b.add_theme_color_override("font_hover_color", Color("120e00"))
		b.add_theme_color_override("font_pressed_color", Color("120e00"))
		b.add_theme_stylebox_override("normal", _make_box(Color("ffca28"), Color("ff8f00"), 14, 2, 6, 5))
		b.add_theme_stylebox_override("hover", _make_box(Color("ffd54f"), Color("ffa000"), 14, 2, 8, 5))
		b.add_theme_stylebox_override("pressed", _make_box(Color("ffb300"), Color("e65100"), 14, 2, 2, 2))
	else:
		var dark = accent.darkened(0.28)
		var light = accent.lightened(0.14)
		b.add_theme_color_override("font_color", Color.WHITE)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.add_theme_color_override("font_pressed_color", Color("e3f2fd"))
		b.add_theme_stylebox_override("normal", _make_box(accent, dark, 14, 2, 4, 4))
		b.add_theme_stylebox_override("hover", _make_box(light, accent, 14, 2, 6, 4))
		b.add_theme_stylebox_override("pressed", _make_box(dark, dark.darkened(0.2), 14, 2, 1, 2))
	b.pressed.connect(action)
	menu.add_child(b)

func _label(text: String, pos: Vector2, size_px: Vector2, font_size: int, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l = Label.new()
	l.text = text
	l.position = pos
	l.size = size_px
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_color_override("font_color", color)
	ui.add_child(l)
	return l

func _setup_ui():
	ui = CanvasLayer.new()
	add_child(ui)

	# --- Root layout responsif untuk HUD & kontrol ---
	ctrl_root = Control.new()
	ctrl_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ctrl_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(ctrl_root)

	# --- HUD Gameplay ala LEGO PS2 ---
	# Kiri Atas: Badge Karakter + Hati + Stud
	hud_panel = PanelContainer.new()
	hud_panel.position = Vector2(16, 12)
	var hs = _make_box(Color(0.05, 0.08, 0.16, 0.78), Color(1.0, 0.84, 0.31, 0.55), 16, 2, 10)
	hs.content_margin_left = 12
	hs.content_margin_right = 16
	hs.content_margin_top = 8
	hs.content_margin_bottom = 8
	hud_panel.add_theme_stylebox_override("panel", hs)
	hud_panel.visible = false
	hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl_root.add_child(hud_panel)

	var hrow = HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 12)
	hrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_panel.add_child(hrow)

	hud_hero_badge = PanelContainer.new()
	hud_hero_badge.add_theme_stylebox_override("panel", _make_box(Color("f9a825"), Color("fff59d"), 12, 2))
	hud_hero_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hrow.add_child(hud_hero_badge)
	hud_hero_lbl = Label.new()
	hud_hero_lbl.text = "ROJALI"
	hud_hero_lbl.add_theme_font_size_override("font_size", 15)
	hud_hero_lbl.add_theme_color_override("font_color", Color("1c1500"))
	hud_hero_badge.add_child(hud_hero_lbl)

	var stat_col = VBoxContainer.new()
	stat_col.add_theme_constant_override("separation", 2)
	stat_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hrow.add_child(stat_col)

	var top_stat = HBoxContainer.new()
	top_stat.add_theme_constant_override("separation", 10)
	top_stat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stat_col.add_child(top_stat)

	hud_hearts.clear()
	var hearts_row = HBoxContainer.new()
	hearts_row.add_theme_constant_override("separation", 4)
	hearts_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_stat.add_child(hearts_row)
	for hi in 3:
		var hp_box = Panel.new()
		hp_box.custom_minimum_size = Vector2(20, 18)
		hp_box.add_theme_stylebox_override("panel", _make_box(Color("ef5350"), Color("ffcdd2"), 6, 2))
		hp_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hearts_row.add_child(hp_box)
		hud_hearts.append(hp_box)

	var coin = Panel.new()
	coin.custom_minimum_size = Vector2(18, 18)
	coin.add_theme_stylebox_override("panel", _make_box(Color("ffca28"), Color("fff8e1"), 9, 2))
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_stat.add_child(coin)

	hud_stud_lbl = Label.new()
	hud_stud_lbl.text = "000000"
	hud_stud_lbl.add_theme_font_size_override("font_size", 20)
	hud_stud_lbl.add_theme_color_override("font_color", Color("ffd54f"))
	hud_stud_lbl.add_theme_constant_override("outline_size", 4)
	hud_stud_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	top_stat.add_child(hud_stud_lbl)

	info = Label.new()
	info.add_theme_font_size_override("font_size", 13)
	info.add_theme_color_override("font_color", Color("cfd8dc"))
	info.visible = false
	stat_col.add_child(info)

	# Kanan Atas: Panel Misi + 3 Slot Artefak + Tombol Pause
	var top_right = HBoxContainer.new()
	top_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_right.offset_left = -430
	top_right.offset_right = -16
	top_right.offset_top = 12
	top_right.offset_bottom = 96
	top_right.alignment = BoxContainer.ALIGNMENT_END
	top_right.add_theme_constant_override("separation", 8)
	top_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl_root.add_child(top_right)

	mission_panel = PanelContainer.new()
	var ms = _make_box(Color(0.05, 0.08, 0.16, 0.78), Color(0.50, 0.87, 0.92, 0.55), 14, 2, 8)
	ms.content_margin_left = 12
	ms.content_margin_right = 14
	ms.content_margin_top = 7
	ms.content_margin_bottom = 7
	mission_panel.add_theme_stylebox_override("panel", ms)
	mission_panel.visible = false
	mission_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_right.add_child(mission_panel)

	var mcol = VBoxContainer.new()
	mcol.add_theme_constant_override("separation", 3)
	mcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mission_panel.add_child(mcol)

	var mtop = HBoxContainer.new()
	mtop.add_theme_constant_override("separation", 8)
	mtop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mcol.add_child(mtop)

	mission_chap_lbl = Label.new()
	mission_chap_lbl.text = "BAB 1/7"
	mission_chap_lbl.add_theme_font_size_override("font_size", 14)
	mission_chap_lbl.add_theme_color_override("font_color", Color("80deea"))
	mtop.add_child(mission_chap_lbl)

	mission_dist_lbl = Label.new()
	mission_dist_lbl.text = ""
	mission_dist_lbl.add_theme_font_size_override("font_size", 14)
	mission_dist_lbl.add_theme_color_override("font_color", Color("ffd54f"))
	mtop.add_child(mission_dist_lbl)

	hud_art_slots.clear()
	var arow = HBoxContainer.new()
	arow.add_theme_constant_override("separation", 4)
	arow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mtop.add_child(arow)
	for ai in 3:
		var slot = PanelContainer.new()
		slot.add_theme_stylebox_override("panel", _make_box(Color(0.12, 0.16, 0.24, 0.8), Color(0.45, 0.55, 0.65, 0.6), 6, 1))
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sl = Label.new()
		sl.text = ["I", "B", "T"][ai]
		sl.add_theme_font_size_override("font_size", 11)
		sl.add_theme_color_override("font_color", Color("90a4ae"))
		slot.add_child(sl)
		arow.add_child(slot)
		hud_art_slots.append({"panel": slot, "lbl": sl})

	mission_goal_lbl = Label.new()
	mission_goal_lbl.custom_minimum_size = Vector2(280, 0)
	mission_goal_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission_goal_lbl.add_theme_font_size_override("font_size", 13)
	mission_goal_lbl.add_theme_color_override("font_color", Color("f1f5f9"))
	mcol.add_child(mission_goal_lbl)

	pause_btn = Button.new()
	pause_btn.text = "II"
	pause_btn.custom_minimum_size = Vector2(46, 46)
	pause_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.add_theme_font_size_override("font_size", 18)
	pause_btn.add_theme_color_override("font_color", Color("ffe082"))
	pause_btn.add_theme_stylebox_override("normal", _make_box(Color(0.06, 0.10, 0.18, 0.82), Color("ffca28"), 12, 2))
	pause_btn.add_theme_stylebox_override("hover", _make_box(Color(0.14, 0.20, 0.32, 0.92), Color("ffe082"), 12, 2))
	pause_btn.add_theme_stylebox_override("pressed", _make_box(Color(0.25, 0.18, 0.04, 0.92), Color("ffe082"), 12, 2))
	pause_btn.pressed.connect(_toggle_pause)
	pause_btn.visible = false
	top_right.add_child(pause_btn)

	# Prompt kontekstual di bawah tengah (tuas / bangun / peti emas)
	hint_panel = PanelContainer.new()
	hint_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint_panel.offset_left = -210
	hint_panel.offset_right = 210
	hint_panel.offset_top = -170
	hint_panel.offset_bottom = -126
	var hps = _make_box(Color(0.08, 0.06, 0.02, 0.84), Color("ffca28"), 18, 2, 8)
	hps.content_margin_left = 18
	hps.content_margin_right = 18
	hps.content_margin_top = 6
	hps.content_margin_bottom = 6
	hint_panel.add_theme_stylebox_override("panel", hps)
	hint_panel.visible = false
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl_root.add_child(hint_panel)

	hint_lbl = Label.new()
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_size_override("font_size", 18)
	hint_lbl.add_theme_color_override("font_color", Color("ffe082"))
	hint_lbl.add_theme_constant_override("outline_size", 4)
	hint_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	hint_panel.add_child(hint_lbl)

	toast_lbl = _label("", Vector2(0, 600), Vector2(1280, 42), 21, Color("fff176"), HORIZONTAL_ALIGNMENT_CENTER)
	toast_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	toast_lbl.offset_top = -116
	toast_lbl.offset_bottom = -74

	# Boss Health Bar ala PS2 (tengah bawah)
	boss_panel = PanelContainer.new()
	boss_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	boss_panel.offset_left = -220
	boss_panel.offset_right = 220
	boss_panel.offset_top = -72
	boss_panel.offset_bottom = -18
	var bps = _make_box(Color(0.10, 0.03, 0.08, 0.86), Color("ef5350"), 14, 2, 10)
	bps.content_margin_left = 14
	bps.content_margin_right = 14
	bps.content_margin_top = 6
	bps.content_margin_bottom = 6
	boss_panel.add_theme_stylebox_override("panel", bps)
	boss_panel.visible = false
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl_root.add_child(boss_panel)
	var bcol = VBoxContainer.new()
	bcol.add_theme_constant_override("separation", 3)
	boss_panel.add_child(bcol)
	boss_name_lbl = Label.new()
	boss_name_lbl.text = "SI BADUT  •  BOS KOTA MALAM"
	boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name_lbl.add_theme_font_size_override("font_size", 14)
	boss_name_lbl.add_theme_color_override("font_color", Color("ff8a80"))
	bcol.add_child(boss_name_lbl)
	boss_bar = ProgressBar.new()
	boss_bar.min_value = 0
	boss_bar.max_value = 6
	boss_bar.value = 6
	boss_bar.show_percentage = false
	boss_bar.custom_minimum_size = Vector2(0, 14)
	boss_bar.add_theme_stylebox_override("background", _make_box(Color(0.2, 0.06, 0.1, 0.9), Color(0, 0, 0, 0), 6, 0))
	boss_bar.add_theme_stylebox_override("fill", _make_box(Color("e53935"), Color("ffcdd2"), 6, 1))
	bcol.add_child(boss_bar)

	boss_lbl = _label("", Vector2(0, 0), Vector2(10, 10), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	boss_lbl.visible = false
	waypoint_lbl = _label("", Vector2(0, 160), Vector2(1280, 32), 20, Color("80deea"), HORIZONTAL_ALIGNMENT_CENTER)
	waypoint_lbl.visible = false

	# --- Overlay Intro Cerita (bisa dilewati) ---
	intro_root = Control.new()
	intro_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_root.visible = false
	ui.add_child(intro_root)

	var letter_top = ColorRect.new()
	letter_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	letter_top.offset_bottom = 68
	letter_top.color = Color(0, 0, 0, 0.72)
	letter_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro_root.add_child(letter_top)

	var letter_bot = ColorRect.new()
	letter_bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	letter_bot.offset_top = -124
	letter_bot.color = Color(0, 0, 0, 0.78)
	letter_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro_root.add_child(letter_bot)

	var icard = VBoxContainer.new()
	icard.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	icard.offset_top = -114
	icard.offset_bottom = -16
	icard.offset_left = 40
	icard.offset_right = -210
	icard.add_theme_constant_override("separation", 4)
	icard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro_root.add_child(icard)

	intro_title = Label.new()
	intro_title.text = "PETUALANGAN DIMULAI!"
	intro_title.add_theme_font_size_override("font_size", 28)
	intro_title.add_theme_color_override("font_color", Color("ffd54f"))
	intro_title.add_theme_constant_override("outline_size", 6)
	intro_title.add_theme_color_override("font_outline_color", Color.BLACK)
	icard.add_child(intro_title)

	intro_sub = Label.new()
	intro_sub.text = ""
	intro_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro_sub.add_theme_font_size_override("font_size", 19)
	intro_sub.add_theme_color_override("font_color", Color("e3f2fd"))
	icard.add_child(intro_sub)

	var skip_btn = Button.new()
	skip_btn.text = "LEWATI >>"
	skip_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_btn.offset_left = -180
	skip_btn.offset_right = -28
	skip_btn.offset_top = -88
	skip_btn.offset_bottom = -34
	skip_btn.focus_mode = Control.FOCUS_NONE
	skip_btn.add_theme_font_size_override("font_size", 18)
	skip_btn.add_theme_color_override("font_color", Color("1c1500"))
	skip_btn.add_theme_stylebox_override("normal", _make_box(Color("ffca28"), Color("ff8f00"), 14, 2, 6, 4))
	skip_btn.add_theme_stylebox_override("hover", _make_box(Color("ffd54f"), Color("ffa000"), 14, 2, 6, 4))
	skip_btn.add_theme_stylebox_override("pressed", _make_box(Color("ffb300"), Color("e65100"), 14, 2, 2, 2))
	skip_btn.pressed.connect(_finish_intro)
	intro_root.add_child(skip_btn)

	# --- Overlay Pause / Peta Misi 7 Bab ---
	pause_root = Control.new()
	pause_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_root.visible = false
	ui.add_child(pause_root)

	var pscrim = ColorRect.new()
	pscrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pscrim.color = Color(0.02, 0.04, 0.10, 0.72)
	pause_root.add_child(pscrim)

	var pcenter = CenterContainer.new()
	pcenter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_root.add_child(pcenter)

	var pcard = PanelContainer.new()
	pcard.custom_minimum_size = Vector2(520, 0)
	var pcs = _make_box(Color(0.05, 0.08, 0.16, 0.94), Color("ffca28"), 20, 2, 18)
	pcs.content_margin_left = 26
	pcs.content_margin_right = 26
	pcs.content_margin_top = 20
	pcs.content_margin_bottom = 20
	pcard.add_theme_stylebox_override("panel", pcs)
	pcenter.add_child(pcard)

	var pcol = VBoxContainer.new()
	pcol.add_theme_constant_override("separation", 10)
	pcard.add_child(pcol)

	var pt = Label.new()
	pt.text = "PETA PETUALANGAN (7 BAB)"
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_theme_font_size_override("font_size", 26)
	pt.add_theme_color_override("font_color", Color("ffd54f"))
	pcol.add_child(pt)

	pause_list = VBoxContainer.new()
	pause_list.add_theme_constant_override("separation", 5)
	pcol.add_child(pause_list)

	var pbtns = HBoxContainer.new()
	pbtns.add_theme_constant_override("separation", 10)
	pbtns.alignment = BoxContainer.ALIGNMENT_CENTER
	pcol.add_child(pbtns)

	for pb_def in [
		["LANJUTKAN", Color("ffca28"), Color("1c1500"), _toggle_pause],
		["LIHAT TUJUAN", Color("1e88e5"), Color.WHITE, _peek_goal],
		["ULANG", Color("e53935"), Color.WHITE, _quit_game]
	]:
		var pb = Button.new()
		pb.text = pb_def[0]
		pb.custom_minimum_size = Vector2(148, 46)
		pb.focus_mode = Control.FOCUS_NONE
		pb.add_theme_font_size_override("font_size", 16)
		pb.add_theme_color_override("font_color", pb_def[2])
		pb.add_theme_stylebox_override("normal", _make_box(pb_def[1], pb_def[1].darkened(0.28), 12, 2, 4, 4))
		pb.add_theme_stylebox_override("hover", _make_box(pb_def[1].lightened(0.12), pb_def[1], 12, 2, 4, 4))
		pb.add_theme_stylebox_override("pressed", _make_box(pb_def[1].darkened(0.22), pb_def[1].darkened(0.4), 12, 2, 2, 2))
		pb.pressed.connect(pb_def[3])
		pbtns.add_child(pb)

	stage_banner = _label("", Vector2(0, 228), Vector2(1280, 70), 46, Color("ffd54f"), HORIZONTAL_ALIGNMENT_CENTER)
	stage_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	stage_banner.offset_left = -540
	stage_banner.offset_right = 540
	stage_banner.offset_top = 180
	stage_banner.offset_bottom = 250
	stage_banner.add_theme_constant_override("outline_size", 12)
	stage_banner.modulate.a = 0.0
	stage_sub = _label("", Vector2(0, 296), Vector2(1280, 40), 22, Color("e3f2fd"), HORIZONTAL_ALIGNMENT_CENTER)
	stage_sub.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	stage_sub.offset_left = -540
	stage_sub.offset_right = 540
	stage_sub.offset_top = 248
	stage_sub.offset_bottom = 288
	stage_sub.modulate.a = 0.0
	win_lbl = _label("", Vector2(0, 420), Vector2(1280, 170), 34, Color("ffd54f"), HORIZONTAL_ALIGNMENT_CENTER)
	win_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	win_lbl.offset_left = -460
	win_lbl.offset_right = 460
	win_lbl.offset_top = -80
	win_lbl.offset_bottom = 90
	win_lbl.visible = false

	# --- Menu Utama Modern ala LEGO Adventure ---
	menu_root = Control.new()
	menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(menu_root)

	# Scrim gelap tipis agar UI tajam tapi dunia 3D tetap terlihat hidup
	var scrim = ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.02, 0.04, 0.10, 0.42)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(scrim)

	# Wrapper tengah layar
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_root.add_child(center)

	var main_col = VBoxContainer.new()
	main_col.add_theme_constant_override("separation", 14)
	main_col.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(main_col)

	# Badge LEGO di atas judul
	var badge_wrap = HBoxContainer.new()
	badge_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	main_col.add_child(badge_wrap)
	var badge = PanelContainer.new()
	var bs = _make_box(Color("e53935"), Color("ffca28"), 20, 2, 4)
	bs.content_margin_left = 18
	bs.content_margin_right = 18
	bs.content_margin_top = 4
	bs.content_margin_bottom = 4
	badge.add_theme_stylebox_override("panel", bs)
	var badge_lbl = Label.new()
	badge_lbl.text = "OPEN WORLD  •  CO-OP  •  STICK PS"
	badge_lbl.add_theme_font_size_override("font_size", 14)
	badge_lbl.add_theme_color_override("font_color", Color("fff8e1"))
	badge.add_child(badge_lbl)
	badge_wrap.add_child(badge)

	# Judul besar
	title_lbl = Label.new()
	title_lbl.text = "LEGO POSTMAN"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 58)
	title_lbl.add_theme_constant_override("outline_size", 12)
	title_lbl.add_theme_color_override("font_outline_color", Color("1a1200"))
	title_lbl.add_theme_color_override("font_color", Color("ffd54f"))
	title_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	title_lbl.add_theme_constant_override("shadow_offset_y", 6)
	main_col.add_child(title_lbl)

	sub_lbl = Label.new()
	sub_lbl.text = "Petualangan Rimba Kuil & Kota Malam"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 21)
	sub_lbl.add_theme_constant_override("outline_size", 6)
	sub_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	sub_lbl.add_theme_color_override("font_color", Color("e3f2fd"))
	main_col.add_child(sub_lbl)

	# Kartu menu glassmorphic
	menu_card = PanelContainer.new()
	menu_card.custom_minimum_size = Vector2(460, 0)
	var cs = _make_box(Color(0.05, 0.08, 0.16, 0.82), Color(1.0, 0.84, 0.31, 0.58), 22, 2, 18)
	cs.content_margin_left = 26
	cs.content_margin_right = 26
	cs.content_margin_top = 22
	cs.content_margin_bottom = 22
	menu_card.add_theme_stylebox_override("panel", cs)
	main_col.add_child(menu_card)

	menu = VBoxContainer.new()
	menu.add_theme_constant_override("separation", 12)
	menu_card.add_child(menu)

	_button("MAIN SENDIRI", func(): _start(0), true)
	_button("BUAT ROOM (HP 1)", _host, false, Color("1e88e5"))

	var div = Label.new()
	div.text = "── GABUNG MULTIPLAYER LAN ──"
	div.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	div.add_theme_font_size_override("font_size", 13)
	div.add_theme_color_override("font_color", Color("90caf9"))
	menu.add_child(div)

	ip_box = LineEdit.new()
	ip_box.placeholder_text = "Masukkan IP HP 1 (contoh: 192.168.43.1)"
	ip_box.custom_minimum_size = Vector2(0, 48)
	ip_box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ip_box.add_theme_font_size_override("font_size", 18)
	ip_box.add_theme_color_override("font_color", Color.WHITE)
	ip_box.add_theme_color_override("font_placeholder_color", Color("90a4ae"))
	var ips_normal = _make_box(Color(0.08, 0.12, 0.22, 0.95), Color("455a64"), 12, 2)
	ips_normal.content_margin_left = 12
	ips_normal.content_margin_right = 12
	var ips_focus = _make_box(Color(0.10, 0.15, 0.26, 0.98), Color("ffd54f"), 12, 2)
	ips_focus.content_margin_left = 12
	ips_focus.content_margin_right = 12
	ip_box.add_theme_stylebox_override("normal", ips_normal)
	ip_box.add_theme_stylebox_override("focus", ips_focus)
	menu.add_child(ip_box)

	_button("GABUNG (HP 2)", _join, false, Color("00897b"))

	# Footer panduan singkat
	guide_lbl = Label.new()
	guide_lbl.text = "Kuil Barat (tuas & jembatan)  •  Kota Malam (menara, badut & dermaga)"
	guide_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide_lbl.add_theme_font_size_override("font_size", 15)
	guide_lbl.add_theme_constant_override("outline_size", 4)
	guide_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	guide_lbl.add_theme_color_override("font_color", Color("cfd8dc"))
	main_col.add_child(guide_lbl)

	var keys_panel = PanelContainer.new()
	var ks = _make_box(Color(0.04, 0.06, 0.12, 0.65), Color(1, 1, 1, 0.16), 14, 1)
	ks.content_margin_left = 16
	ks.content_margin_right = 16
	ks.content_margin_top = 6
	ks.content_margin_bottom = 6
	keys_panel.add_theme_stylebox_override("panel", ks)
	main_col.add_child(keys_panel)

	keys_lbl = Label.new()
	keys_lbl.text = "Stick PS: Analog Gerak  •  [X] Lompat  •  [□] Pukul  •  [○] Tendang  •  [△] Ganti  •  [R1] Aksi"
	keys_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys_lbl.add_theme_font_size_override("font_size", 14)
	keys_lbl.add_theme_color_override("font_color", Color("b0bec5"))
	keys_panel.add_child(keys_lbl)

	# Animasi masuk menu halus
	main_col.modulate.a = 0.0
	var tw = create_tween()
	tw.tween_property(main_col, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# Pastikan toast selalu di lapisan paling atas
	ui.move_child(toast_lbl, -1)

func _cur() -> int:
	return me if online else active

func _setup_ps_controls():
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
	var sring = PSStickRing.new()
	sring.custom_minimum_size = Vector2(210, 210)
	sring.size = Vector2(210, 210)
	sring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sring.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	sring.offset_left = 44
	sring.offset_right = 254
	sring.offset_top = -244
	sring.offset_bottom = -34
	ctrl_root.add_child(sring)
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
	ctrl_root.add_child(pad)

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

		var glyph = PSGlyph.new()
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

func _set_btn_pressed(n: String, down: bool):
	if not buttons.has(n):
		return
	var btn: Control = buttons[n]
	btn.add_theme_stylebox_override("panel", btn_pressed_styles[n] if down else btn_styles[n])
	btn.pivot_offset = btn.size * 0.5
	btn.scale = Vector2(0.9, 0.9) if down else Vector2.ONE

func _trigger_btn(n: String):
	match n:
		"AKSI":
			_action()
		"LOMPAT":
			_jump()
		"PUKUL":
			_punch()
		"TENDANG":
			_kick()
		"GANTI":
			_switch()

func _start(index: int):
	me = index
	active = index
	playing = true
	menu_root.hide()
	hud_panel.visible = true
	mission_panel.visible = true
	pause_btn.visible = true
	info.visible = true
	toast_lbl.offset_top = -116
	toast_lbl.offset_bottom = -74
	stage_key = ""
	for i in 2:
		var p = players[i]
		p.position = world.spawn_pos + Vector3(-1.2 if i == 0 else 1.2, 0.0, 0)
		p.velocity = Vector3.ZERO
		p.rotation.y = 0.0
		p.set_meta("hp", 3)
		p.set_meta("invuln", 0.0)
		p.set_meta("knock", Vector3.ZERO)
		p.set_meta("punch", 0.0)
		p.set_meta("punch_side", -1.0)
		p.set_meta("kick", 0.0)
		p.set_meta("kick_side", -1.0)
		p.set_meta("hurt", 0.0)
		p.set_meta("last", p.position)
		p.set_meta("safe", p.position)
	cooldown = 0.0
	kick_cd = 0.0
	_setup_ps_controls()
	if music and not music.playing:
		music.play()
	if not online:
		intro_active = true
		intro_t = 0.0
		intro_shot = -1
		intro_root.visible = true
		ctrl_root.visible = false
	else:
		toast("Jelajahi Rimba & Kuil Kuno di barat, Kota Malam di timur. Cari 3 artefak LEGO!")

func _host():
	var peer = ENetMultiplayerPeer.new()
	if peer.create_server(PORT, 1) != OK:
		toast("Gagal membuat room")
		return
	multiplayer.multiplayer_peer = peer
	online = true
	var ips = Array(IP.get_local_addresses()).filter(func(a): return a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."))
	toast("Menunggu HP 2... IP: " + ", ".join(ips))
	toast_t = 3600.0
	menu_card.hide()

func _join():
	var peer = ENetMultiplayerPeer.new()
	if peer.create_client(ip_box.text.strip_edges(), PORT) != OK:
		toast("IP salah")
		return
	multiplayer.multiplayer_peer = peer
	online = true
	toast("Menghubungkan...")

func toast(msg: String):
	toast_lbl.text = msg
	toast_t = 3.6

# ---------- masukan & kendali ----------
func _input(event):
	if not playing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			if intro_active:
				_finish_intro()
			else:
				_toggle_pause()
			return
		if intro_active:
			if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
				_finish_intro()
			return
		if pause_root.visible:
			return
		match event.keycode:
			KEY_SPACE:
				_jump()
			KEY_X, KEY_F:
				_punch()
			KEY_V, KEY_B, KEY_K:
				_kick()
			KEY_Z, KEY_E, KEY_ENTER:
				_action()
			KEY_C, KEY_Q, KEY_TAB:
				_switch()
	if intro_active or pause_root.visible:
		return
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_A:
				_jump()
			JOY_BUTTON_X:
				_punch()
			JOY_BUTTON_B:
				_kick()
			JOY_BUTTON_Y:
				_switch()
			JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_START:
				_action()
	if event is InputEventScreenTouch:
		if event.pressed:
			for n in buttons:
				var r = buttons[n].get_global_rect().grow(14.0)
				if r.has_point(event.position):
					btn_touches[event.index] = n
					_set_btn_pressed(n, true)
					_trigger_btn(n)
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

func _move_input() -> Vector2:
	var m = stick + Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if m.length() < 0.08:
		var joy = Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		if joy.length() > 0.18:
			m = joy
	if m.length() < 0.05:
		var v = Vector2.ZERO
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			v.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			v.x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			v.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			v.y += 1.0
		m = v
	return m.limit_length(1.0)

func _decay_knock(p, delta: float) -> Vector3:
	var knock: Vector3 = p.get_meta("knock", Vector3.ZERO)
	knock = Vector3(knock.x * pow(0.05, delta), 0.0, knock.z * pow(0.05, delta))
	if knock.length() < 0.1:
		knock = Vector3.ZERO
	p.set_meta("knock", knock)
	return knock

func _control_actor(i: int, delta: float):
	var p = players[i]
	var move = _move_input()
	var speed = 7.2 if i == 0 else 7.8
	var busy = maxf(float(p.get_meta("punch", 0.0)) / Lego.PUNCH_DUR, float(p.get_meta("kick", 0.0)) / Lego.KICK_DUR)
	speed *= 1.0 - 0.42 * clampf(busy, 0.0, 1.0)
	var knock = _decay_knock(p, delta)
	p.velocity.x = move.x * speed + knock.x
	p.velocity.z = move.y * speed + knock.z
	p.velocity.y = max(p.velocity.y - 28.0 * delta, -30.0)
	if move.length() > 0.1:
		p.rotation.y = atan2(move.x, move.y)

func _follow_ai(i: int, delta: float):
	var p = players[i]
	var leader = players[active]
	var target = leader.position - leader.basis.z * 2.2 + Vector3(1.4, 0.0, 0.6)
	var dir = target - p.position
	dir.y = 0.0
	var dist = dir.length()
	if dist > 28.0:
		p.position = target + Vector3(0, 0.3, 0)
		p.velocity = Vector3.ZERO
		return
	var knock = _decay_knock(p, delta)
	if dist > 1.4:
		var sp = min(7.4, dist * 3.5)
		var d = dir.normalized()
		p.velocity.x = d.x * sp + knock.x
		p.velocity.z = d.z * sp + knock.z
		p.rotation.y = atan2(d.x, d.z)
	else:
		p.velocity.x = knock.x
		p.velocity.z = knock.z
		p.velocity.y = max(p.velocity.y - 28.0 * delta, -30.0)

func _move_actor(i: int, delta: float):
	var p = players[i]
	p.move_and_slide()
	var inv = max(p.get_meta("invuln", 0.0) - delta, 0.0)
	p.set_meta("invuln", inv)
	if p.is_on_floor() and p.position.y > -0.4:
		p.set_meta("safe", p.position)
	if p.position.y < -3.0:
		_respawn_actor(i)
	# musuh di sini hanya kontak; damage diatur di _sim_enemies

func _respawn_actor(i: int):
	var p = players[i]
	var safe: Vector3 = p.get_meta("safe", world.spawn_pos)
	if safe.y < -0.5:
		safe = world.spawn_pos
	p.position = safe + Vector3(0, 0.8, 0)
	p.velocity = Vector3.ZERO
	p.set_meta("invuln", 1.2)

func _jump():
	if not playing:
		return
	var p = players[_cur()]
	if p.is_on_floor():
		p.velocity.y = 8.4
		_play("lompat")

func _switch():
	if online or not playing:
		return
	active = 1 - active
	_play("ganti")
	var p = players[active]
	_spawn_burst(p.position + Vector3(0, 1.0, 0), Color("90caf9"), 6)
	toast("Beralih ke %s" % ("Rojali (cambuk)" if active == 0 else "Kelelawar (batarang)"))

func _facing(p) -> Vector3:
	var f: Vector3 = p.basis.z
	f.y = 0.0
	if f.length() < 0.01:
		return Vector3(0, 0, 1)
	return f.normalized()

func _face_nearest(i: int, maxd: float):
	var p = players[i]
	var best = maxd
	var found = false
	var bp = Vector3.ZERO
	for e in enemies:
		if not e["alive"]:
			continue
		var ep: Vector3 = e["node"].position
		var d = Vector2(ep.x - p.position.x, ep.z - p.position.z).length()
		if d < best and absf(ep.y - p.position.y) < 3.5:
			best = d
			bp = ep
			found = true
	if found:
		p.rotation.y = atan2(bp.x - p.position.x, bp.z - p.position.z)

func _punch():
	if not playing or cooldown > 0.0:
		return
	cooldown = 0.3
	var i = _cur()
	var p = players[i]
	_face_nearest(i, 3.4)
	var side := -float(p.get_meta("punch_side", -1.0))
	p.set_meta("punch_side", side)
	_swing.rpc(i, 0, side)
	var fwd = _facing(p)
	_hit_at(p.position + fwd * 0.85 + Vector3(0, 0.6, 0), 1.65, 1, 1.0)

func _kick():
	if not playing or kick_cd > 0.0:
		return
	kick_cd = 0.55
	cooldown = maxf(cooldown, 0.16)
	var i = _cur()
	var p = players[i]
	_face_nearest(i, 3.8)
	var side := -float(p.get_meta("kick_side", -1.0))
	p.set_meta("kick_side", side)
	_swing.rpc(i, 1, side)
	var fwd = _facing(p)
	p.set_meta("knock", p.get_meta("knock", Vector3.ZERO) + fwd * 4.2)
	_hit_at(p.position + fwd * 1.15 + Vector3(0, 0.6, 0), 2.0, 2, 1.6)

func _action():
	if not playing or act_cd > 0.0:
		return
	var i = _cur()
	var p = players[i].position
	if not lever_pulled and Vector2(p.x - world.lever_pos.x, p.z - world.lever_pos.z).length() < 2.8:
		act_cd = 0.5
		_pull_lever.rpc()
		return
	for b in world.builds:
		if not b["done"] and Vector2(p.x - b["pos"].x, p.z - b["pos"].z).length() < 3.2:
			act_cd = 0.5
			_try_build(b["id"])
			return
	act_cd = 0.65
	_play("cambuk" if i == 0 else "batarang")
	_special_fx.rpc(i)
	var fwd = players[i].basis.z
	fwd.y = 0.0
	if fwd.length() < 0.01:
		fwd = Vector3(0, 0, 1)
	fwd = fwd.normalized()
	if i == 0:
		_hit_at(p + fwd * 2.4 + Vector3(0, 0.6, 0), 2.6)
	else:
		_hit_at(p + fwd * 5.5 + Vector3(0, 0.6, 0), 2.0)

func _hit_at(center: Vector3, radius: float, dmg: int = 1, knock_mult: float = 1.0):
	for bi in world.breakables.size():
		var b = world.breakables[bi]
		if b["broken"]:
			continue
		var bp: Vector3 = b["pos"]
		if Vector2(bp.x - center.x, bp.z - center.z).length() <= radius + 0.7 and abs(bp.y - center.y) < 3.0:
			_smash.rpc(bi)
	for ei in enemies.size():
		var e = enemies[ei]
		if not e["alive"]:
			continue
		var ep: Vector3 = e["node"].position
		var rr = radius + (1.0 if e["boss"] else 0.55)
		if Vector2(ep.x - center.x, ep.z - center.z).length() <= rr and abs(ep.y - center.y) < 3.5:
			_hit_enemy.rpc(ei, dmg, knock_mult)

# ---------- RPC / aksi dunia ----------
@rpc("any_peer", "unreliable_ordered")
func _sync_player(i, pos, angle):
	if i < 0 or i >= players.size():
		return
	players[i].position = pos
	players[i].rotation.y = angle

@rpc("any_peer", "call_local", "reliable")
func _swing(i, kind, side):
	if i < 0 or i >= players.size():
		return
	if int(kind) == 1:
		players[i].set_meta("kick", Lego.KICK_DUR)
		players[i].set_meta("kick_side", float(side))
		_play("tendang")
	else:
		players[i].set_meta("punch", Lego.PUNCH_DUR)
		players[i].set_meta("punch_side", float(side))
		_play("pukul")

@rpc("any_peer", "call_local", "reliable")
func _special_fx(i):
	if i < 0 or i >= players.size():
		return
	var p = players[i]
	var fwd = p.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.01:
		fwd = Vector3(0, 0, 1)
	fwd = fwd.normalized()
	var start = p.position + Vector3(0, 1.1, 0) + fwd * 0.9
	if i == 0:
		var lash = Lego.brick(self, start + fwd * 1.1, Vector3(0.16, 0.16, 3.0), Color("ffd54f"), false, true)
		lash.rotation.y = p.rotation.y
		var t = create_tween()
		t.tween_property(lash, "scale", Vector3(1.0, 1.0, 0.05), 0.22)
		t.tween_callback(lash.queue_free)
	else:
		var bat = Lego.brick(self, start, Vector3(0.7, 0.12, 0.7), Color("212121"), false)
		var target = start + fwd * 7.0
		var t = create_tween()
		t.set_parallel(true)
		t.tween_property(bat, "position", target, 0.32)
		t.tween_property(bat, "rotation:y", 12.6, 0.32)
		t.chain().tween_callback(bat.queue_free)

@rpc("any_peer", "call_local", "reliable")
func _smash(i):
	if i < 0 or i >= world.breakables.size():
		return
	var b = world.breakables[i]
	if b["broken"]:
		return
	b["broken"] = true
	var node = b["node"]
	var origin: Vector3 = b["pos"]
	var color: Color = b["color"]
	var kind: String = b["kind"]
	node.queue_free()
	_play("pecah")
	_shake(0.28 if kind == "car" or kind == "gold_crate" else 0.16, 0.2)
	_spawn_burst(origin + Vector3(0, 0.8, 0), color, 14 if kind == "car" else 9)
	var n: int = b["studs"]
	for k in n:
		_spawn_dynamic_stud(origin + Vector3(sin(k * 2.1 + i) * 1.2, 0.9, cos(k * 2.1 + i) * 1.2), "silver", 10000 + i * 100 + k)
	var g: int = b["gold"]
	for k in g:
		_spawn_dynamic_stud(origin + Vector3(sin(k * 1.3 + 0.5) * 0.8, 1.2, cos(k * 1.3) * 0.8), "gold", 10000 + i * 100 + 50 + k)
	var aid: int = b["artifact"]
	if aid >= 0 and aid < world.artifacts.size():
		var a = world.artifacts[aid]
		a["hidden"] = false
		a["node"].visible = true
		if a.has("beam") and is_instance_valid(a["beam"]):
			a["beam"].visible = true
		toast("Peti emas pecah! Ambil Topeng Kuno di dalamnya!")

@rpc("any_peer", "call_local", "reliable")
func _take_stud(id):
	if not studs.has(id):
		return
	var s = studs[id]
	if s["taken"]:
		return
	s["taken"] = true
	if is_instance_valid(s["node"]):
		s["node"].queue_free()
	stud_total += s["value"]
	_play("koin")
	if is_instance_valid(s["node"]):
		_spawn_float_text(s["node"].position + Vector3(0, 0.8, 0), "+%d" % s["value"], Color("ffd54f") if s["value"] >= 100 else Color("fff8e1"))

@rpc("any_peer", "call_local", "reliable")
func _hit_enemy(i, dmg, knock_mult: float = 1.0):
	if i < 0 or i >= enemies.size():
		return
	var e = enemies[i]
	if not e["alive"]:
		return
	e["hp"] -= int(dmg)
	var origin: Vector3 = e["node"].position
	e["hit"] = 0.3
	var away = Vector3(0, 0, 1)
	var best = 999.0
	for pi in 2:
		var d = players[pi].position.distance_to(origin)
		if d < best:
			best = d
			var diff = origin - players[pi].position
			diff.y = 0.0
			if diff.length() > 0.01:
				away = diff.normalized()
	var col = Color("eeeeee")
	if e["kind"] == "clown":
		col = Color("7b1fa2")
	elif e["kind"] == "thug":
		col = Color("5c6bc0")
	_play("pukul")
	_shake(0.24 if e["boss"] else 0.14, 0.14)
	if e["hp"] <= 0:
		_shake(0.42 if e["boss"] else 0.2, 0.26)
		e["alive"] = false
		e["node"].visible = false
		e["atk"] = 0.0
		e["hit"] = 0.0
		e["knock"] = Vector3.ZERO
		if not e["boss"]:
			e["respawn"] = 20.0
		_spawn_burst(origin + Vector3(0, 1.0, 0), col, 14 if e["boss"] else 8)
		var drops = 6 if e["boss"] else 3
		for k in drops:
			var kind = "silver"
			if e["boss"] and k == 0:
				kind = "blue"
			elif k % 2 == 0:
				kind = "gold"
			var rad = 1.6 if e["boss"] else 0.9
			_spawn_dynamic_stud(origin + Vector3(sin(k * 2.1 + i) * rad, 1.0, cos(k * 2.1 + i) * rad), kind, 30000 + i * 100 + k)
		if e["boss"]:
			toast("Si Badut kalah! Ambil Berlian di puncak menara!")
	else:
		var power = clampf((4.2 + float(dmg) * 2.6) * float(knock_mult), 4.0, 15.0)
		if e["boss"]:
			power *= 0.4
		e["knock"] = away * power
		# serangan musuh terhenti sejenak karena terhuyung
		e["atk"] = 0.0
		e["atk_cd"] = maxf(float(e["atk_cd"]), 0.35)

@rpc("any_peer", "call_local", "reliable")
func _hurt(i):
	if i < 0 or i >= players.size() or won:
		return
	var p = players[i]
	if p.get_meta("invuln", 0.0) > 0.0:
		return
	var hp = p.get_meta("hp", 3) - 1
	p.set_meta("invuln", 1.2)
	p.set_meta("hurt", 0.34)
	p.set_meta("punch", 0.0)
	p.set_meta("kick", 0.0)
	var away = Vector3(0, 0, 1)
	var best = 999.0
	for e in enemies:
		if e["alive"]:
			var d = e["node"].position.distance_to(p.position)
			if d < best:
				best = d
				away = p.position - e["node"].position
				away.y = 0.0
	if away.length() > 0.01:
		away = away.normalized()
	else:
		away = Vector3(0, 0, 1)
	p.set_meta("knock", away * 10.0)
	p.velocity.y = 6.0
	_play("kena")
	if hp <= 0:
		p.set_meta("hp", 3)
		var sp = world.spawn_pos + Vector3(-1.2 if i == 0 else 1.2, 0.4, 0)
		p.position = sp
		p.velocity = Vector3.ZERO
		p.set_meta("invuln", 2.5)
		p.set_meta("safe", sp)
		p.set_meta("knock", Vector3.ZERO)
		toast("%s kalah! Bangkit lagi di Alun-Alun." % ("Rojali" if i == 0 else "Kelelawar"))
		_spawn_burst(sp + Vector3(0, 1, 0), Color("ff8a80"), 6)
	else:
		p.set_meta("hp", hp)

@rpc("any_peer", "call_local", "reliable")
func _pull_lever():
	if lever_pulled:
		return
	lever_pulled = true
	_play("batu")
	_shake(0.26, 0.35)
	if world.lever_handle:
		var tw = create_tween()
		tw.tween_property(world.lever_handle, "rotation:z", 1.3, 0.35)
	if world.gate:
		var col = world.gate.get_child(0)
		if col is CollisionShape3D:
			col.set_deferred("disabled", true)
		var t = create_tween()
		t.tween_property(world.gate, "position:y", world.gate.position.y + 4.0, 1.2).set_trans(Tween.TRANS_SINE)
	toast("Gerbang kuil terbuka! Masuk dan ambil Idola Emas.")

@rpc("authority", "unreliable_ordered")
func _sync_enemy(i, pos, angle, alive, atk = 0.0, atk_dur = 0.5, atk_kind = "punch", side = 1.0):
	if i < 0 or i >= enemies.size():
		return
	var e = enemies[i]
	if alive and not e["alive"] and not e["boss"]:
		e["hp"] = e["max_hp"]
	e["alive"] = alive
	e["node"].visible = alive
	e["node"].position = pos
	e["angle"] = angle
	e["node"].rotation.y = angle
	e["atk"] = float(atk)
	e["atk_dur"] = float(atk_dur)
	e["atk_kind"] = str(atk_kind)
	e["side"] = float(side)

@rpc("any_peer", "call_local", "reliable")
func _take_artifact(id):
	if id < 0 or id >= world.artifacts.size():
		return
	var a = world.artifacts[id]
	if a["taken"]:
		return
	a["taken"] = true
	a["node"].visible = false
	if a.has("beam") and is_instance_valid(a["beam"]):
		a["beam"].visible = false
	artifacts_got += 1
	_play("artifact")
	_spawn_burst(a["pos"], Color("ffd54f"), 10)
	toast("%s didapat! (%d/3)" % [a["name"], artifacts_got])
	if artifacts_got >= 3:
		toast("Semua artefak terkumpul! Bangun Monumen LEGO di Alun-Alun.")

func _try_build(id: int):
	if id < 0 or id >= world.builds.size():
		return
	var b = world.builds[id]
	if b["done"]:
		return
	if b["kind"] == "monument" and artifacts_got < 3:
		_play("kena")
		toast("Butuh 3 artefak dulu! Baru %d/3." % artifacts_got)
		return
	_do_build.rpc(id)

@rpc("any_peer", "call_local", "reliable")
func _do_build(id):
	if id < 0 or id >= world.builds.size():
		return
	var b = world.builds[id]
	if b["done"]:
		return
	b["done"] = true
	if is_instance_valid(b["node"]):
		b["node"].visible = false
	if b.has("beam") and is_instance_valid(b["beam"]):
		b["beam"].visible = false
	_play("bangun")
	_shake(0.25, 0.24)
	match b["kind"]:
		"bridge":
			_build_bridge()
		"ramp":
			_build_ramp()
		"monument":
			_build_monument()
	for k in 5:
		_spawn_dynamic_stud(b["pos"] + Vector3(sin(k * 1.3) * 1.6, 1.0, cos(k * 1.3) * 1.6), "gold" if k < 2 else "silver", 12000 + id * 100 + k)

# ---------- fisika & gameplay ----------
func _physics_process(delta: float):
	clock += delta
	_animate_world(delta)
	_update_atmosphere()
	if toast_t > 0.0:
		toast_t -= delta
		if toast_t <= 0.0:
			toast_lbl.text = ""
	if not playing:
		if is_instance_valid(cam):
			var orbit_ang = clock * 0.16
			var center = world.spawn_pos + Vector3(0, 1.4, -1.0)
			cam.position = center + Vector3(sin(orbit_ang) * 14.0, 9.8 + sin(clock * 0.35) * 0.6, cos(orbit_ang) * 13.5)
			cam.look_at(center, Vector3.UP)
		return
	if intro_active:
		intro_t += delta
		var shot = int(intro_t / 2.7)
		if shot >= 3:
			_finish_intro()
			return
		var shots = [
			["3 ARTEFAK LEGO HILANG!", "Monumen Alun-Alun menunggu Idola Emas, Berlian Menara, dan Topeng Kuno.", Vector3(0, 1.5, -5), Vector3(0, 11.5, 13.5)],
			["1. RIMBA & KUIL KUNO (BARAT)", "Bangun jembatan, tarik tuas merah, dan masuk ke Kuil Kuno untuk Idola Emas.", Vector3(-28, 1.0, -24), Vector3(-16, 15.0, 6.0)],
			["2. KOTA MALAM & DERMAGA (TIMUR)", "Naiki menara Berlian, kalahkan Si Badut, dan pecahkan peti emas untuk Topeng Kuno.", Vector3(44, 1.8, -10), Vector3(28, 16.0, 14.0)],
		]
		if shot != intro_shot:
			intro_shot = shot
			intro_title.text = shots[shot][0]
			intro_sub.text = shots[shot][1]
			_play("bab")
		var sh_t: Vector3 = shots[shot][2]
		var sh_c: Vector3 = shots[shot][3] + Vector3(sin(intro_t * 0.5) * 2.5, 0, cos(intro_t * 0.4) * 1.6)
		cam.position = cam.position.lerp(sh_c, clampf(delta * 2.8, 0.0, 1.0))
		cam.look_at(sh_t, Vector3.UP)
		return
	if pause_root.visible:
		return
	if look_goal_t > 0.0:
		look_goal_t = maxf(look_goal_t - delta, 0.0)
	if shake_t > 0.0:
		shake_t = maxf(shake_t - delta, 0.0)
		if shake_t <= 0.0:
			shake_amp = 0.0
	cooldown -= delta
	kick_cd -= delta
	act_cd -= delta
	if online:
		_control_actor(me, delta)
		_move_actor(me, delta)
		_sync_player.rpc(me, players[me].position, players[me].rotation.y)
	else:
		for i in 2:
			if i == active:
				_control_actor(i, delta)
			else:
				_follow_ai(i, delta)
			_move_actor(i, delta)
	_sim_enemies(delta)
	_studs_update(delta)
	_artifacts_check()
	_camera_update(delta)
	_animate_actors(delta)
	_update_stage(delta)
	_update_hud()

func _animate_world(delta: float):
	for b in world.beams:
		if is_instance_valid(b) and b.name == "flame":
			b.scale = Vector3.ONE * (1.0 + sin(clock * 13.0 + b.global_position.x) * 0.18)
	for i in world.waves.size():
		var w = world.waves[i]
		if is_instance_valid(w):
			var base: Vector3 = w.get_meta("base", w.position)
			w.position.y = base.y + sin(clock * 1.8 + i * 0.9) * 0.07
			w.position.x = base.x + sin(clock * 0.55 + i * 1.3) * 0.35
	for sp in world.spinners:
		if is_instance_valid(sp):
			sp.rotation.y += delta * float(sp.get_meta("speed", 1.0))
	for a in world.artifacts:
		if a["taken"] or a["hidden"]:
			continue
		var n = a["node"]
		n.rotation.y += delta * 1.8
		n.position.y = a["pos"].y + sin(clock * 2.2 + a["id"]) * 0.15

func _animate_actors(delta: float):
	for i in 2:
		var p = players[i]
		var last = p.get_meta("last", p.position)
		var moved: Vector3 = p.position - last
		p.set_meta("last", p.position)
		var w = clamp(Vector2(moved.x, moved.z).length() / max(delta, 0.001) / 6.0, 0.0, 1.0)
		var local_owner = (not online) or i == me
		var air = (not p.is_on_floor()) if local_owner else (abs(moved.y) > 0.12)
		var punch = max(float(p.get_meta("punch", 0.0)) - delta, 0.0)
		p.set_meta("punch", punch)
		var kick = max(float(p.get_meta("kick", 0.0)) - delta, 0.0)
		p.set_meta("kick", kick)
		var hurt = max(float(p.get_meta("hurt", 0.0)) - delta, 0.0)
		p.set_meta("hurt", hurt)
		var guard = 0.0
		for e in enemies:
			if e["alive"] and e["node"].position.distance_to(p.position) < 9.0:
				guard = 1.0
				break
		Lego.animate(p.get_meta("fig"), delta, {
			"time": clock, "walk": w, "air": air,
			"punch": punch, "punch_dur": Lego.PUNCH_DUR, "side": float(p.get_meta("punch_side", 1.0)),
			"kick": kick, "kick_dur": Lego.KICK_DUR, "kick_side": float(p.get_meta("kick_side", 1.0)),
			"hit": hurt, "hold": 0.0, "guard": guard,
			"vy": p.velocity.y if local_owner else 0.0
		})

func _sim_enemies(delta: float):
	var server = not online or multiplayer.is_server()
	for i in enemies.size():
		var e = enemies[i]
		var node: Node3D = e["node"]
		if server:
			if not e["alive"]:
				if not e["boss"]:
					e["respawn"] = float(e["respawn"]) - delta
					if float(e["respawn"]) <= 0.0:
						e["alive"] = true
						e["hp"] = e["max_hp"]
						e["hit"] = 0.0
						e["atk"] = 0.0
						e["knock"] = Vector3.ZERO
						e["struck"] = false
						e["atk_cd"] = 0.7
						e["angle"] = 0.0
						node.visible = true
						node.position = e["home"]
						node.rotation.y = 0.0
						e["last"] = e["home"]
						if online:
							_sync_enemy.rpc(i, node.position, e["angle"], true, 0.0, 0.5, "punch", e["side"])
				elif online:
					_sync_enemy.rpc(i, node.position, e["angle"], false, 0.0, 0.5, "punch", e["side"])
				continue
			var pos: Vector3 = node.position
			var home: Vector3 = e["home"]
			var kind: String = e["kind"]
			var boss: bool = e["boss"]
			var reach = 2.05 if boss else (1.5 if kind == "mummy" else 1.45)
			var speed = 3.5 if boss else (2.9 if kind == "thug" else 1.9)
			var nearest = -1
			var best = 13.0 if boss else 9.5
			for pi in 2:
				var pp = players[pi].position
				var d = Vector2(pp.x - pos.x, pp.z - pos.z).length()
				if d < best and abs(pp.y - pos.y) < 4.0:
					best = d
					nearest = pi
			# pelambatan knockback
			var kb: Vector3 = e["knock"]
			kb = Vector3(kb.x * pow(0.04, delta), 0.0, kb.z * pow(0.04, delta))
			if kb.length() < 0.12:
				kb = Vector3.ZERO
			e["knock"] = kb
			pos += kb * delta
			e["atk_cd"] = maxf(float(e["atk_cd"]) - delta, 0.0)
			var atk_left = float(e["atk"])
			if atk_left > 0.0:
				var dur = maxf(float(e["atk_dur"]), 0.1)
				var prog = 1.0 - atk_left / dur
				# maju sedikit saat menyerang
				if prog < 0.5:
					var lunge = (2.6 if boss else 2.0) * (1.0 if prog < 0.38 else clampf((0.5 - prog) / 0.12, 0.0, 1.0))
					pos += Vector3(sin(float(e["angle"])), 0.0, cos(float(e["angle"]))) * lunge * delta
				if not bool(e["struck"]) and prog >= 0.42:
					e["struck"] = true
					for pi in 2:
						var pp = players[pi].position
						if Vector2(pp.x - pos.x, pp.z - pos.z).length() < reach + 0.4 and abs(pp.y - pos.y) < 2.6:
							_hurt.rpc(pi)
				atk_left = maxf(atk_left - delta, 0.0)
				e["atk"] = atk_left
				if atk_left <= 0.0:
					e["atk_cd"] = (0.75 if boss else 0.55) + fmod(clock * 0.37 + i * 0.31, 0.35)
			else:
				if nearest >= 0:
					var pp = players[nearest].position
					var dir = Vector3(pp.x - pos.x, 0.0, pp.z - pos.z)
					var d = dir.length()
					if d > 0.02:
						dir = dir / d
						e["angle"] = atan2(dir.x, dir.z)
					if d > reach * 0.95:
						# kejar pemain dengan sedikit gerakan zig-zag
						var side_v = Vector3(dir.z, 0.0, -dir.x)
						var weave = sin(clock * 2.6 + i * 1.9) * (0.3 if boss else (0.4 if kind == "thug" else 0.1)) * float(e["strafe"])
						pos += (dir + side_v * weave).normalized() * speed * delta
					elif float(e["atk_cd"]) <= 0.0:
						# mulai serangan
						var atk_kind := "punch"
						var atk_dur := 0.52
						if boss:
							var use_kick = bool(e["alt"])
							e["alt"] = not use_kick
							atk_kind = "kick" if use_kick else "punch"
							atk_dur = 0.66 if use_kick else 0.58
						elif kind == "mummy":
							atk_dur = 0.74
						e["side"] = -float(e["side"])
						e["atk_kind"] = atk_kind
						e["atk_dur"] = atk_dur
						e["atk"] = atk_dur
						e["struck"] = false
					else:
						# mengitari pemain sambil menunggu giliran menyerang
						var side_v = Vector3(dir.z, 0.0, -dir.x)
						var orbit_sp = 1.6 if boss else (1.3 if kind == "thug" else 0.25)
						var radial = Vector3.ZERO
						if d < reach * 0.55 and d > 0.02:
							radial = -dir * 1.1
						pos += (side_v * orbit_sp * float(e["strafe"]) + radial) * delta
				else:
					# berpatroli santai di sekitar pos jaga
					var wander = home + Vector3(cos(clock * 0.45 + i * 1.7) * float(e["radius"]) * 0.7, 0.0, sin(clock * 0.38 + i * 1.3) * float(e["radius"]) * 0.7)
					var wdir = Vector3(wander.x - pos.x, 0.0, wander.z - pos.z)
					var wd = wdir.length()
					if wd > 0.55:
						wdir = wdir / wd
						e["angle"] = atan2(wdir.x, wdir.z)
						pos += wdir * speed * 0.55 * delta
			# batasi tetap dalam radius jaga
			var off = Vector3(pos.x - home.x, 0.0, pos.z - home.z)
			var max_r = float(e["radius"]) + 0.9
			if off.length() > max_r:
				off = off.normalized() * max_r
				pos = Vector3(home.x + off.x, 0.0, home.z + off.z)
			pos.y = 0.0
			node.position = pos
			node.rotation.y = e["angle"]
			if online:
				_sync_enemy.rpc(i, node.position, e["angle"], true, e["atk"], e["atk_dur"], e["atk_kind"], e["side"])
		if e["alive"]:
			# animasi untuk server & klien
			var lastp: Vector3 = e["last"]
			var mv: Vector3 = node.position - lastp
			e["last"] = node.position
			var w = clamp(Vector2(mv.x, mv.z).length() / max(delta, 0.001) / 2.3, 0.0, 1.0)
			var hit = max(float(e["hit"]) - delta, 0.0)
			e["hit"] = hit
			var ag = 0.0
			for pi in 2:
				if players[pi].position.distance_to(node.position) < 10.0:
					ag = 1.0
					break
			var punch_st := 0.0
			var kick_st := 0.0
			var pdur := 0.25
			var kdur := 0.42
			if float(e["atk"]) > 0.0:
				if str(e["atk_kind"]) == "kick":
					kick_st = float(e["atk"])
					kdur = maxf(float(e["atk_dur"]), 0.05)
				else:
					punch_st = float(e["atk"])
					pdur = maxf(float(e["atk_dur"]), 0.05)
			Lego.animate(e["fig"], delta, {
				"time": clock + i * 0.7, "walk": w, "air": false,
				"punch": punch_st, "punch_dur": pdur, "side": float(e["side"]),
				"kick": kick_st, "kick_dur": kdur, "kick_side": float(e["side"]),
				"hit": hit, "hold": 0.0, "vy": 0.0, "guard": ag
			})

func _studs_update(delta: float):
	var p = players[_cur()].position + Vector3(0, 0.8, 0)
	for id in studs.keys():
		var s = studs[id]
		if s["taken"]:
			continue
		var node: Node3D = s["node"]
		if not is_instance_valid(node):
			continue
		node.rotation.y += delta * 3.5
		var home: Vector3 = s["home"]
		if not s.get("pulled", false) and node.position.distance_to(p) < 4.2:
			s["pulled"] = true
		if s.get("pulled", false):
			node.position = node.position.lerp(p, clamp(delta * 7.0, 0.0, 1.0))
		else:
			node.position.y = home.y + sin(clock * 3.0 + id * 0.7) * 0.1
		if node.position.distance_to(p) < 1.15:
			_take_stud.rpc(id)

func _artifacts_check():
	var p = players[_cur()].position
	for a in world.artifacts:
		if a["taken"] or a["hidden"]:
			continue
		var ap: Vector3 = a["pos"]
		if Vector2(ap.x - p.x, ap.z - p.z).length() < 2.7 and abs(ap.y - p.y) < 3.2:
			_take_artifact.rpc(a["id"])

func _camera_update(delta: float):
	var p = players[_cur()]
	var raw_target = p.position + Vector3(0, 1.4, 0)
	if look_goal_t > 0.0 and stage_has_target:
		raw_target = stage_target + Vector3(0, 1.4, 0)
	# Haluskan fokus kamera & look-ahead agar tidak goyang saat ganti arah
	var raw_look := Vector3.ZERO
	if look_goal_t <= 0.0:
		var flat_v = Vector3(p.velocity.x, 0.0, p.velocity.z)
		if flat_v.length() > 1.2:
			raw_look = flat_v.normalized() * minf(flat_v.length() * 0.16, 1.1)
	cam_look = cam_look.lerp(raw_look, clampf(delta * 3.8, 0.0, 1.0))
	if cam_focus == Vector3.ZERO:
		cam_focus = raw_target
		cam_base_pos = raw_target + Vector3(0, 10.6, 12.2)
	cam_focus = cam_focus.lerp(raw_target, clampf(delta * (3.2 if look_goal_t > 0.0 else 6.5), 0.0, 1.0))
	# Sudut klasik petualangan LEGO PS2 yang lega & stabil
	var ideal_pos = cam_focus + Vector3(0.0, 10.6, 12.2) + cam_look
	var desired = _camera_clear(cam_focus, ideal_pos)
	cam_base_pos = cam_base_pos.lerp(desired, clampf(delta * 5.0, 0.0, 1.0))
	var final_pos = cam_base_pos
	if shake_t > 0.0:
		final_pos += Vector3(sin(clock * 60.0), cos(clock * 48.0), 0.0) * shake_amp * (shake_t / 0.2)
	cam.position = final_pos
	cam.look_at(cam_focus + cam_look * 0.35, Vector3.UP)

func _camera_clear(target: Vector3, desired: Vector3) -> Vector3:
	var space = get_world_3d().direct_space_state
	var dir = desired - target
	var query = PhysicsRayQueryParameters3D.create(target, desired)
	query.exclude = [players[0].get_rid(), players[1].get_rid()]
	var hit = space.intersect_ray(query)
	if hit.is_empty():
		return desired
	var d_hit = target.distance_to(hit["position"])
	# Abaikan objek tipis jauh di belakang; hanya tarik kamera jika benar-benar tertutup dekat
	if d_hit > dir.length() * 0.85:
		return desired
	var pulled: Vector3 = hit["position"] - dir.normalized() * 0.6
	if target.distance_to(pulled) >= 7.2:
		return pulled
	# Kalau terhalang gedung besar, geser sedikit lebih tinggi dengan sudut nyaman (bukan menukik tegak)
	return target + Vector3(0.0, 13.8, 9.2)

## Suasana berubah mulus: rimba siang yang segar -> alun-alun -> kota malam ala Batman.
func _update_atmosphere():
	var pos: Vector3 = players[_cur()].position
	var city = smoothstep(8.0, 26.0, pos.x)
	var wild = smoothstep(-9.0, -30.0, pos.x) * (1.0 - city)

	var top_c := Color("2b63c4").lerp(Color("030618"), city).lerp(Color("16697a"), wild * 0.78)
	var hor_c := Color("bfe3ff").lerp(Color("4c2e78"), city).lerp(Color("ffe6b0"), wild * 0.68)
	var gnd_c := Color("6e8db3").lerp(Color("070b22"), city).lerp(Color("3b6a48"), wild * 0.72)
	var sun_c := Color("fff2cf").lerp(Color("a9bcff"), city).lerp(Color("ffd98a"), wild * 0.85)
	var cloud_c := Color("ffffff").lerp(Color("5b4a90"), city).lerp(Color("fff2d4"), wild * 0.65)
	var cloud_s := Color("9fb6d6").lerp(Color("1a153a"), city).lerp(Color("6ea388"), wild * 0.52)
	world.sky_mat.set_shader_parameter("top_color", top_c)
	world.sky_mat.set_shader_parameter("horizon_color", hor_c)
	world.sky_mat.set_shader_parameter("ground_color", gnd_c)
	world.sky_mat.set_shader_parameter("sun_tint", sun_c)
	world.sky_mat.set_shader_parameter("cloud_color", cloud_c)
	world.sky_mat.set_shader_parameter("cloud_shadow_color", cloud_s)
	world.sky_mat.set_shader_parameter("stars", city * 0.95)
	world.sky_mat.set_shader_parameter("cloud_cover", lerpf(0.44, 0.58, city))
	world.sun.light_color = sun_c
	world.sun.light_energy = lerpf(1.75, 0.65, city) + wild * 0.28
	world.sun.rotation_degrees = Vector3(lerpf(-46.0, -34.0, city) + wild * 8.0, lerpf(-38.0, 24.0, city) - wild * 10.0, 0.0)
	world.fill_light.light_color = Color("8fb8ff").lerp(Color("7a86ff"), city).lerp(Color("90e0a8"), wild * 0.6)
	world.fill_light.light_energy = lerpf(0.46, 0.72, city)
	world.env_res.ambient_light_color = Color("bcd8ff").lerp(Color("7886e6"), city).lerp(Color("ffe8b8"), wild * 0.35)
	world.env_res.ambient_light_energy = lerpf(0.58, 0.74, city)
	world.env_res.fog_light_color = Color("b9d8f2").lerp(Color("11183c"), city).lerp(Color("b6e2c2"), wild * 0.55)
	world.env_res.fog_density = lerpf(0.0014, 0.0034, city) + wild * 0.0016
	world.env_res.glow_intensity = lerpf(0.55, 0.95, city)
	world.env_res.tonemap_exposure = lerpf(1.04, 1.18, city)
	world.env_res.adjustment_contrast = lerpf(1.1, 1.16, city)
	world.env_res.adjustment_saturation = lerpf(1.12, 1.22, city) + wild * 0.08

func _art_taken(i: int) -> bool:
	return i >= 0 and i < world.artifacts.size() and bool(world.artifacts[i]["taken"])

func _build_done(kind: String) -> bool:
	for b in world.builds:
		if b["kind"] == kind:
			return bool(b["done"])
	return false

func _boss_alive() -> bool:
	for e in enemies:
		if e["boss"] and e["alive"]:
			return true
	return false

## Daftar bab / stage petualangan yang mengikuti progres pemain.
func _get_stage() -> Dictionary:
	if won:
		return {"key": "free", "num": "SELESAI", "title": "BEBAS JELAJAH", "sub": "Semua bab selesai - dunia LEGO terbuka untukmu",
			"goal": "Jelajahi bebas & kumpulkan semua stud!", "target": Vector3.ZERO, "has": false}
	if artifacts_got >= 3:
		return {"key": "monument", "num": "BAB 7/7", "title": "MONUMEN LEGO", "sub": "Alun-Alun LEGO",
			"goal": "Kembali ke Alun-Alun & bangun Monumen (R1)", "target": Vector3(0, 0, -5), "has": true}
	if not _art_taken(0):
		if not _build_done("bridge"):
			return {"key": "bridge", "num": "BAB 1/7", "title": "JEMBATAN RIMBA", "sub": "Rimba Tropis di barat Alun-Alun",
				"goal": "Bangun jembatan LEGO di tepi sungai (R1)", "target": Vector3(-18, 0, 4.6), "has": true}
		if not lever_pulled:
			return {"key": "lever", "num": "BAB 2/7", "title": "TUAS KUIL", "sub": "Rimba Selatan",
				"goal": "Seberangi jembatan & tarik tuas merah (R1)", "target": world.lever_pos, "has": true}
		return {"key": "idol", "num": "BAB 3/7", "title": "IDOLA EMAS", "sub": "Kuil Kuno di ujung rimba",
			"goal": "Masuk ke kuil & ambil Idola Emas", "target": Vector3(-38, 2.15, -52), "has": true}
	if not _art_taken(1):
		if not _build_done("ramp"):
			return {"key": "ramp", "num": "BAB 4/7", "title": "TANGGA MENARA", "sub": "Kota Malam (Timur)",
				"goal": "Bangun tangga LEGO di timur kota (R1)", "target": Vector3(54, 0, -19.5), "has": true}
		return {"key": "diamond", "num": "BAB 4/7", "title": "BERLIAN MENARA", "sub": "Puncak Menara Kota Malam",
			"goal": "Naiki tangga & ambil Berlian", "target": Vector3(54, 5.95, -36), "has": true}
	if not _art_taken(2):
		if _boss_alive():
			return {"key": "boss", "num": "BAB 5/7", "title": "BOS: SI BADUT", "sub": "Persimpangan Kota Malam",
				"goal": "Kalahkan Si Badut!", "target": world.boss_spawn, "has": true}
		return {"key": "mask", "num": "BAB 6/7", "title": "TOPENG KUNO", "sub": "Gudang Dermaga",
			"goal": "Pecahkan peti emas (□) & ambil Topeng", "target": Vector3(53, 0, 20), "has": true}
	return {"key": "monument", "num": "BAB 7/7", "title": "MONUMEN LEGO", "sub": "Alun-Alun LEGO",
		"goal": "Kembali ke Alun-Alun & bangun Monumen (R1)", "target": Vector3(0, 0, -5), "has": true}

func _update_stage(delta: float):
	var st = _get_stage()
	if st["key"] != stage_key:
		stage_key = st["key"]
		stage_title = st["title"]
		stage_goal = st["goal"]
		stage_target = st["target"]
		stage_has_target = st["has"]
		mission_chap_lbl.text = "%s • %s" % [st["num"], st["title"]]
		mission_goal_lbl.text = st["goal"]
		stage_banner.text = "%s - %s" % [st["num"], st["title"]]
		stage_sub.text = st["sub"]
		banner_t = 3.2
		if guide_beam and is_instance_valid(guide_beam):
			guide_beam.visible = stage_has_target and playing
			if stage_has_target:
				guide_beam.position = stage_target + Vector3(0, 3.3, 0)
		if is_instance_valid(goal_ring):
			goal_ring.visible = stage_has_target and playing
			if stage_has_target:
				goal_ring.position = Vector3(stage_target.x, stage_target.y + 0.08, stage_target.z)
		_rebuild_guide_trail(stage_target)
		if playing and not intro_active:
			_play("bab")
	if banner_t > 0.0:
		banner_t = max(banner_t - delta, 0.0)
		var shown = clampf(banner_t / 0.7, 0.0, 1.0) if banner_t < 0.7 else 1.0
		stage_banner.modulate.a = shown
		stage_sub.modulate.a = shown
		stage_banner.position.y = 180.0 - (1.0 - shown) * 14.0
		stage_sub.position.y = 248.0 - (1.0 - shown) * 14.0
	else:
		stage_banner.modulate.a = 0.0
		stage_sub.modulate.a = 0.0
	# Sembunyikan label ASCII lama; gunakan Panah 3D emas + jarak di Mission Card
	waypoint_lbl.visible = false
	if playing and stage_has_target and stage_key != "free":
		var p: Vector3 = players[_cur()].position
		var dx = stage_target.x - p.x
		var dz = stage_target.z - p.z
		var dist = Vector2(dx, dz).length()
		mission_dist_lbl.text = "%dm" % int(dist) if dist >= 2.5 else "DI SINI!"
		if is_instance_valid(guide_arrow):
			guide_arrow.visible = dist > 2.4
			var bob = sin(clock * 4.5) * 0.14
			guide_arrow.position = p + Vector3(0, 2.7 + bob, 0)
			guide_arrow.rotation.y = atan2(dx, dz)
	else:
		mission_dist_lbl.text = ""
		if is_instance_valid(guide_arrow):
			guide_arrow.visible = false
	# Denyut beacon, cincin tujuan, & jejak chevron emas
	if guide_beam and is_instance_valid(guide_beam) and guide_beam.visible:
		var s = 1.0 + sin(clock * 3.0) * 0.12
		guide_beam.scale = Vector3(s, 1.0, s)
	if is_instance_valid(goal_ring) and goal_ring.visible:
		var rs = 1.0 + sin(clock * 4.0) * 0.16
		goal_ring.scale = Vector3(rs, 1.0, rs)
	for ti in trail_nodes.size():
		var tn = trail_nodes[ti]
		if is_instance_valid(tn):
			var wave = 0.25 + sin(clock * 5.0 - ti * 0.55) * 0.08
			tn.position.y = wave

func _ensure_hud_styles():
	if _st_hero_exp != null:
		return
	_st_hero_exp = _make_box(Color("f9a825"), Color("fff59d"), 12, 2)
	_st_hero_bat = _make_box(Color("1e3a5f"), Color("64b5f6"), 12, 2)
	_st_heart_on = _make_box(Color("ef5350"), Color("ffcdd2"), 6, 2)
	_st_heart_off = _make_box(Color(0.22, 0.22, 0.28, 0.7), Color(0.4, 0.4, 0.45, 0.5), 6, 2)
	_st_art_on = _make_box(Color("ffca28"), Color("fff8e1"), 6, 1)
	_st_art_off = _make_box(Color(0.12, 0.16, 0.24, 0.8), Color(0.45, 0.55, 0.65, 0.6), 6, 1)

func _update_hud():
	_ensure_hud_styles()
	var p = players[_cur()]
	var hp = int(p.get_meta("hp", 3))
	var pos: Vector3 = p.position
	# Badge karakter aktif (hanya diperbarui saat berubah -> nol alokasi per frame)
	if _cur() != _last_hud_hero:
		_last_hud_hero = _cur()
		var is_explorer = (_last_hud_hero == 0)
		hud_hero_lbl.text = "ROJALI" if is_explorer else "KELELAWAR"
		hud_hero_lbl.add_theme_color_override("font_color", Color("1c1500") if is_explorer else Color("e3f2fd"))
		hud_hero_badge.add_theme_stylebox_override("panel", _st_hero_exp if is_explorer else _st_hero_bat)
	# 3 Hati merah ala LEGO PS2 (hanya saat berubah)
	if hp != _last_hud_hp:
		_last_hud_hp = hp
		for hi in hud_hearts.size():
			hud_hearts[hi].add_theme_stylebox_override("panel", _st_heart_on if hi < hp else _st_heart_off)
	if stud_total != _last_hud_studs:
		_last_hud_studs = stud_total
		hud_stud_lbl.text = "%06d" % stud_total
	info.text = world.zone_name(pos)
	# 3 Slot Artefak (hanya saat berubah)
	if artifacts_got != _last_hud_arts:
		_last_hud_arts = artifacts_got
		for ai in 3:
			var got = _art_taken(ai)
			var slot_d = hud_art_slots[ai]
			slot_d["panel"].add_theme_stylebox_override("panel", _st_art_on if got else _st_art_off)
			slot_d["lbl"].add_theme_color_override("font_color", Color("1c1500") if got else Color("90a4ae"))
	# Prompt kontekstual tombol
	var hint = ""
	if not lever_pulled and Vector2(pos.x - world.lever_pos.x, pos.z - world.lever_pos.z).length() < 3.0:
		hint = "[R1] TARIK TUAS KUIL"
	for b in world.builds:
		if not b["done"] and Vector2(pos.x - b["pos"].x, pos.z - b["pos"].z).length() < 3.4:
			if b["kind"] == "monument":
				hint = "[R1] BANGUN MONUMEN LEGO!" if artifacts_got >= 3 else "BUTUH 3/3 ARTEFAK (%d/3)" % artifacts_got
			elif b["kind"] == "bridge":
				hint = "[R1] BANGUN JEMBATAN LEGO"
			elif b["kind"] == "ramp":
				hint = "[R1] BANGUN TANGGA MENARA"
	if hint == "" and not _art_taken(2) and Vector2(pos.x - 53.0, pos.z - 20.0).length() < 3.8:
		hint = "[□] HANCURKAN PETI EMAS"
	hint_lbl.text = hint
	hint_panel.visible = hint != ""
	# Boss health bar ala PS2 di bawah tengah
	var show_boss = false
	for e in enemies:
		if e["boss"] and e["alive"] and e["node"].position.distance_to(pos) < 18.0:
			boss_bar.max_value = int(e["max_hp"])
			boss_bar.value = int(e["hp"])
			boss_name_lbl.text = "SI BADUT  •  HP %d/%d" % [int(e["hp"]), int(e["max_hp"])]
			show_boss = true
			break
	boss_panel.visible = show_boss
	boss_lbl.visible = false

# ---------- efek & bangunan LEGO ----------
func _spawn_burst(origin: Vector3, color: Color, count: int):
	for k in count:
		var bit = Lego.brick(self, origin, Vector3(0.28, 0.28, 0.28), color.lightened((k % 3) * 0.12), false)
		bit.rotation = Vector3(k * 0.7, k * 1.1, k * 0.5)
		var ang = k * 0.9
		var away = Vector3(cos(ang), 0.0, sin(ang)) * (1.0 + (k % 3) * 0.45)
		var t = create_tween()
		t.tween_property(bit, "position", origin + away * 0.6 + Vector3(0, 1.5, 0), 0.18)
		t.tween_property(bit, "position", origin + away * 1.6 + Vector3(0, 0.1, 0), 0.3)
		t.tween_property(bit, "scale", Vector3.ZERO, 0.3)
		t.tween_callback(bit.queue_free)

func _spawn_dynamic_stud(pos: Vector3, kind: String, id: int):
	if studs.has(id):
		return
	var color = Color("f5f5f5")
	var val = 10
	if kind == "gold":
		color = Color("ffc107")
		val = 100
	elif kind == "blue":
		color = Color("29b6f6")
		val = 1000
	var node = Lego.stud_object(color, true)
	node.position = pos
	add_child(node)
	studs[id] = {"node": node, "value": val, "taken": false, "home": pos}

func _build_bridge():
	var planks = StaticBody3D.new()
	planks.position = Vector3(-18, -0.15, 0)
	add_child(planks)
	var col = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = Vector3(4.6, 0.3, 7.2)
	col.shape = sh
	planks.add_child(col)
	Lego.brick(planks, Vector3(0, 0, 0), Vector3(4.6, 0.3, 7.2), Color("8d6e63"), true)
	for i in 6:
		Lego.brick(planks, Vector3(0, 0.18, -3.0 + i * 1.2), Vector3(4.8, 0.08, 0.14), Color("5d4037"), false)
	for sx in [-2.35, 2.35]:
		for pz in [-3.3, 0.0, 3.3]:
			Lego.brick(planks, Vector3(sx, 0.55, pz), Vector3(0.22, 1.1, 0.22), Color("5d4037"), false)
		Lego.brick(planks, Vector3(sx, 1.1, 0), Vector3(0.18, 0.18, 6.8), Color("6d4c41"), false)
	toast("Jembatan LEGO selesai! Seberangi sungai menuju kuil.")

func _build_ramp():
	var angle = atan2(5.0, 11.0)
	var ramp = StaticBody3D.new()
	ramp.position = Vector3(54, 2.32, -27.5)
	ramp.rotation.x = angle
	add_child(ramp)
	var col = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = Vector3(4.0, 0.36, 12.0)
	col.shape = sh
	ramp.add_child(col)
	Lego.brick(ramp, Vector3(0, 0, 0), Vector3(4.0, 0.36, 12.0), Color("546e7a"), true)
	for i in 8:
		Lego.brick(ramp, Vector3(0, 0.2, -5.2 + i * 1.45), Vector3(4.2, 0.12, 0.5), Color("78909c"), false)
	for px in [51.3, 56.7]:
		for pz in [-37.1, -33.9]:
			Lego.solid(self, Vector3(px, 2.25, pz), Vector3(0.45, 4.5, 0.45), Color("546e7a"))
	var platform = Lego.solid(self, Vector3(54, 4.75, -35.5), Vector3(6.0, 0.5, 5.0), Color("37474f"), true)
	for sx in [-3.05, 3.05]:
		Lego.solid(self, Vector3(54 + sx, 5.35, -35.5), Vector3(0.3, 1.2, 5.0), Color("90a4ae"), false)
	for i in 3:
		Lego.brick(self, Vector3(54, 5.15, -34.0 - i * 1.6), Vector3(6.0, 0.1, 0.25), Color("ffd54f"), false)
	toast("Tangga LEGO ke menara selesai! Ambil Berlian di puncak.")

func _build_monument():
	Lego.solid(self, Vector3(0, 0.35, -5), Vector3(4.2, 0.7, 4.2), Color("9e9d89"), true)
	Lego.solid(self, Vector3(0, 1.0, -5), Vector3(3.2, 0.6, 3.2), Color("b0bec5"), true)
	Lego.solid(self, Vector3(0, 2.6, -5), Vector3(1.4, 2.6, 1.4), Color("78909c"), false)
	for k in 3:
		Lego.brick(self, Vector3(0, 1.55 + k * 0.8, -5), Vector3(1.8 - k * 0.18, 0.16, 1.8 - k * 0.18), Color("ffc107"), false, true)
	Lego.brick(self, Vector3(0, 3.9, -5), Vector3(2.2, 0.3, 2.2), Color("ffd54f"), true, true)
	var fig = Lego.minifig(self, "explorer")
	fig["root"].position = Vector3(0, 4.05, -5)
	fig["root"].scale = Vector3(1.25, 1.25, 1.25)
	_spawn_burst(Vector3(0, 5, -5), Color("ffd54f"), 16)
	toast("MENANG! Monumen LEGO berdiri megah di Alun-Alun!")
	_finish_game()

func _finish_game():
	if won:
		return
	won = true
	music.stop()
	_play("menang")
	win_lbl.text = "MENANG!\nSTUD: %06d\nPetualangan LEGO PostMan selesai. Jelajahi dunia bebas!" % stud_total
	win_lbl.visible = true
	# Cerita berlanjut sendiri ke makam
	get_tree().create_timer(7.0).timeout.connect(func():
		if not online or multiplayer.is_server():
			_go_tomb.rpc())
