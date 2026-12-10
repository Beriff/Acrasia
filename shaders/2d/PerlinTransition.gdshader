shader_type canvas_item;

// 0.0 = original texture, 1.0 = solid color
uniform float progress : hint_range(0.0, 1.0) = 0.0;

uniform vec4 target_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

// Noise settings
uniform float noise_scale : hint_range(0.5, 50.0) = 8.0;
uniform int octaves : hint_range(1, 6) = 3;
uniform vec2 noise_scroll = vec2(0.0, 0.0);   // units per second, 0 = static

// Amplitude of the noise grows from min_amplitude (progress 0) to max_amplitude (progress 1)
uniform float min_amplitude : hint_range(0.0, 1.0) = 0.05;
uniform float max_amplitude : hint_range(0.0, 1.0) = 1.0;

// Softness of the transition edge
uniform float edge_softness : hint_range(0.001, 0.5) = 0.08;

// Hash -> pseudo-random gradient direction
vec2 hash22(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)),
			 dot(p, vec2(269.5, 183.3)));
	return -1.0 + 2.0 * fract(sin(p) * 43758.5453123);
}

// Classic 2D Perlin (gradient) noise, output roughly in [-1, 1]
float perlin(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0); // quintic fade

	float a = dot(hash22(i + vec2(0.0, 0.0)), f - vec2(0.0, 0.0));
	float b = dot(hash22(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float c = dot(hash22(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
	float d = dot(hash22(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));

	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y) * 1.4142; // normalize toward [-1, 1]
}

// Fractal Perlin noise, normalized to [-1, 1]
float fbm(vec2 p) {
	float value = 0.0;
	float amp = 0.5;
	float total = 0.0;
	for (int i = 0; i < octaves; i++) {
		value += perlin(p) * amp;
		total += amp;
		p *= 2.0;
		amp *= 0.5;
	}
	return value / total;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);

	// Noise in [-1, 1], scrolled over time if desired
	vec2 np = UV * noise_scale + noise_scroll * TIME;
	float n = clamp(fbm(np), -1.0, 1.0);

	// Amplitude grows with progress
	float amplitude = mix(min_amplitude, max_amplitude, progress);

	// Threshold field: flat 0.5 plus noise scaled by the growing amplitude
	float field = 0.5 + n * 0.5 * amplitude;

	// Sweep the threshold past the full possible range of the field,
	// so progress 0 = fully texture and progress 1 = fully color.
	float threshold = mix(-edge_softness, 1.0 + edge_softness, progress);

	// Pixels with a low field value switch to the color first
	float t = 1.0 - smoothstep(field - edge_softness, field + edge_softness, threshold) ;
	t = 1.0 - t;

	vec4 result = mix(tex, target_color, t);
	result.a = mix(tex.a, target_color.a, t);
	COLOR = result * COLOR; // respect modulate / self_modulate
}