class_name Sound
extends Node
## Plays the effects from art/sfx. Each has a shortest gap, so 300 deaths a second still sound like a game.

const NAMES := ["bolt", "nova", "hit", "die", "gem", "bite", "heart", "magnet", "bomb", "chest", "level", "pick", "evolve", "elite", "warden", "warn", "dead", "won", "click", "burst", "toll", "root"]
const GAP := {bolt = 0.09, hit = 0.07, die = 0.06, gem = 0.045, bite = 0.12, burst = 0.08, toll = 0.3, root = 0.1}  # seconds
const VOICES := 14

var level := 1.0
var clips := {}
var voices: Array[AudioStreamPlayer] = []
var last := {}
var turn := 0
var streak := 0


func _ready() -> void:
	for n: String in NAMES:
		clips[n] = load("res://art/sfx/%s.wav" % n)
	for i in VOICES:
		var v := AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)


## at: the game clock in seconds. Gems climb in pitch while you keep picking them up.
func play(what: String, at: float) -> void:
	var since: float = at - last.get(what, -9.0)
	if level <= 0 or (since >= 0 and since < GAP.get(what, 0.0)):
		return
	last[what] = at
	what = {boom = "bomb", keepsake = "chest"}.get(what, what)
	var pitch := 1.0
	if what == "gem":
		streak = mini(streak + 1, 12) if since < 0.35 else 0
		pitch = pow(2, streak / 12.0)
	elif GAP.has(what):
		pitch = randf_range(0.93, 1.07)
	var v := voices[turn]
	turn = (turn + 1) % VOICES
	v.stream = clips[what]
	v.pitch_scale = pitch
	v.volume_db = linear_to_db(level * (0.5 if GAP.has(what) else 0.9))
	v.play()
