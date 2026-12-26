shader_type spatial;
// Anneau au sol du cercle ancien : un arc par camp, qui se remplit tant qu'il tient la place.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 camp0 : source_color;
uniform vec4 camp1 : source_color;
uniform vec2 part = vec2(0.0);
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = fract(atan(p.x, -p.y) / TAU + 1.0);
	float bord = smoothstep(0.012, 0.004, abs(r - 0.865));
	float large = smoothstep(0.026, 0.018, abs(r - 0.83));
	float plein0 = large * step(a, part.x); float plein1 = large * step(1.0 - a, part.y);
	float halo = smoothstep(0.45, 0.865, r) * step(r, 0.865) * (0.16 + 0.05 * sin(TIME * 2.0));
	vec3 or_ = vec3(1.0, 0.80, 0.42);
	vec3 c = mix(or_, camp0.rgb * 1.35, plein0); c = mix(c, camp1.rgb * 1.35, plein1);
	ALBEDO = c; ALPHA = clamp(max(max(bord * 0.9, halo), max(large * 0.22, max(plein0, plein1) * 0.95)), 0.0, 1.0);
}
