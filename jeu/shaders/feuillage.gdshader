shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float loin = 0.0;
varying vec3 teinte; varying vec3 rond;
void vertex() {
	rond = normalize((MODELVIEW_MATRIX * vec4(normalize(vec3(VERTEX.x, 1.6 + VERTEX.y * .12, VERTEX.z)), 0.0)).xyz);
	vec3 o = MODEL_MATRIX[3].xyz; float g = fract(sin(dot(floor(o.xz), vec2(12.99, 78.23))) * 43758.5); teinte = mix(vec3(.82, .95, .72), vec3(1.18, 1.1, .82), g);
	float v = sin(TIME * 1.1 + o.x * .1 + o.z * .13) + .5 * sin(TIME * 2.7 + VERTEX.y * .8 + o.x); VERTEX.xz += v * .0035 * VERTEX.y * VERTEX.y * .12 + (loin < .5 ? sin(TIME * 2.3 + VERTEX.x * 2.0 + VERTEX.z * 2.0) * .02 * length(VERTEX.xz) : 0.0);
}
void fragment() {
	// les branches s'effacent près de la caméra pour ne jamais cacher le combat
	float gr = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(.06711056, .00583715)))); if (smoothstep(3.6, 7.5, -VERTEX.z) < gr + .001) discard;
	vec4 t = texture(tex, UV); ALBEDO = t.rgb * teinte * (loin < .5 ? COLOR.rgb * vec3(1.02, 1.0, .98) : vec3(.70, .66, .64)); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = .32; ROUGHNESS = 1.0; NORMAL = loin > .5 ? rond : normalize(mix(NORMAL * (FRONT_FACING ? 1.0 : -1.0), rond, .6)); BACKLIGHT = vec3(.06, .08, .03) * (1.0 - loin); }
