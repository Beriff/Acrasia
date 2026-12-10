shader_type spatial;


uniform vec3 back_color : source_color;

void fragment() {
	ROUGHNESS = 1.;
	ALBEDO = back_color;
}

//void light() {
//	// Called for every pixel for every light affecting the material.
//	// Uncomment to replace the default light processing function with this one.
//}
