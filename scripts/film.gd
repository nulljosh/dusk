class_name Film
extends RefCounted
## The bot plays one winning run on camera. Run with --write-movie so every frame is saved at a steady 60.

const DT := 1.0 / 60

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
	var g := _start(3, 0)
	main.sim = g
	# The bot is kept alive so every hour of the night gets a picture.
	for t: float in [20.0, 110.0, 240.0, 420.0, 560.0, 606.0]:
		while g.t < t and g.state != Sim.State.WON:
			_nudge(g)
		while g.state == Sim.State.LEVEL_UP:
			g.bot(true)
		g.quiet = false
		for i in 12:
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


## One step for a bot that cannot die.
func _nudge(g: Sim) -> void:
	g.hp = g.max_hp
	if g.state == Sim.State.DEAD:
		g.state = Sim.State.PLAYING
	g.bot(true)
	if g.state == Sim.State.PLAYING:
		g.step(DT)


func snap(path: String) -> void:
	main.animate(DT)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	main.get_viewport().get_texture().get_image().save_png(path)
	print("shot ", path.get_file(), " at ", Rules.stamp(main.sim.t))
