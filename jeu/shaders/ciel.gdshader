shader_type sky;
uniform sampler2D jour : source_color, filter_linear, hint_default_black; uniform sampler2D soir : source_color, filter_linear, hint_default_black; uniform sampler2D nuit : source_color, filter_linear, hint_default_black;
uniform float m_soir = 0.0; uniform float m_nuit = 0.0; uniform vec3 brume : source_color = vec3(.6); uniform float rot_soir = 0.0; uniform vec3 g = vec3(1.0, 1.0, 1.0);
void sky() {
	vec2 u = SKY_COORDS; u.y = min(u.y, .497); vec3 c = texture(jour, u).rgb * g.x;
	if (m_soir > .001) c = mix(c, texture(soir, fract(u + vec2(rot_soir, 0.0))).rgb * g.y, m_soir);
	if (m_nuit > .001) c = mix(c, texture(nuit, u).rgb * g.z, m_nuit);
	COLOR = mix(min(c, vec3(14.0)), brume, smoothstep(.085, -.02, EYEDIR.y) * .92);
}
