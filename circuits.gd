extends RefCounted
## Katalog sirkuit balap LEGO beserta generator lintasan 3D, kerb, boost pad, stud, dan dekorasi.

const Lego = preload("res://lego.gd")
const SKY_SHADER = preload("res://sky.gdshader")
const WATER_SHADER = preload("res://water.gdshader")

const ROAD_HALF := 7.0
const WALL_DIST := 10.6

const CIRCUITS := [
	{
		"id": 0,
		"name": "PANTAI LEGO",
		"theme": "Tropis Cerah • Mudah",
		"laps": 3,
		"road_color": Color("37474f"),
		"kerb_a": Color("e53935"),
		"kerb_b": Color("ffffff"),
		"ground_color": Color("e6c274"),
		"ground_accent": Color("f6dda0"),
		"ground_kind": 4,
		"sky_top": Color("1e88e5"),
		"sky_hor": Color("b3e5fc"),
		"sky_gnd": Color("4fc3f7"),
		"sun_color": Color("fff4d4"),
		"sun_energy": 1.65,
		"ambient_color": Color("cce8ff"),
		"ambient_energy": 0.62,
		"fog_color": Color("b3e5fc"),
		"fog_density": 0.0012,
		"stars": 0.0,
		"points": [
			Vector2(0, 0),
			Vector2(0, 58),
			Vector2(28, 86),
			Vector2(76, 86),
			Vector2(102, 54),
			Vector2(92, 6),
			Vector2(56, -12),
			Vector2(56, -54),
			Vector2(24, -76),
			Vector2(-10, -56),
		],
	},
	{
		"id": 1,
		"name": "RIMBA KUIL",
		"theme": "Golden-Hour • Menengah",
		"laps": 3,
		"road_color": Color("8d7e63"),
		"kerb_a": Color("ffca28"),
		"kerb_b": Color("2e7d32"),
		"ground_color": Color("1f6b2a"),
		"ground_accent": Color("3f9a3c"),
		"ground_kind": 0,
		"sky_top": Color("15657a"),
		"sky_hor": Color("ffe0a8"),
		"sky_gnd": Color("3b6a48"),
		"sun_color": Color("ffd98a"),
		"sun_energy": 1.75,
		"ambient_color": Color("ffe8b8"),
		"ambient_energy": 0.58,
		"fog_color": Color("b8dfb8"),
		"fog_density": 0.0018,
		"stars": 0.0,
		"points": [
			Vector2(0, 0),
			Vector2(0, 54),
			Vector2(-32, 82),
			Vector2(-82, 74),
			Vector2(-98, 28),
			Vector2(-68, -8),
			Vector2(-88, -56),
			Vector2(-52, -88),
			Vector2(-8, -72),
			Vector2(8, -36),
		],
	},
	{
		"id": 2,
		"name": "KOTA NEON",
		"theme": "Malam Cepat • Menantang",
		"laps": 3,
		"road_color": Color("1f2633"),
		"kerb_a": Color("00e5ff"),
		"kerb_b": Color("ff4081"),
		"ground_color": Color("141b26"),
		"ground_accent": Color("222d3d"),
		"ground_kind": 3,
		"sky_top": Color("030618"),
		"sky_hor": Color("4a2e78"),
		"sky_gnd": Color("090d22"),
		"sun_color": Color("a9bcff"),
		"sun_energy": 0.72,
		"ambient_color": Color("7d8be0"),
		"ambient_energy": 0.78,
		"fog_color": Color("14193a"),
		"fog_density": 0.0026,
		"stars": 0.95,
		"points": [
			Vector2(0, 0),
			Vector2(0, 62),
			Vector2(38, 92),
			Vector2(92, 88),
			Vector2(114, 42),
			Vector2(82, 6),
			Vector2(108, -42),
			Vector2(78, -86),
			Vector2(24, -84),
			Vector2(-4, -44),
		],
	},
]

static func count() -> int:
	return CIRCUITS.size()

static func data(id: int) -> Dictionary:
	return CIRCUITS[clampi(id, 0, CIRCUITS.size() - 1)]

## Subdivisi Catmull-Rom tertutup agar lintasan mulus untuk visual, fisika, dan AI.
static func _smooth_loop(ctrl: Array, per_seg: int = 8) -> Array:
	var out: Array = []
	var n := ctrl.size()
	for i in n:
		var p0: Vector2 = ctrl[(i - 1 + n) % n]
		var p1: Vector2 = ctrl[i]
		var p2: Vector2 = ctrl[(i + 1) % n]
		var p3: Vector2 = ctrl[(i + 2) % n]
		for s in per_seg:
			var t := float(s) / float(per_seg)
			var t2 := t * t
			var t3 := t2 * t
			var pt := 0.5 * (
				(2.0 * p1) +
				(-p0 + p2) * t +
				(2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 +
				(-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			)
			out.append(Vector3(pt.x, 0.0, pt.y))
	return out

static func _shared_mat(col: Color, glow := false, rough := 0.72) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if glow:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.8
	return m

static func build_circuit(parent: Node3D, circuit_id: int) -> Dictionary:
	var d := data(circuit_id)
	var root := Node3D.new()
	parent.add_child(root)

	# --- Lingkungan & Langit ---
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = SKY_SHADER
	sky_mat.set_shader_parameter("top_color", d["sky_top"])
	sky_mat.set_shader_parameter("horizon_color", d["sky_hor"])
	sky_mat.set_shader_parameter("ground_color", d["sky_gnd"])
	sky_mat.set_shader_parameter("sun_tint", d["sun_color"])
	sky_mat.set_shader_parameter("stars", d["stars"])
	sky_mat.set_shader_parameter("cloud_cover", 0.44 if circuit_id != 2 else 0.52)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = d["ambient_color"]
	env.ambient_light_energy = d["ambient_energy"]
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.55 if circuit_id != 2 else 0.9
	env.fog_enabled = true
	env.fog_light_color = d["fog_color"]
	env.fog_density = d["fog_density"]
	we.environment = env
	root.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = d["sun_color"]
	sun.light_energy = d["sun_energy"]
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 90.0
	root.add_child(sun)

	# Tanah luas ringan dengan shader prosedural
	var gmesh := PlaneMesh.new()
	gmesh.size = Vector2(360, 360)
	var gmi := MeshInstance3D.new()
	gmi.mesh = gmesh
	gmi.position = Vector3(24, -0.14, 4)
	gmi.material_override = Lego.ground_mat(int(d["ground_kind"]), d["ground_color"], d["ground_accent"], 0.88)
	gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(gmi)

	# Laut biru khusus sirkuit pantai
	if circuit_id == 0:
		var ocean := MeshInstance3D.new()
		var om := PlaneMesh.new()
		om.size = Vector2(560, 560)
		om.subdivide_width = 24
		om.subdivide_depth = 24
		ocean.mesh = om
		ocean.position = Vector3(24, -1.6, 4)
		var wm := ShaderMaterial.new()
		wm.shader = WATER_SHADER
		wm.set_shader_parameter("wave_amp", 0.14)
		ocean.material_override = wm
		ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ocean)

	# --- Waypoints & Segmen Lintasan ---
	var pts := _smooth_loop(d["points"], 6)
	var n := pts.size()
	var road_mat := _shared_mat(d["road_color"], false, 0.78)
	var kerb_ma := _shared_mat(d["kerb_a"], circuit_id == 2, 0.65)
	var kerb_mb := _shared_mat(d["kerb_b"], circuit_id == 2, 0.65)
	var line_mat := _shared_mat(Color("fff8e1") if circuit_id != 2 else Color("ffe082"), circuit_id == 2, 0.6)

	var boost_pads: Array = []
	var studs: Array = []
	var boost_mat := _shared_mat(Color("00e5ff"), true, 0.3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42 + circuit_id * 17

	for i in n:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % n]
		var diff := b - a
		var seg_len := diff.length()
		var mid := (a + b) * 0.5
		var ang := atan2(diff.x, diff.z)
		var right := Vector3(cos(ang), 0.0, -sin(ang))

		# Aspal / jalan batu
		var rmi := MeshInstance3D.new()
		var rbox := BoxMesh.new()
		rbox.size = Vector3(ROAD_HALF * 2.0, 0.12, seg_len + 0.85)
		rmi.mesh = rbox
		rmi.material_override = road_mat
		rmi.position = mid + Vector3(0, -0.02, 0)
		rmi.rotation.y = ang
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(rmi)

		# Kerb merah-putih / emas-hijau / cyan-magenta di sisi kiri & kanan
		var km := kerb_ma if i % 2 == 0 else kerb_mb
		for sx in [-1.0, 1.0]:
			var kmi := MeshInstance3D.new()
			var kbox := BoxMesh.new()
			kbox.size = Vector3(1.1, 0.24, seg_len + 0.35)
			kmi.mesh = kbox
			kmi.material_override = km
			kmi.position = mid + right * sx * (ROAD_HALF + 0.55) + Vector3(0, 0.08, 0)
			kmi.rotation.y = ang
			kmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(kmi)

		# Garis putus-putus tengah jalan
		if i % 2 == 0:
			var lmi := MeshInstance3D.new()
			var lbox := BoxMesh.new()
			lbox.size = Vector3(0.32, 0.05, seg_len * 0.58)
			lmi.mesh = lbox
			lmi.material_override = line_mat
			lmi.position = mid + Vector3(0, 0.055, 0)
			lmi.rotation.y = ang
			lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(lmi)

		# Boost pad setiap 10 segmen
		if i > 3 and i % 10 == 4:
			var bmi := MeshInstance3D.new()
			var bbox := BoxMesh.new()
			bbox.size = Vector3(3.4, 0.08, 4.2)
			bmi.mesh = bbox
			bmi.material_override = boost_mat
			bmi.position = mid + Vector3(0, 0.07, 0)
			bmi.rotation.y = ang
			bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(bmi)
			boost_pads.append({"pos": mid, "radius": 2.8, "dir": diff.normalized()})

		# Stud koin emas/biru berderet mengikuti racing line
		if i > 2 and i % 4 == 1:
			var side_off := sin(float(i) * 0.7) * 3.0
			var sp := mid + right * side_off + Vector3(0, 0.72, 0)
			var val := 100 if i % 8 == 1 else 10
			var sn := Lego.stud_object(Color("ffd54f") if val >= 100 else Color("eceff1"), true)
			sn.position = sp
			sn.scale = Vector3(1.25, 1.25, 1.25)
			root.add_child(sn)
			studs.append({"node": sn, "pos": sp, "value": val, "taken": false})

		# Dekorasi khas sirkuit di luar lintasan
		if i % 3 == 0:
			var side := 1.0 if (i / 3) % 2 == 0 else -1.0
			var dp := mid + right * side * (ROAD_HALF + 6.5 + rng.randf_range(1.0, 6.0))
			_place_prop(root, dp, circuit_id, rng)

	# --- Gerbang Start / Finish LEGO ---
	var sp0: Vector3 = pts[0]
	var sp1: Vector3 = pts[1]
	var sdir := (sp1 - sp0).normalized()
	var sang := atan2(sdir.x, sdir.z)
	var gate := Node3D.new()
	gate.position = sp0
	gate.rotation.y = sang
	root.add_child(gate)
	for sx in [-1.0, 1.0]:
		Lego.brick(gate, Vector3(sx * (ROAD_HALF + 1.4), 3.6, 0), Vector3(1.6, 7.2, 1.6), d["kerb_a"], true)
	# Papan kotak-kotak hitam-putih
	for ci in 10:
		var cc := Color("111111") if ci % 2 == 0 else Color("ffffff")
		Lego.brick(gate, Vector3(-ROAD_HALF + 0.7 + ci * (ROAD_HALF * 2.0 / 10.0), 6.8, 0), Vector3(1.42, 1.2, 1.2), cc, false)
	# Garis finis catur di aspal
	for ci in 10:
		var fc := Color("ffffff") if ci % 2 == 0 else Color("1a1a1a")
		var fm := MeshInstance3D.new()
		var fb := BoxMesh.new()
		fb.size = Vector3(1.38, 0.05, 1.8)
		fm.mesh = fb
		fm.material_override = _shared_mat(fc, false, 0.6)
		fm.position = Vector3(-ROAD_HALF + 0.7 + ci * 1.4, 0.055, 0)
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gate.add_child(fm)

	return {
		"root": root,
		"data": d,
		"waypoints": pts,
		"boost_pads": boost_pads,
		"studs": studs,
		"start_pos": sp0,
		"start_angle": sang,
	}

static func _place_prop(root: Node3D, pos: Vector3, circuit_id: int, rng: RandomNumberGenerator) -> void:
	if circuit_id == 0:
		# Pohon palem tropis pantai
		var h := rng.randf_range(4.2, 6.4)
		Lego.cyl(root, pos + Vector3(0, h * 0.5, 0), 0.36, h, Color("8d6e63"), false, Vector3.ZERO, 0.24, 0.44, 7)
		for k in 4:
			var ang := k * PI * 0.5 + rng.randf_range(-0.2, 0.2)
			var leaf := Lego.brick(root, pos + Vector3(cos(ang) * 1.4, h + 0.1, sin(ang) * 1.4), Vector3(2.8, 0.24, 0.9), Color("43a047"), false)
			leaf.rotation.y = -ang
			leaf.rotation.z = -0.25
	elif circuit_id == 1:
		# Pohon rimba / tiang batu kuil kuno
		if rng.randf() < 0.32:
			var th := rng.randf_range(3.5, 6.0)
			Lego.brick(root, pos + Vector3(0, th * 0.5, 0), Vector3(1.8, th, 1.8), Color("9e9d89"), false)
			Lego.brick(root, pos + Vector3(0, th + 0.2, 0), Vector3(2.1, 0.4, 2.1), Color("ffb300"), false, true)
		else:
			var h2 := rng.randf_range(3.6, 5.8)
			Lego.brick(root, pos + Vector3(0, h2 * 0.5, 0), Vector3(0.75, h2, 0.75), Color("5d4037"), false)
			Lego.brick(root, pos + Vector3(0, h2 + 0.8, 0), Vector3(3.2, 1.7, 3.2), Color("2e7d32"), false)
			Lego.brick(root, pos + Vector3(0, h2 + 1.9, 0), Vector3(2.0, 1.1, 2.0), Color("43a047"), false)
	else:
		# Gedung kota malam dengan garis neon
		var bh := rng.randf_range(8.0, 20.0)
		var bw := rng.randf_range(5.5, 8.5)
		var nc: Color = [Color("00e5ff"), Color("ff4081"), Color("ffea00"), Color("7c4dff")][rng.randi() % 4]
		Lego.brick(root, pos + Vector3(0, bh * 0.5, 0), Vector3(bw, bh, bw), Color("1e2738"), false)
		Lego.brick(root, pos + Vector3(0, bh - 0.6, 0), Vector3(bw + 0.24, 0.45, bw + 0.24), nc, false, true)
		Lego.brick(root, pos + Vector3(0, 1.6, 0), Vector3(bw + 0.2, 0.26, bw + 0.2), nc, false, true)
