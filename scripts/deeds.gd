class_name Deeds
## Things worth doing once. Kept in the save, shown in the almanac, and the same list goes on Steam.
## Each is [name, how]. The ids are what the save and Steam know them by, so never rename one.

const LIST := {
	"five": ["Past bedtime", "Last five minutes"],
	"warden": ["First light", "Beat the Warden"],
	"ferryman": ["Fare paid", "Beat the Ferryman"],
	"oldtree": ["Firewood", "Beat the Old Tree"],
	"heroes": ["Everyone home", "Beat a boss with every hero"],
	"thread": ["By a thread", "Beat a boss with under 10 health"],
	"stay": ["One more night", "Beat two bosses in one run"],
	"level": ["Old hand", "Reach level 50"],
	"kills": ["Ten thousand", "10000 kills in one run"],
	"keg": ["Short fuse", "Take ten with one keg"],
	"evolve": ["Something new", "Evolve a weapon"],
	"three": ["Overgrown", "Three evolved in one run"],
	"weapons": ["Full rack", "Evolve every weapon"],
	"keeps": ["Lost and found", "Find all the keepsakes"],
	"met": ["Know them all", "Beat one of everything"],
	"shop": ["Money well spent", "Fill every upgrade"],
}


## num looks a number up in the save. g is the run that is on, or just ended.
static func done(id: String, num: Callable, g: Sim) -> bool:
	var won := g.state == Sim.State.WON
	match id:
		"five": return maxf(num.call("best"), g.t) >= 300
		"warden": return num.call("won_0") > 0
		"ferryman": return num.call("won_1") > 0
		"oldtree": return num.call("won_2") > 0
		"heroes": return range(Rules.HEROES.size()).all(func(n: int) -> bool: return num.call("won_as_%d" % n) > 0)
		"thread": return won and g.hp < 10
		"stay": return g.dawns >= 2
		"level": return g.level >= 50
		"kills": return g.kills >= 10000
		"keg": return g.best_keg >= 10
		"evolve": return g.levels.values().has(6) or weapons().any(func(i: String) -> bool: return num.call("made_" + i) > 0)
		"three": return g.levels.values().count(6) >= 3
		"weapons": return weapons().all(func(i: String) -> bool: return num.call("made_" + i) > 0)
		"keeps": return range(Rules.KEEPSAKES.size()).all(func(n: int) -> bool: return num.call("kept_%d" % n) > 0)
		"met": return Rules.NAMES.keys().all(func(i: String) -> bool: return num.call("met_" + i) > 0)
		"shop": return Rules.PERKS.keys().all(func(p: String) -> bool: return num.call("perk_" + p) >= Rules.PERK_TOP)
	return false


static func weapons() -> Array:
	return Rules.ITEMS.keys().filter(func(i: String) -> bool: return Rules.ITEMS[i].partner != "")
