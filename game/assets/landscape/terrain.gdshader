shader_type canvas_item;
render_mode unshaded;

uniform sampler2D ground_atlas : source_color, filter_linear_mipmap;
uniform int level = 1;
uniform vec2 route[6];
uniform vec2 stream[7];
uniform vec4 pond;
uniform int water_type = 0;

varying vec2 pixel;

void vertex() {
	pixel = VERTEX;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + 1.0), f.x), f.y);
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 v = b - a;
	return length(p - a - v * clamp(dot(p - a, v) / max(dot(v, v), 0.001), 0.0, 1.0));
}

// x is distance to the centerline, yz are surface coordinates along and across the route.
vec3 road_at(vec2 p) {
	vec3 near = vec3(1500.0, 0, 0);
	float start = 0.0;
	for (int i = 0; i < 5; i++) {
		vec2 v = route[i + 1] - route[i];
		float width = length(v);
		vec2 u = v / max(width, 0.001);
		vec2 rel = p - route[i];
		float t = dot(rel, u);
		float d = length(rel - u * clamp(t, 0.0, width));
		if (d < near.x) {
			near = vec3(d, start + t, dot(rel, vec2(-u.y, u.x)));
		}
		start += width;
	}
	return near;
}

float water_edge(vec2 p) {
	if (water_type == 1 || water_type == 2) {
		float distance_to_bank = 1500.0;
		for (int i = 0; i < 6; i++) {
			distance_to_bank = min(distance_to_bank, segment(p, stream[i], stream[i+1]));
		}
		return distance_to_bank - (water_type == 1 ? 25.0 : 38.0);
	}
	vec2 r = (p - pond.xy) / pond.zw;
	return (length(r) - 1.0) * pond.w;
}

vec3 turf(vec2 p) {
	float k = float(level - 1);
	vec2 tile = vec2(mod(k, 3.0), floor(k / 3.0));
	vec2 ratio = p / vec2(968.0, 536.0);
	vec2 other = vec2(1.0 - ratio.y, ratio.x);
	vec3 grass = texture(ground_atlas, (tile + 0.018 + ratio * 0.964) / vec2(3, 2)).rgb;
	vec3 fine = texture(ground_atlas, (tile + 0.018 + other * 0.964) / vec2(3, 2)).rgb;
	float broad = noise(p / 170.0 + k * 2.0);
	float clouds = noise(p / 69.0 + vec2(8.0, k * 5.0));
	grass = mix(grass, fine, 0.27 + 0.37 * clouds);
	vec2 off = (p - vec2(440, 240)) / vec2(585, 365);
	float vignette = smoothstep(0.3, 1.2, length(off));
	float luminance = dot(grass, vec3(0.2126, 0.7152, 0.0722));
	grass = mix(grass, vec3(luminance), level == 6 ? 0.07 : 0.19);
	grass *= 0.88 + 0.17 * broad + 0.13 * clouds - 0.19 * vignette;
	if (level == 1) {
		vec2 sunlight = (p - vec2(350, 181)) / vec2(390, 235);
		grass += vec3(0.12, 0.078, 0.017) * exp(-dot(sunlight, sunlight)) * clouds;
		grass = mix(grass, vec3(0.37, 0.47, 0.20) + broad * 0.11, 0.23);
	} else if (level == 2) {
		grass *= vec3(0.91, 1.01, 1.14);
	} else if (level == 4) {
		vec2 pools = (p - vec2(583, 174)) / vec2(410, 290);
		grass += vec3(0.075, 0.066, 0.012) * exp(-dot(pools, pools));
	} else if (level == 5) {
		float mist = exp(-pow((p.y - 92.0 - 0.17 * p.x) / 110.0, 2.0)) * (0.34 + 0.26 * clouds);
		grass = mix(grass, vec3(0.62, 0.75, 0.67), mist * 0.44);
	} else if (level == 6) {
		float moon = exp(-dot((p - vec2(335, 204)) / 300.0, (p - vec2(335, 204)) / 300.0));
		grass += vec3(0.073, 0.105, 0.16) * moon;
	}
	return grass;
}

vec3 water(vec2 p, vec3 background) {
	float ed = water_edge(p);
	ed += 2.6 * (noise(p / 15.0) - 0.5);
	if (ed > 17.0) {
		return background;
	}
	float grit = 0.84 + noise(p * 0.33) * 0.20 + hash(floor(p)) * 0.07;
	vec3 bank = level == 6 ? vec3(0.29, 0.36, 0.40) : vec3(0.52, 0.49, 0.32);
	float wet = 1.0 - smoothstep(0.0, 15.0, ed);
	vec3 shade = mix(background, bank * grit, wet * 0.86);
	float deep = smoothstep(-1.0, 36.0, -ed);
	vec3 shallows = vec3(0.32, 0.62, 0.55);
	vec3 depths = vec3(0.037, 0.32, 0.36);
	if (level == 6) {
		shallows = vec3(0.29, 0.50, 0.63);
		depths = vec3(0.025, 0.18, 0.37);
	}
	float bend = noise(p / vec2(29.0, 11.0));
	float long_wave = sin(p.y * 0.30 + p.x * 0.026 + bend * 3.1);
	float lights = smoothstep(0.61, 0.88, noise(p / vec2(44.0, 9.0))) *
		smoothstep(0.67, 0.97, long_wave);
	float foam = smoothstep(1.0, 4.0, -ed) * (1.0 - smoothstep(6.0, 10.5, -ed));
	foam *= smoothstep(0.42, 0.81, noise(p / vec2(12.0, 8.0)));
	vec3 wet_surface = mix(shallows, depths, deep) * (0.87 + 0.21 * bend);
	wet_surface += vec3(0.30, 0.47, 0.43) * (foam * 0.39 + lights * 0.40);
	return mix(shade, wet_surface, 1.0 - smoothstep(-1.3, 1.4, ed));
}

vec3 pathway(vec2 p, vec3 background) {
	vec3 track = road_at(p);
	float d = track.x;
	float grain = noise(p * 0.43) - 0.5;
	float edge = d + (noise(p * 0.12) - 0.5) * 3.5;
	vec3 ground = background * (0.58 + smoothstep(27.0, 43.0, edge) * 0.42);
	if (edge > 33.0) {
		return ground;
	}

	vec3 inner = vec3(0.70, 0.56, 0.38);
	vec3 curb = vec3(0.42, 0.38, 0.24);
	if (level == 2 || level == 4) {
		inner = vec3(0.60, 0.54, 0.39);
		curb = vec3(0.33, 0.38, 0.30);
	} else if (level == 3) {
		inner = vec3(0.61, 0.58, 0.48);
		curb = vec3(0.36, 0.36, 0.30);
	} else if (level == 5) {
		inner = vec3(0.57, 0.61, 0.54);
		curb = vec3(0.32, 0.39, 0.36);
	} else if (level == 6) {
		inner = vec3(0.43, 0.48, 0.54);
		curb = vec3(0.24, 0.31, 0.40);
	}

	float variation = noise(p / 19.0) * 0.15 + grain * 0.105 + (hash(floor(p / 1.35)) - 0.5) * 0.035;
	vec3 center = inner * (0.96 + 0.12 * (1.0 - smoothstep(7.0, 22.0, d)) + variation);
	if (level >= 3) {
		vec2 tile = vec2(floor(track.y / 29.0), floor((track.z + 22.0) / 22.0));
		vec2 seam = abs(fract(vec2((track.y + mod(tile.y, 2.0) * 12.0) / 29.0,
			(track.z + 22.0) / 22.0) + grain * 0.043) - 0.5);
		float recess = smoothstep(0.438, 0.489, max(seam.x, seam.y));
		center *= 0.91 + hash(tile) * 0.18 - 0.14 * recess;
	}
	float border = smoothstep(21.6, 23.9, edge);
	float joint = fract((track.y + step(0.0, track.z) * 8.0) / 19.0);
	float blocks = 0.85 + 0.25 * hash(vec2(floor(track.y / 19.0), sign(track.z)));
	blocks += 0.15 * (1.0 - smoothstep(25.3, 28.5, edge)) - 0.27 * (1.0 - smoothstep(0.045, 0.11, joint));
	vec3 dirt = mix(center, curb * (blocks + variation), border);
	return mix(ground, dirt, 1.0 - smoothstep(29.0, 32.0, edge));
}

void fragment() {
	vec2 p = pixel;
	vec3 result = turf(p);
	if (water_type != 0) {
		result = water(p, result);
	}
	result = pathway(p, result);
	float frame = min(min(p.x, 968.0 - p.x), min(p.y, 536.0 - p.y));
	result *= 0.56 + smoothstep(0.0, 17.0, frame) * 0.44;
	COLOR = vec4(result, 1.0);
}
