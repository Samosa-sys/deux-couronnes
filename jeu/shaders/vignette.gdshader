shader_type canvas_item;
uniform float coup = 0.0; uniform float faible = 0.0; uniform float noir = 0.28;
void fragment() { vec2 q = UV - .5; float d = length(q * vec2(1.0, .92)) * 1.5; float v = smoothstep(.52, 1.12, d); float p = faible * (.65 + .35 * sin(TIME * 6.0)); float r = clamp(max(coup, p), 0.0, 1.0); COLOR = vec4(mix(vec3(.0), vec3(.55, .03, .01), r), clamp(v * (noir + r * .75), 0.0, .9)); }
