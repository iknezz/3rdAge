shader_type spatial;
render_mode cull_disabled;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_texture = true;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D fog_map : filter_linear;
uniform vec4 fog_rect = vec4(-128.0, -128.0, 256.0, 256.0);
uniform float fog_enabled = 0.0;
uniform float fog_explored = 0.45;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 color = use_texture ? texture(albedo_texture, UV) * albedo_color : albedo_color;
	vec2 seen = texture(fog_map, (world_position.xz - fog_rect.xy) / fog_rect.zw).rg;
	float known = mix(1.0, seen.g, fog_enabled);
	float shade = mix(1.0, mix(fog_explored, 1.0, seen.r), fog_enabled);
	ALBEDO = color.rgb * shade;
	ALPHA = color.a * smoothstep(0.35, 0.65, known);
	ROUGHNESS = 1.0;
}
