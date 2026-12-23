shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform sampler2D back_face : source_color, filter_linear, repeat_disable;
uniform float yaw;
uniform float sweep;
uniform float burn;
uniform float phase;
uniform bool fallen = false;
uniform bool returning = false;
varying vec2 plane;

void vertex() {
	// Leave space outside the printed card for perspective and rising flame.
	plane = (UV - .5) * vec2(1.65, 1.65);
	VERTEX *= 1.65;
}

float hash21(vec2 p) {
	vec3 v = fract(p.xyx * vec3(.1031, .1030, .0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash21(i), hash21(i+vec2(1,0)), f.x),
	           mix(hash21(i+vec2(0,1)), hash21(i+vec2(1,1)), f.x), f.y);
}

float turbulence(vec2 q) {
	mat2 twist = mat2(vec2(1.65, 1.23),vec2(-1.23, 1.65));
	return .57*noise2(q) + .28*noise2(twist*q) + .15*noise2(twist*twist*q);
}

vec4 incinerate(vec2 uv, vec4 face) {
	// The break line follows the paper grain. The gas above it has its
	// own faster, vertically stretched flow so it curls away from the edge.
	float front = 1.12 - burn*1.30;
	float grain = turbulence(uv*vec2(7.5,10.0)+phase);
	float fleck = noise2(uv*vec2(96,126));
	float edge = front - uv.y + .26*(grain-.5) + .024*(fleck-.5)
	           - .26*pow(abs(uv.x-.5),2.0);
	vec2 flow = uv*vec2(10,4) + vec2(.8*burn + phase, burn*7.7);
	float roll = turbulence(flow);
	flow.x += 3.6*(roll-.5);
	float plume = turbulence(flow*vec2(1.45,1.1)+vec2(0,burn*3.0));
	float fringe = turbulence(flow*vec2(3.7,2.8)+vec2(9,burn*7.0));
	float fuel = .72*plume + .09*roll + .19*fringe;
	float width = abs(uv.x-.5 + (roll-.5)*.11);
	float skirt = 1.0-smoothstep(.40,.58,width);
	float fade = smoothstep(0.0,.135,burn)*(1.0-smoothstep(.83,1.0,burn));
	fade *= 1.0-smoothstep(.68,.815,abs(uv.y-.5));
	float lift = front-uv.y + .08*(grain-.5);
	// Small cards ignite in pockets. Charred fragments hang briefly above
	// the seam, with a different pattern even for two identical summons.
	if (fallen) {
		float pits = smoothstep(.51,.79,grain*.45+fringe*.55);
		edge -= fade*(.15*pits+.022*sin(uv.x*18.0+phase));
		lift -= fade*.065*pits;
		fuel += (.12*roll+.044)*smoothstep(.21,.63,plume);
	}
	float heat = fuel - max(lift*1.32,-lift*4.9) - .27*(1.0-skirt);
	// Long thin jets over the incandescent line, fading to detached wisps.
	float fire = smoothstep(.26,.62,heat)*fade*skirt;
	fire *= 1.0-smoothstep(.97,1.08,uv.y);
	float jets = smoothstep(.37,.69,heat)*fade*skirt;
	float coal = exp(-abs(edge)*90.0)*face.a;
	float zone = exp(-abs(edge)*23.0)*face.a;
	float corona = exp(-abs(lift-.036)*9.0)*(1.0-smoothstep(.40,.79,width));

	// Premultiplied viewport color, a charred rim and additive light.
	float paper = smoothstep(-.004,.004,edge);
	face.rgb *= mix(vec3(.08,.025,.012),vec3(1.0),smoothstep(.02,.148,edge));
	face *= paper;
	vec3 gas = mix(vec3(.93,.046,.002),vec3(1.0,.42,.012),smoothstep(.30,.56,heat));
	gas = mix(gas,vec3(1.0,.96,.54),smoothstep(.52,.74,heat));
	face.rgb *= 1.0-smoothstep(.04,.77,fire)*.94;
	face.rgb += gas*fire*1.08 + vec3(.21,.34,.09)*jets;
	face.rgb += fade*(vec3(1.55,1.04,.42)*coal
	                + vec3(.73,.105,.008)*zone
	                + vec3(.49,.086,.012)*corona);
	face.a += fire*(1.0-face.a);
	if (fallen) {
		float ash = smoothstep(.40,.78,roll)*smoothstep(.13,.61,lift+.23);
		float smoke = ash*(1.0-smoothstep(.02,.39,lift))*fade*skirt;
		face.rgb += vec3(.13,.091,.067)*smoke*(1.0-face.a);
		face.a += .45*smoke*(1.0-face.a);
		face.rgb += vec3(.96,.19,.014)*zone*fleck*fade;
	}
	return face;
}

void fragment() {
	// Inverse perspective projection of a rigid card rotating around Y.
	float c = cos(yaw);
	float s = sin(yaw)*.59;
	float d = c-plane.x*s;
	float x = plane.x / (abs(d)<.0001 ? .0001 : d);
	vec2 uv = vec2(x*sign(c),plane.y*(1.0+x*s))+.5;
	vec2 box = abs(uv-.5)-.5;
	float bounds = max(box.x,box.y);
	vec4 card = vec4(0);
	if (bounds<=0.0 && abs(c)>.001) {
		if (c<0.0) {
			card = texture(back_face,uv);
			card.rgb *= card.a;
		} else {
			card = texture(TEXTURE,uv);
		}
		if (sweep>=0.0 && sweep<1.0) {
			float band = uv.x*.65+uv.y*.35-(sweep*1.5-.25);
			card.rgb += (returning ? vec3(.45,.88,1.0) : vec3(1,.89,.72))*card.a*.36*exp(-band*band*52.0);
		}
	}
	if (burn>0.0) {
		card = incinerate(uv,card);
	} else {
		float rim = exp(-abs(bounds)*95.0)*abs(s);
		// At edge-on angles the face is subpixel. Catch light on its spine.
		float spine = (1.0-smoothstep(.0,.055,abs(c))) * exp(-abs(plane.x)*120.0);
		rim += spine*(1.0-smoothstep(.44,.57,abs(plane.y)));
		card.rgb += (returning ? vec3(.44,.91,1.0) : vec3(1.0,.72,.34))*rim;
	}
	COLOR = card;
}
