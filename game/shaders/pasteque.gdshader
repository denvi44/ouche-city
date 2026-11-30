// Frouch City — peau de pastèque (m22) : vert foncé à rayures claires ondulées qui courent d'un bout à l'autre (axe Z, le grand axe),
// en paliers nets comme le reste du jeu. Aucune texture.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec4 fonce : source_color = vec4(0.11, 0.36, 0.15, 1.0);
uniform vec4 clair : source_color = vec4(0.46, 0.72, 0.32, 1.0);
uniform float bandes = 8.0;
varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float a = atan(lp.y, lp.x);
	float w = sin(a * bandes + sin(lp.z * 14.0) * 0.5);
	float rayure = step(0.35, w);
	ALBEDO = mix(fonce.rgb, clair.rgb, rayure);
	ROUGHNESS = 0.8;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float palier = nl > 0.45 ? 1.0 : (nl > 0.0 ? 0.62 : 0.35);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * palier * 0.55;
}
