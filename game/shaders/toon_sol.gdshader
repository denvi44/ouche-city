// Frouch City — sols peints (chaussée, trottoir, herbe, pavés, gravier) : cel-shading + motifs procéduraux en aplats posterisés,
// dans l'esprit « dessin animé urbain » (bandes de teintes nettes, traits sombres francs, marquages peints). Aucune texture image.
// Les motifs sont calculés dans le repère du MONDE (continus d'une tuile à l'autre, identiques sur tous les pairs et sous Vulkan comme Metal).
// Chaussée : le ruban fournit UV (x = largeur en m depuis le bord gauche, y = abscisse le long de la route en m) et COLOR.r = largeur / 16.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

#include "res://shaders/toon_bandes.gdshaderinc"

uniform vec4 couleur : source_color = vec4(0.38, 0.38, 0.42, 1.0);
// 0 asphalte, 1 trottoir (dalles), 2 herbe, 3 pavés, 4 gravier
uniform int motif = 0;
uniform float seuil_mi_teinte : hint_range(-1.0, 1.0) = 0.02;
uniform float seuil_plein : hint_range(-1.0, 1.0) = 0.5;
uniform float gain : hint_range(0.0, 2.0) = 0.6;
uniform float mi_teinte_force : hint_range(0.0, 1.0) = 0.56;
// 0 : aplat uni (comparaison, option d'accessibilité « sols simples »)
uniform float details : hint_range(0.0, 1.0) = 1.0;

varying vec3 wp;
varying flat float largeur;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	largeur = COLOR.r * 16.0;
}

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

// Distance au bord de la cellule de Voronoï la plus proche (fissures).
float fissure(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(h21(i + g), h21(i + g + 17.0));
			float d = length(g + o - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return d2 - d1;
}

float poster(float v, float n) {
	return floor(v * n) / n;
}

vec3 asphalte(vec3 base, vec2 uv) {
	vec2 q = wp.xz;
	float g = vnoise(q * 0.8) * 0.6 + vnoise(q * 3.3) * 0.4;
	vec3 c = base * (0.92 + 0.16 * poster(g, 4.0));                     // plages de teinte (usure, goudron frais)
	float lat = largeur > 0.1 ? clamp(uv.x / largeur, 0.0, 1.0) : 0.5;
	// Ornières : deux bandes lisses et plus claires là où passent les roues (posterisées, bord net).
	float orn = max(step(abs(lat - 0.27), 0.07), step(abs(lat - 0.73), 0.07));
	if (largeur > 3.0) c = mix(c, c * 1.07 + 0.008, orn * step(0.35, vnoise(vec2(uv.y * 0.35, lat * 4.0))));
	// Grain de gravillons : points peints clairs et sombres (≈ 12 cm), contraste net.
	vec2 gr = floor(q * 8.0);
	float hg = h21(gr + 5.0);
	if (hg > 0.955) c = c * 1.14 + 0.01;
	else if (hg < 0.045) c *= 0.84;
	// Taches d'huile : ellipses sombres au centre des voies.
	vec2 oc = floor(q / 6.0);
	if (h21(oc + 9.1) > 0.82) {
		vec2 o = vec2(h21(oc + 2.0), h21(oc + 4.0)) * 4.0 + 1.0;
		vec2 d = (mod(q, 6.0) - o) / vec2(0.9 + 0.5 * h21(oc + 7.0), 0.5);
		if (dot(d, d) < 1.0) c *= 0.8;
	}
	// Pièces de réfection : rectangles plus sombres, bord net, traits de scie.
	vec2 pc = floor(q / 9.0);
	float hp = h21(pc + 3.7);
	if (hp > 0.84) {
		vec2 o = vec2(h21(pc + 1.1), h21(pc + 2.2)) * 5.0;
		vec2 s = vec2(1.6 + 3.0 * h21(pc + 5.5), 1.0 + 2.0 * h21(pc + 6.6));
		vec2 l = abs(mod(q, 9.0) - o - s * 0.5);
		if (l.x < s.x * 0.5 && l.y < s.y * 0.5) {
			c *= 0.9;
			if (l.x > s.x * 0.5 - 0.06 || l.y > s.y * 0.5 - 0.06) c *= 0.78;
		}
	}
	// Fissures : plus nombreuses, traits francs, avec un second réseau fin.
	float f = fissure(q * 0.55);
	if (f < 0.022 && h21(floor(q * 0.55)) > 0.78) c *= 0.6;
	float f2 = fissure(q * 1.9 + 7.0);
	if (f2 < 0.03 && h21(floor(q * 1.9 + 7.0)) > 0.93) c *= 0.62;
	// Caniveau : bande plus sombre le long des deux bords, avec un liseré clair de bordure.
	if (largeur > 3.0) {
		float e = min(lat, 1.0 - lat) * largeur;
		if (e < 0.55) c *= 0.84;
		if (e < 0.12) c = c * 0.7;
		if (e > 0.55 && e < 0.66) c = c * 1.12 + 0.01;
	}
	// Marquages : ligne centrale pointillée et lignes de rive, usés par plaques.
	if (largeur > 4.4) {
		float dash = step(0.45, fract(uv.y / 7.0));
		float eps = 0.012 + 0.03 / largeur;
		float usure = step(0.22, vnoise(q * 2.4));                         // peinture écaillée par endroits
		if (abs(lat - 0.5) < eps && dash < 0.5) c = mix(c, vec3(0.95, 0.88, 0.62), 0.92 * usure);
		if (largeur > 5.6 && (lat < 0.035 || lat > 0.965)) c = mix(c, vec3(0.9, 0.88, 0.8), 0.7 * usure);
	}
	return c;
}

vec3 trottoir(vec3 base, vec2 uv) {
	vec2 q = wp.xz;
	vec2 cell = floor(q / vec2(1.0, 0.6));
	float t = h21(cell);
	vec3 c = base * (0.95 + 0.07 * poster(t, 3.0));                      // dalles de teintes légèrement différentes
	vec2 f = fract(q / vec2(1.0, 0.6));
	float joint = min(min(f.x, 1.0 - f.x) * 1.0, min(f.y, 1.0 - f.y) * 0.6);
	if (joint < 0.025) c *= 0.8;
	if (joint < 0.06 && h21(cell + 13.0) > 0.7) c = mix(c, c * vec3(0.7, 0.86, 0.6), 0.7);       // mousse dans les joints
	if (h21(floor(q * 5.0) + 3.0) > 0.94) c *= 0.86;                                                 // gravillons et taches
	float tache = vnoise(q * 0.9 + 4.0);
	c *= 0.93 + 0.07 * floor(tache * 3.0) / 2.0;                                                       // dalles salies par plages
	// Bordure de trottoir : liseré clair au bord de la chaussée.
	return c;
}

vec3 herbe(vec3 base) {
	vec2 q = wp.xz;
	float g = vnoise(q * 0.35) * 0.55 + vnoise(q * 1.7) * 0.45;
	vec3 c = base * (0.86 + 0.28 * poster(g, 3.0));                      // plages claires et sombres, bords francs
	// Brins peints : petits traits sombres et clairs sur un maillage de 0,45 m.
	vec2 cell = floor(q / 0.45);
	vec2 f = fract(q / 0.45) - 0.5;
	float h = h21(cell);
	if (h > 0.86 && abs(f.x + (h - 0.9) * 2.0) < 0.05 && abs(f.y) < 0.2) c *= 0.7;
	if (h < 0.1 && abs(f.x) < 0.05 && abs(f.y + 0.05) < 0.17) c = c * 1.18 + 0.03;
	// Touffes : petites étoiles de trois brins plus foncés, rares, avec un trait clair au centre.
	vec2 tc = floor(q / 1.7);
	if (h21(tc + 21.0) > 0.55) {
		vec2 o = vec2(h21(tc + 3.0), h21(tc + 4.0)) * 1.3 + 0.2;
		vec2 d = mod(q, 1.7) - o;
		float a = abs(d.x) * 0.9 + abs(d.y) * 0.5;
		if (abs(d.x) < 0.045 + 0.35 * max(d.y, 0.0) * 0.12 && d.y > 0.0 && d.y < 0.3) c *= 0.62;
		if (abs(d.x - 0.09) < 0.03 && d.y > 0.0 && d.y < 0.22) c *= 0.7;
		if (abs(d.x + 0.09) < 0.03 && d.y > 0.0 && d.y < 0.2) c = c * 1.25 + 0.03;
	}
	// Fleurs des champs : points blancs, jaunes ou rosés (pâquerettes, boutons-d'or) sur ~1 % du sol.
	vec2 fc = floor(q / 0.9);
	float hf = h21(fc + 71.0);
	if (hf > 0.965) {
		vec2 d = mod(q, 0.9) - vec2(h21(fc + 1.0), h21(fc + 2.0)) * 0.6 - 0.15;
		if (dot(d, d) < 0.0016) {
			vec3 fl = hf > 0.985 ? vec3(0.98, 0.95, 0.88) : (hf > 0.975 ? vec3(0.96, 0.82, 0.2) : vec3(0.92, 0.55, 0.62));
			c = fl;
		}
	}
	return c;
}

vec3 paves(vec3 base) {
	vec2 q = wp.xz / 0.32;
	float row = floor(q.y);
	q.x += mod(row, 2.0) * 0.5;
	vec2 cell = floor(q);
	vec2 f = fract(q);
	vec3 c = base * (0.88 + 0.2 * poster(h21(cell), 3.0));
	if (min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) < 0.07) c *= 0.62;
	return c;
}

vec3 gravier(vec3 base) {
	vec2 q = wp.xz;
	vec3 c = base * (0.9 + 0.16 * poster(vnoise(q * 1.5), 3.0));
	if (h21(floor(q * 7.0)) > 0.9) c *= 0.74;
	if (h21(floor(q * 7.0) + 9.0) > 0.93) c = c * 1.15;
	return c;
}

void fragment() {
	vec3 c = couleur.rgb;
	vec3 d = c;
	if (motif == 0) d = asphalte(c, UV);
	else if (motif == 1) d = trottoir(c, UV);
	else if (motif == 2) d = herbe(c);
	else if (motif == 3) d = paves(c);
	else d = gravier(c);
	ALBEDO = mix(c, d, details);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float p = toon_palier(ndl, ATTENUATION, seuil_mi_teinte, seuil_plein, mi_teinte_force);
	DIFFUSE_LIGHT += LIGHT_COLOR * gain * p * toon_hachure(FRAGCOORD, p);
}
