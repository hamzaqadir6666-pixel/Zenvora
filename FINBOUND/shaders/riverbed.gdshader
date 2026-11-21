shader_type spatial;
varying vec3 world_pos;
uniform vec4 sand_color : source_color = vec4(0.42,0.51,0.43,1.0);
void vertex(){ world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
 vec2 p=world_pos.xz;
 float a=sin(p.x*2.7+sin(p.y*2.2+TIME*0.6));
 float b=sin(p.y*3.2+cos(p.x*1.9-TIME*0.5));
 float caustic=pow(1.0-abs(a*b),16.0)*0.10;
 float grain=fract(sin(dot(floor(p*48.0),vec2(127.1,311.7)))*43758.5453);
 ALBEDO=sand_color.rgb*(0.94+grain*0.1)+vec3(0.4,0.8,0.7)*caustic;
 ROUGHNESS=0.9;
}
