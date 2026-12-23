class_name Film
extends RefCounted
## The bot plays one winning run on camera. Run with --write-movie so every frame is saved at a steady 60.

const DT := 1.0 / 60
## Clock, hero, level, build, and for the Warden the attack to show.
const SCENES := [
	[20.0, 0, 3, {bolt = 2}],
	[110.0, 1, 12, {blades = 3, bolt = 2, boots = 1}],
	[240.0, 2, 24, {aura = 4, bolt = 3, nova = 2, heart = 2}],
	[420.0, 0, 42, {bolt = 6, haste = 3, aura = 5, nova = 4, blades = 3, might = 2}],
	[560.0, 1, 58, {blades = 6, boots = 4, bolt = 6, haste = 5, nova = 5, aura = 4, might = 3}],
	[626.0, 0, 64, {bolt = 6, haste = 5, blades = 5, aura = 3, heart = 3}, "ring"],
	[627.0, 2, 64, {aura = 6, heart = 5, nova = 5, bolt = 4}, "charge"],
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


func _start(run_seed: int, hero: int) -> Sim:
	var g := Sim.new()
	g.size = main.view
	g.quiet = true
	g.hero = hero
	g.start(run_seed)
	return g


func _winner() -> Array:
	for s in range(1, 20):
		var g := _start(s, s % 3)
		_until(g, 760)
		print("seed %d: %s at %s, %d kills" % [s, Sim.State.keys()[g.state], Rules.stamp(g.t), g.kills])
		if g.state == Sim.State.WON:
			return [s, s % 3, g.t]
	return []


func play(m: Node2D, kind: String) -> void:
	main = m
	await frame()
	main.view = main.get_viewport_rect().size
	var trailer := kind == "trailer"
	var won := _winner()
	if won.is_empty():
		print("FAIL no winning run")
		main.get_tree().quit(1)
		return
	var end: float = won[2]
	var cuts := [
		[3.0, 3.0, "One of you."], [70.0, 3.0, "More of them."], [200.0, 3.5, "You move. Your weapons do the rest."],
		[330.0, 3.5, "Pick. Stack. Evolve."], [480.0, 3.5, "Last ten minutes."], [end - 4, 7.5, "Then kill the Warden."],
	] if trailer else [[0.0, 30.0, ""], [120.0, 20.0, ""], [300.0, 20.0, ""], [480.0, 15.0, ""], [end - 15, 20.0, ""]]
	for i in 120:
		await frame()
	var g := _start(won[0], won[1])
	for c in cuts:
		g.quiet = true
		_until(g, c[0])
		g.quiet = false
		main.sim = g
		main.fx.clear()
		main.caption = c[2]
		var hold := 0
		for i in int(c[1] * 60):
			hold = hold + 1 if g.state == Sim.State.LEVEL_UP else 0
			# Same order as the search run, so the replay is exact.
			if hold == 0 or hold > (24 if trailer else 60):
				hold = 0
				g.bot(true)
				if g.state == Sim.State.PLAYING:
					main.advance(DT)
			await frame()
		print("cut %s: %s, %d enemies" % [Rules.stamp(c[0]), Sim.State.keys()[g.state], g.enemies.size()])
	if trailer:
		main.caption = ""
		main.sim = Sim.new()
		for i in 180:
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
	main.set_process(false)
	main.save.set_value("dusk", "coins", 135)
	main.save.set_value("dusk", "best", 512)
	main.save.set_value("dusk", "perk_health", 2)
	await snap(dir + "/title.png")
	main.settings = true
	await snap(dir + "/settings.png")
	main.settings = false
	var g: Sim
	for n in SCENES.size():
		var scene: Array = SCENES[n]
		var t: float = scene[0]
		g = _start(n + 1, scene[1])
		# Start a little early with a likely build, and let the crowd arrive. The bot cannot die here.
		g.t = maxf(0, t - 25)
		g.elites = int(g.t / 120)
		g.level = scene[2]
		g.levels = scene[3].duplicate()
		main.sim = g
		main.fx.clear()
		while g.t < t:
			_nudge(g)
		if t > Sim.RUN_LENGTH:
			g.warden.pos = g.pos + Vector2(250, -60)
			g.warden.hp = g.warden_full() * 0.7
			g.plan = scene[4]
			g.plan_t = 0.4
			g.plan_dir = (g.pos - g.warden.pos).normalized()
			if scene[4] == "ring":
				g.plan_t = 0.05
		while g.state == Sim.State.LEVEL_UP:
			g.bot(true)
		g.quiet = false
		for i in 20 if t > Sim.RUN_LENGTH else 12:
			_nudge(g)
			main.animate(DT)
		g.quiet = true
		await snap("%s/field_%03d.png" % [dir, t])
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


## One step for a bot that cannot die, against a Warden that cannot either.
func _nudge(g: Sim) -> void:
	g.hp = g.max_hp
	if g.warden != null:
		g.warden.hp = maxf(g.warden.hp, g.warden_full() * 0.6)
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
