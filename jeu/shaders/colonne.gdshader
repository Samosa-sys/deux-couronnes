shader_type spatial;
// Colonne de lumière discrète au-dessus d'une quête ; elle s'efface quand on s'approche.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
varying float loin;
void vertex() { loin = length((MODELVIEW_MATRIX * vec4(0.0, -10.0, 0.0, 1.0)).xyz); }
void fragment() {
	float bord = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float h = 1.0 - UV.y; float monte = 0.75 + 0.25 * sin(h * 22.0 + TIME * 2.4 * -1.0);
	float f = bord * pow(1.0 - h, 1.3) * monte * smoothstep(5.0, 20.0, loin);
	ALBEDO = vec3(1.0, 0.82, 0.45) * f * 0.55; ALPHA = f;
}
