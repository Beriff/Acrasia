shader_type spatial;

uniform float grid_size : hint_range(1.0, 100.0) = 10.0;
uniform float square_size : hint_range(0.0, 1.0) = 0.5;
uniform float edge_softness : hint_range(0.0, 0.1) = 0.01;
uniform vec4 square_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 bg_color : source_color = vec4(0.1, 0.1, 0.1, 1.0);

void fragment() {
	// 1. Scale UVs to repeat the coordinate space
	vec2 grid_uv = UV * grid_size;
	
	// 2. Wrap into cells [0.0, 1.0] and shift origin to center [-0.5, 0.5]
	vec2 cell_uv = fract(grid_uv) - 0.5;
	
	// 3. Measure square (Chebyshev) distance from cell center
	vec2 dist = abs(cell_uv);
	float max_dist = max(dist.x, dist.y);
	
	// 4. Create anti-aliased mask (half-size since cell spans -0.5 to 0.5)
	float half_size = square_size * 0.5;
	float mask = 1.0 - smoothstep(half_size - edge_softness, half_size + edge_softness, max_dist);
	
	vec4 final = mix(bg_color, square_color, mask);
	ALBEDO = final.rgb;
	ALPHA = final.a;
}
