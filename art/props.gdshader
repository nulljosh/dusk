shader_type canvas_item;
// Grass, stones and graves: the same ramp as the ground.
uniform vec4 ramp[8];

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	COLOR = vec4(ramp[int(t.r * 8.0 + 0.1)].rgb, t.a);
}
