class_name Night
## The colour of the field through the run: sunset, night, then the Warden's red moon, then dawn if you win.
## Each ramp is dark to light, two accents, then ink. `actors` tints enemies about half as much as the ground.

const KEYS := [
	{at = 0.0, lamp = 0.25, actors = "ffe9dc", ramp = ["482341", "5c2d4b", "6d3853", "7d4459", "a45f5f", "ffb056", "ffdc7c", "2a1433"]},
	{at = 100.0, lamp = 0.5, actors = "f4dcf0", ramp = ["33204a", "422857", "4f3163", "5d3b6e", "85507e", "f4805c", "ffdc7c", "1f1236"]},
	{at = 230.0, lamp = 0.8, actors = "dcdcff", ramp = ["1f1f47", "272955", "2f3463", "394071", "505f96", "b598ee", "ffdc7c", "14122e"]},
	{at = 420.0, lamp = 1.0, actors = "cfe0ff", ramp = ["131c36", "192543", "1f2f50", "273b5d", "375a7c", "45a0d8", "ffdc7c", "0c1024"]},
	{at = 580.0, lamp = 1.0, actors = "d8d8ff", ramp = ["1c1a3c", "262149", "302956", "3b3262", "554a86", "b598ee", "ffdc7c", "120f28"]},
	{at = 600.0, lamp = 0.9, actors = "ffdce4", ramp = ["2e1230", "3d183a", "4c1f44", "5b284c", "8e2f5c", "d9476a", "ffdc7c", "1a0b20"]},
]
const DAWN := {at = 0.0, lamp = 0.0, actors = "fff4ea", ramp = ["7b5876", "91677f", "a87888", "c08c92", "eab39c", "ffdc7c", "fff4d6", "4a3358"]}


static func at(t: float) -> Dictionary:
	for i in range(1, KEYS.size()):
		if t < KEYS[i].at:
			var a: Dictionary = KEYS[i - 1]
			return blend(a, KEYS[i], (t - a.at) / (KEYS[i].at - a.at))
	return blend(KEYS[-1], KEYS[-1], 0)


static func blend(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var ramp := PackedColorArray()
	for i in 8:
		ramp.append(_c(a.ramp[i]).lerp(_c(b.ramp[i]), k))
	return {ramp = ramp, lamp = lerpf(a.lamp, b.lamp, k), actors = _c(a.actors).lerp(_c(b.actors), k)}


static func _c(v: Variant) -> Color:
	return v if v is Color else Color(v as String)
