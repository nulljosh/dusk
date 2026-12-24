class_name Sim
extends RefCounted
## The whole game with no drawing. Same seed and same input give the same run,
## so only use `rng` in here and never call it from main.gd.

enum State { TITLE, PLAYING, LEVEL_UP, PAUSED, DEAD, WON }

const RUN_LENGTH := 600.0
const ENEMY_CAP := 300
const CELL := 40.0  # no two small enemies touch from further apart than this
const FUSE := 0.55  # seconds a flare is in the air
const CHARGE := 520.0  # the Warden's run, pixels a second
const WARNING := 0.75  # seconds you get to react
const ROOT_WAIT := 0.8  # seconds the ground cracks before a root
const ROOT_UP := 0.5  # seconds it stays up
const ROOT_REACH := 34.0
const BIG := 40.0  # radius from which an enemy skips the grid
# A grid cell and the eight around it. Constant, so a full crowd builds no new lists to look around.
const NEAR: Array[int] = [-65537, -65536, -65535, -1, 0, 1, 65535, 65536, 65537]


class Enemy:
	var id: int
	var kind: Rules.Kind
	var pos: Vector2
	var hp: float
	var push := Vector2.ZERO
	var drift := Vector2.ZERO  # swarm bats fly straight through instead of chasing
	var bite := 0.0
	var blade_cd := 0.0
	var flash := 0.0
	var daze := 0.0  # seconds of walking at a quarter speed


class Shot:
	var art: String
	var pos: Vector2
	var vel: Vector2
	var dmg: float
	var pierce: int
	var life := 1.6
	var hit := {}
	var home := false  # a boomerang on its way back


## Thrown by the Warden. Rose and lilac, never the warm light of your own shots.
class Ember:
	var pos: Vector2
	var vel: Vector2
	var life := 5.0


## A flare in the air, then its burst.
class Flare:
	var from: Vector2
	var pos: Vector2
	var wait := FUSE


## Powder. A shot or a blade sets it off at once. Touch it to light the fuse, then run.
class Keg:
	var pos: Vector2
	var fuse := -1.0  # below zero while unlit


## One toll of the bell: a ring that runs outward and hits everyone once as it passes.
class Toll:
	var from: Vector2
	var r := 0.0
	var top: float
	var dmg: float
	var daze := 0.0
	var hit := {}


## A root of the Old Tree. The ground cracks first, then it comes up.
class Root:
	var pos: Vector2
	var wait := ROOT_WAIT
	var up := 0.0  # seconds since it broke through


class Gem:
	var pos: Vector2
	var xp: int
	var pulled := false


class Pickup:
	var kind: String
	var pos: Vector2


var rng := RandomNumberGenerator.new()
var size := Vector2(1280, 800)
var state := State.TITLE
var hero := 0
var field := 0
var dawns := 0  # bosses beaten this run, if you stay past dawn
var perks := {}

var pos := Vector2.ZERO
var dir := Vector2.ZERO
var facing := 1
var hp := 100.0
var t := 0.0
var kills := 0
var level := 1
var xp := 0
var pending := 0
var coins := 0
var levels := {}
var offers: Array[String] = []

var enemies: Array[Enemy] = []
var shots: Array[Shot] = []
var flares: Array[Flare] = []
var gems: Array[Gem] = []
var pickups: Array[Pickup] = []
var kegs: Array[Keg] = []
var best_keg := 0  # most taken by one keg this run
var keg_cd := 18.0
var keepsake_at := 0.0  # when this run's keepsake turns up
var killer := ""  # what hurt you last
var boss: Enemy
var embers: Array[Ember] = []
var plan := ""  # what the Warden is about to do: charge, ring or call
var plan_t := 0.0  # seconds until it does it
var plan_dir := Vector2.ZERO
var rush := 0.0  # seconds of charge left
var rest := 3.0  # seconds until the next plan
var spiral := 0.0  # seconds of spinning embers left
var drag := 0.0  # seconds of being pulled in left
var roots: Array[Root] = []
var grasp := 0.0  # seconds of roots left to come
var tolls: Array[Toll] = []
var bell_cd := 0.0
var elites := 0
var made := 0
var spin := 0.0

var spawn_cd := 0.0
var bolt_cd := 0.0
var nova_cd := 0.0
var aura_cd := 0.0
var boomerang_cd := 0.0
var flare_cd := 0.0
var pickup_cd := 12.0
var swarm_cd := 60.0

var grid := {}
var bigs: Array[Enemy] = []

## What just happened, for sparks, shakes and sounds. main.gd empties it.
var events: Array[Dictionary] = []
var quiet := false
var lesson := false  # the tutorial: nothing spawns by itself and you cannot die

var max_hp: float:
	get: return 100.0 + 20.0 * lv("heart") + 10.0 * perk("health")
var might: float:
	get: return (1 + 0.15 * lv("might")) * (1 + 0.05 * perk("damage"))
var haste: float:
	get: return pow(0.92, lv("haste"))
var walk: float:
	get: return 165 * (1 + 0.08 * lv("boots") + 0.03 * perk("speed"))
var reach: float:
	get: return 70 * (1 + 0.4 * lv("magnet"))
var xp_needed: int:
	get: return 5 + (level - 1) * 9
var aura_radius: float:
	get: return (180.0 if lv("aura") == 6 else 60.0 + 12 * lv("aura")) * size_up
var guard: float:  # what share of a hit gets through
	get: return pow(0.92, lv("buckle"))
var size_up: float:
	get: return 1 + 0.1 * lv("wick")
var spawn_radius: float:
	get: return size.length() / 2 + 60
var blade_count: int:
	get:
		var o := lv("blades")
		return 0 if o == 0 else 10 if o == 6 else o + 1
var blade_ring: float:
	get: return 125.0 if lv("blades") == 6 else 85.0


func lv(i: String) -> int:
	return levels.get(i, 0)


func perk(p: String) -> int:
	return perks.get(p, 0)


func note(what: String, at: Vector2, extra: Variant = null) -> void:
	if not quiet:
		events.append({what = what, pos = at, extra = extra})


func angle() -> float:
	return rng.randf_range(0, TAU)


func start(run_seed: int) -> void:
	rng.seed = run_seed
	pos = Vector2.ZERO
	dir = Vector2.ZERO
	facing = 1
	t = 0.0
	kills = 0
	level = 1
	xp = 0
	pending = 0
	coins = 0
	levels = {Rules.HEROES[hero].item: 1}
	hp = max_hp
	offers.clear()
	enemies.clear()
	shots.clear()
	flares.clear()
	gems.clear()
	pickups.clear()
	kegs.clear()
	best_keg = 0
	keg_cd = 18.0
	keepsake_at = rng.randf_range(90, 300)
	killer = ""
	events.clear()
	boss = null
	embers.clear()
	plan = ""
	rush = 0.0
	rest = 3.0
	elites = 0
	made = 0
	spin = 0.0
	spawn_cd = 0.0
	bolt_cd = 0.0
	nova_cd = 0.0
	aura_cd = 0.0
	boomerang_cd = 0.0
	flare_cd = 0.0
	pickup_cd = 12.0
	swarm_cd = 60.0
	dawns = 0
	spiral = 0.0
	drag = 0.0
	roots.clear()
	grasp = 0.0
	tolls.clear()
	bell_cd = 0.0
	lesson = false
	state = State.PLAYING


func step(dt: float) -> void:
	t += dt
	pos += dir * (walk * dt)
	if dir.x != 0:
		facing = -1 if dir.x < 0 else 1
	hp = minf(max_hp, hp + 0.35 * lv("heart") * dt)
	if not lesson:
		_spawn(dt)
	_move_enemies(dt)
	_boss(dt)
	_fire(dt)
	_move_shots(dt)
	_kegs(dt)
	_reap()
	_collect(dt)
	if lesson:
		hp = maxf(hp, 30)
	if state != State.PLAYING:
		return  # the Warden fell this frame, a win stands even at 0 health
	if hp <= 0:
		state = State.DEAD
		note("dead", pos)
	elif pending > 0:
		_offer()


# --- Enemies ---

func add(kind: String) -> Enemy:
	var e := Enemy.new()
	made += 1
	e.id = made
	e.kind = Rules.KINDS[kind]
	e.pos = pos + Vector2.from_angle(angle()) * spawn_radius
	e.hp = e.kind.hp * Rules.FIELDS[field].tough * (1 + t / 150 + t * t / 90000)
	enemies.append(e)
	return e


## Keeps a minimum crowd on screen that rises with the clock, so a strong build earns more XP, not a quiet field.
func _spawn(dt: float) -> void:
	var here: Dictionary = Rules.FIELDS[field]
	# Past dawn the boss comes back every three minutes.
	if boss == null and t >= RUN_LENGTH + dawns * 180:
		boss = add(here.boss)
		note("warden", boss.pos)
	if elites < int(t / 120) and boss == null:
		elites += 1
		note("elite", add(here.elite).pos)
	pickup_cd -= dt
	swarm_cd -= dt
	if pickup_cd <= 0 and pickups.size() < 6:
		pickup_cd = 20
		var what: String = ["heart", "magnet", "bomb"][rng.randi_range(0, 2)]
		drop(what, pos + Vector2.from_angle(angle()) * rng.randf_range(220, 380))
	keg_cd -= dt
	if keg_cd <= 0 and kegs.size() < 4:
		keg_cd = 22
		add_keg(pos + Vector2.from_angle(angle()) * rng.randf_range(240, 420))
	if keepsake_at > 0 and t >= keepsake_at:
		keepsake_at = 0
		drop("keepsake", pos + Vector2.from_angle(angle()) * 320)
	var flock := 16 + int(t / 25)
	if swarm_cd <= 0 and enemies.size() + flock <= ENEMY_CAP:
		swarm_cd = 35
		var a := angle()
		for i in flock:
			var e := add(here.flock)
			e.pos = pos + Vector2.from_angle(a) * spawn_radius + Vector2.from_angle(angle()) * rng.randf_range(0, 130)
			e.drift = Vector2.from_angle(a + PI) * 240
	spawn_cd -= dt
	if spawn_cd > 0:
		return
	spawn_cd = 0.3
	var want := mini(ENEMY_CAP, 10 + int(t * 0.42))
	var m := t / 60
	for i in mini(maxi(0, want - enemies.size()), 2 + int(t / 45)):
		var r := rng.randf()
		if m > 4 and r < 0.12:
			add(here.cast[3])
		elif m > 2.5 and r < 0.45:
			add(here.cast[2])
		elif m > 0.8 and r < 0.75:
			add(here.cast[1])
		else:
			add(here.cast[0])


func _cell(p: Vector2) -> int:
	return floori(p.x / CELL) + floori(p.y / CELL) * 65536


func _apart(a: Enemy, b: Enemy) -> void:
	var r := (a.kind.radius + b.kind.radius) * 0.8
	var gap := a.pos - b.pos
	if absf(gap.x) > r or absf(gap.y) > r:
		return
	var d := gap.length()
	if d < r and d > 0.01:
		var k := (r - d) * 0.25 / d
		var share := a.kind.radius / (a.kind.radius + b.kind.radius)
		a.pos += gap * (k * (1 - share))
		b.pos -= gap * (k * share)


func _move_enemies(dt: float) -> void:
	grid.clear()
	bigs.clear()
	var far := spawn_radius * 1.35
	var hurry := 1 + t / 1500
	for i in enemies.size():
		var a := enemies[i]
		var big := a.kind.radius >= BIG
		if big:
			for j in i:
				_apart(a, enemies[j])
		else:
			for b in bigs:
				_apart(a, b)
			var c := _cell(a.pos)
			for near in NEAR:
				if grid.has(c + near):
					for b: Enemy in grid[c + near]:
						_apart(a, b)
		var to := pos - a.pos
		var d := to.length()
		if d > far:
			a.pos = pos + Vector2.from_angle(angle()) * spawn_radius
			a.drift = Vector2.ZERO
		else:
			var go := a.drift
			if a == boss and (plan != "" or rush > 0):
				go = plan_dir * CHARGE if rush > 0 else Vector2.ZERO
			elif go == Vector2.ZERO and d > 0:
				go = to * (a.kind.speed * hurry / d)
				if a.kind.gait == "hop":
					go *= 2.3 if fposmod(t * 1.25 + a.id * 0.37, 1) < 0.42 else 0.05
				elif a.kind.gait == "weave":
					go += go.orthogonal() * sin(t * 3.2 + a.id) * 0.9
			if a.daze > 0 and a != boss:
				a.daze -= dt
				go *= 0.25
			a.pos += (go + a.push) * dt
			a.push *= maxf(0, 1 - 9 * dt)
			a.bite -= dt
			a.blade_cd -= dt
			a.flash -= dt
			if d < a.kind.radius + 12 and a.bite <= 0:
				a.bite = 0.6
				hp -= a.kind.dmg * guard
				killer = a.kind.id
				note("bite", pos)
		if big:
			bigs.append(a)
		else:
			var c := _cell(a.pos)
			if grid.has(c):
				grid[c].append(a)
			else:
				grid[c] = [a]


# --- The Warden ---

## The boss of the field. Stops, shows what is coming, then does it. Under half health it rests less.
func _boss(dt: float) -> void:
	for e in embers:
		e.pos += e.vel * dt
		e.life -= dt
		if e.pos.distance_to(pos) < 20:
			e.life = 0
			hp -= 14 * guard
			killer = Rules.FIELDS[field].boss
			note("bite", pos)
	embers = embers.filter(func(e: Ember) -> bool: return e.life > 0)
	for r in roots:
		if r.wait > 0:
			r.wait -= dt
			if r.wait <= 0:
				note("root", r.pos)
				if r.pos.distance_to(pos) < ROOT_REACH + 10:
					hp -= 18 * guard
					killer = Rules.FIELDS[field].boss
					note("bite", pos)
		else:
			r.up += dt
	roots = roots.filter(func(r: Root) -> bool: return r.up < ROOT_UP)
	if boss == null:
		return
	if grasp > 0:
		var beat := int(grasp / 0.32)
		grasp -= dt
		if int(grasp / 0.32) != beat:
			# Where you are heading, so running straight on is the one wrong answer.
			var r := Root.new()
			r.pos = pos + dir * (walk * ROOT_WAIT * rng.randf_range(0.2, 1.0)) + Vector2.from_angle(angle()) * rng.randf_range(0, 40)
			roots.append(r)
	if drag > 0:
		drag -= dt
		pos = pos.move_toward(boss.pos, 125 * dt)
	if spiral > 0:
		var was := int(spiral * 14)
		spiral -= dt
		if int(spiral * 14) != was:
			for arm in 3:
				_ember(spiral * 3.4 + arm / 3.0 * TAU, 170)
	rush -= dt
	if rush > 0:
		return
	if plan == "":
		rest -= dt
		if rest <= 0:
			var plans: Array = Rules.FIELDS[field].plans
			plan = plans[rng.randi_range(0, plans.size() - 1)]
			plan_t = WARNING
			plan_dir = (pos - boss.pos).normalized()
			note("warn", boss.pos, plan)
		return
	plan_t -= dt
	if plan_t > 0:
		return
	match plan:
		"charge":
			rush = 0.75
		"ring":
			var off := rng.randf()
			for i in 16:
				_ember((i + off) / 16 * TAU, 190)
			note("nova", boss.pos)
		"spiral":
			spiral = 1.8
			note("nova", boss.pos)
		"roots":
			grasp = 2.9
			note("root", boss.pos)
		"drag":
			drag = 1.7
			note("magnet", boss.pos)
		"call":
			for i in mini(10, ENEMY_CAP - enemies.size()):
				add(Rules.FIELDS[field].help).pos = boss.pos + Vector2.from_angle(i / 10.0 * TAU) * 95
			note("elite", boss.pos)
	plan = ""
	rest = 2.6 if boss.hp < boss_full() / 2 else 4.2


func _ember(a: float, speed: float) -> void:
	var e := Ember.new()
	e.pos = boss.pos
	e.vel = Vector2.from_angle(a) * speed
	embers.append(e)


func boss_full() -> float:
	var born := RUN_LENGTH + dawns * 180
	return Rules.KINDS[Rules.FIELDS[field].boss].hp * Rules.FIELDS[field].tough * (1 + born / 150 + born * born / 90000)


# --- Weapons ---

func hurt(e: Enemy, d: float, from: Vector2, push: float) -> void:
	e.hp -= d * might
	# Something this big is always being hit. Without a gap it would just stay white.
	if e.kind.radius < BIG or e.flash < -0.18:
		e.flash = 0.08
	e.push += (e.pos - from).normalized() * (push * 14 / e.kind.radius)


func _shoot(art: String, vel: Vector2, dmg: float, pierce: int) -> void:
	var s := Shot.new()
	s.art = art
	s.pos = pos
	s.vel = vel
	s.dmg = dmg
	s.pierce = pierce
	shots.append(s)


func _nearest(count: int) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var dist: Array[float] = []
	var edge := spawn_radius * spawn_radius
	for e in enemies:
		var d := e.pos.distance_squared_to(pos)
		if d >= edge or (out.size() == count and d >= dist[-1]):
			continue
		var at := dist.bsearch(d)
		dist.insert(at, d)
		out.insert(at, e)
		if out.size() > count:
			dist.pop_back()
			out.pop_back()
	return out


func blade_pos(i: int) -> Vector2:
	return pos + Vector2.from_angle(spin + float(i) / blade_count * TAU) * blade_ring


func _fire(dt: float) -> void:
	bolt_cd -= dt
	nova_cd -= dt
	aura_cd -= dt
	var b := lv("bolt")
	var n := lv("nova")
	var a := lv("aura")
	var o := lv("blades")
	if b > 0 and bolt_cd <= 0 and not enemies.is_empty():
		bolt_cd = (0.4 if b == 6 else 0.75) * haste
		var near := _nearest(5 if b == 6 else (b + 1) / 2)
		for e in near:
			_shoot("bolt", (e.pos - pos).normalized() * 480, 9 + 4 * b, 8 if b == 6 else b / 2)
		if not near.is_empty():
			note("bolt", pos)
	if n > 0 and nova_cd <= 0:
		nova_cd = 2.4 * haste
		var count := 30 if n == 6 else 6 + 2 * n
		var off := rng.randf()
		for i in count:
			_shoot("spark", Vector2.from_angle((i + off) / count * TAU) * 300, 8 + 4 * n, 6 if n == 6 else 1)
		note("nova", pos)
	if a > 0 and aura_cd <= 0:
		aura_cd = 0.4 * haste
		var r := aura_radius
		for e in enemies:
			if e.pos.distance_to(pos) < r + e.kind.radius:
				hurt(e, 2 + 2 * a, pos, 25)
				if a == 6 and e.hp <= 0:
					hp = minf(max_hp, hp + 0.4)
	_boomerangs(dt)
	_flares(dt)
	_bell(dt)
	if o > 0:
		spin += 3.2 / haste * dt
		var ring := blade_ring
		# Worked out once a step, not once for every enemy near the ring.
		var blades: Array[Vector2] = []
		for i in blade_count:
			blades.append(blade_pos(i))
		for e in enemies:
			if e.blade_cd > 0:
				continue
			var touch := e.kind.radius + 14
			if absf(e.pos.distance_to(pos) - ring) >= touch:
				continue
			for blade in blades:
				if e.pos.distance_to(blade) < touch:
					e.blade_cd = 0.35
					hurt(e, 8 + 4 * o, pos, 130)
					break


func _boomerangs(dt: float) -> void:
	var l := lv("boomerang")
	boomerang_cd -= dt
	if l == 0 or boomerang_cd > 0 or enemies.is_empty():
		return
	boomerang_cd = (0.95 if l == 6 else 1.1) * haste
	var count := 6 if l == 6 else 1 + l / 2
	var near := _nearest(1)
	if near.is_empty():
		return
	var aim := (near[0].pos - pos).angle()
	for i in count:
		var a := aim + (i / 6.0 * TAU if l == 6 else (i - (count - 1) / 2.0) * 0.5)
		_shoot("boomerang", Vector2.from_angle(a) * 430, 13 + 6 * l, 9999)
		shots[-1].life = 6.0
	note("bolt", pos)


func _flares(dt: float) -> void:
	var l := lv("flare")
	flare_cd -= dt
	if l > 0 and flare_cd <= 0 and not enemies.is_empty():
		flare_cd = 2.3 * haste
		var close := _nearest(24)
		for i in mini(close.size(), 5 if l == 6 else 1 + l / 2):
			var f := Flare.new()
			f.from = pos
			f.pos = close[rng.randi_range(0, close.size() - 1)].pos
			flares.append(f)
	for f in flares:
		f.wait -= dt
		if f.wait <= 0:
			var r := (105.0 if l == 6 else 58.0 + 5 * l) * size_up
			for e in enemies:
				if e.pos.distance_to(f.pos) < r + e.kind.radius:
					hurt(e, 14 + 7 * l, f.pos, 90)
			note("burst", f.pos, r)
	flares = flares.filter(func(f: Flare) -> bool: return f.wait > 0)


func _bell(dt: float) -> void:
	var l := lv("bell")
	bell_cd -= dt
	if l > 0 and bell_cd <= 0:
		bell_cd = (1.7 if l == 6 else 1.9) * haste
		var b := Toll.new()
		b.from = pos
		b.top = (240.0 if l == 6 else 100.0 + 14 * l) * size_up
		b.dmg = 11 + 7 * l
		b.daze = 1.4 if l == 6 else 0.0
		tolls.append(b)
		note("toll", pos)
	for b in tolls:
		b.from = pos
		b.r += 430 * dt
		for e in enemies:
			if b.hit.has(e.id) or e.pos.distance_to(b.from) > b.r + e.kind.radius:
				continue
			b.hit[e.id] = true
			e.daze = maxf(e.daze, b.daze)
			hurt(e, b.dmg, b.from, 230)
	tolls = tolls.filter(func(b: Toll) -> bool: return b.r < b.top)


func add_keg(at: Vector2) -> void:
	var k := Keg.new()
	k.pos = at
	kegs.append(k)


func _kegs(dt: float) -> void:
	for k in kegs:
		if k.pos.distance_to(pos) > spawn_radius * 1.6:
			k.pos = pos + Vector2.from_angle(angle()) * rng.randf_range(300, 460)
		if k.fuse < 0:
			for s in shots:
				if s.pos.distance_to(k.pos) < 24:
					k.fuse = 0.0
			for i in blade_count:
				if blade_pos(i).distance_to(k.pos) < 26:
					k.fuse = 0.0
			if k.fuse < 0 and k.pos.distance_to(pos) < 30:
				k.fuse = 0.9
				note("warn", k.pos)
		elif k.fuse > 0:
			k.fuse = maxf(0, k.fuse - dt)
		if k.fuse == 0:
			var took := 0
			for e in enemies:
				if e.hp > 0 and e.pos.distance_to(k.pos) < 150 + e.kind.radius:
					hurt(e, 60 + t * 0.4, k.pos, 220)
					took += int(e.hp <= 0)
			best_keg = maxi(best_keg, took)
			# One keg sets off the next.
			for other in kegs:
				if other != k and other.fuse < 0 and other.pos.distance_to(k.pos) < 150:
					other.fuse = 0.12
			note("boom", k.pos, 150.0)
	kegs = kegs.filter(func(k: Keg) -> bool: return k.fuse != 0)


func _strike(s: Shot, e: Enemy) -> void:
	if e.hp <= 0 or s.pierce < 0 or e.pos.distance_to(s.pos) >= e.kind.radius + 7 or s.hit.has(e.id):
		return
	s.hit[e.id] = true
	hurt(e, s.dmg, s.pos - s.vel * 0.05, 90)
	s.pierce -= 1
	if s.pierce < 0:
		s.life = 0


func _move_shots(dt: float) -> void:
	var keep: Array[Shot] = []
	for s in shots:
		if s.art == "boomerang":
			# Slows, turns, then heads for wherever you are now. A second pass can hit the same enemy.
			if not s.home:
				s.vel = s.vel.move_toward(Vector2.ZERO, 760 * dt)
				if s.vel == Vector2.ZERO:
					s.home = true
					s.hit.clear()
			else:
				s.vel = (pos - s.pos).normalized() * minf(560, s.vel.length() + 1100 * dt)
				if s.pos.distance_to(pos) < 20:
					s.life = 0
		s.pos += s.vel * dt
		s.life -= dt
		for e in bigs:
			_strike(s, e)
		var c := _cell(s.pos)
		for near in NEAR:
			if grid.has(c + near):
				for e: Enemy in grid[c + near]:
					_strike(s, e)
		if s.life > 0:
			keep.append(s)
	shots = keep


# --- Deaths, gems, pickups ---

func _reap() -> void:
	var alive: Array[Enemy] = []
	var dead: Array[Enemy] = []
	for e in enemies:
		if e.hp > 0:
			alive.append(e)
		else:
			dead.append(e)
	if dead.is_empty():
		return
	enemies = alive
	for e in dead:
		kills += 1
		note("die", e.pos, e.kind.id)
		if e == boss:
			state = State.WON
			dawns += 1
			boss = null
			embers.clear()
			plan = ""
			rush = 0.0
			spiral = 0.0
			drag = 0.0
			grasp = 0.0
			roots.clear()
			note("won", pos)
			# Dawn: whatever is still out there burns.
			for left in enemies:
				note("die", left.pos, left.kind.id)
			enemies.clear()
			embers.clear()
			plan = ""
			return
		if e.kind.tier == 1:
			drop("chest", e.pos)
		if Rules.SPLIT.has(e.kind.id) and enemies.size() < ENEMY_CAP - 1:
			for side in [-1, 1]:
				add(Rules.SPLIT[e.kind.id]).pos = e.pos + Vector2(side * 12, 0)
		# ponytail: past 400 gems on the ground, new XP folds into the last one
		if gems.size() > 400:
			gems[-1].xp += e.kind.xp
		else:
			add_gem(e.pos, e.kind.xp)


func add_gem(at: Vector2, worth: int) -> void:
	var g := Gem.new()
	g.pos = at
	g.xp = worth
	gems.append(g)


func drop(kind: String, at: Vector2) -> void:
	var p := Pickup.new()
	p.kind = kind
	p.pos = at
	pickups.append(p)


func take(kind: String) -> void:
	note("take", pos, kind)
	match kind:
		"heart":
			hp = minf(max_hp, hp + 30)
		"magnet":
			for g in gems:
				g.pulled = true
		"bomb":
			for e in enemies:
				if e.pos.distance_to(pos) < spawn_radius:
					e.hp -= 400.0 if e.kind.hp >= 500 else e.hp
					e.flash = 0.1
		"chest":
			pending += 3 if rng.randf() < 0.25 else 1
			coins += 10
		"keepsake":
			coins += 25


func _collect(dt: float) -> void:
	var left: Array[Gem] = []
	var r := reach
	for g in gems:
		var d := g.pos.distance_to(pos)
		if d < r:
			g.pulled = true
		if g.pulled:
			g.pos = g.pos.move_toward(pos, 460 * dt)
		if d < 18:
			xp += g.xp
			note("gem", pos)
		else:
			left.append(g)
	gems = left
	for p in pickups.duplicate():
		if p.pos.distance_to(pos) < 34:
			pickups.erase(p)
			take(p.kind)
	while xp >= xp_needed:
		xp -= xp_needed
		level += 1
		pending += 1


# --- Level up ---

func can_take(i: String) -> bool:
	var l := lv(i)
	var partner: String = Rules.ITEMS[i].partner
	return l < 5 or (l == 5 and partner != "" and lv(partner) > 0)


func _offer() -> void:
	var pool: Array[String] = []
	for i: String in Rules.ITEMS:
		if can_take(i):
			pool.append(i)
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held := pool[i]
		pool[i] = pool[j]
		pool[j] = held
	# An evolution always makes the list once it's earned.
	offers = pool.filter(func(i: String) -> bool: return lv(i) == 5)
	offers.append_array(pool.filter(func(i: String) -> bool: return lv(i) < 5))
	offers = offers.slice(0, 3)
	if offers.is_empty():
		pending = 0
		hp = minf(max_hp, hp + 30)
		return
	state = State.LEVEL_UP
	note("level", pos)


func pick(n: int) -> void:
	if state != State.LEVEL_UP or n < 0 or n >= offers.size():
		return
	var i := offers[n]
	levels[i] = lv(i) + 1
	pending -= 1
	if i == "heart":
		hp += 20
	note("pick", pos, i)
	state = State.PLAYING
	if pending > 0:
		_offer()


## After a win: the sun is up, and you stay out anyway.
func stay() -> void:
	if state == State.WON:
		hp = max_hp
		state = State.PLAYING


func reward() -> int:
	return int((coins + kills / 10 + 100 * dawns) * (1 + 0.2 * perk("greed")))


# --- Bot, for the self-check and the films ---

func bot(steady := false) -> void:
	if state == State.LEVEL_UP:
		var best := 0
		for n in range(offers.size() - 1, -1, -1):
			if Rules.ITEMS[offers[n]].partner != "":
				best = n
		for n in offers.size():
			if lv(offers[n]) == 5:
				best = n
				break
		pick(best)
	var v := Vector2.ZERO
	for e in enemies:
		var away := pos - e.pos
		var l := away.length() - e.kind.radius
		if l < 150:
			v += away.normalized() * (e.kind.dmg * 40 / maxf(l, 8))
	for e in embers:
		var away := pos - e.pos
		if away.length() < 130:
			v += away.normalized() * (900 / maxf(away.length(), 8))
	for r in roots:
		var away := pos - r.pos
		if r.wait > 0 and away.length() < 70:
			v += (away.normalized() if away != Vector2.ZERO else Vector2.RIGHT) * (700 / maxf(away.length(), 10))
	if plan == "charge" or rush > 0:
		var side := plan_dir.orthogonal()
		v += side * (30 if side.dot(pos - boss.pos) >= 0 else -30)
	var gem := Vector2.INF
	for g in gems:
		if g.pos.distance_squared_to(pos) < gem.distance_squared_to(pos):
			gem = g.pos
	if gem != Vector2.INF:
		v += (gem - pos).normalized() * 14
	var item := Vector2.INF
	for p in pickups:
		if p.pos.distance_squared_to(pos) < item.distance_squared_to(pos):
			item = p.pos
	if item != Vector2.INF:
		v += (item - pos).normalized() * 16
	dir = dir * 0.88 + v.normalized() * 0.12 if steady else v.normalized()
