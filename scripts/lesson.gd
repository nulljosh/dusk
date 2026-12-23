class_name Lesson
extends RefCounted
## The first run, a minute long: each thing is taught by doing it. Nothing here can kill you.

const LINES := [
	"Move with WASD, the arrows or a stick",
	"You attack on your own. Get close to them",
	"Walk over the gems to level up",
	"Pick one. You get another every level",
	"Touch the keg to light it, then run",
	"That is all of it. Now last ten minutes",
]
const HERO := 2  # the Witch: her aura cannot set the keg off before you touch it

var at := 0
var since := 0.0
var moved := 0.0


func start(g: Sim) -> void:
	g.lesson = true


func _next() -> void:
	at += 1
	since = 0.0


## True when it is over.
func step(g: Sim, dt: float) -> bool:
	since += dt
	match at:
		0:
			if g.dir != Vector2.ZERO:
				moved += dt
			if moved > 1.2:
				for i in 3:
					g.add("ghoul").pos = g.pos + Vector2.from_angle(i / 3.0 * TAU) * 260
				_next()
		1:
			if g.enemies.is_empty():
				for i in 6:
					g.add_gem(g.pos + Vector2.from_angle(i / 6.0 * TAU) * 150, 1)
				_next()
		2:
			if g.level > 1:
				_next()
		3:
			if g.state == Sim.State.PLAYING:
				var keg := g.pos + Vector2(230, 0)
				g.add_keg(keg)
				for i in 7:
					g.add("ghoul").pos = keg + Vector2(130, 0) + Vector2.from_angle(i) * 60
				_next()
		4:
			if g.kegs.is_empty():
				_next()
		5:
			return since > 3.2
	return false
