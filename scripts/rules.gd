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
	"bell": {name = "Bell", partner = "buckle", evolved = "Curfew", blurb = "Rings out and shoves everyone back", grown = "A huge toll that leaves them dazed", color = "ffdc7c"},
	"buckle": {name = "Buckle", partner = "", evolved = "", blurb = "Everything hurts you 8% less", color = "6f9bff"},
	"wick": {name = "Wick", partner = "", evolved = "", blurb = "Aura and bursts reach 10% further", color = "6f9bff"},
	"magnet": {name = "Magnet", partner = "", evolved = "", blurb = "Pick up gems from further", color = "6f9bff"},
}

const HEROES := [
	{name = "Mage", item = "bolt"},
	{name = "Knight", item = "blades"},
	{name = "Witch", item = "aura"},
	{name = "Ranger", item = "boomerang"},
	{name = "Monk", item = "bell"},
]
## The best time, in seconds, that brings each hero along. Beating a boss brings them too.
const HERO_AT := [0, 0, 0, 300, 480]

## Where a run happens. tough: enemy health. cast: the first enemies, then three that join later, the last one heavy.
const FIELDS := [
	{name = "The Field", tough = 1.0, cast = ["bat", "ghoul", "bones", "brute"], flock = "bat", elite = "elite", boss = "warden", boss_name = "The Warden", help = "bones", plans = ["charge", "ring", "call"]},
	{name = "The Marsh", tough = 1.12, cast = ["croaker", "wisp", "mudling", "snag"], flock = "wisp", elite = "toad", boss = "ferryman", boss_name = "The Ferryman", help = "croaker", plans = ["charge", "spiral", "drag", "call"]},
	{name = "The Orchard", tough = 1.2, cast = ["windfall", "wasp", "bushel", "rootling"], flock = "wasp", elite = "queen", boss = "oldtree", boss_name = "The Old Tree", help = "windfall", plans = ["roots", "ring", "roots", "call", "spiral"]},
]

## What falls out of a big one when it breaks.
const SPLIT := {mudling = "mudlet", bushel = "windfall"}

## In the order you are likely to meet them.
const NAMES := {
	"bat": "Bat", "ghoul": "Ghoul", "bones": "Bones", "brute": "Brute", "elite": "Lantern Jack", "warden": "The Warden", "croaker": "Croaker",
	"wisp": "Wisp", "mudling": "Mudling", "mudlet": "Mudlet", "snag": "Snag", "toad": "Toad King", "ferryman": "The Ferryman",
	"windfall": "Windfall", "wasp": "Wasp", "bushel": "Bushel", "rootling": "Stump", "queen": "Wasp Queen", "oldtree": "The Old Tree",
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
	"croaker": Kind.new("croaker", 7, 78, 5, 14, 1, "hop"),
	"wisp": Kind.new("wisp", 13, 74, 6, 13, 1, "weave"),
	"mudling": Kind.new("mudling", 36, 64, 10, 18, 2),
	"mudlet": Kind.new("mudlet", 9, 105, 5, 10, 1),
	"snag": Kind.new("snag", 135, 50, 20, 24, 6),
	"toad": Kind.new("toad", 760, 92, 26, 46, 30, "hop", 1),
	"ferryman": Kind.new("ferryman", 2300, 108, 35, 66, 0, "walk", 2),
	"windfall": Kind.new("windfall", 9, 74, 6, 14, 1),
	"wasp": Kind.new("wasp", 8, 88, 5, 13, 1, "weave"),
	"bushel": Kind.new("bushel", 40, 62, 10, 18, 2),
	"rootling": Kind.new("rootling", 145, 48, 20, 26, 6),
	"queen": Kind.new("queen", 800, 86, 26, 46, 30, "weave", 1),
	"oldtree": Kind.new("oldtree", 2600, 62, 35, 68, 0, "walk", 2),
}


## Everyone you can meet on one field, smallest first.
static func creatures(field: int) -> Array:
	var all: Array = []
	for id: String in FIELDS[field].cast:
		for one: String in [id, SPLIT.get(id, id)]:
			if not all.has(one):
				all.append(one)
	return all + [FIELDS[field].elite, FIELDS[field].boss]


static func perk_cost(level: int) -> int:
	return 40 * (level + 1)


static func stamp(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]
