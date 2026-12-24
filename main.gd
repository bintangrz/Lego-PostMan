extends Node3D
## LEGO Racing — Balapan arcade 3D dengan pilihan mobil, skill unik, & berbagai sirkuit.
## Kontrol gaya Stick PS (analog kiri + tombol ✕ GAS, □ REM, ○ SKILL, △ RESET) + keyboard & gamepad.

const Cars = preload("res://cars.gd")
const Circuits = preload("res://circuits.gd")
const Lego = preload("res://lego.gd")
const AudioLib = preload("res://audio.gd")

const TOTAL_RACERS := 4

enum State { MENU, COUNTDOWN, RACING, PAUSED, FINISH }

var state: int = State.MENU
var selected_car := 0
var selected_circuit := 0
var clock := 0.0
var race_time := 0.0
var countdown_t := 0.0
var last_cd_num := 4
var stud_total := 0
var total_laps := 3

var circuit: Dictionary = {}
var racers: Array = []
var showcase_root: Node3D
var showcase_car: Dictionary = {}
var cam: Camera3D
var sfx: Dictionary = {}
var music: AudioStreamPlayer

# UI
var ui: CanvasLayer
var menu_root: Control
var car_name_lbl: Label
var car_skill_lbl: Label
var car_skill_desc_lbl: Label
var bar_spd: ProgressBar
var bar_acc: ProgressBar
var bar_grp: ProgressBar
var circuit_name_lbl: Label
var circuit_theme_lbl: Label

var hud_root: Control
var pos_lbl: Label
var lap_lbl: Label
var stud_lbl: Label
var spd_lbl: Label
var time_lbl: Label
var skill_badge: PanelContainer
var skill_badge_lbl: Label
var countdown_lbl: Label
var toast_lbl: Label
var toast_t := 0.0

var pause_root: Control
var finish_root: Control
var finish_title_lbl: Label
var finish_info_lbl: Label

# Kontrol Stick PS
var stick_id := -1
var stick_start := Vector2.ZERO
var stick := Vector2.ZERO
var stick_base: Control
var buttons: Dictionary = {}
var btn_touches: Dictionary = {}
var btn_styles: Dictionary = {}
var btn_pressed_styles: Dictionary = {}
var btn_down: Dictionary = {"GAS": false, "REM": false, "SKILL": false, "RESET": false}
var _skill_prev := false
var _reset_prev := false

# Kamera & cache HUD
var cam_pos := Vector3.ZERO
var cam_look := Vector3.ZERO
var shake_t := 0.0
var shake_amp := 0.0
var _last_pos := -1
var _last_lap := -1
var _last_studs := -1
var _last_spd := -1
var _last_cd_ready := -1
var _st_skill_ready: StyleBoxFlat
var _st_skill_cool: StyleBoxFlat

## Ikon vektor ala tombol PlayStation (bebas masalah font Android).
class PSGlyph extends Control:
	var kind := "cross"
	var col := Color.WHITE
	var stroke := 5.0
	func _draw():
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.34
		match kind:
			"triangle":
				var pts := PackedVector2Array([
					c + Vector2(0, -r * 1.05),
					c + Vector2(r * 1.02, r * 0.82),
					c + Vector2(-r * 1.02, r * 0.82),
					c + Vector2(0, -r * 1.05)
				])
				draw_polyline(pts, col, stroke, true)
			"circle":
				draw_arc(c, r * 0.96, 0.0, TAU, 32, col, stroke, true)
			"cross":
				var d := r * 0.82
				draw_line(c + Vector2(-d, -d), c + Vector2(d, d), col, stroke, true)
				draw_line(c + Vector2(d, -d), c + Vector2(-d, d), col, stroke, true)
			"square":
				var rect := Rect2(c - Vector2(r * 0.82, r * 0.82), Vector2(r * 1.64, r * 1.64))
				draw_rect(rect, col, false, stroke)

## Analog Stick kiri ala DualShock / PS.
class PSStickRing extends Control:
	var knob_offset := Vector2.ZERO
	var active := false
	func _draw():
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.46
		draw_circle(c + Vector2(0, 4), r + 6.0, Color(0, 0, 0, 0.25))
		draw_circle(c, r, Color(0.06, 0.09, 0.16, 0.48))
		draw_arc(c, r, 0.0, TAU, 40, Color(0.95, 0.97, 1.0, 0.46 if active else 0.28), 3.0, true)
		var ar := r * 0.8
		var tri := 7.0
		var tc := Color(1.0, 1.0, 1.0, 0.55 if active else 0.34)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-ar - tri, 0), c + Vector2(-ar + 3, tri * 0.8), c + Vector2(-ar + 3, -tri * 0.8)]), tc)
		draw_colored_polygon(PackedVector2Array([c + Vector2(ar + tri, 0), c + Vector2(ar - 3, tri * 0.8), c + Vector2(ar - 3, -tri * 0.8)]), tc)
		var kc := c + knob_offset
		var kr := r * 0.42
		draw_circle(kc + Vector2(0, 5), kr + 2.0, Color(0, 0, 0, 0.38))
		draw_circle(kc, kr, Color(0.14, 0.18, 0.26, 0.92))
		draw_arc(kc, kr, 0.0, TAU, 28, Color(1.0, 0.84, 0.35, 0.9 if active else 0.5), 3.0, true)
		draw_circle(kc, kr * 0.68, Color(0.22, 0.27, 0.37, 0.95))

func _make_box(bg: Color, border: Color, radius: int = 14, bw: int = 2, shadow: int = 0, bottom_bw: int = -1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_corner_radius_all(radius)
	s.set_border_width_all(bw)
	if bottom_bw >= 0:
		s.border_width_bottom = bottom_bw
	s.shadow_size = shadow
	s.shadow_color = Color(0, 0, 0, 0.42)
	return s

func _ready():
	var a := AudioLib.build(self)
	sfx = a["sfx"]
	music = a["music"]
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = 360.0
	add_child(cam)
	cam.current = true
	_st_skill_ready = _make_box(Color("e65100"), Color("ffe082"), 14, 2, 6)
	_st_skill_cool = _make_box(Color(0.10, 0.14, 0.22, 0.82), Color("546e7a"), 14, 2)
	_setup_ui()
	_open_menu()

func _play(sound: String):
	if sfx.has(sound):
		sfx[sound].play()

func _toast(msg: String, dur := 2.4):
	toast_lbl.text = msg
	toast_t = dur

func _clear_world():
	for r in racers:
		if is_instance_valid(r["model"]["root"]):
			r["model"]["root"].queue_free()
	racers.clear()
	if circuit.has("root") and is_instance_valid(circuit["root"]):
		circuit["root"].queue_free()
	circuit = {}
	if is_instance_valid(showcase_root):
		showcase_root.queue_free()
		showcase_root = null

# =====================================================================
# MENU GARASI 3D
# =====================================================================
func _open_menu():
	state = State.MENU
	_clear_world()
	menu_root.visible = true
	hud_root.visible = false
	pause_root.visible = false
	finish_root.visible = false
	countdown_lbl.visible = false
	_reset_inputs()

	# Sirkuit aktif di belakang + panggung putar mobil yang dipilih
	circuit = Circuits.build_circuit(self, selected_circuit)
	showcase_root = Node3D.new()
	var sp: Vector3 = circuit["start_pos"]
	showcase_root.position = sp + Vector3(0, 0.15, 0)
	add_child(showcase_root)
	# Podium turntable LEGO
	Lego.cyl(showcase_root, Vector3(0, 0.08, 0), 3.6, 0.16, Color("1a2333"), false, Vector3.ZERO, -1.0, -1.0, 28)
	Lego.cyl(showcase_root, Vector3(0, 0.12, 0), 3.85, 0.08, Color("ffca28"), true, Vector3.ZERO, -1.0, -1.0, 28)
	_rebuild_showcase_car()
	_refresh_menu_labels()
	cam.fov = 56.0

func _rebuild_showcase_car():
	if showcase_car.has("root") and is_instance_valid(showcase_car["root"]):
		showcase_car["root"].queue_free()
	if not is_instance_valid(showcase_root):
		return
	showcase_car = Cars.build_car(showcase_root, selected_car)
	showcase_car["root"].position = Vector3(0, 0.18, 0)

func _cycle_car(dir: int):
	selected_car = (selected_car + dir + Cars.count()) % Cars.count()
	_play("ganti")
	_rebuild_showcase_car()
	_refresh_menu_labels()

func _cycle_circuit(dir: int):
	selected_circuit = (selected_circuit + dir + Circuits.count()) % Circuits.count()
	_play("koin")
	_open_menu()

func _refresh_menu_labels():
	var cd := Cars.data(selected_car)
	car_name_lbl.text = cd["name"]
	car_name_lbl.add_theme_color_override("font_color", cd["accent"])
	car_skill_lbl.text = "SKILL: " + cd["skill_name"]
	car_skill_lbl.add_theme_color_override("font_color", cd["skill_color"])
	car_skill_desc_lbl.text = cd["skill_desc"]
	bar_spd.value = cd["stat_spd"]
	bar_acc.value = cd["stat_acc"]
	bar_grp.value = cd["stat_grp"]
	var cr := Circuits.data(selected_circuit)
	circuit_name_lbl.text = cr["name"]
	circuit_theme_lbl.text = "%s • %d Lap" % [cr["theme"], int(cr["laps"])]

# =====================================================================
# MULAI BALAPAN
# =====================================================================
func _start_race():
	_play("bab")
	_clear_world()
	menu_root.visible = false
	pause_root.visible = false
	finish_root.visible = false
	hud_root.visible = true
	_reset_inputs()

	circuit = Circuits.build_circuit(self, selected_circuit)
	total_laps = int(circuit["data"]["laps"])
	race_time = 0.0
	stud_total = 0
	countdown_t = 3.2
	last_cd_num = 4
	_last_pos = -1
	_last_lap = -1
	_last_studs = -1
	_last_spd = -1
	_last_cd_ready = -1
	state = State.COUNTDOWN
	countdown_lbl.visible = true
	countdown_lbl.text = "3"

	# Susun 4 mobil di garis start (grid 2×2)
	var car_order: Array = [selected_car]
	for cid in Cars.count():
		if cid != selected_car:
			car_order.append(cid)

	var pts: Array = circuit["waypoints"]
	var start_dir := ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized()
	var start_ang := atan2(start_dir.x, start_dir.z)
	var right := Vector3(cos(start_ang), 0.0, -sin(start_ang))

	for i in TOTAL_RACERS:
		var cid: int = car_order[i]
		var col_i := i % 2
		var row_i := int(i / 2)
		var start_p: Vector3 = (pts[0] as Vector3) - start_dir * (4.0 + row_i * 5.8) + right * (-2.6 if col_i == 0 else 2.6)
		var mdl := Cars.build_car(self, cid)
		mdl["root"].position = start_p
		mdl["root"].rotation.y = start_ang
		racers.append({
			"id": i,
			"is_player": (i == 0),
			"car_id": cid,
			"data": Cars.data(cid),
			"model": mdl,
			"pos": start_p,
			"angle": start_ang,
			"speed": 0.0,
			"wp": 1,
			"lap": 1,
			"progress": float(-row_i * 0.02),
			"finished": false,
			"finish_time": 0.0,
			"boost_t": 0.0,
			"shield_t": 0.0,
			"slow_t": 0.0,
			"skill_cd": 0.0,
			"ai_lane": (-3.2 + float(i) * 2.1),
			"ai_skill_t": 2.5 + float(i) * 1.4,
			"wheel_rot": 0.0,
			"rank": i + 1,
		})

	cam.fov = 62.0
	cam_pos = racers[0]["pos"] - start_dir * 9.5 + Vector3(0, 4.8, 0)
	cam_look = racers[0]["pos"] + start_dir * 6.0 + Vector3(0, 1.0, 0)
	cam.position = cam_pos
	cam.look_at(cam_look, Vector3.UP)
	if music and not music.playing:
		music.play()
	_update_hud()

func _toggle_pause():
	if state == State.RACING:
		state = State.PAUSED
		pause_root.visible = true
		_reset_inputs()
	elif state == State.PAUSED:
		state = State.RACING
		pause_root.visible = false

# =====================================================================
# LOOP UTAMA
# =====================================================================
func _physics_process(delta: float):
	clock += delta
	if toast_t > 0.0:
		toast_t -= delta
		if toast_t <= 0.0:
			toast_lbl.text = ""
	if shake_t > 0.0:
		shake_t = maxf(shake_t - delta, 0.0)

	if state == State.MENU:
		if is_instance_valid(showcase_root):
			var sp: Vector3 = showcase_root.position
			var ang := clock * 0.45
			cam.position = sp + Vector3(sin(ang) * 7.6, 3.1, cos(ang) * 7.6)
			cam.look_at(sp + Vector3(0, 1.0, 0), Vector3.UP)
		return

	if state == State.PAUSED:
		return

	# Putar stud di sirkuit
	if circuit.has("studs"):
		for s in circuit["studs"]:
			if not s["taken"] and is_instance_valid(s["node"]):
				s["node"].rotation.y += delta * 3.2

	if state == State.COUNTDOWN:
		countdown_t -= delta
		var num := int(ceil(countdown_t))
		if num != last_cd_num and num >= 1 and num <= 3:
			last_cd_num = num
			countdown_lbl.text = str(num)
			countdown_lbl.add_theme_color_override("font_color", Color("ffca28") if num > 1 else Color("66bb6a"))
			_play("ganti")
		if countdown_t <= 0.0:
			state = State.RACING
			countdown_lbl.text = "GO!"
			_play("bangun")
			var tw := create_tween()
			tw.tween_interval(0.55)
			tw.tween_callback(func(): countdown_lbl.visible = false)
		_update_camera(delta)
		return

	if state == State.RACING:
		race_time += delta
		var player_rank := racers[0]["rank"]
		for r in racers:
			_update_racer(r, delta, player_rank)
		_resolve_collisions()
		_update_rankings()
		_update_hud()
		_update_camera(delta)
	elif state == State.FINISH:
		for r in racers:
			if not r["is_player"]:
				_update_racer(r, delta, 1)
			else:
				r["speed"] *= pow(0.2, delta)
				r["pos"] += Vector3(sin(r["angle"]), 0, cos(r["angle"])) * r["speed"] * delta
				r["model"]["root"].position = r["pos"]
		_update_camera(delta)

# =====================================================================
# FISIKA MOBIL, SKILL & AI
# =====================================================================
func _update_racer(r: Dictionary, delta: float, player_rank: int):
	var d: Dictionary = r["data"]
	var pts: Array = circuit["waypoints"]
	var n := pts.size()

	# Timer efek
	r["boost_t"] = maxf(float(r["boost_t"]) - delta, 0.0)
	r["shield_t"] = maxf(float(r["shield_t"]) - delta, 0.0)
	r["slow_t"] = maxf(float(r["slow_t"]) - delta, 0.0)
	r["skill_cd"] = maxf(float(r["skill_cd"]) - delta, 0.0)

	var throttle := 0.0
	var brake := false
	var steer := 0.0

	if r["is_player"] and not r["finished"]:
		steer = _get_steer()
		throttle = 1.0 if _is_gas() else 0.0
		brake = _is_brake()
		if _just_skill():
			_activate_skill(r)
		if _just_reset():
			_reset_racer_to_track(r)
	else:
		# AI pintar mengikuti waypoint loop + lane offset + sedikit rubber-banding
		var wp_idx: int = r["wp"]
		var target_pt: Vector3 = pts[wp_idx]
		var next_pt: Vector3 = pts[(wp_idx + 1) % n]
		var seg_dir := (next_pt - target_pt).normalized()
		var seg_right := Vector3(seg_dir.z, 0.0, -seg_dir.x)
		var aim := target_pt + seg_right * float(r["ai_lane"])
		var to_aim := aim - (r["pos"] as Vector3)
		to_aim.y = 0.0
		var desired_ang := atan2(to_aim.x, to_aim.z)
		var diff_ang := wrapf(desired_ang - float(r["angle"]), -PI, PI)
		steer = clampf(-diff_ang * 2.1, -1.0, 1.0)
		throttle = 1.0 if absf(diff_ang) < 0.85 else 0.72
		r["ai_skill_t"] = float(r["ai_skill_t"]) - delta
		if float(r["ai_skill_t"]) <= 0.0 and float(r["skill_cd"]) <= 0.0:
			r["ai_skill_t"] = randf_range(4.0, 7.5)
			_activate_skill(r)

	# Hitung kecepatan maksimum & akselerasi
	var max_spd: float = d["max_speed"]
	var acc: float = d["accel"]
	if not r["is_player"]:
		# Rubber-banding ringan supaya balapan selalu seru & ketat
		max_spd *= 0.90 if player_rank > 2 else 0.96
	if float(r["boost_t"]) > 0.0:
		max_spd *= 1.42
		acc *= 1.8
	if float(r["slow_t"]) > 0.0:
		max_spd *= 0.52

	# Jarak ke tengah jalan (deteksi off-road & dinding batas)
	var nearest_i := _nearest_wp(r["pos"], int(r["wp"]))
	var w_a: Vector3 = pts[nearest_i]
	var w_b: Vector3 = pts[(nearest_i + 1) % n]
	var ab := w_b - w_a
	var ab_len := maxf(ab.length(), 0.01)
	var ab_dir := ab / ab_len
	var proj := clampf((r["pos"] - w_a).dot(ab_dir), 0.0, ab_len)
	var closest := w_a + ab_dir * proj
	var off_vec: Vector3 = r["pos"] - closest
	off_vec.y = 0.0
	var off_dist := off_vec.length()

	if off_dist > Circuits.ROAD_HALF and float(r["boost_t"]) <= 0.0:
		max_spd *= 0.74

	var spd: float = r["speed"]
	if throttle > 0.0:
		spd = move_toward(spd, max_spd, acc * delta)
	elif brake:
		spd = move_toward(spd, -9.0, 26.0 * delta)
	else:
		spd = move_toward(spd, 0.0, 10.5 * delta)

	# Belok mulus sesuai kecepatan (tidak bisa berputar diam di tempat)
	var steer_factor := clampf(absf(spd) / 9.0, 0.0, 1.0)
	var dir_sign := 1.0 if spd >= -0.2 else -1.0
	var handle: float = d["handling"]
	r["angle"] = float(r["angle"]) - steer * handle * steer_factor * dir_sign * delta

	var fwd := Vector3(sin(float(r["angle"])), 0.0, cos(float(r["angle"])))
	r["pos"] = (r["pos"] as Vector3) + fwd * spd * delta
	r["speed"] = spd

	# Batas dinding lembut agar tidak pernah nyangkut keluar sirkuit
	if off_dist > Circuits.WALL_DIST:
		var push_in := off_vec.normalized() * Circuits.WALL_DIST
		r["pos"] = Vector3(closest.x + push_in.x, 0.0, closest.z + push_in.z)
		r["speed"] = spd * 0.8

	# Cek Boost Pads
	for bp in circuit["boost_pads"]:
		if (r["pos"] as Vector3).distance_to(bp["pos"]) < float(bp["radius"]):
			if float(r["boost_t"]) < 0.7:
				r["boost_t"] = 1.15
				if r["is_player"]:
					_play("lompat")
					_shake(0.18, 0.16)
					_toast("BOOST PAD!", 1.0)

	# Cek Stud koin (khusus pemain)
	if r["is_player"]:
		var magnet_r := 11.0 if (d["skill_id"] == "surge" and float(r["boost_t"]) > 0.0) else 2.8
		for s in circuit["studs"]:
			if s["taken"]:
				continue
			var sd := (r["pos"] as Vector3).distance_to(s["pos"])
			if sd < magnet_r and sd > 2.2:
				s["pos"] = (s["pos"] as Vector3).lerp(r["pos"], clampf(delta * 8.0, 0.0, 1.0))
				s["node"].position = s["pos"]
			if sd < 2.6:
				s["taken"] = true
				if is_instance_valid(s["node"]):
					s["node"].visible = false
				stud_total += int(s["value"])
				r["boost_t"] = maxf(float(r["boost_t"]), 0.28)
				_play("koin")

	# Update Waypoint & Lap
	var cur_wp: int = r["wp"]
	if (r["pos"] as Vector3).distance_to(pts[cur_wp]) < 15.0:
		var next_wp := (cur_wp + 1) % n
		if next_wp == 0 and cur_wp > int(n * 0.7):
			r["lap"] = int(r["lap"]) + 1
			if r["is_player"]:
				if int(r["lap"]) > total_laps:
					_finish_race(r)
				else:
					_play("artifact")
					_toast("LAP %d / %d!" % [int(r["lap"]), total_laps], 1.8)
			elif int(r["lap"]) > total_laps and not r["finished"]:
				r["finished"] = true
				r["finish_time"] = race_time
		r["wp"] = next_wp

	var frac := float(r["wp"]) / float(n)
	r["progress"] = float(int(r["lap"]) - 1) + frac

	# Update visual mobil, roda, api boost, dan aura skill
	var mdl: Dictionary = r["model"]
	var root_n: Node3D = mdl["root"]
	root_n.position = r["pos"]
	root_n.rotation.y = r["angle"]
	mdl["body"].rotation.z = lerpf(mdl["body"].rotation.z, -steer * 0.09, clampf(delta * 8.0, 0.0, 1.0))
	r["wheel_rot"] = float(r["wheel_rot"]) + spd * delta * 1.4
	for w in mdl["wheels"]:
		w.rotation.x = r["wheel_rot"]
	mdl["flame"].visible = float(r["boost_t"]) > 0.0
	if mdl["flame"].visible:
		mdl["flame"].scale = Vector3(1.0, 0.9 + sin(clock * 40.0) * 0.25, 1.0)
	mdl["aura"].visible = float(r["shield_t"]) > 0.0 or float(r["slow_t"]) > 0.0
	if mdl["aura"].visible:
		var s := 1.0 + sin(clock * 12.0) * 0.08
		mdl["aura"].scale = Vector3(s, s, s)

func _activate_skill(r: Dictionary):
	if float(r["skill_cd"]) > 0.0:
		return
	var d: Dictionary = r["data"]
	var sid: String = d["skill_id"]
	r["skill_cd"] = float(d["skill_cd"])

	match sid:
		"turbo":
			r["boost_t"] = 2.2
			if r["is_player"]:
				_play("lompat")
				_shake(0.24, 0.22)
				_toast("TURBO API AKTIF!", 1.4)
		"bash":
			r["shield_t"] = 3.0
			r["boost_t"] = maxf(float(r["boost_t"]), 1.1)
			if r["is_player"]:
				_play("pukul")
				_shake(0.2, 0.18)
				_toast("PERISAI BASH AKTIF!", 1.4)
		"emp":
			r["shield_t"] = 0.65
			var hit_count := 0
			for other in racers:
				if other["id"] == r["id"]:
					continue
				if (other["pos"] as Vector3).distance_to(r["pos"]) < 18.0 and float(other["shield_t"]) <= 0.0:
					other["slow_t"] = 2.6
					hit_count += 1
			if r["is_player"]:
				_play("batarang")
				_shake(0.26, 0.24)
				_toast("GELOMBANG EMP! (%d lawan kena)" % hit_count, 1.6)
		"surge":
			r["boost_t"] = 1.9
			if r["is_player"]:
				_play("artifact")
				_shake(0.2, 0.18)
				_toast("DRIFT SURGE + MAGNET STUD!", 1.5)

func _resolve_collisions():
	for i in racers.size():
		for j in range(i + 1, racers.size()):
			var a: Dictionary = racers[i]
			var b: Dictionary = racers[j]
			var diff: Vector3 = b["pos"] - a["pos"]
			diff.y = 0.0
			var dist := diff.length()
			if dist > 0.01 and dist < 2.8:
				var nrm := diff / dist
				var push := (2.8 - dist) * 0.55
				if float(a["shield_t"]) > 0.0 and float(b["shield_t"]) <= 0.0:
					b["pos"] = (b["pos"] as Vector3) + nrm * push * 2.6
					b["slow_t"] = maxf(float(b["slow_t"]), 1.0)
				elif float(b["shield_t"]) > 0.0 and float(a["shield_t"]) <= 0.0:
					a["pos"] = (a["pos"] as Vector3) - nrm * push * 2.6
					a["slow_t"] = maxf(float(a["slow_t"]), 1.0)
				else:
					a["pos"] = (a["pos"] as Vector3) - nrm * push
					b["pos"] = (b["pos"] as Vector3) + nrm * push
				if a["is_player"] or b["is_player"]:
					_shake(0.14, 0.1)

func _update_rankings():
	var sorted := racers.duplicate()
	sorted.sort_custom(func(a, b): return float(a["progress"]) > float(b["progress"]))
	for i in sorted.size():
		sorted[i]["rank"] = i + 1

func _nearest_wp(pos: Vector3, hint: int) -> int:
	var pts: Array = circuit["waypoints"]
	var n := pts.size()
	var best := hint
	var best_d := 999999.0
	for off in range(-4, 5):
		var idx := (hint + off + n) % n
		var d := pos.distance_squared_to(pts[idx])
		if d < best_d:
			best_d = d
			best = idx
	return best

func _reset_racer_to_track(r: Dictionary):
	var pts: Array = circuit["waypoints"]
	var idx := _nearest_wp(r["pos"], int(r["wp"]))
	var next_i := (idx + 1) % pts.size()
	var dir := ((pts[next_i] as Vector3) - (pts[idx] as Vector3)).normalized()
	r["pos"] = pts[idx]
	r["angle"] = atan2(dir.x, dir.z)
	r["speed"] = 4.0
	if r["is_player"]:
		_play("ganti")
		_toast("Kembali ke lintasan!", 1.2)

func _finish_race(player: Dictionary):
	if state == State.FINISH:
		return
	player["finished"] = true
	player["finish_time"] = race_time
	state = State.FINISH
	_play("menang")
	var rk: int = player["rank"]
	var titles := ["JUARA 1! 🏆", "POSISI 2!", "POSISI 3!", "POSISI 4"]
	finish_title_lbl.text = titles[clampi(rk - 1, 0, 3)]
	finish_info_lbl.text = "Waktu: %s   •   Stud: %d\nMobil: %s\nSirkuit: %s" % [
		_fmt_time(race_time), stud_total, player["data"]["name"], circuit["data"]["name"]
	]
	finish_root.visible = true
	hud_root.visible = false

func _fmt_time(t: float) -> String:
	var m := int(t / 60.0)
	var s := int(fmod(t, 60.0))
	var ms := int(fmod(t * 100.0, 100.0))
	return "%02d:%02d.%02d" % [m, s, ms]

# =====================================================================
# KAMERA CHASE STABIL
# =====================================================================
func _update_camera(delta: float):
	if racers.is_empty():
		return
	var p: Dictionary = racers[0]
	var fwd := Vector3(sin(float(p["angle"])), 0.0, cos(float(p["angle"])))
	var boost := float(p["boost_t"]) > 0.0
	var back := 10.6 if boost else 9.0
	var height := 4.8 if boost else 4.5
	var desired_pos: Vector3 = (p["pos"] as Vector3) - fwd * back + Vector3(0, height, 0)
	var desired_look: Vector3 = (p["pos"] as Vector3) + fwd * 7.5 + Vector3(0, 1.1, 0)
	cam_pos = cam_pos.lerp(desired_pos, clampf(delta * 6.5, 0.0, 1.0))
	cam_look = cam_look.lerp(desired_look, clampf(delta * 8.5, 0.0, 1.0))
	cam.fov = lerpf(cam.fov, 72.0 if boost else 62.0, clampf(delta * 5.0, 0.0, 1.0))
	var final_pos := cam_pos
	if shake_t > 0.0:
		final_pos += Vector3(sin(clock * 60.0), cos(clock * 48.0), 0.0) * shake_amp * (shake_t / 0.22)
	cam.position = final_pos
	cam.look_at(cam_look, Vector3.UP)

func _shake(power: float, dur: float):
	shake_amp = maxf(shake_amp, power)
	shake_t = maxf(shake_t, dur)

# =====================================================================
# KONTROL STICK PS (Touch + Gamepad + Keyboard)
# =====================================================================
func _reset_inputs():
	stick_id = -1
	stick = Vector2.ZERO
	btn_touches.clear()
	for k in btn_down.keys():
		btn_down[k] = false
		_set_btn_visual(k, false)
	if is_instance_valid(stick_base):
		stick_base.active = false
		stick_base.knob_offset = Vector2.ZERO
		stick_base.queue_redraw()

func _get_steer() -> float:
	var s := stick.x
	if absf(s) < 0.08:
		var jx := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
		if absf(jx) > 0.16:
			s = jx
	if absf(s) < 0.05:
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			s -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			s += 1.0
	return clampf(s, -1.0, 1.0)

func _is_gas() -> bool:
	return btn_down["GAS"] or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_X) or Input.is_joy_button_pressed(0, JOY_BUTTON_A) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.25

func _is_brake() -> bool:
	return btn_down["REM"] or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_X) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.25

func _just_skill() -> bool:
	var now: bool = btn_down["SKILL"] or Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_C) or Input.is_key_pressed(KEY_O) or Input.is_joy_button_pressed(0, JOY_BUTTON_B) or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER)
	var trig := now and not _skill_prev
	_skill_prev = now
	return trig

func _just_reset() -> bool:
	var now: bool = btn_down["RESET"] or Input.is_key_pressed(KEY_R) or Input.is_joy_button_pressed(0, JOY_BUTTON_Y)
	var trig := now and not _reset_prev
	_reset_prev = now
	return trig

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			if state == State.RACING or state == State.PAUSED:
				_toggle_pause()
			return
	if state != State.RACING and state != State.COUNTDOWN:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			for n in buttons:
				if buttons[n].get_global_rect().grow(14.0).has_point(event.position):
					btn_touches[event.index] = n
					btn_down[n] = true
					_set_btn_visual(n, true)
					return
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.45 and stick_id == -1:
				stick_id = event.index
				if is_instance_valid(stick_base) and stick_base.get_global_rect().grow(50.0).has_point(event.position):
					stick_start = stick_base.get_global_rect().get_center()
				else:
					stick_start = event.position
				stick = ((event.position - stick_start) / 62.0).limit_length(1.0)
				if is_instance_valid(stick_base):
					stick_base.active = true
					stick_base.knob_offset = stick * 62.0
					stick_base.queue_redraw()
		else:
			if btn_touches.has(event.index):
				var bn: String = btn_touches[event.index]
				btn_down[bn] = false
				_set_btn_visual(bn, false)
				btn_touches.erase(event.index)
			if event.index == stick_id:
				stick_id = -1
				stick = Vector2.ZERO
				if is_instance_valid(stick_base):
					stick_base.active = false
					stick_base.knob_offset = Vector2.ZERO
					stick_base.queue_redraw()
	elif event is InputEventScreenDrag and event.index == stick_id:
		stick = ((event.position - stick_start) / 62.0).limit_length(1.0)
		if is_instance_valid(stick_base):
			stick_base.knob_offset = stick * 62.0
			stick_base.queue_redraw()

func _set_btn_visual(n: String, down: bool):
	if not buttons.has(n):
		return
	var btn: Control = buttons[n]
	btn.add_theme_stylebox_override("panel", btn_pressed_styles[n] if down else btn_styles[n])
	btn.pivot_offset = btn.size * 0.5
	btn.scale = Vector2(0.9, 0.9) if down else Vector2.ONE

# =====================================================================
# UI: GARASI MENU, HUD, STICK PS, PAUSE, FINISH
# =====================================================================
func _setup_ui():
	ui = CanvasLayer.new()
	add_child(ui)

	# --- Menu Garasi 3D ---
	menu_root = Control.new()
	menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(menu_root)

	# Header judul atas
	var title_box := VBoxContainer.new()
	title_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title_box.offset_top = 18
	title_box.offset_bottom = 110
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(title_box)

	var title := Label.new()
	title.text = "LEGO RACING"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color("ffd54f"))
	title.add_theme_constant_override("outline_size", 11)
	title.add_theme_color_override("font_outline_color", Color("1a1200"))
	title_box.add_child(title)

	var sub := Label.new()
	sub.text = "Pilih Mobil & Skill  •  Pilih Sirkuit  •  Gas Pol!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color("e3f2fd"))
	sub.add_theme_constant_override("outline_size", 5)
	sub.add_theme_color_override("font_outline_color", Color.BLACK)
	title_box.add_child(sub)

	# Panel Kiri: Pilih Mobil & Skill
	var left_card := PanelContainer.new()
	left_card.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	left_card.offset_left = 28
	left_card.offset_right = 368
	left_card.offset_top = -110
	left_card.offset_bottom = 190
	var lcs := _make_box(Color(0.05, 0.08, 0.16, 0.84), Color("ffca28"), 18, 2, 14)
	lcs.content_margin_left = 18
	lcs.content_margin_right = 18
	lcs.content_margin_top = 14
	lcs.content_margin_bottom = 14
	left_card.add_theme_stylebox_override("panel", lcs)
	menu_root.add_child(left_card)

	var lcol := VBoxContainer.new()
	lcol.add_theme_constant_override("separation", 8)
	left_card.add_child(lcol)

	var car_row := HBoxContainer.new()
	car_row.add_theme_constant_override("separation", 8)
	lcol.add_child(car_row)
	_arrow_btn(car_row, "<", func(): _cycle_car(-1))
	car_name_lbl = Label.new()
	car_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	car_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	car_name_lbl.add_theme_font_size_override("font_size", 20)
	car_row.add_child(car_name_lbl)
	_arrow_btn(car_row, ">", func(): _cycle_car(1))

	bar_spd = _stat_bar(lcol, "KECEPATAN", Color("ef5350"))
	bar_acc = _stat_bar(lcol, "AKSELERASI", Color("42a5f5"))
	bar_grp = _stat_bar(lcol, "GRIP / BELOK", Color("66bb6a"))

	var sk_box := PanelContainer.new()
	var sks := _make_box(Color(0.10, 0.13, 0.22, 0.9), Color(1, 1, 1, 0.18), 12, 1)
	sks.content_margin_left = 10
	sks.content_margin_right = 10
	sks.content_margin_top = 8
	sks.content_margin_bottom = 8
	sk_box.add_theme_stylebox_override("panel", sks)
	lcol.add_child(sk_box)
	var skcol := VBoxContainer.new()
	sk_box.add_child(skcol)
	car_skill_lbl = Label.new()
	car_skill_lbl.add_theme_font_size_override("font_size", 15)
	skcol.add_child(car_skill_lbl)
	car_skill_desc_lbl = Label.new()
	car_skill_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	car_skill_desc_lbl.add_theme_font_size_override("font_size", 13)
	car_skill_desc_lbl.add_theme_color_override("font_color", Color("cfd8dc"))
	skcol.add_child(car_skill_desc_lbl)

	# Panel Kanan: Pilih Sirkuit & Tombol Mulai
	var right_card := PanelContainer.new()
	right_card.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	right_card.offset_left = -356
	right_card.offset_right = -28
	right_card.offset_top = -90
	right_card.offset_bottom = 170
	var rcs := _make_box(Color(0.05, 0.08, 0.16, 0.84), Color("40c4ff"), 18, 2, 14)
	rcs.content_margin_left = 18
	rcs.content_margin_right = 18
	rcs.content_margin_top = 16
	rcs.content_margin_bottom = 16
	right_card.add_theme_stylebox_override("panel", rcs)
	menu_root.add_child(right_card)

	var rcol := VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 12)
	right_card.add_child(rcol)

	var cir_hdr := Label.new()
	cir_hdr.text = "PILIH SIRKUIT"
	cir_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cir_hdr.add_theme_font_size_override("font_size", 15)
	cir_hdr.add_theme_color_override("font_color", Color("80d8ff"))
	rcol.add_child(cir_hdr)

	var cir_row := HBoxContainer.new()
	cir_row.add_theme_constant_override("separation", 8)
	rcol.add_child(cir_row)
	_arrow_btn(cir_row, "<", func(): _cycle_circuit(-1))
	circuit_name_lbl = Label.new()
	circuit_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	circuit_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	circuit_name_lbl.add_theme_font_size_override("font_size", 22)
	circuit_name_lbl.add_theme_color_override("font_color", Color.WHITE)
	cir_row.add_child(circuit_name_lbl)
	_arrow_btn(cir_row, ">", func(): _cycle_circuit(1))

	circuit_theme_lbl = Label.new()
	circuit_theme_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	circuit_theme_lbl.add_theme_font_size_override("font_size", 14)
	circuit_theme_lbl.add_theme_color_override("font_color", Color("b0bec5"))
	rcol.add_child(circuit_theme_lbl)

	var go_btn := Button.new()
	go_btn.text = "MULAI BALAP!"
	go_btn.custom_minimum_size = Vector2(0, 64)
	go_btn.focus_mode = Control.FOCUS_NONE
	go_btn.add_theme_font_size_override("font_size", 26)
	go_btn.add_theme_color_override("font_color", Color("1c1500"))
	go_btn.add_theme_stylebox_override("normal", _make_box(Color("ffca28"), Color("ff8f00"), 14, 2, 8, 5))
	go_btn.add_theme_stylebox_override("hover", _make_box(Color("ffd54f"), Color("ffa000"), 14, 2, 8, 5))
	go_btn.add_theme_stylebox_override("pressed", _make_box(Color("ffb300"), Color("e65100"), 14, 2, 2, 2))
	go_btn.pressed.connect(_start_race)
	rcol.add_child(go_btn)

	# --- HUD Balapan & Kontrol Stick PS ---
	hud_root = Control.new()
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.visible = false
	ui.add_child(hud_root)

	# Kiri Atas: POS / LAP / STUD
	var tl_panel := PanelContainer.new()
	tl_panel.position = Vector2(18, 14)
	var tls := _make_box(Color(0.05, 0.08, 0.16, 0.78), Color("ffca28"), 14, 2, 8)
	tls.content_margin_left = 14
	tls.content_margin_right = 16
	tls.content_margin_top = 8
	tls.content_margin_bottom = 8
	tl_panel.add_theme_stylebox_override("panel", tls)
	tl_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(tl_panel)
	var tl_row := HBoxContainer.new()
	tl_row.add_theme_constant_override("separation", 18)
	tl_panel.add_child(tl_row)
	pos_lbl = _hud_lbl(tl_row, "POS 1/4", 26, Color("ffd54f"))
	lap_lbl = _hud_lbl(tl_row, "LAP 1/3", 22, Color("e3f2fd"))
	stud_lbl = _hud_lbl(tl_row, "★ 0", 20, Color("ffe082"))

	# Kanan Atas: Speed, Waktu, Skill Badge, Pause
	var tr_row := HBoxContainer.new()
	tr_row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_row.offset_left = -460
	tr_row.offset_right = -18
	tr_row.offset_top = 14
	tr_row.offset_bottom = 72
	tr_row.alignment = BoxContainer.ALIGNMENT_END
	tr_row.add_theme_constant_override("separation", 10)
	tr_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(tr_row)

	var sp_panel := PanelContainer.new()
	var sps := _make_box(Color(0.05, 0.08, 0.16, 0.78), Color("40c4ff"), 14, 2)
	sps.content_margin_left = 12
	sps.content_margin_right = 12
	sps.content_margin_top = 6
	sps.content_margin_bottom = 6
	sp_panel.add_theme_stylebox_override("panel", sps)
	sp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_row.add_child(sp_panel)
	var sp_col := VBoxContainer.new()
	sp_panel.add_child(sp_col)
	spd_lbl = _hud_lbl(sp_col, "0 KM/H", 18, Color("80d8ff"))
	time_lbl = _hud_lbl(sp_col, "00:00.00", 13, Color("cfd8dc"))

	skill_badge = PanelContainer.new()
	skill_badge.add_theme_stylebox_override("panel", _st_skill_ready)
	skill_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_row.add_child(skill_badge)
	skill_badge_lbl = _hud_lbl(skill_badge, "SKILL SIAP", 15, Color("fff8e1"))

	var pbtn := Button.new()
	pbtn.text = "II"
	pbtn.custom_minimum_size = Vector2(48, 48)
	pbtn.focus_mode = Control.FOCUS_NONE
	pbtn.add_theme_font_size_override("font_size", 18)
	pbtn.add_theme_color_override("font_color", Color("ffe082"))
	pbtn.add_theme_stylebox_override("normal", _make_box(Color(0.06, 0.10, 0.18, 0.85), Color("ffca28"), 12, 2))
	pbtn.pressed.connect(_toggle_pause)
	tr_row.add_child(pbtn)

	# Analog Stick Kiri
	var sring := PSStickRing.new()
	sring.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	sring.offset_left = 42
	sring.offset_right = 248
	sring.offset_top = -238
	sring.offset_bottom = -32
	sring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(sring)
	stick_base = sring

	# Diamond Face Buttons Kanan (Stick PS)
	var pad := Control.new()
	pad.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	pad.offset_left = -350
	pad.offset_right = -24
	pad.offset_top = -340
	pad.offset_bottom = -20
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(pad)

	for d in [
		["RESET", "triangle", "RESET", Vector2(122, 26), Color("66bb6a")],
		["REM", "square", "REM", Vector2(30, 118), Color("f06292")],
		["SKILL", "circle", "SKILL", Vector2(214, 118), Color("ef5350")],
		["GAS", "cross", "GAS", Vector2(122, 210), Color("42a5f5")],
	]:
		var bn: String = d[0]
		var col: Color = d[4]
		var btn := Panel.new()
		btn.position = d[3]
		btn.size = Vector2(90, 90)
		btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var nst := _make_box(Color(0.06, 0.08, 0.14, 0.65), Color(col.r, col.g, col.b, 0.88), 45, 3, 6)
		var pst := _make_box(Color(col.r * 0.45, col.g * 0.45, col.b * 0.45, 0.92), col.lightened(0.25), 45, 4, 2)
		btn.add_theme_stylebox_override("panel", nst)
		var gl := PSGlyph.new()
		gl.kind = d[1]
		gl.col = col.lightened(0.18)
		gl.size = Vector2(90, 64)
		gl.position = Vector2(0, 6)
		gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(gl)
		var sl := Label.new()
		sl.text = d[2]
		sl.position = Vector2(0, 56)
		sl.size = Vector2(90, 22)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.add_theme_font_size_override("font_size", 12)
		sl.add_theme_color_override("font_color", Color.WHITE)
		sl.add_theme_constant_override("outline_size", 3)
		sl.add_theme_color_override("font_outline_color", Color.BLACK)
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(sl)
		pad.add_child(btn)
		buttons[bn] = btn
		btn_styles[bn] = nst
		btn_pressed_styles[bn] = pst

	# Countdown & Toast
	countdown_lbl = Label.new()
	countdown_lbl.set_anchors_preset(Control.PRESET_CENTER)
	countdown_lbl.offset_left = -160
	countdown_lbl.offset_right = 160
	countdown_lbl.offset_top = -90
	countdown_lbl.offset_bottom = 90
	countdown_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	countdown_lbl.add_theme_font_size_override("font_size", 112)
	countdown_lbl.add_theme_constant_override("outline_size", 16)
	countdown_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	countdown_lbl.visible = false
	ui.add_child(countdown_lbl)

	toast_lbl = Label.new()
	toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_lbl.offset_left = -320
	toast_lbl.offset_right = 320
	toast_lbl.offset_top = 86
	toast_lbl.offset_bottom = 128
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.add_theme_font_size_override("font_size", 24)
	toast_lbl.add_theme_color_override("font_color", Color("ffe082"))
	toast_lbl.add_theme_constant_override("outline_size", 7)
	toast_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(toast_lbl)

	# --- Overlay Pause ---
	pause_root = _make_modal("PAUSED", [
		["LANJUTKAN", Color("ffca28"), Color("1c1500"), _toggle_pause],
		["ULANG BALAP", Color("1e88e5"), Color.WHITE, _start_race],
		["GARASI / MENU", Color("e53935"), Color.WHITE, _open_menu],
	])

	# --- Overlay Finish ---
	finish_root = Control.new()
	finish_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	finish_root.visible = false
	ui.add_child(finish_root)
	var fscrim := ColorRect.new()
	fscrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fscrim.color = Color(0.02, 0.04, 0.10, 0.68)
	finish_root.add_child(fscrim)
	var fcen := CenterContainer.new()
	fcen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	finish_root.add_child(fcen)
	var fcard := PanelContainer.new()
	fcard.custom_minimum_size = Vector2(460, 0)
	var fcs := _make_box(Color(0.05, 0.08, 0.16, 0.94), Color("ffca28"), 20, 3, 18)
	fcs.content_margin_left = 28
	fcs.content_margin_right = 28
	fcs.content_margin_top = 24
	fcs.content_margin_bottom = 24
	fcard.add_theme_stylebox_override("panel", fcs)
	fcen.add_child(fcard)
	var fcol := VBoxContainer.new()
	fcol.add_theme_constant_override("separation", 14)
	fcard.add_child(fcol)
	finish_title_lbl = Label.new()
	finish_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finish_title_lbl.add_theme_font_size_override("font_size", 42)
	finish_title_lbl.add_theme_color_override("font_color", Color("ffd54f"))
	fcol.add_child(finish_title_lbl)
	finish_info_lbl = Label.new()
	finish_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finish_info_lbl.add_theme_font_size_override("font_size", 18)
	finish_info_lbl.add_theme_color_override("font_color", Color("e3f2fd"))
	fcol.add_child(finish_info_lbl)
	for fb in [
		["BALAP LAGI", Color("ffca28"), Color("1c1500"), _start_race],
		["GANTI MOBIL / SIRKUIT", Color("1e88e5"), Color.WHITE, _open_menu],
	]:
		_modal_btn(fcol, fb[0], fb[1], fb[2], fb[3])

func _arrow_btn(parent: Node, txt: String, action: Callable):
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(44, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", Color("ffd54f"))
	b.add_theme_stylebox_override("normal", _make_box(Color(0.12, 0.17, 0.28, 0.95), Color("ffca28"), 10, 2))
	b.pressed.connect(action)
	parent.add_child(b)

func _stat_bar(parent: Node, title: String, col: Color) -> ProgressBar:
	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color("b0bec5"))
	parent.add_child(lbl)
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = 100
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)
	bar.add_theme_stylebox_override("background", _make_box(Color(0.12, 0.16, 0.24, 0.9), Color(0, 0, 0, 0), 6, 0))
	bar.add_theme_stylebox_override("fill", _make_box(col, col.lightened(0.25), 6, 0))
	parent.add_child(bar)
	return bar

func _hud_lbl(parent: Node, txt: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	parent.add_child(l)
	return l

func _modal_btn(parent: Node, txt: String, bg: Color, fg: Color, action: Callable):
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 50)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_stylebox_override("normal", _make_box(bg, bg.darkened(0.25), 12, 2, 4, 4))
	b.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.1), bg, 12, 2, 4, 4))
	b.pressed.connect(action)
	parent.add_child(b)

func _make_modal(title_txt: String, btns: Array) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	ui.add_child(root)
	var sc := ColorRect.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.color = Color(0.02, 0.04, 0.10, 0.72)
	root.add_child(sc)
	var cen := CenterContainer.new()
	cen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(cen)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(360, 0)
	var cs := _make_box(Color(0.05, 0.08, 0.16, 0.94), Color("ffca28"), 20, 2, 16)
	cs.content_margin_left = 24
	cs.content_margin_right = 24
	cs.content_margin_top = 20
	cs.content_margin_bottom = 20
	card.add_theme_stylebox_override("panel", cs)
	cen.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)
	var t := Label.new()
	t.text = title_txt
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 30)
	t.add_theme_color_override("font_color", Color("ffd54f"))
	col.add_child(t)
	for b in btns:
		_modal_btn(col, b[0], b[1], b[2], b[3])
	return root

func _update_hud():
	if racers.is_empty():
		return
	var p: Dictionary = racers[0]
	var rk: int = p["rank"]
	var lp: int = mini(int(p["lap"]), total_laps)
	var spd := int(absf(float(p["speed"])) * 4.2)
	if rk != _last_pos:
		_last_pos = rk
		pos_lbl.text = "POS %d/%d" % [rk, TOTAL_RACERS]
	if lp != _last_lap:
		_last_lap = lp
		lap_lbl.text = "LAP %d/%d" % [lp, total_laps]
	if stud_total != _last_studs:
		_last_studs = stud_total
		stud_lbl.text = "★ %d" % stud_total
	if spd != _last_spd:
		_last_spd = spd
		spd_lbl.text = "%d KM/H" % spd
	time_lbl.text = _fmt_time(race_time)
	var cd_i := int(ceil(float(p["skill_cd"])))
	if cd_i != _last_cd_ready:
		_last_cd_ready = cd_i
		if cd_i <= 0:
			skill_badge.add_theme_stylebox_override("panel", _st_skill_ready)
			skill_badge_lbl.text = "○ %s" % p["data"]["skill_name"]
		else:
			skill_badge.add_theme_stylebox_override("panel", _st_skill_cool)
			skill_badge_lbl.text = "SKILL %ds" % cd_i
