shader_type canvas_item;

// Snow lying on what faces up: the roofs, the lawns, the roads and the path
// (world/snow_cover.gd puts it on the still layers). It lies in drifts, thin
// here and deep there, so the ground still shows what it is. Open water keeps
// none, a dark road is trodden to slush, and a shadow stays a shadow.

uniform sampler2D drifts : repeat_enable, filter_linear;
uniform float depth = 0.8;       // how much of it there is
const vec3 SNOW = vec3(0.90, 0.93, 0.98);

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = COLOR;
	float lum = dot(c.rgb, vec3(0.30, 0.59, 0.11));
	float drift = texture(drifts, at / 1100.0).r * 0.7 + texture(drifts, at / 260.0).r * 0.3;
	// bluer than it is red by a good share: the sea, a river, a pool, a pond
	float water = smoothstep(0.22, 0.34, (c.b - c.r) / max(c.b, 0.05));
	float solid = step(0.93, c.a);
	float lies = mix(smoothstep(0.18, 0.55, lum), mix(0.55, 1.0, smoothstep(0.12, 0.40, lum)), solid);
	// asphalt: dark and hardly any colour, driven over
	float grey = 1.0 - smoothstep(0.05, 0.12, max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)));
	float road = grey * (1.0 - smoothstep(0.28, 0.40, lum));
	float k = depth * lies * (1.0 - water) * (1.0 - 0.6 * road) * mix(0.72, 1.12, smoothstep(0.30, 0.70, drift));
	COLOR = vec4(mix(c.rgb, SNOW, clamp(k, 0.0, 0.94)), c.a);
}
