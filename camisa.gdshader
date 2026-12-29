shader_type spatial;
render_mode specular_disabled;
uniform vec4 tint : source_color;
uniform int style;
varying vec3 pos;
void vertex(){
	pos=VERTEX;
}
void fragment(){
	vec3 cloth=tint.rgb;
	if(style==3){
		float y=(pos.y-.1136)*13.75;
		float d=abs(fract(y+.5)-.5);
		float edge=fwidth(y)*.52;
		float stripe=1.-smoothstep(.172-edge,.172+edge,d);
		cloth=mix(cloth,vec3(.118,.244,.371),stripe*step(-.5,y)*step(y,3.5));
	}else if(style==2){
		vec2 uv=vec2(atan(pos.x,pos.z)*5.35,pos.y*11.);
		uv.x+=.5*mod(floor(uv.y),2.);
		float d=length(fract(uv)-.5);
		float aa=clamp(fwidth(d),.02,.16);
		cloth=mix(cloth,vec3(1.,.86,.68),1.-smoothstep(.145-aa,.145+aa,d));
	}
	float neck=smoothstep(.32,.5,pos.y);
	ALBEDO=cloth*(1.-.24*neck-.15*smoothstep(.02,.4,-pos.y));
}
