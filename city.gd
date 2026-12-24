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

	# Build spot tangga ke atap menara
	w.add_build("ramp", Vector3(54, 0, -19.5))
	w.add_artifact(1, "Berlian", "diamond", Vector3(54, 5.95, -36))
	# Petunjuk arah: panah LEGO di lantai menuju build spot
	for i in 4:
		Lego.brick(w, Vector3(46 + i * 2.0, 0.07, -19.5), Vector3(0.8, 0.1, 1.6), Color("ffd54f"), false)

	# Lampu jalan & properti kota
	for p in [Vector3(33, 0, -34), Vector3(41, 0, -34), Vector3(33, 0, -8), Vector3(41, 0, -8),
			Vector3(33, 0, 18), Vector3(41, 0, 18), Vector3(31, 0, -52), Vector3(43, 0, -52)]:
		w.add_lamp(p)
	for hx in [-26.0, -6.0, 10.0]:
		Lego.brick(w, Vector3(33.6, 0.25, hx), Vector3(0.3, 0.5, 0.3), Color("e53935"), false)
		Lego.brick(w, Vector3(33.6, 0.55, hx), Vector3(0.18, 0.16, 0.18), Color("b71c1c"), false)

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
	w.add_lamp(Vector3(51, 0.25, 36))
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
