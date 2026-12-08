extends RefCounted

# Keys are stable census IDs of residents outside the legacy venue staff pools.
const RUNS := {
	"brod.196":
	{
		"town": "brod",
		"kind": "sedan",
		"line": "sadovaya",
		"shift": [360, 1080],
		"job": "междугородняя почта",
		"offset": 128.,
		"pace": 6.9
	},
	"brod.197":
	{
		"town": "brod",
		"kind": "bread",
		"line": "harbor_bread",
		"shift": [300, 1140],
		"job": "развоз хлеба по магазинам",
		"offset": 12.,
		"pace": 5.45
	},
	"brod.198":
	{
		"town": "brod",
		"kind": "bus",
		"line": "brod_loop",
		"shift": [390, 1378],
		"job": "городская маршрутка № 4",
		"offset": 0.,
		"pace": 7.4
	},
	"brod.199":
	{
		"town": "brod",
		"kind": "sedan",
		"line": "sadovaya",
		"shift": [1000, 1560],
		"job": "развоз ночной смены",
		"offset": 155.,
		"pace": 5.9
	},
	"lipki.050":
	{
		"town": "lipki",
		"kind": "bread",
		"line": "village_bread",
		"shift": [330, 1080],
		"job": "сельский хлебный фургон",
		"offset": 54.,
		"pace": 4.9
	},
	"lipki.051":
	{
		"town": "lipki",
		"kind": "sedan",
		"line": "village_mail",
		"shift": [390, 1230],
		"job": "почтовая машина Липок",
		"offset": 110.,
		"pace": 5.6
	},
}


static func on_shift(id: String, minute: float) -> bool:
	if not RUNS.has(id):
		return false
	var entry: Array = RUNS[id].shift
	var clock := fposmod(minute, 1440.)
	return (clock >= entry[0] and clock < entry[1]) or (entry[1] > 1440 and clock < entry[1] - 1440)
