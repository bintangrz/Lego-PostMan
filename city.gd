extends RefCounted
## Kota Malam (nuansa LEGO Batman) & Dermaga.

const Lego = preload("res://lego.gd")

static func build(w) -> void:
	# Gedung-gedung baris barat & timur
	var west = [
		[20, -64, 12, 12, 10, Color("37474f")],
		[20, -47, 12, 14, 14, Color("455a64")],
		[20, -29, 12, 12, 9, Color("4e342e")],
		[20, -11, 12, 12, 12, Color("263238")],
		[20, 8, 12, 14, 10, Color("37474f")],
	]
	var east = [
		[54, -66, 12, 10, 12, Color("283593")],
		[54, -44, 12, 12, 11, Color("1a237e")],  # Menara simbal
		[54, -8, 12, 12, 13, Color("37474f")],
		[54, 8, 12, 10, 9, Color("4e342e")],
	]
	for b in west:
		_building(w, b[0], b[1], b[2], b[3], b[4], b[5], Color("ffe082"))
	for b in east:
		_building(w, b[0], b[1], b[2], b[3], b[4], b[5], Color("b3e5fc") if b[1] == -44 else Color("ffe082"))
	# Simbal kelelawar di puncak menara
	Lego.brick(w, Vector3(54, 12.4, -45), Vector3(0.5, 2.8, 0.5), Color("212121"), false)
	var disc = MeshInstance3D.new()
	var dc = CylinderMesh.new()
	dc.top_radius = 1.9
	dc.bottom_radius = 1.9
	dc.height = 0.25
	dc.radial_segments = 24
	disc.mesh = dc
	disc.material_override = Lego.mat(Color("ffe082"), true)
	disc.rotation_degrees.x = 90
	disc.position = Vector3(54, 14.4, -45)
	w.add_child(disc)
	Lego.brick(w, Vector3(54, 14.4, -44.82), Vector3(0.42, 1.05, 0.06), Color("212121"), false)
	for sx in [-1, 1]:
		var wing = Lego.brick(w, Vector3(54 + sx * 0.72, 14.55, -44.82), Vector3(1.15, 0.32, 0.06), Color("212121"), false)
		wing.rotation.z = sx * 0.55
	Lego.brick(w, Vector3(54, 14.02, -44.82), Vector3(0.75, 0.26, 0.06), Color("212121"), false)
	# Sorotan lampu langit (Bat-Signal Searchlight)
	var search_beam = MeshInstance3D.new()
	var scone = CylinderMesh.new()
	scone.top_radius = 4.2
	scone.bottom_radius = 0.9
	scone.height = 28.0
	scone.radial_segments = 18
	search_beam.mesh = scone
	var smat = StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.93, 0.55, 0.16)
	smat.emission_enabled = true
	smat.emission = Color("ffe082")
	smat.emission_energy_multiplier = 1.4
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	search_beam.material_override = smat
	search_beam.position = Vector3(51.0, 27.0, -45.0)
	search_beam.rotation_degrees = Vector3(0, 0, 14)
	w.add_child(search_beam)

	# ---------- Jalan Raya Kota Malam: marka kuning, zebra cross, dan trotoar ----------
	for gz in range(-76, 26, 6):
		Lego.brick(w, Vector3(37.0, 0.03, float(gz)), Vector3(0.28, 0.04, 2.8), Color("ffca28"), false)
	# Zebra cross di persimpangan utama & depan alun-alun
	for cz in [-36.0, -14.0, 12.0]:
		for s in range(-3, 4):
			Lego.brick(w, Vector3(37.0 + s * 1.4, 0.032, cz), Vector3(0.78, 0.04, 2.2), Color("eceff1"), false)
	# Pembatas trotoar kiri & kanan jalan utama
	for sx in [27.2, 46.8]:
		Lego.brick(w, Vector3(sx, 0.14, -26.0), Vector3(0.45, 0.28, 108.0), Color("78909c"), false)
	# Kanopi toko bergaris di fasad KAFE, TOKO, dan ARCADE
	for aw in [[26.6, -29.0, Color("e53935"), Color("ffffff")], [26.6, 8.0, Color("ff9800"), Color("fff8e1")], [47.4, 8.0, Color("00897b"), Color("e0f2f1")]]:
		var ax: float = aw[0]
		var az: float = aw[1]
		for si in 5:
			var sc: Color = aw[2] if si % 2 == 0 else aw[3]
			var slat = Lego.brick(w, Vector3(ax, 3.3, az - 2.4 + si * 1.2), Vector3(1.9, 0.14, 1.15), sc, false)
			slat.rotation.z = -0.25 if ax < 37.0 else 0.25
	# Jejak stud emas dari persimpangan Boss -> Gudang & Peti Emas Dermaga
	for zi in range(-8, 18, 4):
		w.add_stud(Vector3(44.5 + (zi + 8) * 0.25, 0.55, float(zi)), "gold" if zi % 8 == 0 else "silver")

	# Build spot tangga ke atap menara
	w.add_build("ramp", Vector3(54, 0, -19.5))
	w.add_artifact(1, "Berlian", "diamond", Vector3(54, 5.95, -36))
	# Petunjuk arah: panah LEGO di lantai menuju build spot
	for i in 4:
		Lego.brick(w, Vector3(46 + i * 2.0, 0.07, -19.5), Vector3(0.8, 0.1, 1.6), Color("ffd54f"), false)

	# Lampu jalan & properti kota (sebagian menyala hangat)
	for li in [Vector3(33, 0, -34), Vector3(41, 0, -34), Vector3(33, 0, -8), Vector3(41, 0, -8),
			Vector3(33, 0, 18), Vector3(41, 0, 18), Vector3(31, 0, -52), Vector3(43, 0, -52)]:
		w.add_lamp(li, li.z == -34 or li.z == -8 or li.z == -52)
	for hx in [-26.0, -6.0, 10.0]:
		Lego.brick(w, Vector3(33.6, 0.25, hx), Vector3(0.3, 0.5, 0.3), Color("e53935"), false)
		Lego.brick(w, Vector3(33.6, 0.55, hx), Vector3(0.18, 0.16, 0.18), Color("b71c1c"), false)

	# ---------- Neon, billboard, dan detail gedung ----------
	# Papan neon raksasa di fasad gedung menghadap jalan
	var signs_w = [["HOTEL", -64.0, 6.0, Color("ff4081")], ["BANK", -47.0, 5.6, Color("40c4ff")],
		["ARCADE", -29.0, 5.6, Color("ffd740")], ["POLISI", -11.0, 6.4, Color("69f0ae")],
		["KAFE", 8.0, 5.4, Color("ffab40")]]
	for s in signs_w:
		w.add_sign(s[0], Vector3(25.84, s[2], s[1]), 0.8, s[3], -PI / 2.0, true)
	var signs_e = [["KLUB", -66.0, 7.2, Color("e040fb")], ["MENARA", -44.0, 6.6, Color("80d8ff")],
		["NEON", -8.0, 7.4, Color("ff4081")], ["TOKO", 8.0, 5.6, Color("ffd740")]]
	for s in signs_e:
		w.add_sign(s[0], Vector3(48.16, s[2], s[1]), 0.8, s[3], PI / 2.0, true)
	# Neon vertikal & lampu remang di sela gedung
	var neon_cols = [Color("ff1744"), Color("00e5ff"), Color("ffea00"), Color("76ff03"), Color("e040fb"), Color("ff9100")]
	for k in 10:
		var wz = -72.0 + k * 10.4
		var sx = 26.1 if k % 2 == 0 else 47.9
		Lego.brick(w, Vector3(sx, 2.4 + (k % 3) * 1.1, wz + 3.6), Vector3(0.14, 2.2, 0.3), neon_cols[k % 6], false, true).rotation.y = 0.0
		Lego.brick(w, Vector3(sx + (0.1 if k % 2 == 0 else -0.1), 1.15, wz + 5.2), Vector3(0.34, 0.34, 0.34), neon_cols[(k + 2) % 6], false, true)
	# Tiang listrik & kabel jalan
	for k in 6:
		var lz = -78.0 + k * 13.0
		Lego.solid(w, Vector3(29.2, 3.0, lz), Vector3(0.24, 6.0, 0.24), Color("263238"))
		Lego.brick(w, Vector3(29.2, 5.9, lz), Vector3(1.5, 0.16, 0.2), Color("37474f"), false)
		Lego.brick(w, Vector3(28.6, 5.85, lz), Vector3(0.24, 0.28, 0.24), Color("fff59d"), false, true)
	# Ventilasi uap & genangan neon di trotoar
	for k in 5:
		var gz = -58.0 + k * 15.0
		Lego.brick(w, Vector3(39.0 + (k % 2) * 2.4, 0.2, gz), Vector3(1.3, 0.06, 1.3), Color("4dd0e1"), false, true).rotation.y = k * 0.4
		Lego.brick(w, Vector3(39.0 + (k % 2) * 2.4, 0.22, gz), Vector3(0.8, 0.05, 0.3), Color("ffffff"), false, true).rotation.y = k * 0.4
	# Tandon air & antena di atap
	for b in [[20, -64, 10], [54, -8, 13], [20, -11, 12]]:
		var rx: float = b[0] + 2.5
		var rz: float = b[1] - 2.5
		var ry: float = b[2] + 0.3
		Lego.cyl(w, Vector3(rx, ry + 1.0, rz), 0.9, 1.7, Color("6d4c41"), false, Vector3.ZERO, -1.0, -1.0, 14)
		Lego.cyl(w, Vector3(rx, ry + 1.95, rz), 1.0, 0.3, Color("4e342e"), false, Vector3.ZERO, 0.2, 1.0, 14)
		for a in 4:
			var ang = a * PI * 0.5 + 0.4
			Lego.brick(w, Vector3(rx + cos(ang) * 0.62, ry + 0.15, rz + sin(ang) * 0.62), Vector3(0.14, 0.5, 0.14), Color("37474f"), false)
	# Billboard elektronik raksasa di atas gedung barat
	Lego.brick(w, Vector3(20, 15.2, -47), Vector3(9.6, 2.2, 0.3), Color("11151f"), false)
	Lego.brick(w, Vector3(20, 15.2, -46.82), Vector3(8.8, 1.6, 0.1), Color("e040fb"), false, true)
	w.add_sign("KOTA MALAM", Vector3(20, 15.2, -46.66), 0.82, Color("ffffff"), 0.0, false)

	# Kendaraan & benda bisa dipukul
	w.add_breakable(Vector3(31.8, 0, -18), "car", Color("1565c0"), 6, 3)
	w.add_breakable(Vector3(42.2, 0, 4), "car", Color("c62828"), 6, 3)
	w.add_breakable(Vector3(31.8, 0, 14), "car", Color("f9a825"), 6, 3)
	w.add_breakable(Vector3(36, 0, -46), "crate", Color("a1662f"), 2, 1)
	w.add_breakable(Vector3(38.5, 0, 10), "pot", Color("d2691e"), 1, 0)
	w.add_breakable(Vector3(27, 0, 2), "bench", Color("8d6e63"), 2, 0)
	w.add_breakable(Vector3(47, 0, -20), "statue", Color("616161"), 3, 2)

	# Studs di jalanan & gang
	for i in 16:
		w.add_stud(Vector3(35.0 + (i % 3) * 2.0, 0.5, -70 + i * 6.0), "gold" if i % 5 == 2 else "silver")
	for i in 10:
		w.add_stud(Vector3(28.5 + (i % 4) * 5.5, 0.5, -38.0 + (i / 4) * 18.0), "gold" if i % 4 == 0 else "silver")
	for p in [Vector3(54, 5.95, -38.5), Vector3(51.5, 5.95, -34.5), Vector3(56.5, 5.95, -34.5)]:
		w.add_stud(p, "gold")
	w.add_stud(Vector3(54, 5.95, -33.8), "blue")

	# Dermaga & gudang terbuka (Topeng Kuno di dalam peti emas)
	for i in 6:
		Lego.brick(w, Vector3(50 + (i % 2) * 6, 0.06, 27 + i * 2.0), Vector3(6.6, 0.16, 2.2), Color("8d6e63"), false)
	Lego.solid(w, Vector3(51, 0.1, 32), Vector3(8, 0.3, 10), Color("795548"), true)
	for px in [46.6, 55.4]:
		Lego.solid(w, Vector3(px, 0.7, 30), Vector3(0.3, 1.4, 0.3), Color("5d4037"), false)
	w.add_lamp(Vector3(51, 0.25, 36), true)
	w.add_lamp(Vector3(62, 0.25, 34), true)
	# ---------- Kapal kargo, kontainer, dan derek pelabuhan ----------
	# Badan kapal di sisi utara dermaga (di atas air)
	var hull_c = Color("1a237e")
	var hull_r = Color("b71c1c")
	Lego.brick(w, Vector3(72, -0.9, 47.5), Vector3(24.0, 1.2, 8.0), hull_r, false)
	Lego.brick(w, Vector3(72, 0.55, 47.5), Vector3(25.0, 2.2, 9.2), hull_c, false)
	Lego.brick(w, Vector3(72, 1.72, 47.5), Vector3(25.4, 0.28, 9.6), Color("eceff1"), false)
	Lego.brick(w, Vector3(84.4, 1.4, 47.5), Vector3(1.6, 1.6, 6.0), hull_c.darkened(0.2), false).rotation.z = 0.22
	Lego.brick(w, Vector3(60.6, 2.0, 47.5), Vector3(1.0, 0.5, 6.6), Color("ffd54f"), false)
	for k in 5:
		var cx = 64.0 + (k % 3) * 4.4
		var cz = 45.6 + (k % 2) * 3.6
		var cc = [Color("e53935"), Color("43a047"), Color("1e88e5"), Color("fdd835"), Color("fb8c00")][k]
		if k < 3:
			Lego.brick(w, Vector3(cx, 3.0, cz), Vector3(4.0, 2.2, 2.8), cc, false)
			Lego.brick(w, Vector3(cx, 3.0, cz + 1.42), Vector3(3.4, 1.8, 0.08), cc.lightened(0.25), false)
			if k == 1:
				Lego.brick(w, Vector3(cx, 5.2, cz), Vector3(4.0, 2.2, 2.8), Color("8e24aa"), false)
	# Jembatan komando kapal
	Lego.brick(w, Vector3(82.0, 3.6, 47.5), Vector3(5.2, 3.6, 6.4), Color("eceff1"), false)
	Lego.brick(w, Vector3(82.0, 5.55, 47.5), Vector3(5.6, 0.34, 6.8), Color("b0bec5"), false)
	Lego.brick(w, Vector3(84.64, 4.5, 47.5), Vector3(0.14, 1.0, 4.6), Color("4fc3f7"), false, true)
	Lego.cyl(w, Vector3(80.4, 6.7, 47.5), 0.7, 2.2, Color("fdd835"), false, Vector3.ZERO, 0.56, 0.72, 14)
	Lego.cyl(w, Vector3(80.4, 7.35, 47.5), 0.72, 0.4, Color("c62828"), false, Vector3.ZERO, -1.0, -1.0, 14)
	Lego.cyl(w, Vector3(82.4, 8.0, 47.5), 0.1, 4.2, Color("cfd8dc"), false, Vector3.ZERO, 0.05, 0.1, 8)
	Lego.brick(w, Vector3(82.4, 9.9, 48.0), Vector3(0.2, 0.2, 1.1), Color("ff5252"), false, true)
	w.add_sign("KARGO LEGO", Vector3(72, 1.75, 43.42), 0.62, Color("ffd54f"), PI, false)
	# Derek pelabuhan
	var crane_c = Color("ffb300")
	for sx in [-2.0, 2.0]:
		for sz in [-1.6, 1.6]:
			Lego.solid(w, Vector3(62 + sx, 3.6, 35 + sz), Vector3(0.34, 7.2, 0.34), crane_c)
			Lego.brick(w, Vector3(62 + sx, 0.22, 35 + sz), Vector3(0.7, 0.44, 0.7), Color("37474f"), false)
		Lego.brick(w, Vector3(62 + sx, 3.4, 35), Vector3(0.2, 0.2, 3.6), crane_c.darkened(0.2), false)
	Lego.brick(w, Vector3(62, 7.3, 35), Vector3(4.8, 0.36, 4.0), crane_c, false)
	Lego.solid(w, Vector3(62, 9.0, 35), Vector3(3.2, 3.2, 3.0), Color("f9a825"))
	Lego.brick(w, Vector3(62, 10.72, 35), Vector3(3.6, 0.24, 3.4), Color("37474f"), false)
	Lego.brick(w, Vector3(62, 10.85, 32.4), Vector3(1.1, 0.9, 2.2), Color("4fc3f7"), false, true)
	# Lengan derek memanjang ke arah kapal
	var jib = Lego.brick(w, Vector3(66.0, 11.4, 40.0), Vector3(0.5, 0.5, 15.0), crane_c, false)
	jib.rotation.x = 0.1
	Lego.brick(w, Vector3(73.0, 12.1, 45.8), Vector3(0.1, 5.4, 0.1), Color("263238"), false)
	Lego.brick(w, Vector3(73.0, 9.3, 45.8), Vector3(0.3, 0.5, 0.3), Color("263238"), false)
	Lego.brick(w, Vector3(73.0, 8.65, 45.8), Vector3(3.8, 1.0, 2.4), Color("43a047"), false)
	Lego.brick(w, Vector3(73.0, 2.6, 35.5), Vector3(0.5, 0.5, 0.5), Color("ff1744"), false, true)
	# Kontainer & tumpukan peti di dermaga
	var cont_cols = [Color("c62828"), Color("1565c0"), Color("2e7d32"), Color("f9a825"), Color("6a1b9a"), Color("00838f")]
	for k in 7:
		var bx = 84.0 + (k % 2) * 4.6
		var bz = 32.2 + (k / 2) * 2.9
		var by = 1.3 + (1 if k == 2 or k == 5 else 0) * 2.7
		var cc2 = cont_cols[k % cont_cols.size()]
		Lego.solid(w, Vector3(bx, by, bz), Vector3(4.0, 2.5, 2.5) if k < 2 else Vector3(4.0, 2.5, 2.5), cc2, false)
		Lego.brick(w, Vector3(bx, by, bz + 1.28), Vector3(3.4, 2.0, 0.08), cc2.lightened(0.22), false)
		for rr in 3:
			Lego.brick(w, Vector3(bx - 1.2 + rr * 1.2, by, bz + 1.33), Vector3(0.12, 2.1, 0.06), cc2.darkened(0.22), false)
	# Atap & kerangka gudang (visual, tanpa atap fisika agar kamera lega)
	for gx in [46.8, 59.2]:
		for gz in [13.6, 26.4]:
			Lego.solid(w, Vector3(gx, 3.0, gz), Vector3(0.44, 6.0, 0.44), Color("455a64"))
	Lego.brick(w, Vector3(53.0, 6.2, 20.0), Vector3(13.4, 0.36, 13.6), Color("607d8b"), false)
	Lego.brick(w, Vector3(50.2, 6.42, 20.0), Vector3(3.4, 0.12, 13.2), Color("78909c"), true)
	Lego.brick(w, Vector3(55.8, 6.42, 20.0), Vector3(3.4, 0.12, 13.2), Color("78909c"), true)
	Lego.brick(w, Vector3(53.0, 6.75, 26.3), Vector3(13.6, 0.6, 0.5), Color("b71c1c"), false)
	Lego.brick(w, Vector3(53.0, 5.4, 26.28), Vector3(12.0, 0.3, 0.2), Color("ffca28"), false, true)
	w.add_sign("GUDANG", Vector3(53.0, 5.95, 27.05), 0.6, Color("ffe082"), 0.0, false)
	# Lampu gudang & peti tambahan di dermaga
	# Lampu dermaga, bollard tambatan & suar tepi laut
	for bx in range(48, 96, 8):
		Lego.cyl(w, Vector3(float(bx), 0.38, 39.8), 0.26, 0.72, Color("37474f"), false, Vector3.ZERO, -1.0, -1.0, 10)
		Lego.cyl(w, Vector3(float(bx), 0.76, 39.8), 0.34, 0.12, Color("ffca28"), true, Vector3.ZERO, -1.0, -1.0, 10)
	for lp in [Vector3(47.2, 3.6, 26.6), Vector3(58.8, 3.6, 26.6)]:
		Lego.brick(w, Vector3(lp.x, lp.y, lp.z), Vector3(0.34, 0.5, 0.34), Color("fff3b0"), false, true)
		w.add_light(Vector3(lp.x, lp.y - 0.2, lp.z + 0.5), Color("ffcc80"), 1.1, 8.0)
	for k in 4:
		Lego.brick(w, Vector3(71.0 + k * 1.3, 0.4, 38.6), Vector3(1.1, 0.8, 1.1), Color("8d6e63") if k % 2 == 0 else Color("a1662f"), false).rotation.y = k * 0.2
	w.add_breakable(Vector3(53, 0, 20), "gold_crate", Color("ffb300"), 8, 4, 2)
	w.add_artifact(2, "Topeng Kuno", "mask", Vector3(53, 1.6, 20), true)
	w.add_breakable(Vector3(48, 0, 18), "crate", Color("8d6e63"), 2, 0)
	w.add_breakable(Vector3(57, 0, 22), "barrel", Color("6d4c41"), 2, 0)
	w.add_breakable(Vector3(49.5, 0, 24), "barrel", Color("6d4c41"), 2, 0)
	w.add_breakable(Vector3(58, 0, 17), "crate", Color("a1662f"), 2, 1)
	w.add_tree(Vector3(46.6, 0, 14.5), 2.3, true)
	w.add_tree(Vector3(60.2, 0, 12.5), 2.2, true)
	for p in [Vector3(48, 0.5, 22), Vector3(50, 0.5, 17), Vector3(56, 0.5, 25), Vector3(51, 0.5, 29), Vector3(51, 0.5, 33)]:
		w.add_stud(p, "gold" if p.y > 0 and int(p.x + p.z) % 5 == 0 else "silver")
	for i in 8:
		w.add_stud(Vector3(46.5 + i * 1.8, 0.5, 15.5 + (i % 2) * 2.5), "gold" if i % 3 == 0 else "silver")

	# Musuh kota & bos badut
	w.enemy_spawns.append({"pos": Vector3(37, 0, -32), "kind": "thug", "radius": 5.0})
	w.enemy_spawns.append({"pos": Vector3(34, 0, 6), "kind": "thug", "radius": 4.5})
	w.enemy_spawns.append({"pos": Vector3(42, 0, 16), "kind": "thug", "radius": 4.0})
	w.enemy_spawns.append({"pos": Vector3(52, 0, 8), "kind": "thug", "radius": 4.0})
	w.boss_spawn = Vector3(40, 0, -14)

static func _building(w, x: float, z: float, bw: float, bd: float, bh: float, color: Color, lit: Color) -> void:
	Lego.solid(w, Vector3(x, bh / 2.0, z), Vector3(bw, bh, bd), color, false)
	Lego.brick(w, Vector3(x, bh + 0.16, z), Vector3(bw + 0.5, 0.32, bd + 0.5), color.darkened(0.3), false)
	# Detail atap
	Lego.brick(w, Vector3(x + bw * 0.22, bh + 0.9, z - bd * 0.15), Vector3(bw * 0.34, 1.2, bd * 0.34), color.lightened(0.1), false)
	Lego.brick(w, Vector3(x - bw * 0.25, bh + 0.8, z + bd * 0.2), Vector3(1.0, 1.0, 1.0), color.darkened(0.15), false)
	# Jendela menyala (MultiMesh, hemat draw call)
	var pts = []
	var step_x = 1.9
	var step_y = 2.0
	var nx = int((bw - 1.2) / step_x)
	var nz = int((bd - 1.2) / step_x)
	var ny = int((bh - 2.2) / step_y)
	for iy in ny:
		var py = 1.75 + iy * step_y
		for ix in nx:
			var px = x - bw / 2.0 + 1.2 + ix * step_x + (bw - 1.2 - (nx - 1) * step_x) / 2.0
			pts.append(Transform3D(Basis(), Vector3(px, py, z + bd / 2.0 + 0.04)))
			pts.append(Transform3D(Basis(), Vector3(px, py, z - bd / 2.0 - 0.04)))
		for iz in nz:
			var pz = z - bd / 2.0 + 1.2 + iz * step_x + (bd - 1.2 - (nz - 1) * step_x) / 2.0
			pts.append(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x + bw / 2.0 + 0.04, py, pz)))
			pts.append(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x - bw / 2.0 - 0.04, py, pz)))
	if pts.is_empty():
		return
	var box = BoxMesh.new()
	box.size = Vector3(0.8, 0.9, 0.07)
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box
	mm.instance_count = pts.size()
	for i in pts.size():
		mm.set_instance_transform(i, pts[i])
	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Lego.mat(lit, true)
	w.add_child(mmi)
