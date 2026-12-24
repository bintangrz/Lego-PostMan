extends Node3D
## LEGO PostMan — petualangan open world ala LEGO Indiana Jones & LEGO Batman.
## Dua karakter LEGO: Rojali (petualang, cambuk) & Kelelawar (pahlawan kota, batarang).
## Kumpulkan 3 artefak di Rimba-Kuil & Kota Malam, lalu bangun Monumen LEGO di Alun-Alun.

const Lego = preload("res://lego.gd")
const WorldScript = preload("res://world.gd")
const AudioLib = preload("res://audio.gd")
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
	_setup_audio()
	_setup_studs()
	for i in 2:
		players.append(_make_actor(i))
	_spawn_enemies()
	_setup_camera()
	_setup_ui()
	multiplayer.peer_connected.connect(func(_id):
		if multiplayer.is_server():
			_start(0))
	multiplayer.connected_to_server.connect(func(): _start(1))
	multiplayer.connection_failed.connect(_quit_game)
	multiplayer.server_disconnected.connect(_quit_game)
	multiplayer.peer_disconnected.connect(func(_id): _quit_game())

func _quit_game():
	multiplayer.multiplayer_peer = null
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

	# --- HUD Gameplay (atas kiri) ---
	hud_panel = PanelContainer.new()
	hud_panel.position = Vector2(16, 12)
	hud_panel.custom_minimum_size = Vector2(560, 0)
	var hs = _make_box(Color(0.05, 0.08, 0.16, 0.68), Color(1.0, 0.84, 0.31, 0.45), 14, 2, 8)
	hs.content_margin_left = 16
	hs.content_margin_right = 18
	hs.content_margin_top = 10
	hs.content_margin_bottom = 10
	hud_panel.add_theme_stylebox_override("panel", hs)
	hud_panel.visible = false
	hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl_root.add_child(hud_panel)

	info = Label.new()
	info.custom_minimum_size = Vector2(540, 0)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 19)
	info.add_theme_constant_override("outline_size", 4)
	info.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	info.add_theme_color_override("font_color", Color("f5f7ff"))
	info.visible = false
	hud_panel.add_child(info)

	hint_lbl = _label("", Vector2(0, 126), Vector2(1280, 34), 22, Color("fff59d"), HORIZONTAL_ALIGNMENT_CENTER)
	hint_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hint_lbl.offset_top = 122
	hint_lbl.offset_bottom = 156
	toast_lbl = _label("", Vector2(0, 600), Vector2(1280, 42), 24, Color("fff176"), HORIZONTAL_ALIGNMENT_CENTER)
	toast_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	toast_lbl.offset_top = -120
	toast_lbl.offset_bottom = -78
	boss_lbl = _label("", Vector2(0, 360), Vector2(1280, 36), 24, Color("ff8a80"), HORIZONTAL_ALIGNMENT_CENTER)
	boss_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	boss_lbl.offset_top = 200
	boss_lbl.offset_bottom = 236
	boss_lbl.visible = false
	waypoint_lbl = _label("", Vector2(0, 160), Vector2(1280, 32), 22, Color("80deea"), HORIZONTAL_ALIGNMENT_CENTER)
	waypoint_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	waypoint_lbl.offset_top = 158
	waypoint_lbl.offset_bottom = 190
	waypoint_lbl.visible = false
	stage_banner = _label("", Vector2(0, 228), Vector2(1280, 70), 46, Color("ffd54f"), HORIZONTAL_ALIGNMENT_CENTER)
	stage_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	stage_banner.offset_left = -540
	stage_banner.offset_right = 540
	stage_banner.offset_top = 228
	stage_banner.offset_bottom = 298
	stage_banner.add_theme_constant_override("outline_size", 12)
	stage_banner.modulate.a = 0.0
	stage_sub = _label("", Vector2(0, 296), Vector2(1280, 40), 24, Color("e3f2fd"), HORIZONTAL_ALIGNMENT_CENTER)
	stage_sub.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	stage_sub.offset_left = -540
	stage_sub.offset_right = 540
	stage_sub.offset_top = 296
	stage_sub.offset_bottom = 336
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
	info.visible = true
	toast_lbl.offset_top = -120
	toast_lbl.offset_bottom = -78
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
	if e["hp"] <= 0:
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
	var target = p.position + Vector3(0, 1.5, 0)
	var look = Vector3.ZERO
	if p.velocity.length() > 1.0:
		look = Vector3(p.velocity.x, 0.0, p.velocity.z) * 0.2
	var desired = _camera_clear(target, target + Vector3(0, 12.5, 10.5) + look)
	cam.position = cam.position.lerp(desired, clamp(delta * 7.0, 0.0, 1.0))
	cam.look_at(target + look * 0.5, Vector3.UP)

func _camera_clear(target: Vector3, desired: Vector3) -> Vector3:
	var space = get_world_3d().direct_space_state
	var dir = desired - target
	var query = PhysicsRayQueryParameters3D.create(target, desired)
	query.exclude = [players[0].get_rid(), players[1].get_rid()]
	var hit = space.intersect_ray(query)
	if hit.is_empty():
		return desired
	var pulled: Vector3 = hit["position"] - dir.normalized() * 0.5
	if pulled.distance_to(target) > 6.0:
		return pulled
	# Kamera terhalang bangunan: coba angkat tegak lurus di atas pemain dulu
	var high = target + Vector3(0.0, 15.5, -4.0)
	var q2 = PhysicsRayQueryParameters3D.create(target, high)
	q2.exclude = query.exclude
	var hit2 = space.intersect_ray(q2)
	if hit2.is_empty():
		return high
	var pulled2: Vector3 = hit2["position"] - (high - target).normalized() * 0.45
	if pulled2.distance_to(target) > pulled.distance_to(target):
		return pulled2
	return pulled

## Suasana berubah mulus: rimba siang yang segar -> alun-alun -> kota malam ala Batman.
func _update_atmosphere():
	var pos: Vector3 = players[_cur()].position
	var city = smoothstep(8.0, 26.0, pos.x)
	var wild = smoothstep(-9.0, -30.0, pos.x) * (1.0 - city)

	var top_c := Color("2b63c4").lerp(Color("040820"), city).lerp(Color("0e5a7a"), wild * 0.8)
	var hor_c := Color("bfe3ff").lerp(Color("4a3278"), city).lerp(Color("b9efd6"), wild * 0.7)
	var gnd_c := Color("6e8db3").lerp(Color("090d28"), city).lerp(Color("2f6b62"), wild * 0.7)
	var sun_c := Color("fff2cf").lerp(Color("a9bcff"), city).lerp(Color("f2ffd8"), wild * 0.6)
	var cloud_c := Color("ffffff").lerp(Color("5b4a90"), city).lerp(Color("f4fff8"), wild * 0.5)
	var cloud_s := Color("9fb6d6").lerp(Color("1d1a3e"), city).lerp(Color("7fb7b0"), wild * 0.5)
	world.sky_mat.set_shader_parameter("top_color", top_c)
	world.sky_mat.set_shader_parameter("horizon_color", hor_c)
	world.sky_mat.set_shader_parameter("ground_color", gnd_c)
	world.sky_mat.set_shader_parameter("sun_tint", sun_c)
	world.sky_mat.set_shader_parameter("cloud_color", cloud_c)
	world.sky_mat.set_shader_parameter("cloud_shadow_color", cloud_s)
	world.sky_mat.set_shader_parameter("stars", city * 0.9)
	world.sky_mat.set_shader_parameter("cloud_cover", lerpf(0.46, 0.6, city))
	world.sun.light_color = sun_c
	world.sun.light_energy = lerpf(1.62, 0.62, city) + wild * 0.1
	world.sun.rotation_degrees = Vector3(lerpf(-48.0, -34.0, city), lerpf(-38.0, 24.0, city), 0.0)
	world.fill_light.light_color = Color("8fb8ff").lerp(Color("7a86ff"), city).lerp(Color("7fd6a8"), wild * 0.6)
	world.fill_light.light_energy = lerpf(0.42, 0.7, city)
	world.env_res.ambient_light_color = Color("bcd8ff").lerp(Color("7d8be0"), city).lerp(Color("a8e6c8"), wild * 0.5)
	world.env_res.ambient_light_energy = lerpf(0.55, 0.72, city)
	world.env_res.fog_light_color = Color("b9d8f2").lerp(Color("131a40"), city).lerp(Color("8fd0b8"), wild * 0.4)
	world.env_res.fog_density = lerpf(0.0013, 0.0032, city) + wild * 0.0014
	world.env_res.glow_intensity = lerpf(0.5, 0.9, city)
	world.env_res.tonemap_exposure = lerpf(1.0, 1.16, city)
	world.env_res.adjustment_saturation = lerpf(1.08, 1.18, city)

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
		return {"key": "free", "title": "BEBAS JELAJAH", "sub": "Semua bab selesai - dunia LEGO terbuka untukmu",
			"goal": "Tujuan: Jelajahi bebas, kumpulkan stud, atau ulangi aksi seru!", "target": Vector3.ZERO, "has": false}
	if artifacts_got >= 3:
		return {"key": "monument", "title": "BAB 7 - MONUMEN LEGO", "sub": "Alun-Alun LEGO",
			"goal": "Tujuan: Kembali ke Alun-Alun dan bangun Monumen LEGO (AKSI).", "target": Vector3(0, 0, -5), "has": true}
	if not _art_taken(0):
		if not _build_done("bridge"):
			return {"key": "bridge", "title": "BAB 1 - JEMBATAN RIMBA", "sub": "Rimba Tropis di barat Alun-Alun",
				"goal": "Tujuan: Bangun jembatan LEGO (AKSI) untuk menyeberangi sungai rimba.", "target": Vector3(-18, 0, 4.6), "has": true}
		if not lever_pulled:
			return {"key": "lever", "title": "BAB 2 - TUAS KUIL", "sub": "Rimba Selatan",
				"goal": "Tujuan: Seberangi jembatan dan tarik tuas merah pembuka gerbang kuil.", "target": world.lever_pos, "has": true}
		return {"key": "idol", "title": "BAB 3 - IDOLA EMAS", "sub": "Kuil Kuno di ujung rimba",
			"goal": "Tujuan: Masuk ke Kuil Kuno dan ambil Idola Emas dari altar.", "target": Vector3(-38, 2.15, -52), "has": true}
	if not _art_taken(1):
		var h1 := "Tujuan: Ke Kota Malam, bangun tangga LEGO (AKSI) di timur kota, lalu naik ke puncak menara untuk Berlian."
		if _build_done("ramp"):
			h1 = "Tujuan: Naik tangga LEGO ke puncak menara dan ambil Berlian."
		return {"key": "diamond", "title": "BAB 4 - BERLIAN MENARA", "sub": "Kota Malam", "goal": h1, "target": Vector3(54, 5.95, -36), "has": true}
	if not _art_taken(2):
		if _boss_alive():
			return {"key": "boss", "title": "BAB 5 - SI BADUT", "sub": "Kota Malam",
				"goal": "Tujuan: Kalahkan Si Badut di persimpangan kota, lalu menuju dermaga.", "target": world.boss_spawn, "has": true}
		return {"key": "mask", "title": "BAB 6 - TOPENG KUNO", "sub": "Dermaga & Gudang",
			"goal": "Tujuan: Hancurkan peti emas raksasa di dermaga dan ambil Topeng Kuno.", "target": Vector3(53, 0, 20), "has": true}
	return {"key": "monument", "title": "BAB 7 - MONUMEN LEGO", "sub": "Alun-Alun LEGO",
		"goal": "Tujuan: Kembali ke Alun-Alun dan bangun Monumen LEGO (AKSI).", "target": Vector3(0, 0, -5), "has": true}

func _update_stage(delta: float):
	var st = _get_stage()
	if st["key"] != stage_key:
		stage_key = st["key"]
		stage_title = st["title"]
		stage_goal = st["goal"]
		stage_target = st["target"]
		stage_has_target = st["has"]
		stage_banner.text = st["title"]
		stage_sub.text = st["sub"]
		banner_t = 3.6 if playing and stage_key != "bridge" else 3.6
		if guide_beam and is_instance_valid(guide_beam):
			guide_beam.visible = stage_has_target and playing
			if stage_has_target:
				guide_beam.position = stage_target + Vector3(0, 3.3, 0)
		if playing:
			_play("bab")
	if banner_t > 0.0:
		banner_t = max(banner_t - delta, 0.0)
		var shown = clampf(banner_t / 0.7, 0.0, 1.0) if banner_t < 0.7 else 1.0
		stage_banner.modulate.a = shown
		stage_sub.modulate.a = shown
		stage_banner.position.y = 228.0 - (1.0 - shown) * 14.0
		stage_sub.position.y = 296.0 - (1.0 - shown) * 14.0
	else:
		stage_banner.modulate.a = 0.0
		stage_sub.modulate.a = 0.0
	# Penunjuk arah & jarak ke tujuan
	if playing and stage_has_target and stage_key != "free":
		var p: Vector3 = players[_cur()].position
		var dx = stage_target.x - p.x
		var dz = stage_target.z - p.z
		var dist = Vector2(dx, dz).length()
		var arrows = ["^", "/", ">", "\\", "v", "\\", "<", "/"]
		var ang = atan2(dx, -dz)
		var ai = int(round(ang / (PI / 4.0))) % 8
		if ai < 0:
			ai += 8
		waypoint_lbl.text = "%s  %s   -   %d m   %s" % [arrows[ai], stage_title, int(dist), "DI SINI" if dist < 2.2 else ""]
		waypoint_lbl.visible = banner_t <= 0.0
	else:
		waypoint_lbl.visible = false
	# Denyut beacon tujuan
	if guide_beam and is_instance_valid(guide_beam) and guide_beam.visible:
		var s = 1.0 + sin(clock * 3.0) * 0.12
		guide_beam.scale = Vector3(s, 1.0, s)

func _update_hud():
	var p = players[_cur()]
	var hp = p.get_meta("hp", 3)
	var pos: Vector3 = p.position
	var goal = ""
	if won:
		goal = "Petualangan selesai! Jelajahi dunia bebas sesuka hati."
	elif artifacts_got < 3:
		goal = "Cari 3 artefak LEGO (%d/3): kuil barat, menara timur & dermaga." % artifacts_got
	else:
		goal = "Bangun Monumen LEGO di Alun-Alun (AKSI)."
	goal = stage_goal
	info.text = "LEGO POSTMAN   STUD %06d   ARTEFAK %d/3   NYAWA %d/3\nZona: %s\n%s" % [stud_total, artifacts_got, hp, world.zone_name(pos), goal]
	var hint = ""
	if not lever_pulled and Vector2(pos.x - world.lever_pos.x, pos.z - world.lever_pos.z).length() < 2.8:
		hint = "AKSI: tarik tuas pembuka gerbang kuil"
	for b in world.builds:
		if not b["done"] and Vector2(pos.x - b["pos"].x, pos.z - b["pos"].z).length() < 3.2:
			if b["kind"] == "monument":
				hint = "AKSI: bangun Monumen LEGO!" if artifacts_got >= 3 else "AKSI: bangun Monumen LEGO (butuh 3/3 artefak)"
			elif b["kind"] == "bridge":
				hint = "AKSI: bangun jembatan LEGO melintasi sungai"
			elif b["kind"] == "ramp":
				hint = "AKSI: bangun tangga LEGO ke menara"
	hint_lbl.text = hint
	var boss_text = ""
	for e in enemies:
		if e["boss"] and e["alive"] and e["node"].position.distance_to(pos) < 16.0:
			boss_text = "SI BADUT  HP: %d/%d" % [e["hp"], e["max_hp"]]
			break
	boss_lbl.text = boss_text
	boss_lbl.visible = boss_text != ""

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
