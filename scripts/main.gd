extends Node2D
## Window, input, saves, music and all drawing. The game itself is sim.gd.
## Flags after `--`: --demo [FIELD] (the bot plays in the window), --check, --shots DIR, --store DIR (pictures for the Steam page), --film trailer|run|guide:a..d (with --write-movie), --bench (how fast is a full crowd).

const S := 3.0  # screen pixels per art pixel, everywhere in the field
const SHEET := preload("res://art/sprites.png")
const PROPS := preload("res://art/props.png")
const LETTERS := preload("res://art/font.png")
const TITLE := preload("res://art/title.png")
const SCENES := [TITLE, preload("res://art/title_marsh.png"), preload("res://art/title_orchard.png")]
const WORDMARK := preload("res://art/wordmark.png")
const WORDMARK_TALL := preload("res://art/wordmark_tall.png")  # two lines, for a phone
const SAVE := "user://save.cfg"
const SETTINGS := {music = "Music", sound = "Sounds", shake = "Screen shake", full = "Full screen"}
const DEFAULTS := {music = 4, sound = 4, shake = 1}
const HERO_ART := ["mage", "knight", "witch", "ranger", "monk"]
const PROP_ODDS := [["tuft", "tuft", "tuft", "tuft2", "tuft2", "tuft2", "flower", "flower", "flower2", "pebble", "pebble", "pebble", "shroom", "stone", "stone", "grave", "cross", "stump", "bone", "slab", "slab", "fence"],
	["reeds", "reeds", "reeds", "reeds", "tuft", "tuft2", "lily", "lily", "lilyflower", "puddle", "puddle", "puddle", "pebble", "log", "post", "shroom", "bone"],
	["leaves", "leaves", "leaves", "leaves", "leaves2", "leaves2", "leaves2", "tuft", "tuft", "tuft2", "crate", "ladder", "sapling", "stump", "stump", "log", "pebble", "shroom", "fence"]]
const STAIN := {bat = "v", ghoul = "g", bones = "T", brute = "w", elite = "o", warden = "V", croaker = "g",
	wisp = "B", mudling = "h", mudlet = "h", snag = "m", toad = "g", ferryman = "b",
	windfall = "w", wasp = "o", bushel = "h", rootling = "h", queen = "o", oldtree = "h"}
const MARKS := 260
const THUMB := 66.0  # how far a finger drags for full speed
const FLIES := ["bat", "wasp"]
const NOBODY := 1 << 40  # no finger. Not -1: iPhones may number fingers below zero
const SPLASH := 3.4  # seconds. Any key skips it
const LOG := "user://runs.log"
const FULL := 250  # enemies alive that count as a full crowd in the log
const SHADOW := {bat = "shadow_s", ghoul = "shadow_s", bones = "shadow_s", brute = "shadow_m", elite = "shadow_l", warden = "shadow_xl",
	croaker = "shadow_s", wisp = "shadow_s", mudling = "shadow_m", mudlet = "shadow_s", snag = "shadow_m", toad = "shadow_l", ferryman = "shadow_xl",
	windfall = "shadow_s", wasp = "shadow_s", bushel = "shadow_m", rootling = "shadow_m", queen = "shadow_l", oldtree = "shadow_xl"}

var sim := Sim.new()
var save := ConfigFile.new()
var music := AudioStreamPlayer.new()
var sound := Sound.new()
var ground := Node2D.new()
var props := Node2D.new()
var stage := Node2D.new()
var hud := Node2D.new()
var ground_mat := ShaderMaterial.new()
var props_mat := ShaderMaterial.new()

var view := Vector2(1280, 800)
var clock := 0.0
var filming := false  # the bot is playing: no saves, no menus
var counting := false  # I shows the frames a second, to check a slow computer
var demo := false
var held := 0.0  # how long the demo has shown the cards
var said := 0.0  # since the demo last printed its clock
var caption := ""
var gain := 0  # coins from the run that just ended
var fx: Array[Dictionary] = []
var shake := 0.0
var hit := 0.0
var glare := 0.0
var walked := 0.0
var dawn := 0.0
var buttons: Array[Dictionary] = []
var focus := -1  # the button the pad or arrows are on, -1 while the mouse leads
var settings := false
var almanac := false
var news: PackedStringArray = []  # what the last run opened
var screen := "splash"  # while no run is on: splash, main or hero
var splash_t := 0.0
var lesson: Lesson
var touch := false  # someone is using a finger
var pad := false  # or a game pad
var testing := false  # nothing gets written to disk
var thumb := NOBODY
var thumb_at := Vector2.ZERO
var thumb_dir := Vector2.ZERO
var tall: bool:  # a phone held upright
	get: return view.y > view.x
var notch := Vector4.ZERO  # how much of the view a phone covers: left, top, right, bottom, as shares of it
var safe: Rect2:  # the rest of the view, where the corners of the screen go
	get: return Rect2(view.x * notch.x, view.y * notch.y, view.x * (1 - notch.x - notch.z), view.y * (1 - notch.y - notch.w))
var paid := 0  # coins already banked this run, when you stay past dawn
var marks: Array[Dictionary] = []  # what the dead leave on the ground
var mark_turn := 0
var soles := 0  # prints left on your boots
var sole_colour := Color.WHITE
var last_print := Vector2.ZERO
var slow := 0.0  # seconds of slow motion left, in real time
var page := 0  # of the almanac
var toasts: Array[Array] = []  # [sprite, name, line], shown one at a time
var toast_t := 0.0
var tally := {}  # what died this run
var crowd_fps := 0.0  # lowest frame rate with a full crowd this run, 0 if there never was one
var checker: Check
var camera_man: Film  # held here, or it is freed at its first await and the film never ends


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var part := args.find("--check")
	var pads := part >= 0 and args.size() > part + 1 and args[part + 1] == "pad"
	if part >= 0 and not pads:
		get_tree().quit(Check.new().run(args[part + 1] if args.size() > part + 1 else ""))
		return
	ground_mat.shader = preload("res://art/ground.gdshader")
	ground_mat.set_shader_parameter("tile", preload("res://art/ground.png"))
	props_mat.shader = preload("res://art/props.gdshader")
	ground.material = ground_mat
	props.material = props_mat
	ground.draw.connect(func() -> void: ground.draw_rect(Rect2(Vector2.ZERO, view), Color.WHITE))
	props.draw.connect(_draw_props)
	stage.draw.connect(_draw_stage)
	hud.draw.connect(_draw_hud)
	for n in [ground, props, stage, hud]:
		add_child(n)
	var song: AudioStreamOggVorbis = load("res://music.ogg")
	song.loop = true
	music.stream = song
	add_child(music)
	add_child(sound)

	var film := args.find("--film")
	var bench := args.has("--bench")
	var shots := args.find("--shots")
	var store := args.find("--store")
	var show := args.find("--demo")
	demo = show >= 0
	filming = film >= 0 or shots >= 0 or store >= 0 or demo or bench or pads
	if not filming:
		_move_in()
		save.load(SAVE)
		sim.hero = clampi(num("hero"), 0, Rules.HEROES.size() - 1)
		sim.field = clampi(num("field"), 0, Rules.FIELDS.size() - 1)
		_deeds(true)  # whatever an older save already earned
		# Only where there is a window to size. A phone keeps its own size but Godot believes the new one, and everything is drawn huge.
		if not (OS.has_feature("web") or OS.has_feature("mobile")):
			var k := DisplayServer.screen_get_scale()
			if k > 1:
				get_window().size = Vector2i(view * k)
				get_window().move_to_center()
			get_window().min_size = Vector2i(Vector2(800, 520) * k)
	_fit()
	get_window().size_changed.connect(_fit)
	_apply()
	music.play()
	if demo:
		sim.field = int(args[show + 1]) if args.size() > show + 1 else 0
		sim.hero = 3 if sim.field else 1
		sim.start(Time.get_ticks_usec())
	if pads:
		checker = Check.new()
		checker.pad(self)
	elif film >= 0:
		if args[film + 1].begins_with("guide:"):
			camera_man = Guide.new()
			camera_man.film(self, args[film + 1].get_slice(":", 1))
		else:
			camera_man = Film.new()
			camera_man.play(self, args[film + 1])
	elif bench:
		camera_man = Film.new()
		camera_man.bench(self)
	elif store >= 0:
		camera_man = Film.new()
		camera_man.store(self, args[store + 1])
	elif shots >= 0:
		camera_man = Film.new()
		camera_man.shots(self, args[shots + 1])


## An upright phone gets a narrow view, so letters stay big enough to read.
func _fit() -> void:
	var w := get_window()
	var up := w.size.y > w.size.x
	w.content_scale_size = Vector2i(660, 1000) if up else Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height"))
	thumb = NOBODY
	thumb_dir = Vector2.ZERO
	touch = touch or up


func _find_notch() -> void:
	var all := Vector2(DisplayServer.window_get_size())
	var clear := Rect2(DisplayServer.get_display_safe_area())
	if all.x > 0 and all.y > 0 and clear.has_area():
		notch = Vector4(clear.position.x / all.x, clear.position.y / all.y, 1 - clear.end.x / all.x, 1 - clear.end.y / all.y).clampf(0, 0.25)


func num(key: String) -> int:
	return save.get_value("dusk", key, DEFAULTS.get(key, 0))


## Puts the saved settings to work.
func _apply() -> void:
	var loud := 0.0 if num("muted") else num("music") / 5.0
	music.volume_db = linear_to_db(maxf(loud * 0.6, 0.0001))
	sound.level = 0.0 if num("muted") else num("sound") / 5.0
	if not filming and DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if num("full") else DisplayServer.WINDOW_MODE_WINDOWED
		var now := DisplayServer.window_get_mode()
		if (now == DisplayServer.WINDOW_MODE_FULLSCREEN) != (want == DisplayServer.WINDOW_MODE_FULLSCREEN):
			DisplayServer.window_set_mode(want)


## The game was called Dusk until 3.1. Its save comes along the first time.
func _move_in() -> void:
	var old := OS.get_user_data_dir().get_base_dir().path_join("Dusk/save.cfg")
	if not FileAccess.file_exists(SAVE) and FileAccess.file_exists(old):
		DirAccess.copy_absolute(old, ProjectSettings.globalize_path(SAVE))


func _keep() -> void:
	if not testing:
		save.save(SAVE)


func put(key: String, v: int) -> void:
	save.set_value("dusk", key, v)
	_keep()


func _process(dt: float) -> void:
	view = get_viewport_rect().size
	if OS.has_feature("mobile"):
		_find_notch()
	if demo:
		held = held + dt if sim.state == Sim.State.LEVEL_UP else 0.0
		if sim.state == Sim.State.PLAYING or held > 0.8:
			held = 0.0
			sim.bot(true)
			if sim.state == Sim.State.PLAYING:
				advance(minf(dt, 0.05))
		said += dt
		if said > 3:  # tools/clock_moved.sh reads this
			said = 0.0
			print("DEMO %.1f seconds in, %d frames a second, %d enemies" % [sim.t, Engine.get_frames_per_second(), sim.enemies.size()])
	if not filming:
		if sim.state == Sim.State.PLAYING:
			var stick := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
			var keys := Vector2(
				float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
				float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
			sim.dir = (stick + keys + thumb_dir).limit_length()
			slow = maxf(0, slow - dt)
			if slow > 0:
				dt *= 0.25
			advance(minf(dt, 0.05))
		if lesson != null and sim.state in [Sim.State.PLAYING, Sim.State.LEVEL_UP] and lesson.step(sim, dt):
			end_lesson()
	animate(dt)


## One step of the game, plus the coins when it ends.
func advance(dt: float) -> void:
	sim.size = view
	sim.step(dt)
	if sim.enemies.size() >= FULL:
		var fps := Engine.get_frames_per_second()
		crowd_fps = fps if crowd_fps == 0 else minf(crowd_fps, fps)
	if sim.dir != Vector2.ZERO:
		walked += dt
	if not filming and lesson == null and int(sim.t) != int(sim.t - dt):
		_deeds()
	if not filming and (sim.state == Sim.State.DEAD or sim.state == Sim.State.WON):
		gain = sim.reward() - paid
		paid += gain
		for id: String in tally:
			save.set_value("dusk", "met_" + id, num("met_" + id) + tally[id])
		tally.clear()
		var had := unlocked()
		if sim.state == Sim.State.WON:
			save.set_value("dusk", "won_%d" % sim.field, 1)
			save.set_value("dusk", "won_as_%d" % sim.hero, 1)
		_log()
		save.set_value("dusk", "best", maxi(num("best"), int(sim.t)))
		put("coins", num("coins") + gain)
		for what in unlocked():
			if what not in had:
				news.append(what)
		_deeds()


## Marks off anything newly done. Between runs it joins the news, in a run it slides in at the bottom.
func _deeds(quiet := false) -> void:
	var fresh := false
	for id: String in Deeds.LIST:
		if num("deed_" + id) > 0 or not Deeds.done(id, num, sim):
			continue
		fresh = true
		save.set_value("dusk", "deed_" + id, 1)
		if quiet:
			continue
		sound.play("evolve", clock)
		if sim.state in [Sim.State.DEAD, Sim.State.WON]:
			news.append("Deed done: " + Deeds.LIST[id][0])
		else:
			toasts.append(["coin"] + Deeds.LIST[id])
	if fresh:
		_keep()


## One line a run, on this computer only, so a playtest can be read afterwards. Keeps the last 200.
func _log() -> void:
	if testing:
		return
	var lines := FileAccess.get_file_as_string(LOG).split("\n", false) if FileAccess.file_exists(LOG) else PackedStringArray()
	lines.append(JSON.stringify({time = Rules.stamp(sim.t), won = sim.state == Sim.State.WON, hero = Rules.HEROES[sim.hero].name,
		field = Rules.FIELDS[sim.field].name, level = sim.level, kills = sim.kills, killer = sim.killer, build = sim.levels, fps = Engine.get_frames_per_second(), crowd_fps = crowd_fps}))
	var f := FileAccess.open(LOG, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(lines.slice(-200)) + "\n")


func new_run() -> void:
	fx.clear()
	marks.clear()
	mark_turn = 0
	soles = 0
	slow = 0.0
	toasts.clear()
	toast_t = 0.0
	crowd_fps = 0.0


func mark(at: Vector2, colour: Color, kind: int) -> void:
	var m := {pos = at, colour = colour, kind = kind}
	if marks.size() < MARKS:
		marks.append(m)
	else:
		marks[mark_turn] = m
		mark_turn = (mark_turn + 1) % MARKS


## Walk through what is left of something and it comes with you for a few steps.
func _prints() -> void:
	if sim.pos.distance_to(last_print) < 26:
		return
	var way := (sim.pos - last_print).normalized()
	last_print = sim.pos
	var feet := sim.pos + Vector2(0, 30)
	for m in marks:
		if m.kind < 4 and m.pos.distance_squared_to(feet) < 500:
			soles = 12
			sole_colour = m.colour
			return
	if soles > 0:
		soles -= 1
		mark(feet + way.orthogonal() * (6 if soles % 2 else -6), Color(sole_colour, 0.25 + soles * 0.05), 4)


## Everything that moves for show only. Never touches sim.rng.
func animate(dt: float) -> void:
	for e in sim.events:
		_react(e)
	sim.events.clear()
	if screen == "splash":
		splash_t += dt
		if splash_t > SPLASH:
			screen = "main"
	if sim.state == Sim.State.PLAYING:
		_prints()
	if sim.state != Sim.State.PAUSED:
		clock += dt
		if not toasts.is_empty():
			toast_t += dt
			if toast_t > 5:
				toasts.pop_front()
				toast_t = 0.0
		for f in fx:
			f.age += dt
			f.pos += f.vel * dt
		fx = fx.filter(func(f: Dictionary) -> bool: return f.age < f.life)
		shake = maxf(0, shake - dt * 3)
		hit = maxf(0, hit - dt * 4)
		glare = maxf(0, glare - dt * 2.5)
	dawn = minf(1, dawn + dt * 0.7) if sim.state == Sim.State.WON else 0.0
	# Past dawn the light runs down again to the next boss.
	var hour := sim.t if sim.dawns == 0 else 600 - clampf((600 + sim.dawns * 180 - sim.t) / 180, 0, 1) * 370
	var now := Night.at(hour, sim.field)
	if dawn > 0:
		now = Night.blend(now, Night.DAWN, dawn)
	var cam := camera()
	for m in [ground_mat, props_mat]:
		m.set_shader_parameter("ramp", now.ramp)
	ground_mat.set_shader_parameter("cam", cam)
	ground_mat.set_shader_parameter("hero", sim.pos + Vector2(0, 18))
	ground_mat.set_shader_parameter("lamp", now.lamp)
	ground_mat.set_shader_parameter("clock", clock)
	ground_mat.set_shader_parameter("aura", sim.aura_radius if sim.lv("aura") > 0 else 0.0)
	stage.set_meta("tint", now.actors)
	var field := sim.state != Sim.State.TITLE
	for n in [ground, props, stage]:
		n.visible = field
		n.queue_redraw()
	hud.queue_redraw()


func camera() -> Vector2:
	var jolt := Vector2(sin(clock * 71), cos(clock * 53)) * shake * 9 * num("shake")
	return ((sim.pos - view / 2 + jolt) / S).round() * S


func puff(what: String, at: Vector2, life: float, vel := Vector2.ZERO, colour := Color.WHITE, scale_y := 1.0) -> void:
	if fx.size() < 160:
		fx.append({what = what, pos = at, vel = vel, life = life, age = 0.0, colour = colour, squash = scale_y})


func _react(e: Dictionary) -> void:
	var noise: String = e.extra if e.what == "take" else e.what
	if e.what == "pick" and sim.lv(e.extra) == 6:
		noise = "evolve"
	sound.play(noise, clock)
	match e.what:
		"die":
			puff(e.extra, e.pos, 0.09, Vector2.ZERO, Color.WHITE, 0.7)
			puff("puff", e.pos, 0.3)
			mark(e.pos + Vector2(0, 14), Color(Atlas.PAL[STAIN[e.extra]], 0.55), hash(Vector2i(e.pos)) & 3)
			if not filming:
				tally[e.extra] = tally.get(e.extra, 0) + 1
			if Rules.KINDS[e.extra].tier > 0:
				shake = 1.0
				glare = 0.5
				slow = 0.5
				for i in 24:
					puff("spark", e.pos, 0.7, Vector2.from_angle(i / 24.0 * TAU) * (140 + 60 * (i % 3)))
		"bite":
			hit = 1.0
			shake = maxf(shake, 0.35)
		"boom":
			shake = maxf(shake, 0.8)
			fx.append({what = "ring", pos = e.pos, vel = Vector2.ZERO, life = 0.35, age = 0.0, reach = e.extra})
			for i in 9:
				puff("blast", e.pos + Vector2.from_angle(i * 2.4) * (i * 13.0), 0.24 + i * 0.02)
				fx[-1].age = i * -0.025
			mark(e.pos, Color(Atlas.PAL.k, 0.6), 5)
		"take":
			if e.extra == "keepsake" and not filming:
				var found := randi() % Rules.KEEPSAKES.size()
				for i in Rules.KEEPSAKES.size():
					if num("kept_%d" % found) == 0:
						break
					found = (found + 1) % Rules.KEEPSAKES.size()
				put("kept_%d" % found, num("kept_%d" % found) + 1)
				toasts.append(["kept_%d" % found] + Rules.KEEPSAKES[found])
			if e.extra == "bomb":
				glare = 1.0
				shake = 1.0
			for i in 8:
				puff("dot", e.pos, 0.35, Vector2.from_angle(i / 8.0 * TAU) * 150, Atlas.PAL.y)
		"burst":
			fx.append({what = "ring", pos = e.pos, vel = Vector2.ZERO, life = 0.28, age = 0.0, reach = e.extra})
			puff("blast", e.pos, 0.24)
		"pick":
			if not filming and sim.lv(e.extra) == 6:
				put("made_" + e.extra, 1)
			for i in 16:
				puff("dot", e.pos, 0.5, Vector2.from_angle(i / 16.0 * TAU) * 190, Color(Rules.ITEMS[e.extra].color))
		"root":
			shake = maxf(shake, 0.3)
			for i in 6:
				puff("dot", e.pos, 0.3, Vector2.from_angle(i / 6.0 * TAU) * 120, Atlas.PAL.t)
		"warden":
			shake = 1.0


# --- Input ---

func _unhandled_input(e: InputEvent) -> void:
	if filming:
		return
	if e is InputEventMouseMotion and (not pad or e.relative.length() > 4):  # a Steam Deck's trackpad is never quite still
		focus = -1
		pad = false
	elif e is InputEventKey:
		pad = false
	elif e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5:
		pad = true
	if e is InputEventScreenTouch:
		touch = true
		if e.pressed and thumb == NOBODY and sim.state == Sim.State.PLAYING:
			thumb = e.index
			thumb_at = e.position
		elif not e.pressed and e.index == thumb:
			thumb = NOBODY
		thumb_dir = Vector2.ZERO
	elif e is InputEventScreenDrag and e.index == thumb:
		# The stick follows a thumb that slides too far, so turning back is always quick.
		var pull: Vector2 = e.position - thumb_at
		thumb_at = e.position - pull.limit_length(THUMB)
		thumb_dir = (pull / THUMB).limit_length()
	var in_menu := sim.state != Sim.State.PLAYING
	for way: Array in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
		# Once per push: a held stick sends an event every frame.
		if in_menu and e.is_action(way[0]) and Input.is_action_just_pressed(way[0]):
			_move_focus(way[1])
			return
	if e is InputEventJoypadButton and e.pressed:
		if e.button_index == JOY_BUTTON_START:
			press(KEY_SPACE if sim.state != Sim.State.PLAYING else KEY_ESCAPE)
		elif e.button_index == JOY_BUTTON_B:
			press(KEY_ESCAPE)
		elif e.button_index == JOY_BUTTON_Y:
			press(KEY_TAB)
		elif e.button_index == JOY_BUTTON_A and in_menu:
			focus = _focus()
			press(buttons[focus].key if focus >= 0 and focus < buttons.size() else KEY_SPACE)
	elif e is InputEventKey and e.pressed and not e.echo:
		var picks: bool = e.physical_keycode == KEY_ENTER or (e.physical_keycode == KEY_SPACE and sim.state == Sim.State.LEVEL_UP)
		var on_button: bool = picks and focus >= 0 and focus < buttons.size()
		press(buttons[focus].key if on_button else e.physical_keycode)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for b in buttons:
			if b.rect.has_point(e.position):
				press(b.key)
				return


## With a pad the first card is ready to take. Everywhere else, nothing is picked until you push a way.
func _focus() -> int:
	return 0 if focus < 0 and pad and sim.state == Sim.State.LEVEL_UP else focus


## To the nearest button that way. The first press lands on the first button.
func _move_focus(way: Vector2) -> void:
	if buttons.is_empty():
		return
	sound.play("click", clock)
	focus = _focus()
	if focus < 0 or focus >= buttons.size():
		focus = 0
		return
	var from: Vector2 = buttons[focus].rect.get_center()
	var best := INF
	var to := focus
	for i in buttons.size():
		var gap: Vector2 = buttons[i].rect.get_center() - from
		var ahead := gap.dot(way)
		var cost := ahead + 2.5 * absf(gap.dot(way.orthogonal()))
		if ahead > 1 and cost < best:
			best = cost
			to = i
	focus = to


func press(key: Key) -> void:
	var menu := sim.state in [Sim.State.TITLE, Sim.State.DEAD, Sim.State.WON]
	var n := key - KEY_1
	if key == KEY_M:
		put("muted", 1 - num("muted"))
		_apply()
	elif key == KEY_F:
		put("full", 1 - num("full"))
		_apply()
	elif key == KEY_I:
		counting = not counting
	elif sim.state == Sim.State.TITLE and screen == "splash":
		screen = "main"
	elif almanac:
		if key == KEY_TAB:
			page = (page + 1) % (Rules.FIELDS.size() + 2)
		else:
			almanac = false
		focus = -1
	elif settings or sim.state == Sim.State.PAUSED and n >= 0 and n < 4:
		if key in [KEY_ESCAPE, KEY_O, KEY_SPACE]:
			settings = false
			focus = -1
		elif n >= 0 and n < 4:
			var id: String = SETTINGS.keys()[n]
			put(id, (num(id) + 1) % (6 if n < 2 else 2))
			if n < 2:
				put("muted", 0)
			_apply()
			sound.play("click", clock)
	elif sim.state == Sim.State.TITLE and screen == "main" and key not in [KEY_O, KEY_B]:
		if key == KEY_T or key in [KEY_SPACE, KEY_ENTER] and num("taught") == 0:
			teach()
		elif key in [KEY_SPACE, KEY_ENTER]:
			screen = "hero"
			focus = -1
		elif key == KEY_Q and not (OS.has_feature("web") or OS.has_feature("mobile")):
			get_tree().quit()
	elif menu and key == KEY_ESCAPE or sim.state == Sim.State.PAUSED and key == KEY_Q:
		to_main()
	elif lesson != null and key == KEY_TAB:
		end_lesson()
	elif menu and key == KEY_O:
		settings = true
		focus = -1
	elif menu and n >= 0 and n < Rules.HEROES.size():
		if open_hero(n):
			sim.hero = n
			put("hero", n)
	elif menu and n >= 5 and n < 9:
		buy(Rules.PERKS.keys()[n - 5])
	elif menu and key == KEY_TAB:
		var next := (num("field") + 1) % Rules.FIELDS.size()
		press((KEY_F1 + (next if open_field(next) else 0)) as Key)
	elif menu and key >= KEY_F1 and key < KEY_F1 + Rules.FIELDS.size():
		if open_field(key - KEY_F1) and num("field") != key - KEY_F1:
			put("field", key - KEY_F1)
			sound.play("click", clock)
	elif menu and key == KEY_B:
		almanac = true
		focus = -1
	elif sim.state == Sim.State.WON and key == KEY_E:
		focus = -1
		sim.stay()
	elif menu and key in [KEY_SPACE, KEY_ENTER]:
		for p: String in Rules.PERKS:
			sim.perks[p] = num("perk_" + p)
		new_run()
		last_print = Vector2.ZERO
		tally.clear()
		news.clear()
		paid = 0
		focus = -1
		sim.field = num("field")
		sim.start(Time.get_ticks_usec())
	elif sim.state == Sim.State.LEVEL_UP:
		if n >= 0 and n < sim.offers.size():
			focus = -1
		sim.pick(n)
	elif sim.state == Sim.State.PLAYING and key in [KEY_P, KEY_ESCAPE]:
		pause(true)
	elif sim.state == Sim.State.PAUSED and key in [KEY_P, KEY_ESCAPE, KEY_SPACE]:
		pause(false)


func to_main() -> void:
	sim.state = Sim.State.TITLE
	sim.hero = num("hero")
	lesson = null
	screen = "main"
	focus = -1
	music.stream_paused = false


func teach() -> void:
	new_run()
	tally.clear()
	focus = -1
	sim.perks = {}
	sim.field = 0
	sim.hero = Lesson.HERO
	sim.start(1)
	last_print = Vector2.ZERO
	lesson = Lesson.new()
	lesson.start(sim)


func end_lesson() -> void:
	put("taught", 1)
	to_main()
	screen = "hero"


## Each field opens when the boss of the one before it falls.
func open_field(n: int) -> bool:
	return n == 0 or num("won_%d" % (n - 1)) > 0


## Last long enough and someone joins you, so a first night can end with something new. Beating a boss counts too.
func open_hero(n: int) -> bool:
	return n < 3 or num("best") >= Rules.HERO_AT[n] or num("won_%d" % (n - 3)) > 0


## Everything that is open right now, by name. Compared before and after a run.
func unlocked() -> PackedStringArray:
	var all := PackedStringArray()
	for n in Rules.HEROES.size():
		if open_hero(n):
			all.append("The %s will fight with you" % Rules.HEROES[n].name)
	for n in Rules.FIELDS.size():
		if open_field(n):
			all.append("%s is open" % Rules.FIELDS[n].name)
	return all


func buy(p: String) -> void:
	var l := num("perk_" + p)
	var cost := Rules.perk_cost(l)
	if l < Rules.PERK_TOP and num("coins") >= cost:
		put("coins", num("coins") - cost)
		put("perk_" + p, l + 1)
		_deeds()


func pause(on: bool) -> void:
	sim.state = Sim.State.PAUSED if on else Sim.State.PLAYING
	music.stream_paused = on
	focus = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not filming and sim.state == Sim.State.PLAYING:
		pause(true)


# --- The field ---

func sprite(c: CanvasItem, what: String, frame: int, at: Vector2, flip := false, flash := false, tint := Color.WHITE, k := S, squash := 1.0) -> void:
	var frames: Array = Atlas.SPRITES[what]
	var r: Rect2 = frames[frame % frames.size()]
	var half := (r.size / 2).floor()
	if flash:
		r.position.y += Atlas.FLASH
	c.draw_set_transform(at, 0, Vector2(-k if flip else k, k * squash))
	c.draw_texture_rect_region(SHEET, Rect2(-half, r.size), r, tint)


func _draw_props() -> void:
	var cam := camera()
	var side := 96.0
	var from := Vector2i((cam / side).floor()) - Vector2i.ONE
	var to := Vector2i(((cam + view) / side).floor()) + Vector2i.ONE
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var h := hash(Vector2i(x, y))
			if h % 100 < 46:
				continue
			var r: Rect2 = Atlas.PROPS[PROP_ODDS[sim.field][(h >> 8) % PROP_ODDS[sim.field].size()]]
			var at := (Vector2(x, y) * side + Vector2((h >> 14) % 22, (h >> 19) % 22) * S - cam).round()
			props.draw_texture_rect_region(PROPS, Rect2(at, r.size * S), r)


func _draw_stage() -> void:
	var cam := camera()
	var tint: Color = stage.get_meta("tint", Color.WHITE)
	var seen := Rect2(cam, view).grow(90)
	var dim := Color(1, 1, 1, 0.38)
	stage.draw_set_transform(Vector2.ZERO)
	for m in marks:
		if seen.has_point(m.pos):
			_draw_mark(((m.pos - cam) / S).round() * S, m)
	for k in sim.kegs:
		sprite(stage, "shadow_s", 0, k.pos + Vector2(0, 18) - cam, false, false, dim)
		sprite(stage, "keg", 0, k.pos - cam, false, k.fuse > 0 and int(clock * 14) % 2 == 0)
		if k.fuse > 0:
			circle(k.pos - cam, 150, 40, Atlas.PAL.y)
	for r in sim.roots:
		if r.wait > 0:  # the ground cracks where it will come up
			var near := 1 - r.wait / Sim.ROOT_WAIT
			circle(r.pos - cam, Sim.ROOT_REACH, 14, Atlas.PAL.r if int(clock * 14) % 2 else Atlas.PAL.c)
			circle(r.pos - cam, Sim.ROOT_REACH * near, 9, Atlas.PAL.k)
	for b in sim.tolls:
		circle(b.from - cam, b.r, int(b.r / 3) + 8, Atlas.PAL.y)
		circle(b.from - cam, maxf(b.r - 15, 0), int(b.r / 5) + 6, Atlas.PAL.o)
	# Shadows first, so nobody stands on a neighbour's face.
	for e in sim.enemies:
		if seen.has_point(e.pos):
			var drop := e.kind.radius * 0.9 + (20 if e.kind.id in FLIES else 8)
			sprite(stage, SHADOW[e.kind.id], 0, e.pos + Vector2(0, drop) - cam, false, false, dim)
	sprite(stage, "shadow_s", 0, sim.pos + Vector2(0, 30) - cam, false, false, dim)
	for g in sim.gems:
		if seen.has_point(g.pos):
			var what := "gem_huge" if g.xp >= 30 else "gem_big" if g.xp >= 6 else "gem"
			sprite(stage, what, int(clock * 4 + g.pos.x), g.pos - cam)
	for p in sim.pickups:
		var lift := roundf(sin(clock * 5 + p.pos.x) * 2) * S
		sprite(stage, "shadow_s", 0, p.pos + Vector2(0, 24) - cam, false, false, dim)
		sprite(stage, p.kind, int(clock * 6), p.pos + Vector2(0, lift - 4) - cam)

	# Lower on screen means nearer. Packed as y then index, so the fast native sort does the work.
	var order := PackedInt64Array()
	for i in sim.enemies.size():
		if seen.has_point(sim.enemies[i].pos):
			order.append(int(sim.enemies[i].pos.y - cam.y + 1000) * 1024 + i)
	order.append(int(sim.pos.y - cam.y + 1000) * 1024 + 1023)
	order.sort()
	for o in order:
		var i := o % 1024
		if i == 1023:
			_draw_hero(cam)
			continue
		var e := sim.enemies[i]
		var pace := 9.0 if e.kind.id in FLIES or e.kind.id == "queen" else 3.0 if e.kind.radius >= Sim.BIG else 5.0
		sprite(stage, e.kind.id, int(clock * pace + e.id * 0.37), e.pos - cam, e.pos.x > sim.pos.x, e.flash > 0, tint)

	for r in sim.roots:
		if r.wait <= 0:
			sprite(stage, "root", 1 if r.up < Sim.ROOT_UP * 0.7 else 2, r.pos - Vector2(0, 24) - cam)
	_draw_warning(cam)
	for e in sim.embers:
		sprite(stage, "ember", int(clock * 8), e.pos - cam)
	for i in sim.blade_count:
		sprite(stage, "blade", int(clock * 16) + i, sim.blade_pos(i) - cam)
	for s in sim.shots:
		var turn := int(clock * 14) if s.art == "boomerang" else posmod(roundi(s.vel.angle() / (PI / 4)), 8)
		sprite(stage, s.art, turn, s.pos - cam)
	for f in sim.flares:
		var k := 1 - f.wait / Sim.FUSE
		circle(f.pos - cam, 30 - 12 * k, 10, Color(Atlas.PAL.y, 0.7))
		sprite(stage, "flare", 0, f.from.lerp(f.pos, k) - Vector2(0, sin(k * PI) * 90) - cam)
	for f in fx:
		var k: float = f.age / f.life
		if k < 0:
			continue
		match f.what:
			"ring":
				circle(f.pos - cam, f.reach * sqrt(k), int(f.reach / 3), Atlas.PAL.y if k < 0.5 else Atlas.PAL.o)
			"blast":
				sprite(stage, "blast", int(k * 4), f.pos - cam)
			"dot":
				stage.draw_set_transform(Vector2.ZERO)
				stage.draw_rect(Rect2(((f.pos - cam) / S).round() * S, Vector2(S, S) * (2 if k < 0.5 else 1)), f.colour)
			"puff":
				sprite(stage, "puff", int(k * 4), f.pos - cam)
			"spark":
				sprite(stage, "spark", 0, f.pos - cam)
			_:
				sprite(stage, f.what, 0, f.pos - cam, false, true, Color.WHITE, S, f.squash)
	stage.draw_set_transform(Vector2.ZERO)
	var bar := ((sim.pos + Vector2(-24, 39) - cam) / S).round() * S
	stage.draw_rect(Rect2(bar - Vector2(S, S), Vector2(54, 12)), Atlas.PAL.k)
	stage.draw_rect(Rect2(bar, Vector2(48, 6)), Atlas.PAL.w)
	stage.draw_rect(Rect2(bar, Vector2(ceilf(clampf(sim.hp / sim.max_hp, 0, 1) * 16) * S, 6)), Atlas.PAL.r)


## A splat, a boot print (4) or a scorch (5), all in whole art pixels.
func _draw_mark(at: Vector2, m: Dictionary) -> void:
	if m.kind == 4:
		stage.draw_rect(Rect2(at, Vector2(2 * S, S)), m.colour)
		return
	if m.kind == 5:
		for row in range(-5, 6):
			var half := roundf(sqrt(30.0 - row * row) * 1.7)
			stage.draw_rect(Rect2(at + Vector2(-half, row) * S, Vector2(2 * half, 1) * S), m.colour)
		return
	var flip := -1 if m.kind & 1 else 1
	stage.draw_rect(Rect2(at + Vector2(-3, 0) * S, Vector2(6, 2) * S), m.colour)
	stage.draw_rect(Rect2(at + Vector2(-2, 2) * S, Vector2(4, 1) * S), m.colour)
	stage.draw_rect(Rect2(at + Vector2(5 * flip, -1) * S, Vector2(S, S)), m.colour)
	if m.kind & 2:
		stage.draw_rect(Rect2(at + Vector2(-5 * flip, 3) * S, Vector2(2 * S, S)), m.colour)


## A ring of dots on the grid.
func circle(at: Vector2, r: float, n: int, colour: Color) -> void:
	stage.draw_set_transform(Vector2.ZERO)
	for i in n:
		stage.draw_rect(Rect2(((at + Vector2.from_angle(float(i) / n * TAU) * r) / S).round() * S, Vector2(6, 6)), colour)


## What the boss is about to do, in dots on the grid: a lane, a ring, or a circle of graves opening.
func _draw_warning(cam: Vector2) -> void:
	if sim.boss == null:
		return
	if sim.drag > 0:
		var gap := sim.boss.pos - sim.pos
		for i in range(2, int(gap.length() / 18)):
			circle(sim.pos - cam + gap.normalized() * (i * 18.0 - fmod(clock * 90, 18.0)), 0, 1, Atlas.PAL.q)
	if sim.plan == "":
		return
	stage.draw_set_transform(Vector2.ZERO)
	var from := sim.boss.pos - cam
	var k := 1 - sim.plan_t / Sim.WARNING
	var colour: Color = Atlas.PAL.r if int(clock * 14) % 2 else Atlas.PAL.c
	var dots: Array[Vector2] = []
	match sim.plan:
		"charge":
			var side := sim.plan_dir.orthogonal() * 54
			for i in int(28 * k) + 2:
				for edge: Vector2 in [side, -side]:
					dots.append(from + sim.plan_dir * (i * 15.0) + edge)
		"drag":
			for i in 28:
				dots.append(sim.pos - cam + Vector2.from_angle(i / 28.0 * TAU) * (130 - 95 * k))
		"ring", "spiral", "roots":
			for i in 32:
				dots.append(from + Vector2.from_angle(i / 32.0 * TAU) * (70 + 60 * k))
		"call":
			for i in 10:
				for j in 5:
					dots.append(from + Vector2.from_angle(i / 10.0 * TAU) * 95 + Vector2.from_angle(j / 5.0 * TAU) * 18 * k)
	for d in dots:
		stage.draw_rect(Rect2((d / S).round() * S, Vector2(6, 6)), colour)


func _draw_hero(cam: Vector2) -> void:
	var frame := 0
	if sim.dir != Vector2.ZERO and sim.state == Sim.State.PLAYING:
		frame = [1, 0, 2, 0][int(walked * 8) % 4]
	sprite(stage, HERO_ART[sim.hero], frame, sim.pos - cam, sim.facing < 0, hit > 0.7)


# --- Words and panels. The rules are in docs/design.md. ---

static func width(msg: String, k: float) -> float:
	var w := 0.0
	for ch in msg.to_upper():
		w += (Atlas.FONT[ch].y if Atlas.FONT.has(ch) else 2) + 1
	return maxf(0, w - 1) * k


## align: 0 starts at x, 0.5 centres on it, 1 ends there. y is the top of the letters.
func words(msg: String, at: Vector2, k := 3.0, colour: Color = Atlas.PAL.c, align := 0.5) -> void:
	var start := Vector2(roundf(at.x - width(msg, k) * align), roundf(at.y))
	for under in [true, false]:
		var x := start.x
		for ch in msg.to_upper():
			if not Atlas.FONT.has(ch):
				x += 3 * k
				continue
			var g: Vector2i = Atlas.FONT[ch]
			hud.draw_texture_rect_region(LETTERS, Rect2(x, start.y + (k if under else 0.0), g.y * k, 6 * k), Rect2(g.x, 0, g.y, 6), Atlas.PAL.k if under else colour)
			x += (g.y + 1) * k


## A box with one notched pixel at each corner.
func panel(r: Rect2, edge: Color, fill: Color = Atlas.PAL.n) -> void:
	r = Rect2(r.position.round(), r.size.round())
	for layer: Array in [[S, Atlas.PAL.k], [0.0, edge], [-S, fill]]:
		var b := r.grow(layer[0])
		hud.draw_rect(Rect2(b.position + Vector2(S, 0), b.size - Vector2(2 * S, 0)), layer[1])
		hud.draw_rect(Rect2(b.position + Vector2(0, S), b.size - Vector2(0, 2 * S)), layer[1])


## A quiet dark patch, so numbers read over a crowd.
func backing(r: Rect2) -> void:
	r = Rect2(r.position.round(), r.size.round())
	var ink := Color(Atlas.PAL.k, 0.6)
	hud.draw_rect(Rect2(r.position.x + S, r.position.y, r.size.x - 2 * S, r.size.y), ink)
	for x: float in [r.position.x, r.end.x - S]:
		hud.draw_rect(Rect2(x, r.position.y + S, S, r.size.y - 2 * S), ink)


func icon(what: String, at: Vector2, k := S, tint := Color.WHITE) -> void:
	sprite(hud, what, 0, at, false, false, tint, k)
	hud.draw_set_transform(Vector2.ZERO)


## What a button says: fingers and pads have no Esc key.
func ask(keys: String, finger: String) -> String:
	return finger if touch or pad else keys


func button(r: Rect2, key: Key) -> bool:
	buttons.append({rect = r, key = key})
	if _focus() >= 0:
		return _focus() == buttons.size() - 1
	return r.has_point(get_local_mouse_position()) and not filming


func _draw_hud() -> void:
	buttons.clear()
	var mid := view / 2
	if sim.state == Sim.State.TITLE and screen == "splash" and not filming:
		_splash()
		return
	if sim.state == Sim.State.TITLE:
		var scene: Texture2D = SCENES[sim.field if filming else num("field")]
		var art := scene.get_size() * maxf(S, ceilf(maxf(view.x / scene.get_width(), view.y / scene.get_height())))
		hud.draw_texture_rect(scene, Rect2(((view - art) / 2).round(), art), false)
		if not (tall and almanac):  # that page needs the whole screen
			_wordmark(_word_top())
		if filming:
			if caption == "":
				words("Survive ten minutes. Then kill %s." % String(Rules.FIELDS[sim.field].boss_name).replace("The", "the"), Vector2(mid.x, mid.y + 180), 3)
		elif screen == "main" and not settings and not almanac:
			_main_menu()
		else:
			_menu()
		_caption()
		return

	if hit > 0 or sim.hp < sim.max_hp * 0.25:
		var red := Color(Atlas.PAL.r, maxf(hit * 0.5, 0.28 + 0.1 * sin(clock * 6)))
		for r in [Rect2(0, 0, view.x, 9), Rect2(0, view.y - 9, view.x, 9), Rect2(0, 0, 9, view.y), Rect2(view.x - 9, 0, 9, view.y)]:
			hud.draw_rect(r, red)
	if glare > 0:
		hud.draw_rect(Rect2(Vector2.ZERO, view), Color(Atlas.PAL.c, glare * 0.55))

	var in_view := safe
	var left := roundf(in_view.position.x)
	var right := roundf(in_view.end.x)
	var top := roundf(in_view.position.y)
	hud.draw_rect(Rect2(0, 0, view.x, top + 15), Atlas.PAL.k)
	hud.draw_rect(Rect2(0, top, view.x, 12), Atlas.PAL.n)
	hud.draw_rect(Rect2(0, top, floorf(view.x * sim.xp / sim.xp_needed / S) * S, 12), Atlas.PAL.B)
	hud.draw_rect(Rect2(0, top, floorf(view.x * sim.xp / sim.xp_needed / S) * S, 3), Atlas.PAL.q)
	var owned := sim.levels.size()
	backing(Rect2(left + 15, top + 27, 102, 42 * owned))
	var score := maxf(width("Level %d" % sim.level, 3), width("%d kills" % sim.kills, 2))
	backing(Rect2(right - score - 33, top + 21, score + 24, 57))
	if sim.state in [Sim.State.DEAD, Sim.State.WON]:
		pass  # the end screen says the time itself
	elif sim.boss == null:
		backing(Rect2(mid.x - 66, top + 21, 132, 51))
		words(Rules.stamp(sim.t), Vector2(mid.x, top + 30), 5)
	else:
		var bar := 80 if tall else 138
		backing(Rect2(mid.x - bar * 1.5 - 12, top + 21, bar * 3 + 24, 63))
		words(Rules.FIELDS[sim.field].boss_name, Vector2(mid.x, top + 30), 3)
		panel(Rect2(mid.x - bar * 1.5 - 3, top + 57, bar * 3 + 6, 18), Atlas.PAL.l, Atlas.PAL.k)
		hud.draw_rect(Rect2(mid.x - bar * 1.5, top + 60, floorf(bar * clampf(sim.boss.hp / sim.boss_full(), 0, 1)) * S, 12), Atlas.PAL.r)
	words("Level %d" % sim.level, Vector2(right - 21, top + 30), 3, Atlas.PAL.q, 1)
	words("%d kills" % sim.kills, Vector2(right - 21, top + 57), 2, Atlas.PAL.T, 1)
	var row := 0
	for i: String in Rules.ITEMS:
		if sim.lv(i) == 0:
			continue
		var at := Vector2(left + 39, top + 48 + row * 42)
		var evo := sim.lv(i) == 6
		icon("icon_" + i, at, 2)
		for n in 5:
			var on := n < sim.lv(i)
			var pip := Rect2(at.x + 21 + n * 9, at.y - 3, 6, 6)
			hud.draw_rect(pip.grow(2), Atlas.PAL.k)
			hud.draw_rect(pip, Atlas.PAL.y if evo else Atlas.PAL.c if on else Atlas.PAL.v)
		row += 1

	if not toasts.is_empty() and sim.state == Sim.State.PLAYING:
		var now := toasts[0]
		var wide := maxf(width(now[1], 3), width(now[2], 2)) + 90
		var box := Rect2(mid.x - wide / 2, in_view.end.y - 108, wide, 66)
		panel(box, Atlas.PAL.a)
		icon(now[0], box.position + Vector2(33, 33))
		words(now[1], box.position + Vector2(66, 15), 3, Atlas.PAL.y, 0)
		words(now[2], box.position + Vector2(66, 42), 2, Atlas.PAL.T, 0)

	match sim.state:
		Sim.State.LEVEL_UP:
			_cards()
		Sim.State.PAUSED:
			_dim()
			words("Paused", mid - Vector2(0, 282 if tall else 210), 8)
			_settings_rows(mid.y - 120)
			var go := Rect2(mid.x - 150, mid.y + 90, 300, 54)
			panel(go, Atlas.PAL.c if button(go, KEY_SPACE) else Atlas.PAL.y, Atlas.PAL.w)
			words(ask("Space to go on", "Keep going"), go.get_center() - Vector2(0, 9), 3)
			var leave := Rect2(mid.x - 150, mid.y + 159, 300, 54) if touch else Rect2(mid.x - 110, mid.y + 159, 220, 26)
			if touch:
				panel(leave, Atlas.PAL.V)
			words(ask("Q for the main menu", "Main menu"), leave.get_center() - Vector2(0, 6), 2, Atlas.PAL.c if button(leave, KEY_Q) else Atlas.PAL.l)
		Sim.State.DEAD, Sim.State.WON:
			var won := sim.state == Sim.State.WON
			_dim(0.45 if won else 0.62)
			words("You made it to dawn" if won else "You died", Vector2(mid.x, mid.y - 290), 5 if tall else 8, Atlas.PAL.y if won else Atlas.PAL.r)
			if not won and Rules.NAMES.has(sim.killer):
				words("%s got you" % (Rules.NAMES[sim.killer] if Rules.KINDS[sim.killer].tier == 2 else "A " + Rules.NAMES[sim.killer]), Vector2(mid.x, mid.y - 186), 2, Atlas.PAL.T)
			var coins := "" if filming else "   +%d coins" % gain
			words("%s   level %d   %d kills%s" % [Rules.stamp(sim.t), sim.level, sim.kills, coins], Vector2(mid.x, mid.y - 222), 2 if tall else 3)
			if not filming:
				_menu()
				if not settings and not almanac:
					if not news.is_empty():  # one box, taking turns, since only one fits above the headline
						var line := news[int(clock / 2.5) % news.size()]
						var w := width(line, 3) + 48
						var box := Rect2(mid.x - w / 2, mid.y - 354, w, 48)
						panel(box, Atlas.PAL.a, Atlas.PAL.w)
						words(line, box.get_center() - Vector2(0, 9), 3, Atlas.PAL.y)
				if won and not settings and not almanac:
					var on := Rect2(mid.x - 210, mid.y - 189, 420, 39)
					panel(on, Atlas.PAL.c if button(on, KEY_E) else Atlas.PAL.a, Atlas.PAL.v)
					words(ask("E to stay out past dawn", "Stay out past dawn"), on.get_center() - Vector2(0, 9), 3, Atlas.PAL.y)
	if lesson != null and sim.state in [Sim.State.PLAYING, Sim.State.LEVEL_UP]:
		_lesson_line()
	if touch and sim.state == Sim.State.PLAYING:
		_thumb()
	if counting and not filming and sim.state == Sim.State.PLAYING:
		words("%d frames a second" % roundi(Engine.get_frames_per_second()), Vector2(15, view.y - 30), 2, Atlas.PAL.l, 0)
	_caption()


## The stick under the thumb, and a pause button for people with no Esc key.
func _thumb() -> void:
	var stop := Rect2(roundf(safe.end.x) - 72, roundf(safe.position.y) + 90, 51, 51)
	panel(stop, Atlas.PAL.l, Color(Atlas.PAL.n, 0.7))
	button(stop, KEY_ESCAPE)
	for x: int in [18, 27]:
		hud.draw_rect(Rect2(stop.position + Vector2(x, 15), Vector2(6, 21)), Atlas.PAL.c)
	if thumb == NOBODY:
		return
	for i in 20:
		hud.draw_rect(Rect2(((thumb_at + Vector2.from_angle(i / 20.0 * TAU) * THUMB) / S).round() * S, Vector2(6, 6)), Color(Atlas.PAL.c, 0.45))
	hud.draw_rect(Rect2(((thumb_at + thumb_dir * THUMB) / S).round() * S - Vector2(15, 15), Vector2(30, 30)), Color(Atlas.PAL.y, 0.7))


func _dim(k := 0.62) -> void:
	hud.draw_rect(Rect2(Vector2.ZERO, view), Color(Atlas.PAL.k, k))


func _caption() -> void:
	if caption != "" and sim.state != Sim.State.WON:
		if sim.state != Sim.State.TITLE:
			var wide := width(caption, 5)
			backing(Rect2(view.x / 2 - wide / 2 - 24, view.y * 0.82 - 18, wide + 48, 69))
		words(caption, Vector2(view.x / 2, view.y * 0.82), 5)


func _cards() -> void:
	_dim(0.55)
	var mid := view / 2
	words("Level %d" % sim.level, mid - Vector2(0, 225), 8, Atlas.PAL.q)
	for n in sim.offers.size():
		var id := sim.offers[n]
		var it: Dictionary = Rules.ITEMS[id]
		var l := sim.lv(id)
		var evo: bool = l == 5 and it.partner != ""
		var r := Rect2(mid.x + (n * 2 - sim.offers.size() + 1) * 141 - 132, mid.y - 135, 264, 270)
		if tall:
			r = Rect2(mid.x - 282, mid.y - 150 + n * 189, 564, 171)
		var hot := button(r, (KEY_1 + n) as Key)
		if hot:
			r.position.y -= 6
		panel(r, Atlas.PAL.y if evo else Atlas.PAL.c if hot else Color(it.color), Atlas.PAL.v if evo else Atlas.PAL.n)
		if tall:
			icon("icon_" + id, r.position + Vector2(75, 84), 6)
			var left := r.position + Vector2(156, 24)
			words(it.evolved if evo else it.name, left, 4, Color(it.color), 0)
			words("Evolves " + it.name if evo else "New" if l == 0 else "Level %d" % (l + 1), left + Vector2(0, 39), 2, Atlas.PAL.y if evo or l == 0 else Atlas.PAL.c, 0)
			var line_y := 66
			for line in _wrap(it.grown if evo else it.blurb, 384, 2):
				words(line, left + Vector2(0, line_y), 2, Atlas.PAL.T, 0)
				line_y += 18
			if it.partner != "" and not evo:
				words("Evolves with " + Rules.ITEMS[it.partner].name, left + Vector2(0, 108), 2, Atlas.PAL.l, 0)
			continue
		var x := r.get_center().x
		icon("icon_" + id, Vector2(x, r.position.y + 57), 6)
		words(it.evolved if evo else it.name, Vector2(x, r.position.y + 108), 4, Color(it.color))
		words("Evolves " + it.name if evo else "New" if l == 0 else "Level %d" % (l + 1), Vector2(x, r.position.y + 144), 2, Atlas.PAL.y if evo or l == 0 else Atlas.PAL.c)
		var y := r.position.y + 171
		for line in _wrap(it.grown if evo else it.blurb, 234, 2):
			words(line, Vector2(x, y), 2, Atlas.PAL.T)
			y += 18
		if it.partner != "" and not evo:
			words("Evolves with " + Rules.ITEMS[it.partner].name, Vector2(x, r.end.y - 57), 2, Atlas.PAL.l)
		words(str(n + 1), Vector2(x, r.end.y - 33), 3)


func _wrap(msg: String, w: float, k: float) -> Array[String]:
	var out: Array[String] = [""]
	for word in msg.split(" "):
		var next: String = (out[-1] + " " + word).strip_edges()
		if width(next, k) > w:
			out.append(word)
		else:
			out[-1] = next
	return out


## Our name in the dark, then the sun comes up behind the title.
func _splash() -> void:
	buttons.append({rect = Rect2(Vector2.ZERO, view), key = KEY_SPACE})
	var mid := view / 2
	hud.draw_rect(Rect2(Vector2.ZERO, view), Atlas.PAL.k)
	if splash_t < 1.3:
		var k := clampf(minf(splash_t / 0.35, (1.3 - splash_t) / 0.3), 0, 1)
		icon("icon_aura", mid - Vector2(0, 45), 6, Color(1, 1, 1, k))
		words("Jaybulb", mid + Vector2(0, 21), 5, Color(Atlas.PAL.c, k))
		return
	var k := clampf((splash_t - 1.3) / 1.1, 0, 1)
	var ease_out := 1 - pow(1 - k, 3)
	var art := TITLE.get_size() * maxf(S, ceilf(maxf(view.x / TITLE.get_width(), view.y / TITLE.get_height())))
	hud.draw_texture_rect(TITLE, Rect2(((view - art) / 2).round(), art), false, Color(1, 1, 1, ceilf(k * 6) / 6))
	_wordmark(lerpf(-240, _word_top(), ease_out))


func _word_top() -> float:
	return view.y / 2 - (410 if tall else 350)


## The name, in whole wordmark pixels. y is its top.
func _wordmark(y: float) -> void:
	var art: Texture2D = WORDMARK_TALL if tall else WORDMARK
	var size := art.get_size() * 4
	hud.draw_texture_rect(art, Rect2((Vector2((view.x - size.x) / 2, y) / 4).round() * 4, size), false)


func _main_menu() -> void:
	var mid := view / 2
	var first := num("taught") == 0
	var rows: Array = [[KEY_SPACE, "Play"], [KEY_T, "How to play"], [KEY_B, "Almanac"], [KEY_O, "Settings"], [KEY_Q, "Quit"]]
	if OS.has_feature("web") or OS.has_feature("mobile"):
		rows.pop_back()  # a browser tab closes itself, and phone apps have no quit button
	for n in rows.size():
		var r := Rect2(mid.x - 165, mid.y - 111 + n * 69, 330, 54)
		var hot := button(r, rows[n][0])
		panel(r, Atlas.PAL.c if hot else Atlas.PAL.y if n == 0 else Atlas.PAL.V, Atlas.PAL.w if n == 0 else Atlas.PAL.v if hot else Atlas.PAL.n)
		words(rows[n][1], r.get_center() - Vector2(0, 9), 3, Atlas.PAL.y if hot else Atlas.PAL.c)
	var note := "Your first time starts with a one minute lesson" if first else "Best %s   %d coins" % [Rules.stamp(num("best")), num("coins")]
	words(note, Vector2(mid.x, mid.y + 246), 2, Atlas.PAL.T)
	words("v" + str(ProjectSettings.get_setting("application/config/version")), Vector2(safe.end.x - 21, safe.end.y - 30), 2, Atlas.PAL.l, 1)


func _lesson_line() -> void:
	var msg: String = "Drag anywhere to move" if touch and lesson.at == 0 else Lesson.LINES[lesson.at]
	var big := 3.0 if width(msg, 3) + 60 < view.x else 2.0
	var wide := width(msg, big) + 60
	var low := roundf(safe.end.y)
	var box := Rect2(view.x / 2 - wide / 2, low - 150, wide, 75)
	panel(box, Atlas.PAL.y)
	words(msg, Vector2(view.x / 2, box.position.y + 18), big)
	for i in Lesson.LINES.size():
		hud.draw_rect(Rect2(view.x / 2 - 51 + i * 18, box.position.y + 51, 12, 6), Atlas.PAL.a if i < lesson.at else Atlas.PAL.c if i == lesson.at else Atlas.PAL.v)
	var skip := Rect2(view.x / 2 - 90, low - 66, 180, 26)
	words("Tap to skip" if touch else "Y to skip" if pad else "Tab to skip", Vector2(view.x / 2, low - 57), 2, Atlas.PAL.c if button(skip, KEY_TAB) else Atlas.PAL.l)


## Pick a hero, spend coins, start. Shared by the title and the end screens.
func _menu() -> void:
	var mid := view / 2
	var top := mid.y - 135
	if settings:
		_settings_rows(top + 60)
		var back := Rect2(mid.x - 150, top + 270, 300, 54)
		panel(back, Atlas.PAL.c if button(back, KEY_ESCAPE) else Atlas.PAL.y, Atlas.PAL.w)
		words(ask("Esc to go back", "Back"), back.get_center() - Vector2(0, 9), 3)
		return
	if almanac:
		_almanac()
		return
	for n in Rules.HEROES.size():
		var shut := not open_hero(n)
		var on := n == sim.hero
		var r := Rect2(mid.x - 306 + n * 123, top, 120, 135)
		var hot := button(r, (KEY_1 + n) as Key)
		panel(r, Atlas.PAL.y if on else Atlas.PAL.l if hot else Atlas.PAL.V, Atlas.PAL.v if on else Atlas.PAL.n)
		var x := r.get_center().x
		sprite(hud, HERO_ART[n], [1, 0, 2, 0][int(clock * 6) % 4] if on else 0, Vector2(x, top + 48), false, shut, Atlas.PAL.k if shut else Color.WHITE)
		hud.draw_set_transform(Vector2.ZERO)
		words(ask(str(n + 1), ""), r.position + Vector2(12, 12), 2, Atlas.PAL.l, 0)
		words(Rules.HEROES[n].name, Vector2(x, top + 90), 3, Atlas.PAL.y if on else Atlas.PAL.T)
		words("Last " + Rules.stamp(Rules.HERO_AT[n]) if shut else Rules.ITEMS[Rules.HEROES[n].item].name, Vector2(x, top + 114), 2, Atlas.PAL.c if on else Atlas.PAL.S)
	var step := 41 if tall else 24
	var shop := Rect2(mid.x - 306, top + 150, 612, 54 + 4 * step)
	panel(shop, Atlas.PAL.V)
	var coins := num("coins")
	icon("coin", shop.position + Vector2(27, 24), 3)
	words(str(coins), shop.position + Vector2(48, 15), 3, Atlas.PAL.y, 0)
	if num("best") > 0:
		words("Best " + Rules.stamp(num("best")), Vector2(shop.end.x - 18, shop.position.y + 18), 2, Atlas.PAL.T, 1)
	var n := 0
	for p: String in Rules.PERKS:
		var l := num("perk_" + p)
		var full := l >= Rules.PERK_TOP
		var y := shop.position.y + 51 + n * step + (step - 24) / 2
		var row := Rect2(shop.position.x + 6, y + 6 - (step - 1) / 2.0, shop.size.x - 12, step - 1)
		if button(row, (KEY_6 + n) as Key):
			hud.draw_rect(row, Atlas.PAL.v)
		var colour: Color = Atlas.PAL.c if not full and coins >= Rules.perk_cost(l) else Atlas.PAL.S
		words(ask("%d  " % (n + 6), "") + Rules.PERKS[p], Vector2(shop.position.x + 18, y), 2, colour, 0)
		for i in Rules.PERK_TOP:
			hud.draw_rect(Rect2(shop.position.x + 330 + i * 15, y, 12, 12), Atlas.PAL.a if i < l else Atlas.PAL.k)
		words("Full" if full else "%d coins" % Rules.perk_cost(l), Vector2(shop.end.x - 18, y), 2, colour, 1)
		n += 1
	top = shop.end.y - 312
	# Every field is on show, so you can see there is more to reach.
	var gap := 12
	var wide := (612.0 - gap * (Rules.FIELDS.size() - 1)) / Rules.FIELDS.size()
	for f in Rules.FIELDS.size():
		var r := Rect2(mid.x - 306 + f * (wide + gap), top + 324, wide, 84)
		var on := f == num("field")
		var free := open_field(f)
		var hot := button(r, (KEY_F1 + f) as Key)
		panel(r, Atlas.PAL.y if on else Atlas.PAL.l if hot and free else Atlas.PAL.V, Atlas.PAL.v if on else Atlas.PAL.n)
		sprite(hud, Rules.FIELDS[f].boss, 0, Vector2(r.position.x + 39, r.get_center().y), false, not free, Color.WHITE if free else Atlas.PAL.k, 1.0)
		hud.draw_set_transform(Vector2.ZERO)
		var lines := [String(Rules.FIELDS[f].name).trim_prefix("The "), String(Rules.FIELDS[f].boss_name).trim_prefix("The ")]
		if not free:
			lines = [lines[0], "Beat the", String(Rules.FIELDS[f - 1].boss_name).trim_prefix("The ")]
		for i in lines.size():
			var shade: Color = Atlas.PAL.S if not free else Atlas.PAL.T if i else Atlas.PAL.y if on else Atlas.PAL.c
			words(lines[i], r.position + Vector2(84, 51 - 12 * lines.size() + i * 24), 2, shade, 0)
	var go := Rect2(mid.x - 306, top + 420, 612, 54)
	panel(go, Atlas.PAL.c if button(go, KEY_SPACE) else Atlas.PAL.y, Atlas.PAL.w)
	words(ask("Space to start", "Start"), go.get_center() - Vector2(0, 9), 3)
	top += 84
	words("Drag anywhere to move. You attack on your own." if touch else "WASD, arrows or a pad to move. You attack on your own.", Vector2(mid.x, top + 402), 2, Atlas.PAL.T)
	for side: Array in [[-1, KEY_ESCAPE, ask("Esc for the menu", "Menu")], [0, KEY_O, ask("O for settings", "Settings")], [1, KEY_B, ask("B for the almanac", "Almanac")]]:
		var more := Rect2(mid.x + side[0] * 206 - 100, top + 426, 200, 54) if touch else Rect2(mid.x + side[0] * 204 - 100, top + 420, 200, 26)
		if touch:
			panel(more, Atlas.PAL.V)
		words(side[2], more.get_center() - Vector2(0, 6), 2, Atlas.PAL.c if button(more, side[1]) else Atlas.PAL.l)


## Everything you have met and made. A dark shape means not yet.
func _almanac() -> void:
	var mid := view / 2
	var across := 4 if tall else 7
	var last := Rules.FIELDS.size()  # one page a field, then the keepsakes, then the deeds
	var next := (page + 1) % (last + 2)
	var box := Rect2(mid.x - 309, roundf(mid.y - 435), 618, 804) if tall else Rect2(mid.x - 480, mid.y - 144, 960, 456)
	panel(box, Atlas.PAL.V)
	var turn := Rect2(mid.x - 306, box.end.y + 12, 300, 54)
	panel(turn, Atlas.PAL.c if button(turn, KEY_TAB) else Atlas.PAL.V, Atlas.PAL.n)
	words(ask("Tab  ", "") + (Rules.FIELDS[next].name if next < last else "Keepsakes" if next == last else "Deeds"), turn.get_center() - Vector2(0, 9), 3)
	var back := Rect2(mid.x + 6, box.end.y + 12, 300, 54)
	panel(back, Atlas.PAL.c if button(back, KEY_ESCAPE) else Atlas.PAL.y, Atlas.PAL.w)
	words(ask("Esc to go back", "Back"), back.get_center() - Vector2(0, 9), 3)
	if page > last:
		var i := 0
		for id: String in Deeds.LIST:
			var has := num("deed_" + id) > 0
			var at := box.position + (Vector2(39, 36 + i * 49) if tall else Vector2(39 + i / 8 * 474, 42 + i % 8 * 53))
			sprite(hud, "coin", 0, at, false, not has, Color.WHITE if has else Atlas.PAL.k)
			hud.draw_set_transform(Vector2.ZERO)
			words(Deeds.LIST[id][0], at + Vector2(33, -18), 3, Atlas.PAL.y if has else Atlas.PAL.l, 0)
			words(Deeds.LIST[id][1], at + Vector2(33, 6), 2, Atlas.PAL.T, 0)
			i += 1
		return
	if page == last:
		for i in Rules.KEEPSAKES.size():
			var has := num("kept_%d" % i) > 0
			var y := box.position.y + 39 + i * (96 if tall else 52)
			sprite(hud, "kept_%d" % i, 0, Vector2(box.position.x + 48, y), false, not has, Color.WHITE if has else Atlas.PAL.k)
			hud.draw_set_transform(Vector2.ZERO)
			words(Rules.KEEPSAKES[i][0] if has else "?", Vector2(box.position.x + 90, y - 9), 3, Atlas.PAL.y if has else Atlas.PAL.S, 0)
			if has:
				words(Rules.KEEPSAKES[i][1], Vector2(box.position.x + (90 if tall else 380), y + (18 if tall else -6)), 2, Atlas.PAL.T, 0)
		return
	words(Rules.FIELDS[page].name, box.position + Vector2(box.size.x / 2, 27), 3, Atlas.PAL.y)
	var n := 0
	for id: String in Rules.creatures(page):
		var met := num("met_" + id)
		var big: bool = Rules.KINDS[id].tier > 0
		var at := box.position + Vector2(72 + (n % across) * (158 if tall else 136), (135 if tall else 165) + n / across * 165)
		sprite(hud, id, int(clock * 4) if met else 0, at, false, met == 0, Color.WHITE if met else Atlas.PAL.k, 2.0 if big else 3.0)
		hud.draw_set_transform(Vector2.ZERO)
		words(Rules.NAMES[id] if met else "?", at + Vector2(0, 57), 2, Atlas.PAL.c if met else Atlas.PAL.S)
		if met:
			words(str(met), at + Vector2(0, 75), 2, Atlas.PAL.a)
		n += 1
	n = 0
	for id: String in Rules.ITEMS:
		if Rules.ITEMS[id].partner == "":
			continue
		var made := num("made_" + id)
		var at := Vector2(box.position.x + 78 + n * 134, box.end.y - 96)
		if tall:
			at = Vector2(box.position.x + 78 + (n % 4) * 154, box.end.y - 195 + n / 4 * 99)
		sprite(hud, "icon_" + id, 0, at, false, made == 0, Color.WHITE if made else Atlas.PAL.k)
		hud.draw_set_transform(Vector2.ZERO)
		words(Rules.ITEMS[id].evolved if made else "?", at + Vector2(0, 33), 2, Color(Rules.ITEMS[id].color) if made else Atlas.PAL.S)
		n += 1


func _settings_rows(top: float) -> void:
	var step := 57 if tall else 40  # a finger needs more room than a mouse
	var rows := SETTINGS.keys()
	if OS.has_feature("mobile") or OS.has_feature("web_ios"):
		rows.erase("full")  # an iPhone has no windows
	var box := Rect2(view.x / 2 - 210, top - 4 * (step - 40), 420, 20 + rows.size() * step)
	top = box.position.y
	panel(box, Atlas.PAL.V)
	var n := 0
	for id: String in rows:
		var r := Rect2(box.position.x + 9, top + 12 + n * step, box.size.x - 18, step - 4)
		if button(r, (KEY_1 + n) as Key):
			hud.draw_rect(r, Atlas.PAL.v)
		var y := roundf(r.get_center().y - 9)
		words(ask("%d  " % (n + 1), "") + SETTINGS[id], Vector2(r.position.x + 12, y), 3, Atlas.PAL.c, 0)
		if n < 2:
			for i in 5:
				var on := i < num(id) and not num("muted")
				hud.draw_rect(Rect2(r.end.x - 96 + i * 18, y + 1, 12, 15), Atlas.PAL.a if on else Atlas.PAL.k)
		else:
			words("On" if num(id) else "Off", Vector2(r.end.x - 9, y), 3, Atlas.PAL.a if num(id) else Atlas.PAL.S, 1)
		n += 1
