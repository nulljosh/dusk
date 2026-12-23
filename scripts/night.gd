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
## The Marsh: green water at sundown, fog, then the Ferryman's cold blue lamp.
const MARSH := [
	{at = 0.0, lamp = 0.3, actors = "f6f0d8", ramp = ["1f3d40", "2b4c48", "365a50", "446a59", "6c8a62", "f4805c", "ffdc7c", "14262e"]},
	{at = 100.0, lamp = 0.55, actors = "e4f0e4", ramp = ["1a3440", "234349", "2d5152", "3a605b", "5c8272", "d9476a", "fff4d6", "10212c"]},
	{at = 230.0, lamp = 0.8, actors = "d4ecf4", ramp = ["142a3c", "1b3846", "244651", "30555e", "4e7c82", "b598ee", "dcfcf4", "0d1a28"]},
	{at = 420.0, lamp = 1.0, actors = "c8e4f0", ramp = ["10202f", "162d3b", "1e3a47", "294955", "456f7a", "74e4e0", "dcfcf4", "0a1420"]},
	{at = 580.0, lamp = 1.0, actors = "d0dcf4", ramp = ["161f3a", "1d2b47", "263854", "314763", "4f6b8c", "b598ee", "dcfcf4", "0d1326"]},
	{at = 600.0, lamp = 0.9, actors = "d4fbff", ramp = ["0e2836", "143644", "1c4552", "285664", "45a0b0", "74e4e0", "dcfcf4", "081620"]},
]
## The Orchard: gold leaves at sundown, green dark under the trees, then the Old Tree's ember light.
const ORCHARD := [
	{at = 0.0, lamp = 0.25, actors = "fff0d4", ramp = ["4a2c2c", "5e3a30", "704833", "825838", "a87a48", "d9476a", "ffdc7c", "2a1620"]},
	{at = 100.0, lamp = 0.5, actors = "f4e4d0", ramp = ["35282f", "443433", "534239", "63513f", "867250", "f4805c", "ffb056", "1f1420"]},
	{at = 230.0, lamp = 0.8, actors = "dce8dc", ramp = ["1c2a30", "253639", "304441", "3c5349", "5c7a5c", "d9476a", "ffb056", "11181f"]},
	{at = 420.0, lamp = 1.0, actors = "cce0dc", ramp = ["14222a", "1b2d33", "24393b", "2f4843", "4a6b56", "f4805c", "cdf28e", "0c1419"]},
	{at = 580.0, lamp = 1.0, actors = "dcd4ec", ramp = ["221c34", "2d2540", "3a304a", "483c55", "6a5873", "f4805c", "ffdc7c", "140f22"]},
	{at = 600.0, lamp = 0.9, actors = "ffe4cc", ramp = ["34181e", "452226", "572d2c", "693a33", "9c5a48", "f4805c", "ffdc7c", "1e0d14"]},
]
const DAWN := {at = 0.0, lamp = 0.0, actors = "fff4ea", ramp = ["7b5876", "91677f", "a87888", "c08c92", "eab39c", "ffdc7c", "fff4d6", "4a3358"]}


static func at(t: float, field := 0) -> Dictionary:
	var keys: Array = [KEYS, MARSH, ORCHARD][field]
	for i in range(1, keys.size()):
		if t < keys[i].at:
			var a: Dictionary = keys[i - 1]
			return blend(a, keys[i], (t - a.at) / (keys[i].at - a.at))
	return blend(keys[-1], keys[-1], 0)


static func blend(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var ramp := PackedColorArray()
	for i in 8:
		ramp.append(_c(a.ramp[i]).lerp(_c(b.ramp[i]), k))
	return {ramp = ramp, lamp = lerpf(a.lamp, b.lamp, k), actors = _c(a.actors).lerp(_c(b.actors), k)}


static func _c(v: Variant) -> Color:
	return v if v is Color else Color(v as String)
