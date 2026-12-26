shader_type canvas_item;
// Fond dessiné, puis territoires passés au lavis et bordés d'un trait de plume.
uniform sampler2D fond : filter_linear_mipmap; uniform sampler2D frontieres : filter_linear; uniform vec3 camp0 : source_color; uniform vec3 camp1 : source_color; uniform float retourne = 0.0;
void fragment() {
	vec2 v = (UV - .5) * .845 + .5; vec2 u = ((retourne > .5 ? 1.0 - UV : UV) - .5) * .845 + .5; vec3 c = texture(fond, v).rgb; vec2 f = texture(frontieres, u).rg;
	float hach = .75 + .25 * step(.5, fract((UV.x + UV.y) * 42.0));
	c = mix(c, c * mix(vec3(1.0), camp0 * 1.7, .52 * hach), step(.5, f.r)); c = mix(c, c * mix(vec3(1.0), camp1 * 1.9, .52 * hach), step(.5, f.g));
	c = mix(c, camp0 * .9, (1.0 - smoothstep(.01, .035, abs(f.r - .5))) * .95); c = mix(c, camp1 * .9, (1.0 - smoothstep(.01, .035, abs(f.g - .5))) * .95);
	vec2 q = abs(UV - .5) * 2.0; COLOR = vec4(c * mix(vec3(1.0), vec3(.72, .56, .40), smoothstep(.78, 1.0, max(q.x, q.y))), 1.0);
}
