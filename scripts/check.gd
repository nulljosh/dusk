class_name Check
## Self-check with no window: godot --headless --path . -- --check [part]

const DT := 1.0 / 60

var bad := 0


func want(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
	print("PASS " if ok else "FAIL ", what)


func play(run_seed: int, move: bool, hero := 0, until := 900.0) -> Sim:
	var g := Sim.new()
	g.quiet = true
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


## Parts share nothing, so CI runs them side by side: rules, replay, mage, knight, witch. No part means all of them.
func run(part := "") -> int:
	var all := part == ""
	if all or part == "rules":
		_rules()
	if all or part == "replay":
		for s in [1, 2, 3]:
			var g := play(s, false)
			want(g.state == Sim.State.DEAD and g.t < 300, "standing still loses (seed %d)" % s)
		var one := play(9, true, 0, 180)
		var two := play(9, true, 0, 180)
		want(one.t == two.t and one.kills == two.kills and one.level == two.level and one.pos == two.pos, "same seed, same run")
	for n in 3:
		var hero: String = Rules.HEROES[n].name
		if all or part == hero.to_lower():
			var g := play(n + 1, true, n)
			want(g.level > 20 and g.t > 300, "%s: the bot gets past five minutes" % hero)
	print("CHECK DONE ", bad, " failed")
	return bad


func _rules() -> void:
	var g := fresh()
	g.t = Sim.RUN_LENGTH
	g.step(DT)
	g.warden.hp = 0
	g.hp = -1
	g.step(DT)
	want(g.state == Sim.State.WON, "killing the Warden wins")
	want(g.enemies.is_empty(), "dawn clears the field")

	for p in ["charge", "ring", "call"]:
		g = fresh()
		g.t = Sim.RUN_LENGTH
		g.step(DT)
		g.warden.pos = Vector2(300, 0)
		g.plan = p
		g.plan_t = 0.5
		g.plan_dir = Vector2.LEFT
		var stood := g.warden.pos
		for n in 20:
			g._move_enemies(DT)
			g._warden(DT)
		want(g.warden.pos == stood, "the Warden holds still before a %s" % p)
		var crowd := g.enemies.size()
		for n in 20:
			g._move_enemies(DT)
			g._warden(DT)
		want({charge = g.warden.pos.x < 270, ring = g.embers.size() == 16, call = g.enemies.size() == crowd + 10}[p], "the Warden does the %s" % p)
	g = fresh()
	g.levels = {}
	var spark := Sim.Ember.new()
	g.embers.append(spark)
	g._warden(DT)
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
	for i in ["bolt", "blades", "aura", "nova"]:
		g = fresh()
		g.levels = {i: 1}
		var e := g.add("brute")
		e.pos = Vector2(85, 0)
		for n in 30:
			g._move_enemies(0.0)
			g._fire(DT)
			g._move_shots(DT)
		want(e.hp < 110, "%s hurts" % i)
