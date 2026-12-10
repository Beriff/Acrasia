shader_type canvas_item;

uniform vec4 vignette_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float radius : hint_range(0.0, 1.5) = 0.75;
uniform float softness : hint_range(0.01, 1.0) = 0.45;
uniform bool keep_aspect = true;

void fragment() {
	vec2 centered_uv = UV - vec2(0.5);
	
	if (keep_aspect) {
		vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
		float aspect = res.x / res.y;
		if (aspect > 1.0) {
			centered_uv.x *= aspect;
		} else {
			centered_uv.y /= aspect;
		}
	}
	
	float dist = length(centered_uv) * 2.0;
	float mask = smoothstep(radius - softness, radius, dist);
	
	COLOR = vec4(vignette_color.rgb, mask * vignette_color.a);
}
