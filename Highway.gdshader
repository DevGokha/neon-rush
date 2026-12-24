shader_type canvas_item;
render_mode unshaded;

uniform float travel = 0.0;
uniform vec2 dimensions;
uniform vec2 origin;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.1030,.0973));
	q += dot(q, q.yzx+33.33);
	return fract((q.x + q.y)*q.z);
}

void fragment() {
	vec2 p = UV * dimensions - origin;
	float x = abs(p.x - 240.);
	float y = p.y - travel;
	float side = sign(p.x - 240.);
	vec3 glow = side < 0. ? vec3(.03,.72,1.) : vec3(1.,.08,.48);
	float strip = abs(mod(y,320.)-160.);
	float light = exp(-strip*.016);
	vec3 col;
	if (x < 200.) {
		float grit = hash(floor(vec2(p.x,mod(y,960.))));
		float rain = hash(floor(vec2(p.x*.08,mod(y,960.)*.6)));
		float lane = abs(mod(x,100.)-50.);
		col = vec3(.064,.079,.151) + grit*.045 + .028*cos(lane*.22);
		col += vec3(.04,.03,.09) * exp(-x*.009);
		col += glow * (.18 + light*1.5) * exp((x-200.)*.023) * (.24+rain*.34+grit*.24);
		col += glow * light * exp(-abs(x-149.+(rain-.5)*14.)*.065)*.17;
		if (lane>48.4 && mod(y,80.) < 38.) col += vec3(.39,.44,.53)*(.58+grit*.4);
		if (x>194.) col += glow*.35;
		if (x>196. && x<198.) col += vec3(.7);
	} else {
		// Rows of towers drift past at different depths alongside the viaduct.
		float row = floor((x-200.)/71.);
		float z = mod(p.y-travel*(.15+.05*mod(row,3.)),960.);
		vec2 tile = vec2(x-200.,z+side*72.);
		vec2 wall = mod(tile,vec2(71.,160.));
		float id = hash(floor(tile/vec2(71.,160.)));
		col = vec3(.018,.022,.08);
		if (wall.x>6. && wall.y>12.+id*30.) {
			col += vec3(.025,.022,.08)*(.5+id);
			if (wall.x<9. || wall.y<14.+id*30.) col += glow*.27;
			vec2 pane = mod(tile,vec2(10.,12.));
			if (pane.x<5. && pane.y<3.) col += mix(glow,vec3(.54,.36,1.),id)*.65*step(.55,hash(floor(tile/vec2(10.,12.))));
		}
		if (x<211.) col = vec3(.08,.07,.18)+.15*step(.5,fract(y/36.));
		if (x<205.) col = glow*(.22+.72*step(5.,mod(y,80.)));
		col += glow*exp((200.-x)*.026)*(.24+light*.8);
		if (x<224. && strip<4.) col = vec3(.95);
	}
	COLOR = vec4(col,1.);
}
