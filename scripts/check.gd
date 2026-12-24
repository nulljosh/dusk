class_name Check
## Self-check with no window: godot --headless --path . -- --check [part]

const DT := 1.0 / 60

var bad := 0


func want(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
	print("PASS " if ok else "FAIL ", what)


func play(run_seed: int, move: bool, hero := 0, until := 900.0, field := 0) -> Sim:
	var g := Sim.new()
	g.quiet = true
	g.field = field
	g.hero = hero
	g.start(run_seed)
	var bounds := true
	var evolved := true
	var began := Time.get_ticks_usec()
	var slowest := 0
	while g.state != Sim.State.DEAD and g.state != Sim.State.WON and g.t < until:
		if move:
			g.bot()
		elif g.state == Sim.State.LEVEL_UP:
			g.pick(0)
		if g.state == Sim.State.PLAYING:
			var a := Time.get_ticks_usec()
			g.step(DT)
			slowest = maxi(slowest, Time.get_ticks_usec() - a)
		if g.hp > g.max_hp + 0.01 or g.enemies.size() > Sim.ENEMY_CAP + 6:
			bounds = false
		for i: String in g.levels:
			if g.lv(i) > 6 or (g.lv(i) == 6 and g.lv(Rules.ITEMS[i].partner) == 0):
				evolved = false
	print("%s seed %d: %s at %s, level %d, %d kills, %.2f ms a step, slowest %.1f ms" % [
		Rules.HEROES[hero].name if move else "Idle", run_seed, Sim.State.keys()[g.state], Rules.stamp(g.t), g.level, g.kills,
		(Time.get_ticks_usec() - began) / 1000.0 / (g.t * 60), slowest / 1000.0])
	if not bounds or not evolved:
		want(false, "seed %d stays in bounds and evolves only with a partner" % run_seed)
	return g


func fresh() -> Sim:
	var g := Sim.new()
	g.start(1)
	return g


## Parts share nothing, so CI runs them side by side: pad (below), rules, replay, mage, knight, witch, ranger, monk, marsh, orchard. No part means all of them.
func run(part := "") -> int:
	var all := part == ""
	print("NAME ", "Lantern Jack" if OS.has_feature("steam") else "Dusk")
	if all or part == "rules":
		_rules()
	if all or part == "replay":
		for s in [1, 2, 3]:
			var g := play(s, false)
			want(g.state == Sim.State.DEAD and g.t < 300, "standing still loses (seed %d)" % s)
		var one := play(9, true, 0, 180)
		var two := play(9, true, 0, 180)
		want(one.t == two.t and one.kills == two.kills and one.level == two.level and one.pos == two.pos, "same seed, same run")
	for n in Rules.HEROES.size():
		var hero: String = Rules.HEROES[n].name
		if all or part == hero.to_lower():
			var good := 0
			for s in 3:
				var g := play(n + 1 + s * 10, true, n)
				good += int(g.level > 20 and g.t > 300)
			want(good >= 2, "%s: the bot gets past five minutes in two runs of three" % hero)
	for f in [1, 2]:
		var where: String = Rules.FIELDS[f].name
		if not all and "The " + part.capitalize() != where:
			continue
		var good := 0
		for s in 3:
			var g := play(7 + s, true, s, 900.0, f)
			good += int(g.level > 20 and g.t > 300)
		want(good >= 2, where + ": the bot gets past five minutes in two runs of three")
	print("CHECK DONE ", bad, " failed")
	return bad


func _rules() -> void:
	var g := fresh()
	g.t = Sim.RUN_LENGTH
	g.step(DT)
	g.boss.hp = 0
	g.hp = -1
	g.step(DT)
	want(g.state == Sim.State.WON, "killing the Warden wins")
	want(g.enemies.is_empty(), "dawn clears the field")

	for p in ["charge", "ring", "call"]:
		g = fresh()
		g.t = Sim.RUN_LENGTH
		g.step(DT)
		g.boss.pos = Vector2(300, 0)
		g.plan = p
		g.plan_t = 0.5
		g.plan_dir = Vector2.LEFT
		var stood := g.boss.pos
		for n in 20:
			g._move_enemies(DT)
			g._boss(DT)
		want(g.boss.pos == stood, "the Warden holds still before a %s" % p)
		var crowd := g.enemies.size()
		for n in 20:
			g._move_enemies(DT)
			g._boss(DT)
		want({charge = g.boss.pos.x < 270, ring = g.embers.size() == 16, call = g.enemies.size() == crowd + 10}[p], "the Warden does the %s" % p)
	g = fresh()
	g.levels = {}
	var spark := Sim.Ember.new()
	g.embers.append(spark)
	g._boss(DT)
	want(g.hp < g.max_hp and g.embers.is_empty(), "an ember hurts once")

	g = fresh()
	g.add_gem(Vector2(900, 0), 1)
	g.take("magnet")
	want(g.gems[0].pulled, "the magnet pulls gems")
	g.add("ghoul").pos = Vector2(50, 0)
	g.take("bomb")
	g._reap()
	want(g.enemies.is_empty(), "the bomb clears the screen")
	g.take("chest")
	want(g.pending > 0, "the chest gives a level")

	g = fresh()
	g.levels = {}
	g.add("ghoul").pos = Vector2(120, 0)
	g.add_keg(Vector2(10, 0))
	g.add_keg(Vector2(100, 0))
	g._kegs(DT)
	want(g.kegs[0].fuse > 0.5 and g.kegs[1].fuse < 0, "touching a keg lights the fuse")
	for n in 90:
		g._kegs(DT)
	want(g.kegs.is_empty() and g.enemies[0].hp <= 0, "a keg goes off and takes the next one with it")

	g = fresh()
	g.add("mudling").hp = 0
	g._reap()
	want(g.enemies.size() == 2 and g.enemies[0].kind.id == "mudlet", "a mudling splits in two")

	g = fresh()
	g.levels = {boomerang = 1}
	g.add("brute").pos = Vector2(200, 0)
	g._boomerangs(DT)
	var out := 0.0
	for n in 200:
		g._move_shots(DT)
		if not g.shots.is_empty():
			out = maxf(out, g.shots[0].pos.x)
	want(out > 90 and g.shots.is_empty(), "a boomerang goes out and comes back")

	for p in ["spiral", "drag"]:
		g = fresh()
		g.field = 1
		g.t = Sim.RUN_LENGTH
		g.step(DT)
		g.boss.pos = Vector2(300, 0)
		g.plan = p
		g.plan_t = 0.0
		for n in 60:
			g._boss(DT)
		want(g.boss.kind.id == "ferryman" and (g.embers.size() > 20 if p == "spiral" else g.pos.x > 80), "the Ferryman does the %s" % p)

	for still in [true, false]:
		g = fresh()
		g.field = 2
		g.t = Sim.RUN_LENGTH
		g.step(DT)
		g.enemies.assign([g.boss])
		g.boss.pos = Vector2(400, 0)
		g.plan = "roots"
		g.plan_t = 0.0
		var before := g.hp
		var came := 0
		for n in 60 * 4:
			if not still:  # step off every crack
				var off := Vector2.ZERO
				for r in g.roots:
					if r.wait > 0 and r.pos.distance_to(g.pos) < 70:
						off += (g.pos - r.pos).normalized() if g.pos != r.pos else Vector2.LEFT
				g.pos += off.normalized() * g.walk * DT
			came = maxi(came, g.roots.size())
			g._boss(DT)
			g.plan = ""
			g.rest = 9.0
		want(g.boss.kind.id == "oldtree" and came > 1, "the Old Tree sends up roots")
		want(g.hp < before if still else g.hp > before - 40, "roots hurt if you stand there" if still else "and can be stepped around")

	g = fresh()
	g.field = 2
	var full := g.add("bushel")
	full.hp = 0
	g._reap()
	want(g.enemies.size() == 2 and g.enemies[0].kind.id == "windfall", "a bushel spills two windfalls")

	g = fresh()
	g.levels = {bell = 6, buckle = 5}
	var near := g.add("brute")
	near.pos = Vector2(150, 0)
	for n in 40:
		g._bell(DT)
	want(near.daze > 0 and g.guard < 0.7, "Curfew leaves them dazed, and buckles soften a hit")

	g = fresh()
	g.t = Sim.RUN_LENGTH
	g.step(DT)
	g.boss.hp = 0
	g.step(DT)
	g.stay()
	g.step(DT)
	want(g.state == Sim.State.PLAYING and g.boss == null, "you can stay past dawn")
	g.t = Sim.RUN_LENGTH + 180
	g.step(DT)
	want(g.boss != null, "and the boss comes back")

	g = fresh()
	g.hero = Lesson.HERO
	g.start(1)
	var class_one := Lesson.new()
	class_one.start(g)
	var over := false
	for n in 60 * 90:
		var to := Vector2(300, 0)
		if class_one.at == 1 and not g.enemies.is_empty():
			to = g.enemies[0].pos
		elif class_one.at == 2 and not g.gems.is_empty():
			to = g.gems[0].pos
		elif class_one.at == 4 and not g.kegs.is_empty():
			to = g.kegs[0].pos
		g.dir = (to - g.pos).normalized()
		if g.state == Sim.State.LEVEL_UP:
			g.pick(0)
		else:
			g.step(DT)
		if class_one.step(g, DT):
			over = true
			break
	want(over and g.t < 60, "the lesson can be finished inside a minute (%s)" % Rules.stamp(g.t))

	for i in ["bolt", "blades", "aura", "nova", "boomerang", "flare", "bell"]:
		g = fresh()
		g.levels = {i: 1}
		var e := g.add("brute")
		# Close enough that a spark cannot slip past on either side.
		e.pos = Vector2(60 if i == "nova" else 85, 0)
		for n in 60:
			g._move_enemies(0.0)
			g._fire(DT)
			g._move_shots(DT)
		want(e.hp < 110, "%s hurts" % i)

	g = fresh()
	var kept := {}
	var look := func(key: String) -> int: return kept.get(key, 0)
	want(not Deeds.LIST.keys().any(func(id: String) -> bool: return Deeds.done(id, look, g)), "a new save has no deeds done")
	for n in 12:
		g.add("bat").pos = Vector2(400 + n, 0)
	g.add_keg(Vector2(400, 0))
	g.kegs[0].fuse = 0.0
	g._kegs(DT)
	want(g.best_keg == 12 and Deeds.done("keg", look, g), "a keg counts what it took")
	g.t = 300
	g.level = 50
	g.kills = 10000
	g.dawns = 2
	g.hp = 5
	g.state = Sim.State.WON
	g.levels = {bolt = 6, nova = 6, aura = 6}
	for key in ["won_0", "won_1", "won_2"]:
		kept[key] = 1
	for n in Rules.HEROES.size():
		kept["won_as_%d" % n] = 1
	for i: String in Deeds.weapons():
		kept["made_" + i] = 1
	for n in Rules.KEEPSAKES.size():
		kept["kept_%d" % n] = 1
	for i: String in Rules.NAMES:
		kept["met_" + i] = 1
	for p: String in Rules.PERKS:
		kept["perk_" + p] = Rules.PERK_TOP
	for id: String in Deeds.LIST:
		want(Deeds.done(id, look, g), "deed: " + Deeds.LIST[id][0])

	# The game's share of a frame only: with no window, nothing is drawn.
	g = fresh()
	g.quiet = true
	g.lesson = true  # nothing spawns by itself and you cannot die
	g.levels = {bolt = 6, nova = 6, aura = 6, blades = 6, boomerang = 6, flare = 6}
	var spent := 0
	for n in 120:
		while g.enemies.size() < Sim.ENEMY_CAP:
			var at := g.made
			g.add("ghoul").pos = g.pos + Vector2.from_angle(at * 2.4) * (40 + at % Sim.ENEMY_CAP * 1.5)
		var began := Time.get_ticks_usec()
		g.step(DT)
		spent += Time.get_ticks_usec() - began
	var each := spent / 120.0 / 1000.0
	want(each < DT * 1000, "a full crowd steps inside one frame (%.2f ms)" % each)


## The whole game with a pad and nothing else: every button on every screen can be reached, and the way through works.
func pad(m: Node2D) -> void:
	m.testing = true
	m.filming = false
	m.set_process(false)
	await _tap(m, JOY_BUTTON_A)
	want(m.screen == "main" and m.pad, "A skips the splash")
	await _reach(m, "main menu")
	await _tap(m, JOY_BUTTON_A)
	want(m.lesson != null, "A starts the lesson")
	await _tap(m, JOY_BUTTON_Y)
	want(m.lesson == null and m.screen == "hero", "Y skips it")
	await _reach(m, "heroes")
	await _pick(m, KEY_O)
	want(m.settings, "settings open")
	await _reach(m, "settings")
	await _tap(m, JOY_BUTTON_B)
	want(not m.settings, "B closes them")
	await _pick(m, KEY_B)
	for n in Rules.FIELDS.size() + 2:
		want(m.almanac and m.page == n, "almanac page %d" % (n + 1))
		await _reach(m, "almanac")
		await _tap(m, JOY_BUTTON_Y)
	await _tap(m, JOY_BUTTON_B)
	want(not m.almanac, "B closes the almanac")
	await _tap(m, JOY_BUTTON_A)
	want(m.sim.state == Sim.State.PLAYING, "A starts a run")
	await _tap(m, JOY_BUTTON_START)
	want(m.sim.state == Sim.State.PAUSED, "Start pauses")
	await _reach(m, "paused")
	await _tap(m, JOY_BUTTON_START)
	want(m.sim.state == Sim.State.PLAYING, "Start goes on")
	m.sim.pending = 1
	m.sim._offer()
	await _look(m)
	await _reach(m, "cards")
	m.focus = -1
	var first: String = m.sim.offers[0]
	var had: int = m.sim.lv(first)
	await _tap(m, JOY_BUTTON_A)
	want(m.sim.lv(first) == had + 1 and m.sim.state == Sim.State.PLAYING, "A takes the first card")
	m.sim.state = Sim.State.WON
	await _look(m)
	await _reach(m, "dawn")
	await _pick(m, KEY_E)
	want(m.sim.state == Sim.State.PLAYING, "you can stay out past dawn")
	m.sim.state = Sim.State.DEAD
	await _look(m)
	await _reach(m, "the end")
	await _tap(m, JOY_BUTTON_B)
	want(m.sim.state == Sim.State.TITLE and m.screen == "main", "B goes home")
	print("CHECK DONE ", bad, " failed")
	m.get_tree().quit(bad)


## Draws once, so the buttons on screen are the ones that belong there.
func _look(m: Node2D) -> void:
	m.animate(DT)
	await m.get_tree().process_frame
	await m.get_tree().process_frame


func _tap(m: Node2D, button: JoyButton) -> void:
	await _look(m)
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	m._unhandled_input(e)
	await _look(m)


## Every way you can push from every button, starting where the first push lands.
func _paths(m: Node2D) -> Array[int]:
	var been: Array[int] = [0]
	var n := 0
	while n < been.size():
		for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			m.focus = been[n]
			m._move_focus(way)
			if m.focus not in been:
				been.append(m.focus)
		n += 1
	m.focus = -1
	return been


func _reach(m: Node2D, where: String) -> void:
	await _look(m)
	var been := _paths(m)
	var missed: Array = []
	for n in m.buttons.size():
		if n not in been:
			missed.append(OS.get_keycode_string(m.buttons[n].key))
	want(m.buttons.size() > 0 and missed.is_empty(), "%s: all %d buttons in reach %s" % [where, m.buttons.size(), missed if missed else ""])


## Lands on the button for this key, if a pad can get there, and presses A.
func _pick(m: Node2D, key: Key) -> void:
	await _look(m)
	for n in _paths(m):
		if m.buttons[n].key == key:
			m.focus = n
			await _tap(m, JOY_BUTTON_A)
			return
	want(false, "a pad can press " + OS.get_keycode_string(key))
