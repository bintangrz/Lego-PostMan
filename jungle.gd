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
	# Musuh: mumi penjaga
	w.enemy_spawns.append({"pos": Vector3(-38, 0, -28), "kind": "mummy", "radius": 5.0})
	w.enemy_spawns.append({"pos": Vector3(-42, 0, -44), "kind": "mummy", "radius": 4.0})
	w.enemy_spawns.append({"pos": Vector3(-34, 0, -48), "kind": "mummy", "radius": 4.0})
