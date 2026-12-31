shader_type canvas_item;
// The First Walk's chalk ghosts: whoever is drawn, in two inks (navy to chalk)
// through a halftone, so the pavement shows between the dots and nothing
// overlapping makes a seam. The dots shrink to nothing as `show` goes to 0.
uniform float show : hint_range(0.0, 1.0) = 1.0;
uniform float cell = 4.0;

void fragment() {
	float lum = dot(COLOR.rgb, vec3(0.30, 0.59, 0.11));
	vec3 ink = mix(vec3(0.20, 0.26, 0.48), vec3(1.0, 0.97, 0.88), smoothstep(0.04, 0.62, lum));
	vec2 p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * FRAGCOORD.xy / cell;
	float d = length(fract(p) - 0.5);
	COLOR = vec4(ink, step(0.45, COLOR.a) * step(d, 0.62 * show));
}
