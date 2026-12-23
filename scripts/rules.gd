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
	"boomerang": {name = "Boomerang", partner = "magnet", evolved = "Comet", blurb = "Flies out and comes back, cutting both ways", grown = "Six at once, all the way round", color = "ffb056"},
	"flare": {name = "Flare", partner = "wick", evolved = "Wildfire", blurb = "Lands on the crowd and bursts", grown = "Five bursts, far wider", color = "f4805c"},
	"wick": {name = "Wick", partner = "", evolved = "", blurb = "Aura and bursts reach 10% further", color = "6f9bff"},
	"magnet": {name = "Magnet", partner = "", evolved = "", blurb = "Pick up gems from further", color = "6f9bff"},
}

const HEROES := [
	{name = "Mage", item = "bolt"},
	{name = "Knight", item = "blades"},
	{name = "Witch", item = "aura"},
	{name = "Ranger", item = "boomerang"},
]

## Where a run happens. tough: enemy health. cast: the first enemies, then three that join later, the last one heavy.
const FIELDS := [
	{name = "The Field", tough = 1.0, cast = ["bat", "ghoul", "bones", "brute"], flock = "bat", elite = "elite", boss = "warden", boss_name = "The Warden", help = "bones", plans = ["charge", "ring", "call"]},
	{name = "The Marsh", tough = 1.12, cast = ["croaker", "wisp", "mudling", "snag"], flock = "wisp", elite = "toad", boss = "ferryman", boss_name = "The Ferryman", help = "croaker", plans = ["charge", "spiral", "drag", "call"]},
]

## In the order you are likely to meet them.
const NAMES := {
	"bat": "Bat", "ghoul": "Ghoul", "bones": "Bones", "brute": "Brute", "elite": "Lantern Jack", "warden": "The Warden", "croaker": "Croaker",
	"wisp": "Wisp", "mudling": "Mudling", "mudlet": "Mudlet", "snag": "Snag", "toad": "Toad King", "ferryman": "The Ferryman",
}

## Lost things. One turns up in each run, and the almanac keeps them.
const KEEPSAKES := [
	["Tin whistle", "Two notes work. Someone knew a song with two notes."],
	["Wedding ring", "Inside, very small: back by dark."],
	["Paper boat", "Folded from a page of the bell ringer's diary."],
	["Left boot", "The right one is still walking, they say."],
	["House key", "The house is gone. The key is still warm."],
	["Jar of peaches", "Best before a year nobody remembers."],
	["Bell rope", "Cut, not worn. Somebody wanted it quiet."],
	["Warden's list", "Every name crossed out but yours."],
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
	var gait: String  # walk, hop or weave
	var tier: int  # 0 crowd, 1 drops a chest, 2 boss

	func _init(i: String, h: float, s: float, d: float, r: float, x: int, g := "walk", z := 0) -> void:
		id = i
		hp = h
		speed = s
		dmg = d
		radius = r
		xp = x
		gait = g
		tier = z


static var KINDS := {
	"bat": Kind.new("bat", 8, 95, 5, 13, 1),
	"ghoul": Kind.new("ghoul", 18, 62, 8, 15, 1),
	"bones": Kind.new("bones", 32, 80, 10, 15, 2),
	"brute": Kind.new("brute", 110, 58, 18, 24, 6),
	"elite": Kind.new("elite", 700, 78, 25, 44, 30, "walk", 1),
	"warden": Kind.new("warden", 2000, 115, 35, 62, 0, "walk", 2),
	"croaker": Kind.new("croaker", 11, 88, 6, 14, 1, "hop"),
	"wisp": Kind.new("wisp", 14, 88, 7, 13, 1, "weave"),
	"mudling": Kind.new("mudling", 36, 64, 10, 18, 2),
	"mudlet": Kind.new("mudlet", 9, 105, 5, 10, 1),
	"snag": Kind.new("snag", 135, 50, 20, 24, 6),
	"toad": Kind.new("toad", 760, 92, 26, 46, 30, "hop", 1),
	"ferryman": Kind.new("ferryman", 2300, 108, 35, 66, 0, "walk", 2),
}


static func perk_cost(level: int) -> int:
	return 40 * (level + 1)


static func stamp(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]
