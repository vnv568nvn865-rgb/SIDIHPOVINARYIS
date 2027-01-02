shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 soil_dark : source_color = vec4(0.105, 0.085, 0.055, 1.0);
uniform vec4 soil_light : source_color = vec4(0.24, 0.19, 0.12, 1.0);
uniform vec4 moss_color : source_color = vec4(0.12, 0.23, 0.075, 1.0);
uniform vec4 stone_color : source_color = vec4(0.30, 0.29, 0.24, 1.0);
uniform float detail_scale = 42.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
 vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1.0,0.0)),f.x),mix(hash(i+vec2(0.0,1.0)),hash(i+vec2(1.0,1.0)),f.x),f.y);
}
void fragment() {
 vec2 p=UV*detail_scale;
 float n=noise(p*0.22)*0.55+noise(p*0.9)*0.3+noise(p*3.1)*0.15;
 float fleck=step(0.78,noise(p*5.0));
 float moss=smoothstep(0.62,0.82,noise(p*0.36+13.7));
 float stone=smoothstep(0.73,0.91,noise(p*0.75+41.0));
 vec3 base=mix(soil_dark.rgb,soil_light.rgb,n);
 base=mix(base,moss_color.rgb,moss*0.34);
 base=mix(base,stone_color.rgb,stone*0.24);
 base+=fleck*0.045;
 ALBEDO=base;
 ROUGHNESS=0.96;
}
