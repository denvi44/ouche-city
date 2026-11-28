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
	if (tissu > 0.0) {
		// Sergé : fines diagonales (8 mm) dans le repère local, effacées dès qu'un pixel couvre une rayure (pas de moirage).
		float d = (lpos.x + lpos.z) * 0.7 + lpos.y;
		float aa = fwidth(d) * 125.0;
		float trame = step(0.5, fract(d * 125.0)) * (1.0 - smoothstep(0.35, 0.8, aa));
		c *= 1.0 - 0.05 * trame * tissu;
		// Dessous des formes (bas des manches, du buste, des jambes de pantalon) : un ton plus sombre, en palier franc.
		c *= 1.0 - 0.1 * tissu * step(0.45, -normalize(wnrm).y);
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
