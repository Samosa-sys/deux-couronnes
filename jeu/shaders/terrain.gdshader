shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D herbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D herbe_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D foret : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chemin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chemin_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D roche : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roche_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform sampler2D frontieres : filter_linear, repeat_disable;
uniform float etendue = 232.0; uniform float nuit = 0.0;
uniform vec3 camp0 : source_color; uniform vec3 camp1 : source_color;
varying vec3 pm; varying vec3 nm;
void vertex() { pm = VERTEX; nm = NORMAL; }
void fragment() {
	vec2 p = pm.xz; float grand = texture(macro, p / 74.0).r; float moyen = texture(macro, p / 17.0 + .37).r;
	vec3 h1 = texture(herbe, p / 3.1).rgb; vec3 h2 = texture(herbe, p.yx / 11.7).rgb;
	vec3 c = mix(h1, h2, .42) * mix(vec3(.38, .50, .27), vec3(.58, .65, .37), grand) * 1.04;
	c = mix(c, texture(foret, p / 3.7).rgb * vec3(.66, .66, .52), smoothstep(.25, .75, COLOR.g + (moyen - .5) * .55));
	vec3 n = texture(herbe_n, p / 3.1).rgb;
	float ch = smoothstep(.32, .68, COLOR.r + (moyen - .5) * .5);
	c = mix(c, texture(chemin, p / 4.3).rgb * vec3(.80, .70, .56), ch); n = mix(n, texture(chemin_n, p / 4.3).rgb, ch);
	float ro = smoothstep(.35, .62, COLOR.a + (moyen - .5) * .42);
	vec2 qa = pm.zy / 11.0; vec2 qb = pm.xy / 11.0; float kx = smoothstep(.35, .65, abs(nm.x) / (abs(nm.x) + abs(nm.z) + .001));
	vec3 rc = mix(texture(roche, qb).rgb, texture(roche, qa).rgb, kx) * mix(.75, 1.15, texture(macro, pm.zy / 53.0).r);
	c = mix(c, rc * vec3(.80, .80, .80), ro); n = mix(n, mix(texture(roche_n, qb).rgb, texture(roche_n, qa).rgb, kx), ro);
	c *= mix(.78, 1.12, moyen);
	vec2 f = texture(frontieres, pm.xz / etendue + .5).rg; float puls = .75 + .25 * sin(TIME * 2.2 + (pm.x + pm.z) * .6);
	float tr = smoothstep(.28, .5, texture(macro, p / 5.0).r + .1 * sin(TIME * 1.3 + pm.x)); float l0 = (1.0 - smoothstep(.0025, .0075, abs(f.r - .5))) * tr; float l1 = (1.0 - smoothstep(.0025, .0075, abs(f.g - .5))) * tr;
	float d0 = smoothstep(.5, .505, f.r) * (1.0 - smoothstep(.5, .6, f.r)); float d1 = smoothstep(.5, .505, f.g) * (1.0 - smoothstep(.5, .6, f.g));
	c = mix(c, c * .7 + camp0 * .14, d0 * .55); c = mix(c, c * .7 + camp1 * .14, d1 * .55);
	ALBEDO = mix(mix(c, camp0, l0 * mix(.7, .4, nuit)), camp1, l1 * mix(.7, .4, nuit)); EMISSION = (camp0 * l0 + camp1 * l1) * mix(.8, .22, nuit) * puls;
	NORMAL_MAP = n; NORMAL_MAP_DEPTH = .9; ROUGHNESS = mix(.96, .86, ro); SPECULAR = .25; AO = COLOR.b;
}
