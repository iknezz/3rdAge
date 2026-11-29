shader_type spatial;

uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass2_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float variation_scale = 38.0;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shore_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D under_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask_tex : filter_linear;
uniform float tile = 6.0;
uniform float cliff_tile = 9.0;
uniform float water_level = -1.2;

varying vec3 world_position;
varying vec3 world_normal;
uniform sampler2D fog_map : filter_linear;
uniform vec4 fog_rect = vec4(-128.0, -128.0, 256.0, 256.0);
uniform float fog_enabled = 0.0;
uniform float fog_explored = 0.45;
uniform float camera_bias = 0.0;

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

void fragment() {
	vec2 uv = world_position.xz / tile;
	float variation = value_noise(world_position.xz / variation_scale) * 0.65 + value_noise(world_position.xz / (variation_scale * 0.3)) * 0.35;
	vec3 color = mix(texture(grass_tex, uv).rgb, texture(grass2_tex, uv * 0.43 + 0.17).rgb, smoothstep(0.35, 0.7, variation));
	color *= mix(0.88, 1.08, value_noise(world_position.xz / (variation_scale * 2.3)));
	vec4 mask = texture(mask_tex, UV2);
	color = mix(color, texture(dirt_tex, uv).rgb, mask.g);
	color = mix(color, texture(forest_tex, uv).rgb, mask.r);
	float shore = 1.0 - smoothstep(water_level + 0.2, water_level + 1.4, world_position.y);
	color = mix(color, texture(shore_tex, uv).rgb, shore);
	float under = 1.0 - smoothstep(water_level - 1.0, water_level - 0.15, world_position.y);
	color = mix(color, texture(under_tex, uv).rgb, under);
	vec3 weights = abs(world_normal);
	weights /= max(weights.x + weights.y + weights.z, 0.001);
	vec3 cliff = texture(cliff_tex, world_position.zy / cliff_tile).rgb * weights.x
		+ texture(cliff_tex, world_position.xy / cliff_tile).rgb * weights.z
		+ texture(cliff_tex, world_position.xz / cliff_tile).rgb * weights.y;
	float steep = 1.0 - smoothstep(0.6, 0.78, world_normal.y);
	color = mix(color, cliff, steep);
	ALBEDO = color * fog_shade(world_position);
	ROUGHNESS = 1.0;
}
