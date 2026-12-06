// Frouch City — toon shader de base (agent 03).
// Vrai cel-shading : 3 paliers nets, ombres portées dures, liseré de contre-jour (rim),
// reflet « peint » optionnel pour les surfaces vernies (véhicules). Aucune texture PBR.
// Identique sous Vulkan (Windows) et Metal (macOS).
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

#include "res://shaders/toon_bandes.gdshaderinc"
#include "res://shaders/vent.gdshaderinc"

// Couleur d'aplat principale.
uniform vec4 couleur : source_color = vec4(0.94, 0.89, 0.76, 1.0);
// Seuils des paliers sur N·L : au-dessus de « plein » = plein jour, au-dessus de « mi » = mi-teinte.
uniform float seuil_mi_teinte : hint_range(-1.0, 1.0) = 0.02;
uniform float seuil_plein : hint_range(-1.0, 1.0) = 0.5;
// Luminosité de la mi-teinte (1 = identique au plein jour).
uniform float mi_teinte_force : hint_range(0.0, 1.0) = 0.56;
// Gain global de la lumière directe (compense l'énergie du soleil).
uniform float gain : hint_range(0.0, 2.0) = 0.6;
// Rim light : liseré clair sur les bords tournés vers la lumière.
uniform float rim_force : hint_range(0.0, 1.0) = 0.22;
uniform float rim_largeur : hint_range(0.0, 1.0) = 0.3;
// Reflet peint (0 = aucun) : taille de la tache dure, 0.04 pour un véhicule.
uniform float reflet_force : hint_range(0.0, 1.0) = 0.0;
uniform float reflet_taille : hint_range(0.0, 0.2) = 0.05;

// Carreaux (veste à carreaux de Gégé) : 0 = uni ; sinon taille d'un carreau (m, repère local) et seconde couleur. Trois tons : fond, bande, croisement.
uniform float carreaux : hint_range(0.0, 0.3) = 0.0;
uniform vec4 couleur2 : source_color = vec4(0.1, 0.07, 0.06, 1.0);
varying vec3 lpos;
// Léopard (jupe de la Cindy) : 0 = uni ; sinon taille d'une tache (m, repère local). Fond `couleur`, anneau `couleur2`, cœur `couleur3`.
// Taches réparties sur une grille déformée qui fait le tour du vêtement en un nombre entier de cases (raccord invisible dans le dos).
uniform float leopard : hint_range(0.0, 0.3) = 0.0;
uniform vec4 couleur3 : source_color = vec4(0.6, 0.38, 0.18, 1.0);

vec2 leo_h2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Peau peinte (0 = non) : la frontière ombre / lumière se teinte de rouge chaud, comme le sang sous la peau
// qu'un peintre pose en une touche au bord de l'ombre. Reste un aplat : une bande, pas un dégradé.
uniform float peau : hint_range(0.0, 1.0) = 0.0;
// Tissu peint (0 = non) : trame en sergé visible de près seulement, et dessous des plis un ton plus sombre.
uniform float tissu : hint_range(0.0, 1.0) = 0.0;
varying vec3 wnrm;

// Balancement au vent (0 = aucun : tout le décor sauf les feuillages).
uniform float vent : hint_range(0.0, 2.0) = 0.0;

void vertex() {
	lpos = VERTEX;
	wnrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	if (vent > 0.0) {
		VERTEX += vent_deplacement(VERTEX, MODEL_MATRIX[3].xyz, vent, TIME);
	}
}

void fragment() {
	vec3 c = couleur.rgb;
	if (carreaux > 0.0) {
		float u = atan(lpos.x, lpos.z) * 18.0 / 6.2831853;        // 18 carreaux autour du corps : entier, donc le motif se raccorde dans le dos (pas de couture)
		float v = lpos.y / carreaux;
		float bande = step(0.5, fract(u)) + step(0.5, fract(v));   // 0 fond, 1 bande, 2 croisement
		c = mix(couleur.rgb, couleur2.rgb, bande * 0.5);
	}
	if (leopard > 0.0) {
		float n = max(floor(6.2831853 * 0.3 / leopard + 0.5), 3.0);         // cases autour du vêtement (entier, rayon de référence 30 cm)
		vec2 q = vec2((atan(lpos.x, lpos.z) / 6.2831853 + 0.5) * n, lpos.y / leopard);
		vec2 ic = floor(q);
		vec2 fc = fract(q);
		float best = 9.0;
		vec2 bo = vec2(0.0);
		float bid = 0.0;
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 o = vec2(float(i), float(j));
				vec2 cell = vec2(mod(ic.x + o.x, n), ic.y + o.y);
				vec2 h = leo_h2(cell);
				vec2 d = o + 0.2 + 0.6 * h - fc;
				float dd = length(d * vec2(1.0, 1.25));
				if (dd < best) { best = dd; bo = d; bid = h.x; }
			}
		}
		float rad = 0.27 + 0.1 * bid;
		// Anneau cassé en 3 ou 4 morceaux (angle autour du centre de la tache), cœur plus clair que l'anneau.
		float ang = atan(bo.y, bo.x) / 6.2831853 + bid * 3.0;
		float cassure = step(0.17, fract(ang * (3.0 + floor(bid * 2.0))));
		float anneau = step(best, rad) * step(rad * 0.58, best) * cassure;
		float coeur = step(best, rad * 0.58);
		c = mix(c, couleur3.rgb, coeur);
		c = mix(c, couleur2.rgb, anneau);
	}
	if (tissu > 0.0) {
		// Sergé : fines diagonales (11 mm) dans le repère local, effacées dès qu'un pixel couvre une rayure (pas de moirage).
		float d = (lpos.x + lpos.z) * 0.7 + lpos.y;
		float aa = fwidth(d) * 90.0;
		float trame = step(0.5, fract(d * 90.0)) * (1.0 - smoothstep(0.35, 0.8, aa));
		c *= 1.0 - 0.09 * trame * tissu;
		// Dessous des formes (bas des manches, du buste, des jambes de pantalon) : un ton plus sombre, en palier franc.
		c *= 1.0 - 0.15 * tissu * step(0.4, -normalize(wnrm).y);
		// Plis : bandes sombres franches en arcs irréguliers (une tous les ~10 cm), plus un second réseau de plis plus fins en travers.
		float pli_y = lpos.y / 0.10 + sin(lpos.x * 23.0 + lpos.z * 17.0) * 0.45;
		float pli = step(0.8, fract(pli_y)) * step(0.35, fract(sin(floor(pli_y) * 12.9898) * 43758.5453));
		float aap = 1.0 - smoothstep(0.35, 0.85, fwidth(pli_y) * 2.0);
		c *= 1.0 - 0.34 * pli * tissu * aap;
		// Reflet de pli : liseré clair juste au-dessus de chaque pli sombre.
		float lis = step(0.7, fract(pli_y)) * (1.0 - step(0.8, fract(pli_y))) * step(0.35, fract(sin(floor(pli_y) * 12.9898) * 43758.5453));
		c = mix(c, c * 1.18 + 0.02, lis * tissu * aap);
		// Côtes verticales (tricot, velours) : fines bandes régulières de 1,6 cm.
		float cote = step(0.5, fract(atan(lpos.x, lpos.z) * 40.0 / 6.2831853));
		c *= 1.0 - 0.07 * cote * tissu * (1.0 - smoothstep(0.3, 0.7, fwidth(atan(lpos.x, lpos.z)) * 6.0));
		// Surpiqûres : pointillé clair marqué, tous les 24 cm.
		float couture = step(0.9, fract(lpos.y / 0.24)) * step(0.5, fract((lpos.x + lpos.z) * 45.0));
		c = mix(c, c * 1.35 + 0.04, couture * tissu * (1.0 - smoothstep(0.3, 0.7, fwidth(lpos.y / 0.24) * 4.0)));
		// Usure : plages plus claires aux endroits frottés, par paliers nets.
		float us = floor(fract(sin(dot(floor(lpos.xy * 9.0), vec2(12.9, 78.2))) * 43758.5) * 6.0) / 6.0;
		c *= 1.0 + 0.08 * step(0.83, us) * tissu;
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float p = toon_palier(ndl, ATTENUATION, seuil_mi_teinte, seuil_plein, mi_teinte_force);
	vec3 direct = LIGHT_COLOR * gain * p * toon_hachure(FRAGCOORD, p);
	// Rim : bord de l'objet (N·V faible) du côté éclairé.
	float bord = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(1.0 - rim_largeur - 0.01, 1.0 - rim_largeur + 0.01, bord) * smoothstep(-0.1, 0.3, ndl) * rim_force;
	// Reflet : tache dure autour de la direction du demi-vecteur.
	vec3 h = normalize(LIGHT + VIEW);
	float spec = smoothstep(1.0 - reflet_taille - 0.005, 1.0 - reflet_taille + 0.005, dot(NORMAL, h)) * reflet_force * step(0.5, ATTENUATION);
	if (peau > 0.0) {
		// Bande chaude au bord de l'ombre (largeur 0,2 en N·L), coupée dans l'ombre portée.
		float bande = (1.0 - smoothstep(0.0, 0.2, abs(ndl - seuil_mi_teinte - 0.06))) * smoothstep(0.45, 0.55, ATTENUATION);
		direct += LIGHT_COLOR * gain * vec3(0.34, 0.08, 0.03) * bande * peau;
	}
	DIFFUSE_LIGHT += direct + LIGHT_COLOR * rim + LIGHT_COLOR * spec / max(ALBEDO.r + ALBEDO.g + ALBEDO.b, 0.3) * 1.5;
}
