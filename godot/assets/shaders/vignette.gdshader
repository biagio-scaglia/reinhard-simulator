shader_type canvas_item;
// Soft cinematic vignette that darkens the screen corners.

uniform float strength : hint_range(0.0, 1.0) = 0.55;
uniform float inner_radius : hint_range(0.0, 1.0) = 0.42;
uniform float outer_radius : hint_range(0.0, 1.5) = 0.95;
uniform vec4 edge_color : source_color = vec4(0.02, 0.015, 0.05, 1.0);

void fragment() {
	vec2 uv = UV - 0.5;
	uv.x *= 1.6; // compensate 16:9 so the falloff stays round
	float v = smoothstep(inner_radius, outer_radius, length(uv));
	COLOR = vec4(edge_color.rgb, v * strength);
}
