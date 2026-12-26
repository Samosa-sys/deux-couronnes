shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float portee = 42.0;
uniform vec4 pousseurs[6];
varying float haut; varying vec3 teinte; varying vec3 dessus;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; haut = 1.0 - UV.y;
	float d = distance(o, CAMERA_POSITION_WORLD); float k = 1.0 - smoothstep(portee * .62, portee, d); VERTEX.y *= k; VERTEX.xz *= mix(.6, 1.0, k);
	float h2 = haut * haut;
	float v = sin(TIME * 1.5 + o.x * .23 + o.z * .19) * .5 + sin(TIME * 3.1 + o.x * .7) * .22; vec3 dep = vec3(v * .15, 0.0, v * .09) * h2;
	for (int i = 0; i < 6; i++) { vec2 e = o.xz - pousseurs[i].xy; float r = length(e); float f = clamp(1.0 - r / 1.25, 0.0, 1.0) * pousseurs[i].z; dep.xz += normalize(e + .001) * f * .5 * haut; dep.y -= f * .3 * haut; }
	VERTEX += (inverse(MODEL_MATRIX) * vec4(dep, 0.0)).xyz; dessus = normalize((VIEW_MATRIX * vec4(.0, 1.0, .0, 0.0)).xyz); teinte = INSTANCE_CUSTOM.rgb;
}
void fragment() {
	vec4 t = texture(tex, vec2(UV.x, UV.y * .985)); float g = dot(t.rgb, vec3(.3, .55, .15)); float pied = smoothstep(.0, .34, haut + .16 * sin(UV.x * 41.0) * sin(UV.x * 17.0 + 1.0));
	ALBEDO = mix(vec3(g), t.rgb, .75) * teinte * mix(.62, 1.25, haut); ALPHA = t.a * pied; ALPHA_SCISSOR_THRESHOLD = .3; ROUGHNESS = 1.0; NORMAL = dessus; BACKLIGHT = vec3(.05, .07, .02) * haut;
}
