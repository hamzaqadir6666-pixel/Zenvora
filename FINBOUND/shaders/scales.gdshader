shader_type spatial;
uniform vec4 body_color : source_color = vec4(1.0,0.44,0.09,1.0);
void fragment(){
 vec2 tile=UV*vec2(32.0,18.0);
 tile.x+=mod(floor(tile.y),2.0)*0.5;
 float scale_edge=smoothstep(0.35,0.49,length(fract(tile)-0.5));
 ALBEDO=body_color.rgb*(0.88+0.12*sin(UV.y*3.14159))-scale_edge*0.065;
 ROUGHNESS=0.32;
 METALLIC=0.12;
}
