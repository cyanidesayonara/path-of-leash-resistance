shader_type canvas_item;

// Post-process for the world layer. Two jobs:
//
// 1. GRADE - split-toning (cool shadows, warm light), contrast, saturation,
//    a soft vignette and a black-lift so night never turns to unreadable
//    murk.
// 2. SURFACE - texture on the ground, by what the ground is. Flat colour
//    fills are what make procedural art read as cheap, but one noise laid
//    over everything (it was a 2 px speckle and soft blotches on every pixel)
//    reads as crayon on paper: water, timber and lawn all had the same tooth.
//    So the colour under each pixel picks a material - water, grass, sand,
//    timber and dirt, stone and paving - and each gets its own: a slow
//    shimmer, blades and clumps, fine grains and ripples, a grain along the
//    timber, aggregate and stains. It only goes on broad flat fills (a pixel
//    that differs from its neighbours is an edge, a person or a prop), so
//    everything drawn ON the ground stays crisp. Keyed to WORLD position, so
//    it sits on the ground rather than sliding over it.
//
// All of it is GPU work, so it costs the CPU-bound web build nothing.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
// the screen's top-left in world units, and the view's size in world units
// (the viewport over the camera zoom), so world position is exact at any
// zoom and window shape
uniform vec2 cam_off = vec2(0.0, 0.0);
// the camera's turn (La Diagonal): screen offsets turned back into the world
uniform float cam_rot = 0.0;
uniform vec2 view_px = vec2(1000.0, 562.5);
uniform vec3 cool_shadows = vec3(0.90, 0.95, 1.09);
uniform vec3 warm_light = vec3(1.07, 1.01, 0.93);
uniform float saturation = 1.12;
uniform float contrast = 1.05;
uniform float vignette = 0.26;
// how fast the vignette closes in from the edge. The ordinary grade wants a
// wide, barely-there darkening; a mood wants to genuinely SHORTEN what you can
// see, and that is a tighter falloff rather than simply a darker one - turning
// vignette up alone just dims the whole picture evenly and reads as a fade.
uniform float vignette_tight = 1.6;
// a flat colour cast over everything, for moods that recolour the world
// wholesale rather than nudging its split-tone (seeing red).
uniform vec3 tint = vec3(1.0, 1.0, 1.0);
// scales the whole picture's brightness. Fright makes the street DARK, and
// darkness has to come off the light itself, not out of the black lift.
uniform float exposure = 1.0;
uniform float lift = 0.055;
// rain on the ground, 0 to 1: soaked mid-tones go darker and richer, and
// world-locked patches of sheen catch the sky like standing water
uniform float wet = 0.0;
// how much surface texture, 0 to 1
uniform float surface = 1.0;
// the world's animation clock in seconds (AnimClock, pinned in shot mode)
uniform float world_t = 0.0;
// a low sun (dawn, dusk): the screen's sun side brightened by sun_col per
// channel, the far side darkened by sun_shade, sun_dir pointing from the
// middle toward the sun. Zero is no sun: the day's grade exactly.
uniform vec3 sun_col = vec3(0.0);
uniform vec3 sun_shade = vec3(0.0);
uniform vec2 sun_dir = vec2(1.0, 0.0);
// morning mist lying on the ground, 0 to 1: soft pale banks, world-locked;
// above 1 it is a fog, an even veil over everything as well
// and drifting slowly, thinnest in the middle of the screen
uniform float mist = 0.0;
// a coloured veil in the air (the calima's dust): the shadows lifted toward
// it per channel, the highlights barely touched. Zero is clear air.
uniform vec3 haze = vec3(0.0);

// edge smoothing (FXAA, the short form): 1 on, 0 off. The renderer has no
// MSAA for 2D, so every slanted edge (a bending kerb, a roof turned along the
// street, a rope) stepped in whole pixels. Flat areas leave after four
// fetches; only edges pay for the blend along them.
uniform float aa = 1.0;
// warm halation/bloom on bright lamps, windows and sunlit highlights (night/dusk/dawn)
uniform float bloom = 0.0;
// brief sheet-lightning sky lift during storms (0..1, gated by Game.flashes)
uniform float flash = 0.0;

// arithmetic hash (no sin): software GL, which CI soaks under and some
// players' browsers fall back to, pays dearly for transcendentals per pixel
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// value noise, so the blotches have soft edges instead of hard cells
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// two octaves, centred on zero
float fbm(vec2 p) {
	return (vnoise(p) * 0.65 + vnoise(p * 2.3 + 17.0) * 0.35) - 0.5;
}

vec3 fxaa(vec2 uv, vec2 px) {
	vec3 rgb_m = texture(screen_tex, uv).rgb;
	const vec3 L = vec3(0.299, 0.587, 0.114);
	float l_nw = dot(texture(screen_tex, uv + vec2(-0.5, -0.5) * px).rgb, L);
	float l_ne = dot(texture(screen_tex, uv + vec2(0.5, -0.5) * px).rgb, L);
	float l_sw = dot(texture(screen_tex, uv + vec2(-0.5, 0.5) * px).rgb, L);
	float l_se = dot(texture(screen_tex, uv + vec2(0.5, 0.5) * px).rgb, L);
	float l_m = dot(rgb_m, L);
	float l_min = min(l_m, min(min(l_nw, l_ne), min(l_sw, l_se)));
	float l_max = max(l_m, max(max(l_nw, l_ne), max(l_sw, l_se)));
	if (l_max - l_min < max(0.05, l_max * 0.125)) {
		return rgb_m;
	}
	vec2 dir = vec2(-((l_nw + l_ne) - (l_sw + l_se)), (l_nw + l_sw) - (l_ne + l_se));
	float reduce = max((l_nw + l_ne + l_sw + l_se) * 0.25 * 0.125, 1.0 / 128.0);
	float rcp_min = 1.0 / (min(abs(dir.x), abs(dir.y)) + reduce);
	dir = clamp(dir * rcp_min, vec2(-4.0), vec2(4.0)) * px;
	vec3 rgb_a = 0.5 * (texture(screen_tex, uv + dir * (1.0 / 3.0 - 0.5)).rgb
		+ texture(screen_tex, uv + dir * (2.0 / 3.0 - 0.5)).rgb);
	vec3 rgb_b = rgb_a * 0.5 + 0.25 * (texture(screen_tex, uv - dir * 0.5).rgb
		+ texture(screen_tex, uv + dir * 0.5).rgb);
	float l_b = dot(rgb_b, L);
	return (l_b < l_min || l_b > l_max) ? rgb_a : rgb_b;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = aa > 0.5 ? fxaa(uv, SCREEN_PIXEL_SIZE) : texture(screen_tex, uv).rgb;

	// world position of this pixel, for texture that stays put on the ground
	vec2 wp = uv * view_px + cam_off;
	if (cam_rot != 0.0) {
		vec2 sp = uv * view_px - view_px * 0.5;
		wp = cam_off + view_px * 0.5 + vec2(sp.x * cos(cam_rot) - sp.y * sin(cam_rot), sp.x * sin(cam_rot) + sp.y * cos(cam_rot));
	}

	float lum = dot(col, vec3(0.299, 0.587, 0.114));

	// --- surface texture ---
	// Everything here is skipped on pixels it would not change, and only the
	// material a pixel is gets its noise: at 1080p on software GL the full
	// set on every pixel cost several times the frame.
	// how much texture this pixel takes: off the darkest and brightest ends,
	// so it reads as surface, not as noise over silhouettes...
	float tex_mask = smoothstep(0.04, 0.26, lum) * (1.0 - smoothstep(0.80, 0.98, lum)) * surface;
	if (tex_mask > 0.01) {
		// ...and only on flat fills: a pixel unlike its neighbours two pixels
		// right and down is an edge, a person or a prop
		vec2 px = SCREEN_PIXEL_SIZE * 2.0;
		vec3 n1 = texture(screen_tex, uv + vec2(px.x, 0.0)).rgb;
		vec3 n3 = texture(screen_tex, uv + vec2(0.0, px.y)).rgb;
		vec3 dmax = max(abs(n1 - col), abs(n3 - col));
		tex_mask *= 1.0 - smoothstep(0.025, 0.09, max(max(dmax.r, dmax.g), dmax.b));
	}
	if (tex_mask > 0.01) {
		// what the ground is, from its colour; the weights overlap softly
		float hi_c = max(max(col.r, col.g), col.b);
		float lo_c = min(min(col.r, col.g), col.b);
		float sat = (hi_c - lo_c) / max(hi_c, 0.001);
		float w_water = smoothstep(0.06, 0.16, col.b - col.r) * smoothstep(-0.10, 0.02, col.g - col.r);
		// olive and yellow-green lawns count: green need only edge out red
		float w_grass = smoothstep(-0.02, 0.04, col.g - col.r) * smoothstep(0.04, 0.10, col.g - col.b) * (1.0 - w_water);
		float warm = smoothstep(0.10, 0.22, col.r - col.b) * (1.0 - w_grass) * (1.0 - w_water);
		float w_sand = warm * smoothstep(0.50, 0.66, lum);
		float w_wood = warm * (1.0 - smoothstep(0.42, 0.58, lum));
		float w_stone = (1.0 - smoothstep(0.08, 0.20, sat)) * (1.0 - w_water) * (1.0 - warm);
		float w_other = clamp(1.0 - w_water - w_grass - w_sand - w_wood - w_stone, 0.0, 1.0);

		vec3 t = vec3(0.0);
		// stone and paving: aggregate - sparse dark and light chips, not an
		// even speckle - directional micro-bevel relief, and broad stains of wear
		if (w_stone > 0.01) {
			float chip = hash(floor(wp * 0.9));
			float agg = (chip > 0.94 ? -0.06 : 0.0) + (chip < 0.035 ? 0.045 : 0.0);
			float bevel = (vnoise(wp / 4.5 + vec2(0.4, 0.6)) - vnoise(wp / 4.5 - vec2(0.4, 0.6))) * 0.025;
			t += w_stone * vec3(agg + bevel + fbm(wp / 95.0) * 0.075 + (vnoise(wp / 26.0) - 0.5) * 0.03
				+ (vnoise(wp / 7.0) - 0.5) * 0.022);
		}
		// grass: short blades (noise stretched one way, breathing gently), and clumps
		// that lean yellow or blue-green
		if (w_grass > 0.01) {
			vec2 gwp = wp + vec2(world_t * 0.14, 0.0);
			float blade = (vnoise(gwp * vec2(1.1, 0.5)) - 0.5) * 0.7 + (hash(floor(wp * vec2(1.0, 0.5))) - 0.5) * 0.3;
			float clump = vnoise(wp / 42.0) - 0.5;
			float patch = vnoise(wp / 150.0) - 0.5;
			t += w_grass * (vec3(blade * 0.05) + clump * vec3(0.06, 0.07, -0.015) + patch * vec3(0.05, 0.035, -0.02));
		}
		// sand and gravel: fine grains, a sparse scatter of darker and paler
		// pebbles, and a slow drift in tone. (Wind ripples were tried: they
		// put dunes on every gravel path and sidewalk of the same colour.)
		if (w_sand > 0.01) {
			float grain = hash(floor(wp * 1.3)) - 0.5;
			float pebble = hash(floor(wp * 0.45) + 31.0);
			float peb = (pebble > 0.95 ? -0.05 : 0.0) + (pebble < 0.03 ? 0.04 : 0.0);
			t += w_sand * vec3(grain * 0.04 + peb + (vnoise(wp / 60.0) - 0.5) * 0.035);
		}
		// timber and dirt: a grain run one way, and darker knots of wear
		if (w_wood > 0.01) {
			float streak = vnoise(wp * vec2(0.07, 0.75)) - 0.5;
			t += w_wood * vec3(streak * 0.05 + (vnoise(wp / 30.0) - 0.5) * 0.03);
		}
		// water: no tooth at all, a layered caustic web and slow shimmer of light on it
		if (w_water > 0.01) {
			float sh = vnoise(wp / 11.0 + vec2(world_t * 0.35, world_t * 0.12)) * vnoise(wp / 15.0 - vec2(world_t * 0.22, -world_t * 0.15));
			float sh3 = vnoise(wp / 6.5 + vec2(-world_t * 0.28, world_t * 0.42));
			float caustic = smoothstep(0.32, 0.58, sh) * 0.075 + smoothstep(0.46, 0.72, sh * sh3) * 0.065;
			t += w_water * vec3(0.76, 0.90, 1.0) * caustic;
		}
		// anything else: a soft tonal drift
		if (w_other > 0.01) {
			t += w_other * vec3((vnoise(wp / 50.0) - 0.5) * 0.035);
		}
		col += t * tex_mask;
	}

	if (wet > 0.0) {
		float mid = smoothstep(0.08, 0.35, lum) * (1.0 - smoothstep(0.65, 0.92, lum));
		col *= 1.0 - 0.12 * wet * mid;
		// standing water: long soft patches, stretched along the walk, with drifting rain ripples
		float pool = smoothstep(0.60, 0.78, vnoise(wp * vec2(1.0 / 70.0, 1.0 / 150.0)));
		float r1 = vnoise(wp / 9.0 + vec2(world_t * 0.45, -world_t * 0.30));
		float r2 = vnoise(wp / 5.5 - vec2(world_t * 0.35, world_t * 0.55));
		float rip = 0.65 + 0.35 * (r1 * 0.6 + r2 * 0.4);
		col += vec3(0.58, 0.66, 0.76) * pool * rip * mid * wet * (0.13 + flash * 0.18);
	}

	// warm halation/bloom around bright lamps, lit windows and highlights (night/dusk/dawn)
	if (bloom > 0.01) {
		vec2 bpx = SCREEN_PIXEL_SIZE * 3.5;
		vec3 t0 = max(texture(screen_tex, uv + vec2(-bpx.x, -bpx.y)).rgb - vec3(0.70), vec3(0.0));
		vec3 t1 = max(texture(screen_tex, uv + vec2(bpx.x, -bpx.y)).rgb - vec3(0.70), vec3(0.0));
		vec3 t2 = max(texture(screen_tex, uv + vec2(-bpx.x, bpx.y)).rgb - vec3(0.70), vec3(0.0));
		vec3 t3 = max(texture(screen_tex, uv + vec2(bpx.x, bpx.y)).rgb - vec3(0.70), vec3(0.0));
		vec3 halo = (t0 + t1 + t2 + t3) * 0.25;
		col += halo * bloom * 0.42 * vec3(1.05, 0.98, 0.88);
	}

	// --- grade ---
	col *= mix(cool_shadows, warm_light, smoothstep(0.15, 0.85, lum));
	col = (col - 0.5) * contrast + 0.5;
	col = mix(vec3(lum), col, saturation);

	// lift the blacks so shadowed ground keeps its shape at night
	col += lift * (1.0 - col);
	col += haze * (1.0 - col);

	// the low sun: light from one side of the screen, shade on the other,
	// eased so the middle, where the dog is, sits between the two, with
	// drifting golden-hour light shafts across the sun's side
	if (sun_col != vec3(0.0) || sun_shade != vec3(0.0)) {
		float side = clamp(dot(uv - 0.5, sun_dir) * 1.25 + 0.5, 0.0, 1.0);
		side = side * side * (3.0 - 2.0 * side);
		float across = dot(wp / 180.0, vec2(-sun_dir.y, sun_dir.x));
		float shaft = smoothstep(0.35, 0.80, vnoise(vec2(across, world_t * 0.018)) * 0.65 + vnoise(vec2(across * 2.1 + 9.0, -world_t * 0.012)) * 0.35);
		col *= mix(vec3(1.0) - sun_shade, vec3(1.0) + sun_col * (0.85 + 0.35 * shaft) * (0.4 + 0.6 * lum), side);
	}

	// mist: two slow noises, world-locked, a pale cool veil that thins near
	// the middle of the screen so the play never fogs over
	if (mist > 0.0) {
		float m1 = vnoise(wp / 300.0 + vec2(world_t * 0.020, world_t * 0.006));
		float m2 = vnoise(wp / 120.0 - vec2(world_t * 0.035, 0.0));
		float bank = smoothstep(0.38, 0.82, m1 * 0.65 + m2 * 0.35);
		vec2 dm = uv - 0.5;
		float edge = 0.45 + 0.55 * smoothstep(0.02, 0.22, dot(dm, dm));
		col = mix(col, vec3(0.86, 0.85, 0.93), bank * edge * min(mist, 1.0) * 0.45);
		// past 1, a fog: an even grey veil over everything as well as the
		// banks, still thinnest where the play is
		float veil = max(mist - 1.0, 0.0);
		col = mix(col, vec3(0.84, 0.85, 0.88), veil * edge * 0.42);
	}

	// the mood's colour cast and its exposure, before the vignette so that
	// closing the world in still darkens the tinted picture rather than
	// fighting it
	col *= tint * exposure;

	// brief storm sheet-lightning lift across the sky
	if (flash > 0.001) {
		col += vec3(0.78, 0.86, 1.0) * flash * 0.22 * (1.0 - col * 0.5);
	}

	// vignette. Squared distance from the middle, so it stays soft at the
	// centre however far it is wound up: the frame the player is actually
	// playing in never goes dark, only everything further out.
	vec2 d = uv - 0.5;
	col *= max(0.0, 1.0 - vignette * dot(d, d) * vignette_tight);

	// dither: half an 8-bit step of screen-fixed noise, so a slow gradient
	// (a lamp's pool, the vignette, a dusk sky) comes out smooth instead of
	// in visible steps of one level each
	col += (hash(FRAGCOORD.xy) - 0.5) / 255.0;

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
