shader_type canvas_item;
render_mode unshaded;

// Distance to land and foreground silhouettes, in eighths of eight source pixels.
uniform sampler2D water_mask : filter_linear, repeat_disable;
float band(float x, float a, float b, float edge) {
	return smoothstep(a,a+edge,x)*(1.0-smoothstep(b-edge,b,x));
}
float canopy(vec2 v, vec2 center, vec2 r) {
	return 1.0-smoothstep(.69,1.0,length((v-center)/r));
}
void fragment() {
	vec2 p = UV*vec2(1672.,941.);
	float t=TIME;
	// Classify the original pixel, never the displaced one. Gaps between
	// branches and flowers must keep the background perfectly still.
	vec3 base=texture(TEXTURE,UV).rgb;
	float leaf=smoothstep(.115,.23,min(base.r,base.g)-base.b);
	float tree=canopy(p,vec2(1500.,537.),vec2(132.,73.))
		*band(p.y,468.,586.,12.)*leaf;
	float petals=smoothstep(.38,.60,base.r-base.g)*smoothstep(.38,.60,base.r-base.b);
	float flowers=0.;
	if (p.y>660. && p.x>709. && p.x<1180.) {
		flowers=max(canopy(p,vec2(749.,800.),vec2(39.,42.)),
			canopy(p,vec2(823.,735.),vec2(49.,44.)));
		flowers=max(flowers,canopy(p,vec2(893.,746.),vec2(26.,27.)));
		flowers=max(flowers,canopy(p,vec2(929.,709.),vec2(35.,27.)));
		flowers=max(flowers,canopy(p,vec2(1002.,690.),vec2(35.,29.)));
		flowers=max(flowers,canopy(p,vec2(1056.,707.),vec2(22.,14.)));
		flowers=max(flowers,canopy(p,vec2(1141.,695.),vec2(36.,21.)));
	}
	float foliage=canopy(p,vec2(430.,8.),vec2(238.,96.))*leaf+tree+flowers*petals;
	float wind=sin(1.71*t-.013*p.x)+.43*sin(2.4*t+.051*p.y)+.20*cos(3.4*t-.06*p.x);
	vec2 uv=UV+foliage*vec2(.00125*wind,.00085*sin(t*1.43+.03*p.x));
	float clearance=texture(water_mask,UV).r;
	float water=smoothstep(.04,.31,clearance);
	// Intersecting long river waves, small ripples and moving specular highlights.
	float depth=clamp((p.y-508.)/195.,0.,1.);
	float y=(p.y-510.)*(1.0-.24*depth);
	float swell=sin(.045*p.x+.47*y+1.67*t+sin(.034*p.x-t));
	float wave=sin(.089*p.x-.88*y-2.25*t+.82*swell);
	float ripple=sin(.15*p.x+1.42*y+3.03*t+.71*wave);
	float slope=.46*swell+.35*wave+.19*ripple;
	// Reflections continue into small gaps, but never pull in a post or hull.
	vec2 offset=vec2(2.6*(wave+swell),(1.8+2.7*depth)*slope);
	float limit=max(0.,clearance*8.-1.4);
	vec2 surface=uv+TEXTURE_PIXEL_SIZE*clamp(offset,vec2(-limit),vec2(limit));
	vec4 color=texture(TEXTURE,surface);
	color.rgb+=water*(.039*slope+vec3(1.,.98,.83)*smoothstep(.80,.995,slope)*.63);
	color.rgb+=foliage*.012*wind;
	COLOR=color;
}
