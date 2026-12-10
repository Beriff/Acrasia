shader_type canvas_item;

// Side length of the outer square, as a fraction of the canvas item's shorter side.
uniform float size : hint_range(0.05, 1.0) = 0.5;
// Side length of the inner square, as a fraction of the outer square.
uniform float inner_size : hint_range(0.0, 0.95) = 0.6;
// Seconds for one full loop.
uniform float period : hint_range(0.2, 10.0) = 2.0;
// Softness of the inversion edge, as a fraction of the shape size.
uniform float edge_softness : hint_range(0.0, 1.0) = 0.35;
// Set to rect_width / rect_height if the canvas item is not square.
uniform float aspect = 1.0;

uniform vec4 dark_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 light_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying vec4 modulate_color;

float box_sdf(vec2 p, float half_size) {
	return max(abs(p.x), abs(p.y)) - half_size;
}

void vertex() {
	modulate_color = COLOR;
}

void fragment() {
	// Centered coordinates, in units where the shorter canvas side = 1.0.
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0) / min(aspect, 1.0);
	float half_size = size * 0.5;

	// --- Timeline: two stages per loop -------------------------------------
	// Stage 0: square -> diamond (0 to 45 deg), colors invert top to bottom.
	// Stage 1: diamond -> square (45 to 90 deg), colors revert top to bottom.
	// 90 deg is visually identical to 0 deg, so the loop is seamless.
	float t = fract(TIME / period);
	float stage = t < 0.5 ? 0.0 : 1.0;
	float s = fract(t * 2.0);
	float e = s * s * (3.0 - 2.0 * s); // ease in/out

	float angle = (stage + e) * (PI * 0.25);
	float c = cos(angle);
	float sn = sin(angle);
	vec2 q = vec2(c * p.x + sn * p.y, -sn * p.x + c * p.y); // rotate shape by +angle

	// --- Shape --------------------------------------------------------------
	float d_outer = box_sdf(q, half_size);
	float d_inner = box_sdf(q, half_size * inner_size);
	float aa = max(fwidth(d_outer), 1e-5);

	float mask = smoothstep(aa, -aa, d_outer);
	float inside = smoothstep(aa, -aa, d_inner);

	vec3 normal_col = mix(dark_color.rgb, light_color.rgb, inside);   // black rim, white center
	vec3 inverted_col = mix(light_color.rgb, dark_color.rgb, inside); // white rim, black center

	// --- Top-to-bottom sweep (in screen space, not rotated) -----------------
	float reach = half_size * 1.41421356; // covers the diamond's full height
	float w = max(reach * edge_softness, 1e-4);
	float line_y = mix(-reach - w, reach + w, e); // UV y grows downward
	float above = 1.0 - smoothstep(line_y - w, line_y + w, p.y); // 1 above the line

	float amount = stage < 0.5 ? above : 1.0 - above;

	vec3 col = mix(normal_col, inverted_col, amount);
	COLOR = vec4(col, mask) * modulate_color;
}