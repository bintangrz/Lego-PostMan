extends RefCounted
## Rimba & Kuil Kuno (nuansa LEGO Indiana Jones).

const Lego = preload("res://lego.gd")

static func build(w) -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 11
	# Pepohonan rimba
	for p in [Vector3(-45, 0, 10), Vector3(-56, 0, 18), Vector3(-30, 0, 14), Vector3(-24, 0, 23),
			Vector3(-50, 0, 26), Vector3(-13, 0, 19), Vector3(-40, 0, 24), Vector3(-59, 0, 8),
			Vector3(-34, 0, 27), Vector3(-12, 0, 26), Vector3(-60, 0, 28), Vector3(-27, 0, -7),
			Vector3(-56, 0, -8), Vector3(-48, 0, -16), Vector3(-60, 0, -28), Vector3(-15, 0, -12),
			Vector3(-13, 0, -28), Vector3(-18, 0, -47), Vector3(-52, 0, -34), Vector3(-59, 0, -52),
			Vector3(-22, 0, -65), Vector3(-46, 0, -70), Vector3(-59, 0, -68), Vector3(-29, 0, -72),
			Vector3(-14, 0, -58), Vector3(-12, 0, -72)]:
		w.add_tree(p, rng.randf_range(2.6, 4.2), rng.randf() < 0.35)
	# Semak & bunga
	for i in 70:
		var x = rng.randf_range(-61.0, -11.5)
		var z = rng.randf_range(-76.0, 28.5)
		if z > -3.6 and z < 3.6:
			continue
		if x > -51.0 and x < -25.0 and z > -60.0 and z < -31.0:
			continue
		if i % 3 == 0:
			Lego.brick(w, Vector3(x, 0.15, z), Vector3(0.12, 0.3, 0.12), Color("2e7d32"), false)
			Lego.brick(w, Vector3(x, 0.38, z), Vector3(0.3, 0.16, 0.3), [Color("f06292"), Color("fff176"), Color("ffffff"), Color("ba68c8")][i % 4], false)
		else:
			Lego.brick(w, Vector3(x, 0.22, z), Vector3(0.7, 0.44, 0.7), Color("43a047"), false)
	# Gapura batu sebelum kuil
	for px in [-20.5, -15.5]:
		Lego.solid(w, Vector3(px, 1.6, -8.0), Vector3(0.8, 3.2, 0.8), Color("9e9d89"))
	Lego.brick(w, Vector3(-18, 3.5, -8.0), Vector3(5.6, 0.7, 1.0), Color("7a7a6d"))
	Lego.brick(w, Vector3(-18, 3.9, -8.0), Vector3(3.6, 0.3, 0.8), Color("a1662f"))
	# Jembatan (build spot)
	w.add_build("bridge", Vector3(-18, 0, 4.6))
	for i in 4:
		w.add_stud(Vector3(-18 + (i - 1.5) * 1.2, 0.5, 4.0 + (i % 2) * 1.4), "silver")

	# ---------- Jalur Batu Petualangan Rimba (mengarahkan pemain ke jembatan -> kuil) ----------
	var path_pts = [
		Vector3(-11.0, 0.03, 5.2), Vector3(-13.2, 0.03, 5.0), Vector3(-15.5, 0.03, 4.8),
		# Seberang sungai -> gerbang kuil
		Vector3(-18.0, 0.03, -4.8), Vector3(-18.0, 0.03, -7.2), Vector3(-18.5, 0.03, -9.8),
		Vector3(-19.8, 0.03, -12.6), Vector3(-21.8, 0.03, -15.4), Vector3(-24.2, 0.03, -18.2),
		Vector3(-26.8, 0.03, -21.0), Vector3(-29.5, 0.03, -23.8), Vector3(-32.2, 0.03, -26.4),
		Vector3(-35.0, 0.03, -29.0), Vector3(-37.2, 0.03, -31.8),
		# Cabang batu kecil menuju tuas merah di kanan gerbang
		Vector3(-34.2, 0.03, -33.2), Vector3(-31.2, 0.03, -33.7), Vector3(-28.6, 0.03, -34.0),
	]
	for pi in path_pts.size():
		var pp: Vector3 = path_pts[pi]
		var st_col = Color("c5b898") if pi % 2 == 0 else Color("a89c7c")
		var slab = Lego.brick(w, pp, Vector3(2.4 + (pi % 2) * 0.4, 0.07, 1.9 + ((pi + 1) % 2) * 0.35), st_col, false)
		slab.rotation.y = sin(pi * 1.1) * 0.16
		# Batu kecil di tepi jalur agar terasa organik
		Lego.brick(w, pp + Vector3(1.45 * (1.0 if pi % 2 == 0 else -1.0), 0.05, 0.4), Vector3(0.55, 0.12, 0.5), Color("7a7968"), false)
		if pi % 2 == 0 and pi < path_pts.size() - 2:
			w.add_stud(pp + Vector3(0, 0.52, 0), "gold" if pi % 4 == 0 else "silver")
	# Obor penanda awal jalur rimba & dekat jembatan
	w.add_brazier(Vector3(-12.2, 0, 6.8), 0.62)
	w.add_brazier(Vector3(-15.8, 0, 6.6), 0.62)
	w.add_brazier(Vector3(-15.5, 0, -5.2), 0.62)
	w.add_brazier(Vector3(-20.5, 0, -5.2), 0.62)
	w.add_sign("KUIL KUNO", Vector3(-13.8, 1.75, 2.5), 0.52, Color("ffd54f"), 0.55, true)

	# ---------- Kuil Kuno ----------
	var stone = Color("9e9d89")
	# Lantai batu halaman kuil: ubin bergantian, jalan tengah, dan landasan altar
	Lego.brick(w, Vector3(-38, 0.015, -47.5), Vector3(22.8, 0.03, 22.4), Color("7d7b69"), false)
	for ix in 9:
		for iz in 9:
			if (ix + iz) % 2 == 0:
				Lego.brick(w, Vector3(-49.0 + ix * 2.55, 0.025, -57.9 + iz * 2.55), Vector3(2.3, 0.03, 2.3), Color("a5a28b"), false)
	for i in 11:
		Lego.brick(w, Vector3(-38, 0.04, -37.2 - i * 2.05), Vector3(3.3, 0.03, 1.85), Color("c2bca4") if i % 2 == 0 else Color("b3ad95"), false)
	Lego.brick(w, Vector3(-38, 0.045, -52.0), Vector3(6.4, 0.04, 6.4), Color("6b695a"), false)
	for sx in [-1, 1]:
		Lego.brick(w, Vector3(-38 + sx * 2.7, 0.055, -52.0), Vector3(0.35, 0.04, 5.8), Color("8f8c76"), false)
	# Sisa ukiran & lumut di sudut halaman
	for p in [Vector3(-47.5, 0.1, -55.5), Vector3(-28.5, 0.1, -55.5), Vector3(-47.5, 0.1, -39.5), Vector3(-28.5, 0.1, -39.5)]:
		Lego.brick(w, Vector3(p.x, 0.36, p.z), Vector3(0.9, 0.6, 0.9), Color("6d6b5c"), false)
		Lego.brick(w, Vector3(p.x, 0.74, p.z), Vector3(0.65, 0.2, 0.65), Color("556b2f"), false)
	for px in [-48.0, -38.0, -28.0]:
		for pz in [-39.0, -51.0]:
			Lego.solid(w, Vector3(px, 2.5, pz), Vector3(1.4, 5.0, 1.4), stone)
			Lego.brick(w, Vector3(px, 0.2, pz), Vector3(1.9, 0.4, 1.9), stone.darkened(0.15))
			Lego.brick(w, Vector3(px, 5.2, pz), Vector3(2.0, 0.4, 2.0), stone.darkened(0.2))
	# Atap kuil (pakai collision agar kamera tidak menembus atap)
	Lego.solid(w, Vector3(-38, 5.8, -39), Vector3(23, 0.5, 3.0), stone.darkened(0.1))
	Lego.solid(w, Vector3(-38, 5.8, -51), Vector3(23, 0.5, 3.0), stone.darkened(0.1))
	Lego.solid(w, Vector3(-38, 6.15, -45), Vector3(11, 0.5, 13), stone.darkened(0.2))
	Lego.brick(w, Vector3(-38, 6.6, -45), Vector3(6, 0.5, 7), stone.darkened(0.3))
	# Gerbang depan + torches
	for px in [-45.0, -31.0]:
		Lego.solid(w, Vector3(px, 2.1, -36), Vector3(1.6, 4.2, 1.6), stone.darkened(0.05))
		Lego.brick(w, Vector3(px, 4.45, -36), Vector3(2.0, 0.4, 2.0), stone.darkened(0.25))
	Lego.brick(w, Vector3(-38, 4.9, -36), Vector3(17, 0.8, 1.8), stone.darkened(0.15))
	Lego.brick(w, Vector3(-38, 5.4, -36), Vector3(9, 0.5, 1.4), stone.darkened(0.3))
	# Fasad piramida berundak ala kuil Indiana Jones (Ziggurat) + mata zamrud menyala
	for tier in 4:
		var tw = 15.0 - tier * 3.0
		var ty = 5.9 + tier * 0.68
		Lego.brick(w, Vector3(-38, ty, -36.0), Vector3(tw, 0.66, 1.9 - tier * 0.2), stone.darkened(0.1 + tier * 0.05), false)
		Lego.brick(w, Vector3(-38, ty + 0.34, -35.15), Vector3(tw - 0.8, 0.14, 0.2), Color("ffb300"), false, true)
	# Totem kepala kuno di puncak gerbang dengan mata zamrud
	Lego.brick(w, Vector3(-38, 8.85, -35.9), Vector3(2.4, 1.4, 1.4), stone.darkened(0.2), false)
	for sx in [-0.55, 0.55]:
		Lego.brick(w, Vector3(-38 + sx, 9.0, -35.18), Vector3(0.42, 0.32, 0.14), Color("00e676"), false, true)
	Lego.brick(w, Vector3(-38, 8.45, -35.18), Vector3(1.1, 0.2, 0.14), Color("ffd54f"), false, true)
	# Pilar ular emas mengapit gerbang
	for sx in [-1.0, 1.0]:
		var tx = -38.0 + sx * 8.2
		Lego.solid(w, Vector3(tx, 2.4, -34.2), Vector3(1.3, 4.8, 1.3), stone.darkened(0.12))
		Lego.brick(w, Vector3(tx, 5.05, -34.2), Vector3(1.65, 0.6, 1.65), Color("ffb300"), false, true)
		Lego.brick(w, Vector3(tx, 5.55, -33.5), Vector3(0.4, 0.28, 0.16), Color("00e676"), false, true)
		# Sulur gantung hijau di sisi gerbang
		for vi in 3:
			Lego.brick(w, Vector3(tx - sx * (1.2 + vi * 0.9), 4.1 - vi * 0.35, -35.0), Vector3(0.14, 1.9 + vi * 0.4, 0.14), Color("2e7d32"), false)
	w.add_torch(Vector3(-43.2, 0, -35.0))
	w.add_torch(Vector3(-32.8, 0, -35.0))
	# Tembok keliling halaman kuil: gerbang jadi satu-satunya jalan masuk
	var wall_c = stone.darkened(0.3)
	Lego.solid(w, Vector3(-50.0, 2.1, -47.5), Vector3(1.0, 4.2, 23.0), wall_c)
	Lego.solid(w, Vector3(-26.0, 2.1, -47.5), Vector3(1.0, 4.2, 23.0), wall_c)
	Lego.solid(w, Vector3(-38.0, 2.1, -59.0), Vector3(25.0, 4.2, 1.0), wall_c)
	Lego.solid(w, Vector3(-47.1, 2.1, -36.0), Vector3(6.8, 4.2, 1.0), wall_c)
	Lego.solid(w, Vector3(-28.9, 2.1, -36.0), Vector3(6.8, 4.2, 1.0), wall_c)
	# Trim batu & ukiran emas di puncak tembok
	for wx in [-50.0, -26.0]:
		Lego.brick(w, Vector3(wx, 4.32, -47.5), Vector3(1.3, 0.24, 23.5), wall_c.lightened(0.12), true)
		for wz in [-57.5, -46.5, -37.5]:
			Lego.brick(w, Vector3(wx, 4.75, wz), Vector3(1.1, 0.62, 1.1), stone.darkened(0.15), false)
			Lego.brick(w, Vector3(wx, 5.12, wz), Vector3(0.5, 0.16, 0.5), Color("ffb300"), false, true)
	Lego.brick(w, Vector3(-38.0, 4.32, -59.0), Vector3(25.5, 0.24, 1.3), wall_c.lightened(0.12), true)
	Lego.brick(w, Vector3(-47.1, 4.32, -36.0), Vector3(7.1, 0.24, 1.3), wall_c.lightened(0.12), true)
	Lego.brick(w, Vector3(-28.9, 4.32, -36.0), Vector3(7.1, 0.24, 1.3), wall_c.lightened(0.12), true)
	# Gerbang batu (dibuka lewat tuas)
	w.gate = Lego.solid(w, Vector3(-38, 1.8, -36), Vector3(11.4, 3.6, 0.8), Color("455a64"), false)
	Lego.brick(w.gate, Vector3(0, 0.8, 0.45), Vector3(11.0, 0.3, 0.2), Color("ffb300"), false, true)
	Lego.brick(w.gate, Vector3(0, -0.8, 0.45), Vector3(11.0, 0.3, 0.2), Color("ffb300"), false, true)
	# Tuas pembuka gerbang
	Lego.solid(w, Vector3(-27.5, 0.6, -34.0), Vector3(0.9, 1.2, 0.9), stone.darkened(0.1))
	Lego.brick(w, Vector3(-27.5, 1.28, -34.0), Vector3(1.1, 0.16, 1.1), Color("616161"))
	var handle = Node3D.new()
	handle.position = Vector3(-27.5, 1.36, -34.0)
	w.add_child(handle)
	Lego.brick(handle, Vector3(0, 0.45, 0), Vector3(0.18, 0.9, 0.18), Color("e53935"), false)
	var knob = MeshInstance3D.new()
	var ks = SphereMesh.new()
	ks.radius = 0.17
	ks.height = 0.32
	knob.mesh = ks
	knob.material_override = Lego.mat(Color("fdd835"))
	knob.position = Vector3(0, 0.95, 0)
	handle.add_child(knob)
	w.lever_pos = Vector3(-27.5, 0, -34.0)
	w.lever_handle = handle
	# Altar & Idola Emas
	Lego.solid(w, Vector3(-38, 0.5, -52), Vector3(2.4, 1.0, 2.4), stone)
	Lego.brick(w, Vector3(-38, 1.07, -52), Vector3(2.8, 0.18, 2.8), Color("ffb300"), true, true)
	w.add_artifact(0, "Idola Emas", "idol", Vector3(-38, 2.15, -52))
	# Benda bisa dipukul
	w.add_breakable(Vector3(-13, 0, 11), "crate", Color("a1662f"), 2, 0)
	w.add_breakable(Vector3(-21, 0, 12), "pot", Color("d2691e"), 1, 0)
	w.add_breakable(Vector3(-32, 0, 18), "crate", Color("a1662f"), 2, 1)
	w.add_breakable(Vector3(-47, 0, 14), "pot", Color("d2691e"), 1, 0)
	w.add_breakable(Vector3(-24, 0, -13), "crate", Color("a1662f"), 2, 0)
	w.add_breakable(Vector3(-32, 0, -24), "pot", Color("d2691e"), 1, 0)
	w.add_breakable(Vector3(-45, 0, -30), "statue", Color("9e9d89"), 3, 1)
	w.add_breakable(Vector3(-17, 0, -50), "crate", Color("a1662f"), 2, 0)
	# Studs bertebaran
	for i in 14:
		var x = -58.0 + i * 3.4
		var z = 6.0 + (i % 4) * 5.5
		if x > -28.0 and z < 20.0:
			x -= 6.0
		w.add_stud(Vector3(x, 0.5, z), "gold" if i % 5 == 0 else "silver")
	for i in 14:
		var x = -56.0 + i * 3.0
		var z = -10.0 - (i % 5) * 12.0
		if x > -50.0 and x < -26.0 and z < -32.0 and z > -60.0:
			x = -56.0 + (i % 3) * 2.0
		w.add_stud(Vector3(x, 0.5, z), "gold" if i % 4 == 0 else "silver")
	for p in [Vector3(-38, 1.2, -42), Vector3(-42, 0.6, -45), Vector3(-34, 0.6, -47), Vector3(-38, 0.6, -49)]:
		w.add_stud(p, "gold")
	w.add_stud(Vector3(-38, 3.4, -52), "blue")
	# ---------- Rimba lebat: pohon tambahan, raksasa, batu, dan puing ----------
	for p in [Vector3(-36, 0, 7.0), Vector3(-44, 0, 5.8), Vector3(-64, 0, 12), Vector3(-20, 0, 29),
			Vector3(-68, 0, 22), Vector3(-84, 0, 10), Vector3(-92, 0, 22), Vector3(-74, 0, 30),
			Vector3(-80, 0, 5.5), Vector3(-98, 0, 16), Vector3(-64, 0, -11), Vector3(-72, 0, -24),
			Vector3(-38, 0, -19), Vector3(-66, 0, -42), Vector3(-56, 0, -58), Vector3(-74, 0, -52),
			Vector3(-84, 0, -34), Vector3(-94, 0, -64), Vector3(-66, 0, -78), Vector3(-84, 0, -14),
			Vector3(-24, 0, -42), Vector3(-70, 0, -8), Vector3(-90, 0, -46), Vector3(-50, 0, -80)]:
		w.add_tree(p, rng.randf_range(2.8, 4.5), rng.randf() < 0.4)
	# Pohon raksasa berakar banir (khas rimba Indiana Jones)
	for g in [[-66, 30, 5.8], [-78, -26, 6.2], [-32, 30, 5.4], [-58, -62, 6.0], [-92, -8, 5.8]]:
		var gp = Vector3(g[0], 0, g[1])
		w.add_tree(gp, g[2], true)
		for a in 6:
			var ang = a * TAU / 6.0 + 0.3
			var root = Lego.brick(w, gp + Vector3(cos(ang) * 1.25, 0.32, sin(ang) * 1.25), Vector3(0.42, 0.62, 1.5), Color("5d4037") if a % 2 == 0 else Color("4e342e"), false)
			root.rotation.y = -ang + PI * 0.5
			root.rotation.z = 0.32
		# Sulur menjuntai dari kanopi
		for k in 3:
			var va = k * 2.1 + g[0] * 0.1
			var vine = Lego.brick(w, gp + Vector3(cos(va) * 1.7, g[2] - 0.2 - k * 0.3, sin(va) * 1.7), Vector3(0.1, 2.2 + k * 0.5, 0.1), Color("2e7d32") if k % 2 == 0 else Color("33691e"), false)
			Lego.brick(w, gp + Vector3(cos(va) * 1.7, g[2] - 1.4 - k * 0.3, sin(va) * 1.7), Vector3(0.32, 0.12, 0.32), Color("66bb6a"), false)
	# Bebatuan berlumut & semak rimbun
	for r in [[Vector3(-47, 0, 18), 2.2, 1.4, 1.8], [Vector3(-63, 0, 24), 1.8, 1.1, 2.0], [Vector3(-52, 0, -10), 2.0, 1.2, 1.6],
			[Vector3(-68, 0, -34), 2.4, 1.5, 2.0], [Vector3(-40, 0, 30), 1.9, 1.0, 1.6], [Vector3(-22, 0, 9.0), 1.2, 0.7, 1.0],
			[Vector3(-60, 0, -70), 2.2, 1.3, 1.8], [Vector3(-80, 0, 28), 2.6, 1.6, 2.2], [Vector3(-76, 0, -70), 2.0, 1.2, 1.8]]:
		w.add_rock(r[0], r[1], r[2], r[3], r[0].x < -46, Color("78909c") if int(abs(r[0].z)) % 2 == 0 else Color("6d7f6a"))
		Lego.cyl(w, r[0] + Vector3(0, r[2] * 0.96, 0), 0.55, 0.1, Color("558b2f"), false, Vector3.ZERO, 0.4, 0.55, 10)
	for i in 26:
		var bx = rng.randf_range(-66.0, -12.0)
		var bz = rng.randf_range(-74.0, 30.0)
		if (bz > -3.8 and bz < 3.8) or (bx > -50.0 and bx < -26.0 and bz > -59.0 and bz < -36.0) or (bx > -23.0 and bx < -13.0 and bz > 2.5 and bz < 8.0):
			continue
		w.add_bush(Vector3(bx, 0, bz), [Color("2e7d32"), Color("388e3c"), Color("1b5e20"), Color("43a047")][i % 4])
	# Tumbuhan sungai: alang-alang & teratai di tepi air
	for i in 16:
		var rx = -68.0 + i * 3.3
		var side = 1.0 if i % 2 == 0 else -1.0
		var rz = 3.05 * side
		if rx > -22.0 and rx < -14.0:
			continue
		for k in 3:
			var reed = Lego.brick(w, Vector3(rx + k * 0.22, 0.45 + k * 0.08, rz + k * 0.1), Vector3(0.09, 0.9 + k * 0.16, 0.09), Color("558b2f") if k % 2 == 0 else Color("33691e"), false)
			reed.rotation.z = (k - 1) * 0.14
		Lego.brick(w, Vector3(rx + 0.2, 1.12, rz + 0.16), Vector3(0.15, 0.3, 0.15), Color("6d4c41"), false)
		if i % 3 == 0:
			Lego.cyl(w, Vector3(rx + 0.9, -0.92, rz - side * 0.55), 0.32, 0.03, Color("43a047"), false, Vector3.ZERO, -1.0, -1.0, 12)
			Lego.sph(w, Vector3(rx + 0.95, -0.86, rz - side * 0.55), 0.11, Color("f8bbd0"), false, Vector3(1, 0.8, 1))
	# Kemah penjelajah di utara sungai
	var camp = Vector3(-19.5, 0, 19.5)
	Lego.brick(w, camp + Vector3(0, 0.08, 0), Vector3(3.6, 0.16, 4.2), Color("bfa76f"), false)
	Lego.prism(w, camp + Vector3(0, 1.26, 0), Vector3(3.0, 2.3, 3.6), Color("d7b98e"), false)
	Lego.prism(w, camp + Vector3(0, 1.2, 1.5), Vector3(1.3, 1.7, 0.3), Color("4e342e"), false)
	Lego.brick(w, camp + Vector3(0, 2.44, 0), Vector3(0.16, 0.34, 4.0), Color("5d4037"), false)
	for sx in [-1.5, 1.5]:
		Lego.brick(w, camp + Vector3(sx, 0.34, 2.0), Vector3(0.14, 0.68, 0.14), Color("5d4037"), false)
	Lego.brick(w, camp + Vector3(-1.4, 0.62, -1.4), Vector3(1.3, 0.8, 1.1), Color("a1662f"), true)
	Lego.brick(w, camp + Vector3(-1.3, 0.62, 0.1), Vector3(1.1, 0.7, 0.9), Color("8d6e63"), true)
	Lego.brick(w, camp + Vector3(1.8, 0.42, -0.6), Vector3(1.2, 0.5, 0.8), Color("6d4c41"), false)
	w.add_brazier(Vector3(-16.8, 0, 17.6), 0.6)
	# Puing tiang batu & gerbang rusak di rimba selatan
	for p in [Vector3(-56, 0, -22), Vector3(-57.2, 0, -24.4), Vector3(-33, 0, -18), Vector3(-48, 0, -8)]:
		Lego.brick(w, Vector3(p.x, 0.2, p.z), Vector3(1.5, 0.4, 1.5), Color("8d8c79"), false)
		var hgt = 1.6 + abs(sin(p.x * 0.7)) * 1.6
		var pil = Lego.brick(w, Vector3(p.x, 0.4 + hgt * 0.5, p.z), Vector3(0.9, hgt, 0.9), Color("9e9d89"), false)
		pil.rotation.z = 0.12 if int(p.x) % 2 == 0 else -0.08
		Lego.brick(w, Vector3(p.x, 0.4 + hgt + 0.08, p.z), Vector3(1.15, 0.2, 1.15), Color("7a7a6d"), false)
		Lego.brick(w, Vector3(p.x, 0.78, p.z + 0.46), Vector3(0.6, 0.5, 0.06), Color("556b2f"), false)
	# Harta karun kecil di puing (emas menyala)
	Lego.brick(w, Vector3(-55.4, 0.36, -25.2), Vector3(0.8, 0.5, 0.6), Color("ffb300"), false, true)
	Lego.brick(w, Vector3(-55.4, 0.62, -25.2), Vector3(0.55, 0.14, 0.42), Color("ffd54f"), false, true)
	# Obor batu di gerbang depan kuil
	w.add_brazier(Vector3(-45.2, 0, -35.2), 0.7)
	w.add_brazier(Vector3(-30.8, 0, -35.2), 0.7)

	# Musuh: mumi penjaga
	w.enemy_spawns.append({"pos": Vector3(-38, 0, -28), "kind": "mummy", "radius": 5.0})
	w.enemy_spawns.append({"pos": Vector3(-42, 0, -44), "kind": "mummy", "radius": 4.0})
	w.enemy_spawns.append({"pos": Vector3(-34, 0, -48), "kind": "mummy", "radius": 4.0})
