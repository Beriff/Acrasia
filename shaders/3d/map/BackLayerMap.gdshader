shader_type spatial;

uniform sampler2D map : filter_nearest;

uniform vec3 neutral_color : source_color;
uniform vec3 highlight_color : source_color;
uniform float stripe_width;

void vertex() {
	// Called for every vertex the material is visible on.
}

void fragment() {
	vec3 highlight_stripe = mix(highlight_color, vec3(1.,1.,1.), .2);
	vec3 neutral_stripe = mix(neutral_color, vec3(1.,1.,1.), .2);
	float cycle = fract( (UV.x + UV.y) / (stripe_width * 2.) );
	float pattern = step(0.5, cycle);
	
	vec3 map_color = texture(map, UV).xyz;
	if(map_color == vec3(0,0,0)) {
		ALPHA = 0.;
	}
	else if (map_color == vec3(1,1,1)) {
		ALBEDO = mix(neutral_color, neutral_stripe, pattern);
	}
	else if (map_color == vec3(1,0,0)) {
		vec3 border = mix(neutral_color, vec3(1,1,1), .3);
		ALBEDO = border;
	}
	else if (map_color == vec3(1,0,1)) {
		ALBEDO = highlight_stripe;
	}
	else if (map_color == vec3(0,0,1)) {
		ALBEDO = mix(highlight_color, highlight_stripe, pattern);
	}
	
	//ALBEDO = texture(map, UV).xyz;
}

//void light() {
//	// Called for every pixel for every light affecting the material.
//	// Uncomment to replace the default light processing function with this one.
//}
