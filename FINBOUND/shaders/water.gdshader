shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;
uniform vec4 deep_color : source_color = vec4(0.025, 0.32, 0.40, 0.75);
uniform vec4 crest_color : source_color = vec4(0.3, 0.78, 0.73, 0.7);
varying vec3 world;
void vertex() {
 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 float a = world.x * 1.3 + TIME * 1.1;
 float b = world.z * 1.7 - TIME * 0.85;
 VERTEX.y += sin(a) * 0.045 + cos(b) * 0.035;
 NORMAL = normalize(vec3(-cos(a)*0.0585, 1.0, sin(b)*0.0595));
}
void fragment() {
 float wave = sin(world.x * 1.3 + TIME) * cos(world.z * 1.7 - TIME);
 float foam = pow(max(0.0, sin(world.x*5.0 + sin(world.z*2.0 + TIME)) * cos(world.z*5.0-TIME)), 14.0);
 ALBEDO = mix(deep_color.rgb, crest_color.rgb, wave*0.2+0.35) + foam * 0.13;
 METALLIC = 0.18;
 ROUGHNESS = 0.19;
 ALPHA = deep_color.a;
}
