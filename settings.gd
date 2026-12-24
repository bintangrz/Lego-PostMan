extends RefCounted
## Pilihan pemain yang disimpan di HP.

const FILE = "user://racing.cfg"
static var data := {"nama": "Pembalap", "mobil": 0, "sirkuit": 0, "putaran": 3, "level": 1, "musik": true, "suara": true, "peka": 1,
	"koin": 0, "upgrade": {}, "warna": {}, "rekor": {}, "menang": 0, "balapan": 0}

static func load_all() -> void:
	var c = ConfigFile.new()
	if c.load(FILE) == OK:
		for k in data:
			data[k] = c.get_value("main", k, data[k])

static func put(key: String, value) -> void:
	data[key] = value
	var c = ConfigFile.new()
	for k in data:
		c.set_value("main", k, data[k])
	c.save(FILE)

static func upgrades(car: int) -> Array:
	return data["upgrade"].get(car, [0, 0, 0])

static func paint(car: int) -> int:
	return data["warna"].get(car, 0)
