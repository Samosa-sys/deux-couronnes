shader_type canvas_item;
// Un plan d'une case de bande dessinée : l'encre se trace d'abord, puis le lavis coule dessus.
uniform sampler2D couleur : filter_linear_mipmap;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec4 boite = vec4(0., 0., 1., 1.);      // place du plan dans la case, en fraction d'image
uniform float trace = 1.;                       // avancée du trait
uniform float lavis = 1.;                       // avancée de la couleur
uniform vec2 sens = vec2(.8, .35);              // d'où vient la main
uniform float tremble = 0.;                     // change à chaque image dessinée : le trait vit
uniform vec4 lueur = vec4(0.);                  // lumière ajoutée : couleur et force
uniform vec3 papier = vec3(.945, .88, .735);
uniform float eclat = 0.;                       // éclair : la case blanchit

void fragment() {
	vec2 p = boite.xy + UV * boite.zw;
	float n = texture(grain, p * vec2(1.6, .9) * 1.7).r;
	vec2 b = (vec2(texture(grain, p * 2.3 + tremble).r, texture(grain, p * 2.3 + tremble + .5).r) - .5) * .0032 / boite.zw;
	vec4 e = texture(TEXTURE, UV + b);
	vec3 c = texture(couleur, UV).rgb;
	float ou = dot(p, sens) / (sens.x + sens.y);
	float k = smoothstep(0., .10, trace * 1.45 - ou - n * .32);
	float l = lavis * 1.6 - ou - n * .5;
	float m = smoothstep(0., .05, l);
	float bord = smoothstep(0., .03, l) * (1. - smoothstep(.03, .12, l));       // le pigment s'amasse au bord du lavis
	vec3 fibre = papier * (.94 + .12 * texture(grain, p * vec2(9., 5.)).r);
	vec3 col = mix(fibre, fibre * .20 + c * .83, m) * (1. - bord * .22);
	col += lueur.rgb * lueur.a * m * (.35 + c);
	float enc = e.r * k;
	col = mix(col, vec3(.125, .07, .04), enc);
	col = mix(col, vec3(1., .97, .88), eclat);
	COLOR = vec4(col, e.a * max(k, m));
}
