class_name Guide
extends Film
## "How to beat Lantern Jack": one shot a line of tools/guide/script.json, each as long as its line (tools/guide/times.json).
## Run with --write-movie and --film guide:a, b, c or d. tools/guide/cut.py puts the voice on.

const PARTS := {
	a = ["cold", "hello", "attack", "walk"],
	b = ["stand", "bats", "gems", "cards", "secret", "blight"],
	c = ["keg", "boom", "jack", "circle"],
	d = ["warden", "dodge", "ring", "low", "win", "stay", "more", "bye"],
}
const WITCH := 2

var g: Sim
var frames := 0
var at := 0  # frame of this shot
var length := 0  # frames in it
var safe := true  # the witch cannot die


func film(m: Node2D, part: String) -> void:
	main = m
	main.testing = true
	var times: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/guide/times.json"))
	await frame()
	main.view = main.get_viewport_rect().size
	for id: String in PARTS[part]:
		length = int(times[id] * 60)
		safe = true
		main.filming = true
		main.focus = -1
		print("SHOT %s %d %d" % [id, Engine.get_process_frames(), length])
		await call("_" + id)
		if id in ["dodge", "ring", "low"] and (g.boss == null or g.boss not in g.enemies):
			print("FAIL no Warden in " + id)
	for i in 5:
		await frame()
	print("FILM DONE")
	main.get_tree().quit()


# --- Helpers ---

## A run already going: what the witch carries, and a crowd that has had time to arrive.
func _run(t: float, level: int, levels: Dictionary, field := 0, hero := WITCH, early := 14.0) -> void:
	g = _start(int(t) + 3, hero, field)
	g.t = maxf(0, t - early)
	g.elites = 99  # Lantern Jack comes when he is called
	g.pickup_cd = 999
	g.keepsake_at = 0
	g.level = level
	g.levels = levels.duplicate()
	g.hp = g.max_hp
	g.swarm_cd = 999
	while g.t < t:
		g.hp = g.max_hp
		g.bot(true)
		g.step(DT)
		_no_cards()
	g.quiet = false
	main.sim = g
	main.new_run()
	main.last_print = g.pos


## The level still goes up, but the cards only come out in the shots about cards.
func _no_cards() -> void:
	g.pending = 0
	if g.state == Sim.State.LEVEL_UP:
		g.state = Sim.State.PLAYING


## One frame on camera. way is where she walks; left out, the bot decides.
func _roll(way := Vector2.INF) -> void:
	if safe:
		g.hp = maxf(g.hp, g.max_hp * 0.55)
	g.bot(true)
	if way != Vector2.INF:
		g.dir = way
	if g.state == Sim.State.PLAYING:
		main.advance(DT)
	_no_cards()
	await frame()
	at += 1


func _far() -> float:
	return float(at) / length


func _shot() -> void:
	at = 0


func _still(n: int) -> void:
	for i in n:
		await frame()
		at += 1


## No strangers walk in: only what the shot puts there.
func _alone() -> void:
	g.enemies.clear()
	g.kegs.clear()
	g.pickups.clear()
	g.spawn_cd = 999
	g.swarm_cd = 999
	g.keg_cd = 999
	g.pickup_cd = 999
	g.keepsake_at = 0


func _crowd(what: String, count: int, middle: Vector2, wide: float) -> void:
	for i in count:
		g.add(what).pos = middle + Vector2.from_angle(i * 2.4) * wide * sqrt(float(i) / count)


# --- Shots ---

func _cold() -> void:
	_run(560, 58, {aura = 5, heart = 4, nova = 5, blades = 5, haste = 3}, 0, WITCH, 26)
	_shot()
	while at < length:
		await _roll()


func _hello() -> void:
	main.sim = Sim.new()
	main.filming = false
	main.screen = "hero"
	main.save.set_value("dusk", "best", 604)
	main.save.set_value("dusk", "coins", 61)
	_shot()
	while at < length:
		# Along the heroes and back to the witch.
		main.sim.hero = [0, 1, 2, 3, 4, 3, 2][mini(6, int(_far() * 9))]
		await _still(1)


func _attack() -> void:
	_run(6, 1, {aura = 1})
	_shot()
	while at < length:
		# Lost: a step one way, a stop, a step back.
		var s := at / 60.0
		await _roll([Vector2.RIGHT, Vector2.ZERO, Vector2.LEFT, Vector2.ZERO, Vector2.DOWN, Vector2.ZERO, Vector2.UP, Vector2.ZERO][int(s * 2.2) % 8])


func _walk() -> void:
	_run(75, 8, {aura = 4, heart = 1})
	for i in 7:
		_crowd("ghoul", 22, g.pos + Vector2(380 + i * 330, [0, -90, 80][i % 3]), 150)
	_shot()
	while at < length:
		var s := at / 60.0
		await _roll(Vector2(1, sin(s * 1.3) * 0.7).normalized())


func _stand() -> void:
	_run(20, 2, {aura = 1})
	_alone()
	safe = false
	for i in 5:
		_crowd("bat", 16, g.pos + Vector2.from_angle(i * 1.3) * (380 + i * 55), 90)
	_shot()
	while at < length:
		g.hp = minf(g.hp, g.max_hp * (1 - _far()) + 1)
		if at >= length - 2:
			g.hp = 0
			g.killer = "bat"
		await _roll(Vector2.ZERO)


func _bats() -> void:
	_shot()
	g.state = Sim.State.DEAD
	g.killer = "bat"
	while at < length:
		await _still(1)


func _gems() -> void:
	_run(110, 14, {aura = 3, bolt = 2})
	g.gems.clear()
	for i in 260:
		g.add_gem(g.pos + Vector2.from_angle(i * 2.4) * (95 + 36 * sqrt(i)), 1 + int(i % 9 == 0))
	_shot()
	while at < length:
		if at == int(length * 0.42):
			g.drop("magnet", g.pos + g.dir * 20)
		if at == int(length * 0.8):
			_crowd("bones", 30, g.pos + Vector2(430, 40), 120)
		await _roll()


func _cards() -> void:
	_run(130, 9, {aura = 3})
	_shot()
	while _far() < 0.12:
		await _roll()
	_deal(["boots", "bell", "heart"])
	while at < length - 14:
		main.focus = [0, 1, 2, 1, 0, 1, 2][mini(6, int(_far() * 8.4))]
		await _still(1)
	_take(2)
	while at < length:
		await _roll()


func _deal(cards: Array[String]) -> void:
	g.offers = cards
	g.pending = 1
	g.state = Sim.State.LEVEL_UP
	g.note("level", g.pos)
	main.filming = false


func _take(n: int) -> void:
	main.filming = true
	main.focus = -1
	g.pick(n)


func _secret() -> void:
	_run(250, 24, {aura = 4, heart = 0, bolt = 3})
	g.levels.erase("heart")
	_shot()
	while _far() < 0.36:
		await _roll()
	_deal(["heart", "nova", "boots"])
	main.focus = 0
	while _far() < 0.6:
		await _still(1)
	_take(0)
	g.levels.aura = 5
	while _far() < 0.72:
		await _roll()
	_deal(["aura", "bolt", "magnet"])
	main.focus = 0
	while at < length:
		await _still(1)


func _blight() -> void:
	# The same run, a moment after the card.
	_run(400, 40, {aura = 5, heart = 3, bolt = 3}, 0, WITCH, 20)
	_crowd("ghoul", 70, g.pos + Vector2(520, 0), 230)
	_deal(["aura", "bolt", "magnet"])
	main.filming = true
	g.pick(0)
	_shot()
	while at < length:
		if at % 110 == 30 and at < length - 100:  # there is always another lot ahead
			g.enemies = g.enemies.filter(func(e: Sim.Enemy) -> bool: return e.pos.x > g.pos.x - 700)
			_crowd(["bones", "ghoul"][at / 110 % 2], 55, g.pos + Vector2(800, [40, -60][at / 110 % 2]), 190)
		for e in g.enemies:
			e.hp = minf(e.hp, 26)
		await _roll(Vector2(1, sin(at / 60.0 * 1.1) * 0.35).normalized())


func _keg() -> void:
	_run(170, 16, {aura = 1, heart = 2})
	_alone()
	var touch := length - int(0.93 * 60)
	var keg := g.pos + Vector2(330, 0)  # in the picture from the start
	var go := touch - int((330 - 28) / g.walk * 60)
	g.add_keg(keg)
	_crowd("ghoul", 60, keg + Vector2(66 * touch / 60.0 + 40, 0), 130)
	for e in g.enemies:
		e.hp = 24
	_shot()
	while at < length:
		var lit := g.kegs.is_empty() or g.kegs[0].fuse >= 0
		await _roll(Vector2.ZERO if at < go else Vector2(-1, 0.25).normalized() if lit else (keg - g.pos).normalized())


func _boom() -> void:
	_shot()
	while at < length:
		for k in g.kegs:
			k.fuse = 0.0001
		if at == 6:
			main.toasts.append(["coin", "Short fuse", "Take ten with one keg"])
		await _roll(Vector2.ZERO if at < 50 else Vector2.INF)


func _jack() -> void:
	_run(236, 22, {aura = 4, bolt = 3, blades = 2})
	g.enemies = g.enemies.filter(func(e: Sim.Enemy) -> bool: return e.kind.tier == 0)
	_shot()
	var jack: Sim.Enemy = null
	while at < length:
		if at == int(length * 0.12):
			jack = g.add("elite")
			jack.pos = g.pos + Vector2(560, -30)
			g.note("elite", jack.pos)
		if jack != null:
			jack.hp = maxf(jack.hp, 100)
		await _roll(Vector2.INF if jack == null or jack.pos.distance_to(g.pos) < 230 else (jack.pos - g.pos).normalized() * 0.3)


func _circle() -> void:
	_run(500, 50, {aura = 5, heart = 4, bolt = 5, blades = 5, haste = 3, boots = 3}, 0, WITCH, 8)
	g.enemies.clear()
	var middle := g.pos + Vector2(0, 300)
	for i in 270:
		var e := g.add(["ghoul", "bones", "bones", "bat", "brute"][i % 5])
		e.pos = middle + Vector2.from_angle(i * 2.4) * 11.5 * sqrt(i)
	_shot()
	while at < length:
		var out := g.pos - middle
		# Round the outside, always turning the same way.
		var way := out.normalized().orthogonal() + out.normalized() * clampf((330 - out.length()) / 90, -1, 1)
		await _roll(way.normalized())


func _boss_here(from: Vector2, share: float) -> void:
	g.t = maxf(g.t, 601)
	if g.boss == null or g.boss not in g.enemies:
		g.boss = g.add("warden")
	g.boss.pos = g.pos + from
	g.boss.hp = g.boss_full() * share
	g.rest = 99
	g.plan = ""


func _warden() -> void:
	_run(598, 62, {aura = 6, heart = 5, bolt = 5, blades = 4})
	g.enemies.shuffle()
	g.enemies.resize(mini(60, g.enemies.size()))
	g.spawn_cd = 999
	_shot()
	while at < length:
		if at == int(length * 0.16):
			_boss_here(Vector2(600, -20), 1.0)
			g.note("warden", g.boss.pos)
		if g.boss != null:
			g.boss.hp = g.boss_full()
			g.rest = 99
		await _roll(Vector2.ZERO if g.boss != null and g.boss.pos.distance_to(g.pos) > 260 else Vector2.INF)


func _dodge() -> void:
	_alone()
	g.pos += Vector2(40, 0)
	_boss_here(Vector2(-330, 0), 0.9)
	_crowd("bones", 24, g.pos + Vector2(0, 420), 120)
	_shot()
	var side := Vector2.ZERO
	while at < length:
		if at in [int(length * 0.2), int(length * 0.68)]:
			g.plan = "charge"
			g.plan_t = 1.0
			g.plan_dir = (g.pos - g.boss.pos).normalized()
			g.note("warn", g.boss.pos, "charge")
			side = g.plan_dir.orthogonal()
		g.rest = 99
		g.boss.hp = g.boss_full() * 0.9
		var gap := g.boss.pos.distance_to(g.pos)
		var away := (g.pos - g.boss.pos).normalized()
		await _roll(side if g.plan == "charge" and g.plan_t < 0.72 or g.rush > 0 else away * 0.7 if gap < 300 else Vector2.ZERO)


func _ring() -> void:
	_boss_here(Vector2(270, -30), 0.55)
	_shot()
	while at < length:
		if at in [int(length * 0.06), int(length * 0.36), int(length * 0.66)]:
			g.plan = "ring"
			g.plan_t = 0.4
			g.note("warn", g.boss.pos, "ring")
		g.rest = 99
		g.boss.hp = g.boss_full() * 0.55
		await _roll()


## Nothing lands on her this frame, however close it looks.
func _spare() -> void:
	g.embers = g.embers.filter(func(e: Sim.Ember) -> bool: return e.pos.distance_to(g.pos) > 32)
	for e in g.enemies:
		e.bite = maxf(e.bite, 0.2)


func _low() -> void:
	safe = false
	_boss_here(Vector2(300, 60), 0.07)
	_crowd("bones", 40, g.pos + Vector2(-420, 0), 150)
	_shot()
	while at < length:
		if at % 70 == 10:
			g.plan = "ring"
			g.plan_t = 0.3
		g.rest = 99
		g.hp = 9
		_spare()
		main.hit = maxf(main.hit, 0.5)
		g.boss.hp = g.boss_full() * lerpf(0.07, 0.015, _far())
		await _roll()


func _win() -> void:
	_shot()
	while at < length:
		if at == 14 and g.boss != null:
			g.boss.hp = 0
		g.hp = 9
		_spare()
		if g.state == Sim.State.PLAYING:
			g.bot(true)
			main.advance(DT)
			_no_cards()
		await _still(1)
	if g.state != Sim.State.WON:
		print("FAIL she did not win")


func _stay() -> void:
	main.filming = false
	main.gain = 361
	main.save.set_value("dusk", "coins", 361)
	main.save.set_value("dusk", "best", 624)
	main.news.clear()
	main.save.set_value("dusk", "won_0", 1)
	_shot()
	while at < length - 50:
		if _far() > 0.5:
			for n in main.buttons.size():
				if main.buttons[n].key == KEY_E:
					main.focus = n
		await _still(1)
	main.filming = true
	main.focus = -1
	main.sound.play("click", main.clock)
	g.stay()
	safe = true
	g.spawn_cd = 0
	_crowd("bones", 60, g.pos + Vector2(560, 0), 160)
	while at < length:
		await _roll()


func _more() -> void:
	for n in [10, 15]:
		_stage(n)
		g = main.sim
		g.quiet = false
		_shot()
		while at < length / 2:
			g.hp = g.max_hp
			g.boss.hp = g.boss_full() * 0.7
			await _roll()


func _bye() -> void:
	var title := Sim.new()
	main.sim = title
	main.caption = "Free at lanternjack.jaybulb.com"
	_shot()
	while _far() < 0.45:
		await _still(1)
	# Go and lose to some bats.
	var seen := at
	main.caption = ""
	_run(20, 2, {aura = 1})
	_alone()
	_crowd("bat", 150, g.pos + Vector2(-420, 0), 250)
	at = seen
	while _far() < 0.76:
		await _roll(Vector2(1, sin(at / 60.0 * 3) * 0.3).normalized())
	main.sim = title
	main.caption = "Free at lanternjack.jaybulb.com"
	while at < length:
		await _still(1)
