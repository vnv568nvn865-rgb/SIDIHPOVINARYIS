shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D ground_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 moss_color : source_color = vec4(0.15, 0.25, 0.085, 1.0);
uniform vec4 stone_color : source_color = vec4(0.34, 0.32, 0.25, 1.0);
uniform float detail_scale = 34.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 p = UV * detail_scale;
	float broad = noise(p * 0.18);
	float fine = noise(p * 0.92);
	vec3 baked_soil = texture(ground_texture, UV * vec2(0.62, 0.105)).rgb;
	float moss_mask = smoothstep(0.38, 0.72, broad * 0.7 + fine * 0.3);
	float stone_mask = smoothstep(0.79, 0.94, fine);
	vec3 base = baked_soil * mix(0.82, 1.18, broad);
	base = mix(base, moss_color.rgb, moss_mask * 0.28);
	base = mix(base, stone_color.rgb, stone_mask * 0.17);
	base += (fine - 0.5) * 0.035;
	ALBEDO = base;
	ROUGHNESS = 0.97;
}
