shader_type spatial;
render_mode cull_disabled;
uniform vec3 couleur : source_color; uniform sampler2D tissu : source_color, filter_linear_mipmap, repeat_enable; uniform float camp = 0.0;
varying vec3 po;
void vertex() { float k = UV.x * .25 + (1.0 - UV.y) * .9; vec3 o = MODEL_MATRIX[3].xyz; float a = TIME * 3.4 + o.x; float v = sin(a - UV.y * 5.0 + UV.x * 3.0) * .16 * k + sin(a * 1.7 - UV.y * 9.0) * .05 * k; VERTEX.z += v + .22 * k * (.6 + .4 * sin(TIME * .7 + o.z)); NORMAL = normalize(vec3(cos(a - UV.y * 5.0 + UV.x * 3.0) * -.35 * k, 0.0, 1.0)); }
void fragment() {
	vec2 u = UV; vec3 c = couleur * 1.1; vec3 orr = vec3(.86, .6, .2); vec2 q = (u - vec2(.5, .58)) * vec2(1.0, 2.0);
	float bord = step(.06, min(u.x, 1.0 - u.x)); c = mix(orr * .8, c, bord);
	float base = step(abs(q.x), .27) * step(abs(q.y + .16), .06); float dents = 0.0;
	for (int i = -1; i <= 1; i++) { float x = q.x - float(i) * .19; dents = max(dents, step(abs(x), .1 * (1.0 - clamp((q.y + .1) / (i == 0 ? .42 : .32), 0.0, 1.0))) * step(-.1, q.y)); }
	c = mix(c, orr, max(base, dents)); ALBEDO = c * texture(tissu, UV * vec2(1.0, 2.0)).rgb * 1.7; ROUGHNESS = .95; BACKLIGHT = couleur * .35;
}
