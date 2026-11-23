// Frouch City — ciel peint (agent 03) : dégradé en aplats, couleurs pilotées par le cycle jour/nuit.
shader_type sky;

uniform vec4 zenith : source_color = vec4(0.36, 0.6, 0.85, 1.0);
uniform vec4 horizon : source_color = vec4(0.78, 0.88, 0.93, 1.0);
uniform vec4 sol : source_color = vec4(0.45, 0.55, 0.4, 1.0);
uniform vec4 couleur_soleil : source_color = vec4(1.0, 0.95, 0.8, 1.0);
// Nombre de bandes du dégradé (effet peint).
uniform float bandes = 6.0;
// 0 = jour, 1 = pleine nuit : étoiles scintillantes et lune en aplat.
uniform float nuit : hint_range(0.0, 1.0) = 0.0;

float etoile(vec3 d) {
	vec2 uv = vec2(atan(d.x, d.z), asin(clamp(d.y, -1.0, 1.0))) * 48.0;
	vec2 id = floor(uv);
	vec2 f = fract(uv) - 0.5;
	float h = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
	float taille = mix(0.1, 0.22, fract(h * 7.0));
	float scintille = 0.65 + 0.35 * sin(TIME * (1.5 + h * 3.0) + h * 40.0);
	return step(0.978, h) * smoothstep(taille, taille * 0.35, length(f)) * scintille;
}

void sky() {
	float y = EYEDIR.y;
	float t = clamp(y, 0.0, 1.0);
	t = floor(pow(t, 0.6) * bandes) / bandes;
	vec3 c = mix(horizon.rgb, zenith.rgb, t);
	c = y < 0.0 ? mix(horizon.rgb, sol.rgb, clamp(-y * 6.0, 0.0, 1.0)) : c;
	float soleil = step(0.9992, dot(EYEDIR, LIGHT0_DIRECTION)) * float(LIGHT0_ENABLED);
	c = mix(c, couleur_soleil.rgb, soleil);
	if (nuit > 0.001 && y > -0.02) {
		float fondu = smoothstep(-0.02, 0.25, y) * nuit;
		c = mix(c, vec3(1.0, 0.97, 0.85), etoile(EYEDIR) * fondu);
		vec3 lune_dir = normalize(vec3(-0.45, 0.55, -0.7));
		float d = dot(EYEDIR, lune_dir);
		c = mix(c, vec3(0.93, 0.93, 0.82), step(0.9985, d) * nuit);                      // disque lunaire
		c = mix(c, vec3(0.75, 0.8, 0.95), smoothstep(0.985, 0.9985, d) * 0.18 * nuit);   // halo
	}
	COLOR = c;
}
