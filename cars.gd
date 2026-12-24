extends RefCounted
## Katalog mobil balap LEGO beserta statistik dan skill unik tiap mobil.

const Lego = preload("res://lego.gd")

const CARS := [
	{
		"id": 0,
		"name": "SPEEDSTER MERAH",
		"short": "SPEEDSTER",
		"color": Color("e53935"),
		"accent": Color("ffca28"),
		"trim": Color("212121"),
		"helmet": Color("ffffff"),
		"max_speed": 34.0,
		"accel": 22.0,
		"handling": 3.0,
		"skill_id": "turbo",
		"skill_name": "TURBO API",
		"skill_desc": "Ledakan kecepatan tinggi selama 2.2 detik",
		"skill_cd": 6.5,
		"skill_color": Color("ff7043"),
		"stat_spd": 92,
		"stat_acc": 80,
		"stat_grp": 72,
	},
	{
		"id": 1,
		"name": "RIMBA 4X4",
		"short": "RIMBA 4X4",
		"color": Color("6d4c41"),
		"accent": Color("8bc34a"),
		"trim": Color("3e2723"),
		"helmet": Color("4e342e"),
		"max_speed": 30.5,
		"accel": 25.0,
		"handling": 3.35,
		"skill_id": "bash",
		"skill_name": "PERISAI BASH",
		"skill_desc": "Kebal benturan & dorong lawan ke samping",
		"skill_cd": 7.0,
		"skill_color": Color("8bc34a"),
		"stat_spd": 76,
		"stat_acc": 92,
		"stat_grp": 90,
	},
	{
		"id": 2,
		"name": "NIGHT WING",
		"short": "NIGHT WING",
		"color": Color("263238"),
		"accent": Color("40c4ff"),
		"trim": Color("11151f"),
		"helmet": Color("1a237e"),
		"max_speed": 33.0,
		"accel": 23.5,
		"handling": 3.15,
		"skill_id": "emp",
		"skill_name": "GELOMBANG EMP",
		"skill_desc": "Kejut listrik memperlambat lawan di sekitar",
		"skill_cd": 8.0,
		"skill_color": Color("40c4ff"),
		"stat_spd": 88,
		"stat_acc": 86,
		"stat_grp": 84,
	},
	{
		"id": 3,
		"name": "ROKET EMAS",
		"short": "ROKET EMAS",
		"color": Color("ffb300"),
		"accent": Color("fff176"),
		"trim": Color("37474f"),
		"helmet": Color("e53935"),
		"max_speed": 32.0,
		"accel": 26.5,
		"handling": 3.4,
		"skill_id": "surge",
		"skill_name": "DRIFT SURGE",
		"skill_desc": "Boost instan + tarik semua stud terdekat",
		"skill_cd": 6.0,
		"skill_color": Color("ffd54f"),
		"stat_spd": 82,
		"stat_acc": 96,
		"stat_grp": 92,
	},
]

static func count() -> int:
	return CARS.size()

static func data(id: int) -> Dictionary:
	return CARS[clampi(id, 0, CARS.size() - 1)]

## Membangun model 3D mobil balap LEGO prosedural dengan roda & api knalpot.
static func build_car(parent: Node3D, car_id: int) -> Dictionary:
	var d := data(car_id)
	var col: Color = d["color"]
	var acc: Color = d["accent"]
	var trim: Color = d["trim"]
	var helm: Color = d["helmet"]

	var root := Node3D.new()
	parent.add_child(root)

	var body := Node3D.new()
	root.add_child(body)

	# Sasis utama rendah khas mobil balap LEGO (mengahadap +Z)
	if car_id == 1:
		# SUV / Jeep off-road gagah ala petualang rimba
		Lego.brick(body, Vector3(0, 0.56, 0.0), Vector3(2.05, 0.52, 3.65), trim, false)
		Lego.brick(body, Vector3(0, 0.94, 0.1), Vector3(1.92, 0.48, 3.35), col, true)
		Lego.brick(body, Vector3(0, 1.38, -0.35), Vector3(1.76, 0.54, 1.95), col.darkened(0.12), true)
		# Rollbar & rak atap emas
		Lego.brick(body, Vector3(0, 1.68, -0.4), Vector3(1.5, 0.14, 1.4), acc, false)
		# Bumper depan kokoh
		Lego.brick(body, Vector3(0, 0.62, 1.92), Vector3(2.15, 0.32, 0.36), acc, false)
		# Ban cadangan belakang
		Lego.cyl(body, Vector3(0, 1.05, -1.78), 0.46, 0.28, Color("1b1b1b"), false, Vector3(PI * 0.5, 0, 0), -1.0, -1.0, 12)
	elif car_id == 2:
		# Night Wing: mobil Batman ramping bersayap
		Lego.brick(body, Vector3(0, 0.46, 0.0), Vector3(2.0, 0.36, 4.1), trim, false)
		Lego.brick(body, Vector3(0, 0.72, -0.1), Vector3(1.76, 0.38, 3.4), col, true)
		Lego.brick(body, Vector3(0, 0.64, 1.65), Vector3(1.1, 0.26, 1.15), col.lightened(0.08), false)
		# Sayap belakang ganda ala kelelawar
		for sx in [-1.0, 1.0]:
			var fin = Lego.brick(body, Vector3(sx * 0.86, 1.12, -1.45), Vector3(0.14, 0.82, 1.15), col, false)
			fin.rotation.x = -0.26
			Lego.brick(body, Vector3(sx * 0.86, 1.5, -1.52), Vector3(0.16, 0.1, 1.0), acc, false, true)
	else:
		# Mobil balap formula / GT LEGO (Speedster & Roket Emas)
		Lego.brick(body, Vector3(0, 0.44, 0.0), Vector3(1.96, 0.32, 3.9), trim, false)
		Lego.brick(body, Vector3(0, 0.72, -0.1), Vector3(1.8, 0.4, 3.25), col, true)
		# Hidung aerodinamis + splitter depan
		Lego.brick(body, Vector3(0, 0.62, 1.58), Vector3(1.36, 0.26, 1.02), col, false)
		Lego.brick(body, Vector3(0, 0.36, 2.0), Vector3(2.08, 0.12, 0.42), acc, false)
		# Side pods kiri/kanan + garis balap tengah
		for sx in [-1.0, 1.0]:
			Lego.brick(body, Vector3(sx * 0.96, 0.58, -0.12), Vector3(0.32, 0.3, 1.9), acc, false)
		Lego.brick(body, Vector3(0, 0.94, 0.45), Vector3(0.42, 0.06, 2.4), acc, false)
		# Spoiler belakang lebar
		for sx in [-0.62, 0.62]:
			Lego.brick(body, Vector3(sx, 1.08, -1.62), Vector3(0.14, 0.48, 0.32), trim, false)
		Lego.brick(body, Vector3(0, 1.32, -1.66), Vector3(2.08, 0.12, 0.52), acc, false)

	# Kaca kokpit & helm pembalap LEGO
	Lego.brick(body, Vector3(0, 1.06, 0.32), Vector3(1.06, 0.3, 0.52), Color("80d8ff"), false)
	Lego.cyl(body, Vector3(0, 1.18, -0.22), 0.32, 0.36, helm, false, Vector3.ZERO, -1.0, -1.0, 12)
	Lego.brick(body, Vector3(0, 1.2, 0.08), Vector3(0.38, 0.16, 0.12), Color("111111"), false)

	# Lampu depan & lampu rem belakang (menyala)
	for sx in [-0.62, 0.62]:
		Lego.brick(body, Vector3(sx, 0.66, 1.96), Vector3(0.34, 0.18, 0.1), Color("fff9c4"), false, true)
		Lego.brick(body, Vector3(sx, 0.72, -1.84), Vector3(0.36, 0.16, 0.1), Color("ff1744"), false, true)
		# Pipa knalpot kembar
		Lego.cyl(body, Vector3(sx * 0.55, 0.48, -1.96), 0.12, 0.32, Color("90a4ae"), false, Vector3(PI * 0.5, 0, 0), -1.0, -1.0, 8)

	# 4 Roda LEGO tebal
	var wheels: Array = []
	var wr := 0.46 if car_id == 1 else 0.38
	var wy := wr
	var wz_f := 1.26
	var wz_b := -1.24
	var wx := 1.12
	for pos in [Vector3(-wx, wy, wz_f), Vector3(wx, wy, wz_f), Vector3(-wx, wy, wz_b), Vector3(wx, wy, wz_b)]:
		var wnode := Node3D.new()
		wnode.position = pos
		root.add_child(wnode)
		Lego.cyl(wnode, Vector3.ZERO, wr, 0.38, Color("1a1a1a"), false, Vector3(0, 0, PI * 0.5), -1.0, -1.0, 12)
		Lego.cyl(wnode, Vector3(0.2 if pos.x > 0 else -0.2, 0, 0), wr * 0.52, 0.08, acc, false, Vector3(0, 0, PI * 0.5), -1.0, -1.0, 8)
		wheels.append(wnode)

	# Api boost knalpot (menyala saat turbo / boost pad)
	var flame := MeshInstance3D.new()
	var fc := CylinderMesh.new()
	fc.top_radius = 0.02
	fc.bottom_radius = 0.32
	fc.height = 1.6
	fc.radial_segments = 8
	flame.mesh = fc
	var fm := StandardMaterial3D.new()
	fm.albedo_color = d["skill_color"]
	fm.emission_enabled = true
	fm.emission = d["skill_color"]
	fm.emission_energy_multiplier = 3.0
	flame.material_override = fm
	flame.rotation_degrees = Vector3(-90, 0, 0)
	flame.position = Vector3(0, 0.48, -2.85)
	flame.visible = false
	body.add_child(flame)

	# Perisai / gelombang skill (muncul saat skill aktif)
	var aura := MeshInstance3D.new()
	var am := SphereMesh.new()
	am.radius = 2.6
	am.height = 2.6
	aura.mesh = am
	var amt := StandardMaterial3D.new()
	var sc: Color = d["skill_color"]
	amt.albedo_color = Color(sc.r, sc.g, sc.b, 0.28)
	amt.emission_enabled = true
	amt.emission = sc
	amt.emission_energy_multiplier = 2.0
	amt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aura.material_override = amt
	aura.position = Vector3(0, 0.9, 0)
	aura.visible = false
	root.add_child(aura)

	return {
		"root": root,
		"body": body,
		"wheels": wheels,
		"flame": flame,
		"aura": aura,
		"data": d,
	}
