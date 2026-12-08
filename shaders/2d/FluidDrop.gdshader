shader_type canvas_item;
// ---------------------------------------------------------------------------
// Fluid drop spreading in a medium (Godot 4.x, canvas_item)
//
//  * Fluid colour  = the CanvasItem's own colour (ColorRect.color, Sprite
//                    modulate, texture * modulate, ...), alpha = fluid opacity.
//  * Background    = whatever is already on screen (screen buffer). Outside the
//                    drop nothing is drawn; inside, the background shows through
//                    tinted, thickness-dependent and slightly refracted.
//
// Drive it either with `progress` (0..1, from script / AnimationPlayer) or turn
// on `auto_play`. Works best on a roughly square item (use `aspect` otherwise).
// ---------------------------------------------------------------------------

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

group_uniforms animation;
uniform bool auto_play = true;
uniform bool loop = true;
uniform float duration : hint_range(0.2, 30.0) = 4.0;
uniform float loop_pause : hint_range(0.0, 5.0) = 1.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0; // used when auto_play is off
uniform float spread_ease : hint_range(1.0, 8.0) = 3.0; // fast splat, slow creep
uniform float start_time = 0.0;  // auto_play: TIME value when the spread begins (set from script)
uniform float idle_wobble : hint_range(0.0, 0.2) = 0.03; // breathing of the radius once spread
uniform float idle_speed : hint_range(0.0, 4.0) = 0.8;

group_uniforms shape;
uniform float aspect = 1.0;                // item width / height
uniform vec2 center = vec2(0.0, 0.0);      // drop centre, -1..1 in item space
uniform float start_radius : hint_range(0.0, 0.5) = 0.04;
uniform float max_radius : hint_range(0.1, 3) = 0.68;
uniform float seed = 3.7;
uniform float warp : hint_range(0.0, 1.0) = 0.25;        // overall blobby wobble
uniform float warp_scale : hint_range(0.2, 6.0) = 1.4;
uniform float fingering : hint_range(0.0, 1.0) = 0.3;    // viscous fingers at the rim
uniform float finger_scale : hint_range(0.5, 12.0) = 3.5;
uniform float finger_sharpness : hint_range(0.5, 4.0) = 1.6;
uniform float flow_speed : hint_range(0.0, 1.0) = 0.08;  // slow living motion

group_uniforms body;
uniform float edge_width : hint_range(0.02, 1.0) = 0.3;   // how far the thin edge reaches in
uniform float thin_amount : hint_range(0.05, 1.0) = 0.4;  // thickness left once fully spread
uniform float rim_strength : hint_range(0.0, 1.0) = 0.25; // surface-tension bead at the edge
uniform float density : hint_range(0.2, 10.0) = 3.0;      // absorption (opacity vs thickness)
uniform float min_opacity : hint_range(0.0, 1.0) = 0.12;
uniform float depth_darkening : hint_range(0.0, 2.0) = 0.6;
uniform float variation : hint_range(0.0, 1.0) = 0.35;    // dye density variation inside

group_uniforms lighting;
uniform float relief : hint_range(0.0, 10.0) = 3.0;
uniform float refraction : hint_range(0.0, 0.1) = 0.025;
uniform vec2 light_dir = vec2(-0.5, -0.6);
uniform float specular : hint_range(0.0, 2.0) = 0.8;
uniform float shininess : hint_range(4.0, 256.0) = 60.0;
uniform float fresnel : hint_range(0.0, 1.0) = 0.25;

// --- noise -----------------------------------------------------------------
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v / 0.9375;
}

// --- fluid field -----------------------------------------------------------
// Signed distance to the (organic) fluid boundary: negative inside.
float fluid_dist(vec2 p, float R, float s) {
	float t = TIME * flow_speed;

	// low-frequency domain warp -> blobby, non-circular outline
	vec2 w = vec2(
		fbm(p * warp_scale + seed + t),
		fbm(p * warp_scale + seed + 7.3 - t)) - 0.5;
	vec2 q = p + w * 2.0 * warp * R;

	// angular noise sampled on the unit circle (no seam) -> fingers
	float a = atan(q.y, q.x);
	vec2 dir = vec2(cos(a), sin(a));
	float n = fbm(dir * finger_scale + seed * 1.7 + t * 2.0);
	n = pow(clamp(n, 0.0, 1.0), finger_sharpness);
	float finger = (n - 0.35) * 2.0 * fingering * smoothstep(0.05, 0.6, s);

	return length(q) - R * (1.0 + finger);
}

// Fluid thickness (0 outside). Also returns the distance.
float fluid_height(vec2 p, float R, float s, out float dist) {
	dist = fluid_dist(p, R, s);
	float inside = max(-dist, 0.0);

	// spherical-cap profile: steep at the contact line, flat in the middle
	float x = clamp(inside / (R * edge_width + 1e-5), 0.0, 1.0);
	float cap = sqrt(max(1.0 - (1.0 - x) * (1.0 - x), 0.0));

	// volume is conserved -> thinner as it spreads
	float mass = mix(1.0, thin_amount, s);

	// bead of fluid right behind the contact line
	float rim = rim_strength * exp(-pow(inside / (R * 0.07 + 1e-5) - 1.0, 2.0))
			* smoothstep(0.0, R * 0.02 + 1e-5, inside);

	return cap * mass + rim * mass;
}

void fragment() {
	vec4 base = COLOR; // fluid colour comes from the canvas item

	// animation
	float t = clamp(progress, 0.0, 1.0);
	if (auto_play) {
		float local = max(TIME - start_time, 0.0);
		float cycle = duration + (loop ? loop_pause : 0.0);
		float tt = loop ? mod(local, cycle) : local;
		t = clamp(tt / duration, 0.0, 1.0);
	}
	float s = 1.0 - pow(1.0 - t, spread_ease);
	float R = mix(start_radius, max_radius, s);
	// idle breathing: fades in as the drop reaches full size, runs forever
	R *= 1.0 + idle_wobble * smoothstep(0.7, 1.0, t)
			* (sin(TIME * idle_speed) * 0.6 + sin(TIME * idle_speed * 1.7 + 1.3) * 0.4);

	vec2 p = (UV - 0.5) * 2.0;
	p.x *= aspect;
	p -= center * vec2(aspect, 1.0);

	// height + finite-difference normal
	float dist;
	float h = fluid_height(p, R, s, dist);
	float e = 0.012;
	float d2;
	float hx = fluid_height(p + vec2(e, 0.0), R, s, d2) - h;
	float hy = fluid_height(p + vec2(0.0, e), R, s, d2) - h;
	vec3 n = normalize(vec3(-hx / e * relief * 0.1, -hy / e * relief * 0.1, 1.0));

	// anti-aliased coverage mask
	float aa = max(fwidth(dist), 1e-4);
	float cov = clamp(0.5 - dist / aa, 0.0, 1.0);

	// dye variation + absorption (Beer-Lambert-ish)
	float dye = 1.0 + (fbm(p * 3.0 + seed + TIME * flow_speed) - 0.5) * 2.0 * variation;
	float thick = clamp(h, 0.0, 1.5);
	float opacity = 1.0 - exp(-density * thick * dye);
	opacity = mix(min_opacity, 1.0, opacity) * base.a;

	// refracted background from the screen buffer
	vec2 offset = n.xy * refraction * clamp(thick, 0.0, 1.0);
	vec3 bg = texture(screen_texture, SCREEN_UV + offset).rgb;

	// thicker fluid -> deeper, more saturated colour
	vec3 fluid = pow(max(base.rgb, vec3(0.001)), vec3(1.0 + thick * depth_darkening * 0.5));
	vec3 col = mix(bg, fluid, opacity);

	// highlights
	vec3 L = normalize(vec3(light_dir, 0.8));
	vec3 Hv = normalize(L + vec3(0.0, 0.0, 1.0));
	float spec = pow(max(dot(n, Hv), 0.0), shininess) * specular;
	float fres = pow(1.0 - n.z, 2.0) * fresnel;
	col += vec3(spec + fres * 0.5) * clamp(thick * 2.0, 0.0, 1.0);

	// outside the drop: alpha 0 -> the existing screen shows through untouched
	COLOR = vec4(col, cov);
}