class_name Film
extends RefCounted
## The bot plays one winning run on camera. Run with --write-movie so every frame is saved at a steady 60.

const DT := 1.0 / 60
## Clock, hero, level, build, the boss attack to show, and the field (0 if left out).
const SCENES := [
	[20.0, 0, 3, {bolt = 2}],
	[110.0, 1, 12, {blades = 3, bolt = 2, boots = 1}],
	[240.0, 2, 24, {aura = 4, bolt = 3, nova = 2, heart = 2}],
	[420.0, 0, 42, {bolt = 6, haste = 3, aura = 5, nova = 4, blades = 3, might = 2}],
	[560.0, 1, 58, {blades = 6, boots = 4, bolt = 6, haste = 5, nova = 5, aura = 4, might = 3}],
	[626.0, 0, 64, {bolt = 6, haste = 5, blades = 5, aura = 3, heart = 3}, "ring"],
	[627.0, 2, 64, {aura = 6, heart = 5, nova = 5, bolt = 4}, "charge"],
	[25.0, 3, 4, {boomerang = 2}, "", 1],
	[250.0, 3, 25, {boomerang = 4, flare = 3, magnet = 2}, "", 1],
	[430.0, 0, 44, {bolt = 5, flare = 6, wick = 3, boomerang = 3, aura = 3}, "", 1],
	[628.0, 3, 64, {boomerang = 6, magnet = 5, flare = 5, blades = 3}, "spiral", 1],
	[629.0, 1, 64, {blades = 6, boots = 5, flare = 4, bolt = 4}, "drag", 1],
	[30.0, 4, 4, {bell = 2}, "", 2],
	[260.0, 4, 26, {bell = 4, bolt = 3, buckle = 2}, "", 2],
	[440.0, 2, 46, {aura = 5, bell = 6, buckle = 5, nova = 3}, "", 2],
	[631.0, 4, 64, {bell = 6, buckle = 5, boomerang = 5, blades = 4}, "roots", 2],
]

var main: Node2D
var ticks := 0


func frame() -> void:
	await main.get_tree().process_frame


func _until(g: Sim, t: float) -> void:
	while g.t < t and g.state != Sim.State.DEAD and g.state != Sim.State.WON:
		g.bot(true)
		if g.state == Sim.State.PLAYING:
			g.step(DT)


func _start(run_seed: int, hero: int, field := 0) -> Sim:
	var g := Sim.new()
	g.size = main.view
	g.quiet = true
	g.hero = hero
	g.field = field
	if field > 0:
		g.perks = {health = 3, damage = 3}  # what the coins from beating the Warden buy
	g.start(run_seed)
	return g


## The Monk leads on the Orchard, so the trailer shows him.
func _cast(s: int, field: int) -> int:
	return 4 if field == 2 else (s + field * 2) % 4


func _winner(field := 0) -> Array:
	for s in range(1, 40):
		var g := _start(s, _cast(s, field), field)
		_until(g, 760)
		print("seed %d: %s at %s, %d kills" % [s, Sim.State.keys()[g.state], Rules.stamp(g.t), g.kills])
		if g.state == Sim.State.WON:
			return [s, _cast(s, field), g.t]
	return []


func play(m: Node2D, kind: String) -> void:
	main = m
	await frame()
	main.view = main.get_viewport_rect().size
	var trailer := kind == "trailer"
	# One winning run on each field. Cuts are [field, clock, seconds, caption].
	var won: Array[Array] = [_winner(0), _winner(1), _winner(2)]
	if won.any(func(w: Array) -> bool: return w.is_empty()):
		print("FAIL no winning run")
		main.get_tree().quit(1)
		return
	var cuts := [
		[0, 14.0, 1.8, "The sun goes down."], [0, 100.0, 2.2, "They come out."], [0, 215.0, 3.2, "You move. Your weapons do the rest."],
		[0, 420.0, 2.8, "Stack them. Evolve them."], [0, won[0][2] - 3.6, 5.6, "Kill the Warden."],
		[1, 60.0, 2.4, "Then try the Marsh."], [1, 480.0, 2.6, ""], [1, won[1][2] - 3.2, 4.4, "Beat the Ferryman."],
		[2, 90.0, 2.4, "Past it, the Orchard."], [2, 450.0, 2.6, "Five heroes. Three maps."], [2, won[2][2] - 4.0, 6.0, "Cut down the Old Tree."],
	] if trailer else [
		[0, 0.0, 20.0, ""], [0, 300.0, 15.0, ""], [0, won[0][2] - 12, 16.0, ""],
		[1, 20.0, 15.0, ""], [1, 300.0, 15.0, ""], [1, won[1][2] - 12, 16.0, ""],
		[2, 20.0, 15.0, ""], [2, 300.0, 15.0, ""], [2, won[2][2] - 12, 16.0, ""],
	]
	for i in 100:
		await frame()
	var runs: Array[Sim] = [_start(won[0][0], won[0][1]), _start(won[1][0], won[1][1], 1), _start(won[2][0], won[2][1], 2)]
	for c in cuts:
		var g := runs[c[0]]
		g.quiet = true
		_until(g, c[1])
		g.quiet = false
		main.sim = g
		main.new_run()
		main.last_print = g.pos
		main.caption = c[3]
		var hold := 0
		for i in int(c[2] * 60):
			hold = hold + 1 if g.state == Sim.State.LEVEL_UP else 0
			# Same order as the search run, so the replay is exact.
			if hold == 0 or hold > (20 if trailer else 60):
				hold = 0
				g.bot(true)
				if g.state == Sim.State.PLAYING:
					main.advance(DT)
			await frame()
		print("cut %s %s: %s, %d enemies" % [Rules.FIELDS[c[0]].name, Rules.stamp(c[1]), Sim.State.keys()[g.state], g.enemies.size()])
	if trailer:
		main.sim = Sim.new()
		main.caption = "Free at lanternjack.jaybulb.com"
		for i in 200:
			await frame()
	print("FILM DONE")
	main.get_tree().quit()


## Every screen, saved as a picture.
func shots(m: Node2D, dir: String) -> void:
	main = m
	DirAccess.make_dir_recursive_absolute(dir)
	await frame()
	main.view = main.get_viewport_rect().size
	main.filming = false
	main._fit()
	await frame()
	main.view = main.get_viewport_rect().size
	main.touch = main.tall
	if main.tall:
		main.notch = Vector4(0, 0.07, 0, 0.04)  # an iPhone's
	main.set_process(false)
	for t in [0.7, 1.9]:
		main.splash_t = t
		await snap(dir + "/splash_%d.png" % (t * 10))
	main.screen = "main"
	await snap(dir + "/menu.png")
	main.teach()
	main.lesson.moved = 9.0
	for i in 40:
		main.sim.step(DT)
		main.lesson.step(main.sim, DT)
	await snap(dir + "/lesson.png")
	main.to_main()
	main.screen = "hero"
	main.save.set_value("dusk", "coins", 135)
	main.save.set_value("dusk", "best", 512)
	main.save.set_value("dusk", "perk_health", 2)
	await snap(dir + "/title.png")
	main.settings = true
	await snap(dir + "/settings.png")
	main.settings = false
	main.save.set_value("dusk", "won_0", 1)
	main.save.set_value("dusk", "field", 1)
	await snap(dir + "/title_marsh.png")
	main.save.set_value("dusk", "won_1", 1)
	main.save.set_value("dusk", "field", 2)
	await snap(dir + "/title_orchard.png")
	for id in ["bat", "ghoul", "bones", "brute", "elite", "warden", "croaker", "wisp", "windfall", "queen"]:
		main.save.set_value("dusk", "met_" + id, id.length() * 137)
	for id in ["bolt", "aura", "flare", "bell"]:
		main.save.set_value("dusk", "made_" + id, 1)
	main.almanac = true
	await snap(dir + "/almanac.png")
	main.page = 2
	await snap(dir + "/almanac_orchard.png")
	main.page = 3
	for i in [0, 2, 5, 7]:
		main.save.set_value("dusk", "kept_%d" % i, 1)
	await snap(dir + "/keepsakes.png")
	main.page = 4
	for id in ["five", "warden", "evolve", "keg", "level"]:
		main.save.set_value("dusk", "deed_" + id, 1)
	await snap(dir + "/deeds.png")
	main.almanac = false
	var g: Sim
	for n in SCENES.size():
		g = _stage(n)
		await snap("%s/%s_%03d.png" % [dir, ["field", "marsh", "orchard"][g.field], SCENES[n][0]])
	g.state = Sim.State.PAUSED
	await snap(dir + "/paused.png")
	g.state = Sim.State.WON
	main.gain = 240
	main.animate(2.0)
	await snap(dir + "/won.png")
	g = _start(5, 2)
	main.sim = g
	_until(g, 60)
	g.state = Sim.State.LEVEL_UP
	g.offers = ["aura", "nova", "boots"]
	g.levels = {aura = 5, heart = 1, bolt = 2}
	await snap(dir + "/cards.png")
	g.state = Sim.State.DEAD
	main.gain = 12
	await snap(dir + "/dead.png")
	print("SHOTS DONE")
	main.get_tree().quit()


## Puts one of the SCENES on screen, a moment into the action.
func _stage(n: int) -> Sim:
	var scene: Array = SCENES[n]
	var t: float = scene[0]
	var g := _start(n + 1, scene[1])
	g.field = scene[5] if scene.size() > 5 else 0
	# Start a little early with a likely build, and let the crowd arrive. The bot cannot die here.
	g.t = maxf(0, t - 25)
	g.elites = int(g.t / 120)
	g.level = scene[2]
	g.levels = scene[3].duplicate()
	main.sim = g
	main.new_run()
	g.quiet = false
	while g.t < t:
		_nudge(g)
		main.animate(DT)
	g.add_keg(g.pos + Vector2(170, 90))
	if t > Sim.RUN_LENGTH:
		g.boss.pos = g.pos + Vector2(250, -60)
		g.boss.hp = g.boss_full() * 0.7
		g.plan = scene[4]
		g.plan_t = 0.4
		g.plan_dir = (g.pos - g.boss.pos).normalized()
		if scene[4] in ["ring", "spiral", "drag"]:
			g.plan_t = 0.05
	while g.state == Sim.State.LEVEL_UP:
		g.bot(true)
	g.quiet = false
	for i in (70 if scene[4] in ["spiral", "roots"] else 24) if t > Sim.RUN_LENGTH else 12:
		_nudge(g)
		main.animate(DT)
	g.quiet = true
	return g


## What goes on the shop page: the crowd, the three bosses, and the choice of cards.
func store(m: Node2D, dir: String) -> void:
	main = m
	DirAccess.make_dir_recursive_absolute(dir)
	await frame()
	main.view = main.get_viewport_rect().size
	if main.view.y > main.view.x * 1.8:
		main.notch = Vector4(0, 0.07, 0, 0.04)  # an iPhone's
	main.set_process(false)
	for n in [3, 6, 9, 10, 14, 15]:
		var g := _stage(n)
		# The hero has to be easy to find: anyone standing on them takes a few steps back
		for e in g.enemies:
			var off: Vector2 = e.pos - g.pos
			if e != g.boss and off.length() < 60:
				e.pos = g.pos + off.normalized() * (60 + off.length() * 0.4)
		await snap("%s/store_%02d.png" % [dir, n])
		if n == 3:
			g.state = Sim.State.LEVEL_UP
			g.offers = ["bell", "blades", "haste"]
			g.levels.blades = 5
			g.levels.boots = 1
			await snap(dir + "/store_cards.png")
	print("SHOTS DONE")
	main.get_tree().quit()


## One step for a bot that cannot die, against a Warden that cannot either.
func _nudge(g: Sim) -> void:
	g.hp = g.max_hp
	if g.boss != null:
		g.boss.hp = maxf(g.boss.hp, g.boss_full() * 0.6)
	if g.state == Sim.State.DEAD:
		g.state = Sim.State.PLAYING
	g.bot(true)
	if g.state == Sim.State.PLAYING:
		g.step(DT)


func snap(path: String) -> void:
	main.animate(DT)
	if DisplayServer.get_name() == "headless":
		await frame()  # nothing is ever drawn with no window, so only the steps get tested
	else:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		main.get_viewport().get_texture().get_image().save_png(path)
	print("shot ", path.get_file(), " at ", Rules.stamp(main.sim.t))


## The worst ten seconds of each field, as fast as this machine can draw them.
func bench(m: Node2D) -> void:
	main = m
	main.set_process(false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await frame()
	main.view = main.get_viewport_rect().size
	print("BENCH %s, %s" % [RenderingServer.get_video_adapter_name(), DisplayServer.window_get_size()])
	for field in Rules.FIELDS.size():
		var g := _start(3, 1, field)
		g.t = 560.0
		g.level = 60
		g.levels = {blades = 6, boots = 5, bolt = 6, haste = 5, nova = 5, aura = 5, bell = 5, boomerang = 5, flare = 5}
		g.quiet = false
		main.sim = g
		main.new_run()
		var times := PackedFloat32Array()
		var most := 0
		var rules := 0.0
		var parts := {}
		for i in 1200:
			var began := Time.get_ticks_usec()
			_nudge(g)
			while g.enemies.size() < Sim.ENEMY_CAP:
				g.add(Rules.FIELDS[field].cast[g.enemies.size() % 4])
			var thought := Time.get_ticks_usec()
			main.animate(DT)
			var moved := Time.get_ticks_usec()
			await frame()
			if i >= 600:
				rules += (thought - began) / 1000.0
				parts.animate = parts.get("animate", 0.0) + (moved - thought) / 1000.0
				parts.draw = parts.get("draw", 0.0) + (Time.get_ticks_usec() - moved) / 1000.0
				times.append((Time.get_ticks_usec() - began) / 1000.0)
				most = maxi(most, g.enemies.size())
		times.sort()
		var total := 0.0
		for ms in times:
			total += ms
		print("BENCH %s: %d enemies, %.0f frames a second, slowest one in a hundred %.1f ms" % [Rules.FIELDS[field].name, most, 1000.0 * times.size() / total, times[int(times.size() * 0.99)]])
		print("BENCH   rules %.1f ms, effects %.1f, drawing %.1f; %d gems, %d effects, %d marks" % [rules / times.size(), parts.animate / times.size(), parts.draw / times.size(), g.gems.size(), main.fx.size(), main.marks.size()])
	print("BENCH DONE")
	main.get_tree().quit()
