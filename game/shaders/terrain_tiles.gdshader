shader_type spatial;

uniform sampler2DArray layers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tile_map : filter_nearest;
uniform vec2 tiles = vec2(150.0, 150.0);
uniform float tile_meters = 1.7;
uniform float texture_meters = 6.8;
uniform float edge_noise = 0.45;
uniform sampler2D cliff_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float cliff_mix = 0.0;
uniform float cliff_meters = 6.0;
uniform float camera_bias = 0.0;

varying vec3 world_position;
varying vec3 world_normal;
uniform sampler2D fog_map : filter_linear;
uniform vec4 fog_rect = vec4(-128.0, -128.0, 256.0, 256.0);
uniform float fog_enabled = 0.0;
uniform float fog_explored = 0.45;

float fog_shade(vec3 wp) {
	vec2 uv = (wp.xz - fog_rect.xy) / fog_rect.zw;
	vec2 seen = texture(fog_map, uv).rg;
	return mix(1.0, mix(seen.g * fog_explored, 1.0, seen.r), fog_enabled);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 view = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float reach = length(view);
	view *= max(reach - camera_bias * (1.0 + reach * 0.02), reach * 0.5) / max(reach, 0.001);
	POSITION = PROJECTION_MATRIX * vec4(view, 1.0);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), u.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), u.x), u.y);
}

float layer_at(vec2 tile) {
	ivec2 cell = ivec2(clamp(tile, vec2(0.0), tiles - 1.0));
	return floor(texelFetch(tile_map, cell, 0).r * 255.0 + 0.5);
}

vec3 sample_layer(float layer, vec3 position, vec3 weights) {
	vec3 top = texture(layers, vec3(position.xz / texture_meters, layer)).rgb;
	if (weights.y > 0.85) {
		return top;
	}
	vec3 side_x = texture(layers, vec3(position.zy / texture_meters, layer)).rgb;
	vec3 side_z = texture(layers, vec3(position.xy / texture_meters, layer)).rgb;
	return side_x * weights.x + side_z * weights.z + top * weights.y;
}

void fragment() {
	vec2 grid = vec2(world_position.x / tile_meters + tiles.x * 0.5, tiles.y * 0.5 - world_position.z / tile_meters) - 0.5;
	vec2 jitter = vec2(value_noise(world_position.xz * 0.9), value_noise(world_position.zx * 0.9 + 17.0)) - 0.5;
	vec2 base = floor(grid);
	vec2 f = clamp(fract(grid) + jitter * edge_noise, 0.0, 1.0);
	f = smoothstep(0.2, 0.8, f);
	vec3 weights = abs(world_normal);
	weights = pow(weights, vec3(4.0));
	weights /= max(weights.x + weights.y + weights.z, 0.001);
	float a = layer_at(base);
	float b = layer_at(base + vec2(1.0, 0.0));
	float c = layer_at(base + vec2(0.0, 1.0));
	float d = layer_at(base + vec2(1.0, 1.0));
	vec3 ca = sample_layer(a, world_position, weights);
	vec3 cb = b == a ? ca : sample_layer(b, world_position, weights);
	vec3 cc = c == a ? ca : sample_layer(c, world_position, weights);
	vec3 cd = d == a ? ca : (d == b ? cb : sample_layer(d, world_position, weights));
	vec3 color = mix(mix(ca, cb, f.x), mix(cc, cd, f.x), f.y);
	if (cliff_mix > 0.0) {
		float steep = (1.0 - smoothstep(0.55, 0.8, world_normal.y)) * cliff_mix;
		vec3 rock = texture(cliff_tex, world_position.zy / cliff_meters).rgb * weights.x
			+ texture(cliff_tex, world_position.xy / cliff_meters).rgb * weights.z
			+ texture(cliff_tex, world_position.xz / cliff_meters).rgb * weights.y;
		color = mix(color, rock, steep);
	}
	color *= mix(0.9, 1.06, value_noise(world_position.xz / 30.0));
	ALBEDO = color * fog_shade(world_position);
	ROUGHNESS = 1.0;
}
