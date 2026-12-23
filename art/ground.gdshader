shader_type canvas_item;
// The field. The texture holds ramp steps, `ramp` holds the colours for this moment of the night.
// Everything is worked out per art pixel (3 screen pixels), so light and shadow stay on the grid.
uniform sampler2D tile : filter_nearest, repeat_enable;
uniform vec4 ramp[8];
uniform vec2 cam;
uniform vec2 hero;
uniform float lamp = 0.0;
uniform float aura = 0.0;
uniform vec4 aura_colour : source_color = vec4(0.49, 0.78, 0.42, 1.0);
uniform float clock = 0.0;
varying vec2 world;

float hash(vec2 p) {
	return fract(sin(dot(mod(p, 289.0), vec2(12.99, 78.23))) * 43758.55);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = VERTEX + cam;
}

void fragment() {
	vec2 a = floor(world / 3.0);
	int step_ = int(texture(tile, (a + 0.5) / 256.0).r * 8.0 + 0.1);
	vec3 c = ramp[step_].rgb;
	vec2 drift = a / vec2(110.0, 80.0) + vec2(clock * 0.035, clock * 0.012);
	if (noise(drift) * 0.7 + noise(drift * 2.7) * 0.3 > 0.58) {
		c *= 0.86; // cloud shadow
	}
	float d = length(a - floor(hero / 3.0));
	c = mix(c, ramp[6].rgb, lamp * (d < 26.0 ? 0.2 : d < 44.0 ? 0.12 : d < 66.0 ? 0.055 : 0.0));
	float r = aura / 3.0;
	if (r > 0.0 && d < r) {
		float wave = fract(clock * 0.6) * r;
		c = mix(c, aura_colour.rgb, d > r - 1.2 ? 0.75 : abs(d - wave) < 1.0 ? 0.3 : 0.17);
	}
	COLOR = vec4(c, 1.0);
}
