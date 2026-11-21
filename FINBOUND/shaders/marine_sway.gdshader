shader_type spatial;
render_mode cull_disabled;
uniform float sway = 0.12;
uniform float phase = 0.0;
void vertex() {
 float anchored = max(VERTEX.y, 0.0);
 VERTEX.x += sin(TIME * 0.8 + VERTEX.y * 1.3 + phase) * sway * anchored * anchored * 0.2;
 VERTEX.z += cos(TIME * 0.65 + phase) * sway * anchored * 0.12;
}
void fragment() {
 ALBEDO = COLOR.rgb;
 ROUGHNESS = 0.78;
}
