class_name Rules
## Items, enemies, perks and heroes. Numbers only, no drawing.

const ITEMS := {
	"bolt": {name = "Bolt", partner = "haste", evolved = "Storm", blurb = "Fires at the closest enemy", grown = "Five at once, straight through", color = "f7c948"},
	"blades": {name = "Blades", partner = "boots", evolved = "Halo", blurb = "Blades circle around you", grown = "Ten blades, further out", color = "f4f0e6"},
	"aura": {name = "Aura", partner = "heart", evolved = "Blight", blurb = "Burns anything near you", grown = "Twice as wide, and kills heal you", color = "6fbf5a"},
	"nova": {name = "Nova", partner = "might", evolved = "Sunburst", blurb = "Bursts in every direction", grown = "Thirty sparks that pass through", color = "d98232"},
	"might": {name = "Might", partner = "", evolved = "", blurb = "+15% damage", color = "6f9bff"},
	"haste": {name = "Haste", partner = "", evolved = "", blurb = "Weapons fire 8% faster", color = "6f9bff"},
	"boots": {name = "Boots", partner = "", evolved = "", blurb = "Move 8% faster", color = "6f9bff"},
	"heart": {name = "Heart", partner = "", evolved = "", blurb = "+20 health, slow healing", color = "6f9bff"},
	"magnet": {name = "Magnet", partner = "", evolved = "", blurb = "Pick up gems from further", color = "6f9bff"},
}

const HEROES := [
	{name = "Mage", item = "bolt"},
	{name = "Knight", item = "blades"},
	{name = "Witch", item = "aura"},
]

## Bought with coins between runs and kept for good.
const PERKS := {
	"health": "Health +10",
	"damage": "Damage +5%",
	"speed": "Speed +3%",
	"greed": "Coins +20%",
}
const PERK_TOP := 5


class Kind:
	var id: String
	var hp: float
	var speed: float
	var dmg: float
	var radius: float
	var xp: int

	func _init(i: String, h: float, s: float, d: float, r: float, x: int) -> void:
		id = i
		hp = h
		speed = s
		dmg = d
		radius = r
		xp = x


static var KINDS := {
	"bat": Kind.new("bat", 8, 95, 5, 13, 1),
	"ghoul": Kind.new("ghoul", 18, 62, 8, 15, 1),
	"bones": Kind.new("bones", 32, 80, 10, 15, 2),
	"brute": Kind.new("brute", 110, 58, 18, 24, 6),
	"elite": Kind.new("elite", 700, 78, 25, 44, 30),
	"warden": Kind.new("warden", 2000, 115, 35, 62, 0),
}


static func perk_cost(level: int) -> int:
	return 40 * (level + 1)


static func stamp(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]
