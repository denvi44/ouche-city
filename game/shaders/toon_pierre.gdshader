// Frouch City — pierre de taille peinte (agent 03), pour les édifices (église d'abord).
// Même éclairage que toon.gdshader (3 paliers, ombres dures, rim) ; seule la couleur d'aplat change :
//  - appareil de pierre en assises décalées, calculé en coordonnées monde (aucune texture image) ;
//  - chaque bloc a sa valeur et une très légère dérive chaude / froide, comme une touche de pinceau ;
//  - joints peints un ton plus sombre, arête haute de chaque bloc un ton plus clair (pierre usée) ;
//  - salissure peinte au pied du mur (remontées d'eau), en aplat dégradé par paliers.
// Le motif s'efface avec la distance (fwidth) : pas de moirage, et de loin on retrouve l'aplat du style guide.
// Identique sous Vulkan (Windows) et Metal (macOS).
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

#include "res://shaders/toon_bandes.gdshaderinc"

uniform vec4 couleur : source_color = vec4(0.84, 0.8, 0.7, 1.0);
uniform float seuil_mi_teinte : hint_range(-1.0, 1.0) = 0.02;
uniform float seuil_plein : hint_range(-1.0, 1.0) = 0.5;
uniform float mi_teinte_force : hint_range(0.0, 1.0) = 0.56;
uniform float gain : hint_range(0.0, 2.0) = 0.6;
uniform float rim_force : hint_range(0.0, 1.0) = 0.22;
uniform float rim_largeur : hint_range(0.0, 1.0) = 0.3;

// Appareil : hauteur d'une assise et longueur moyenne d'un bloc (m).
uniform float assise : hint_range(0.1, 2.0) = 0.42;
uniform float longueur : hint_range(0.1, 3.0) = 0.95;
// Largeur du joint (m) et assombrissement du joint (0 = invisible, négatif = joint clair).
uniform float joint : hint_range(0.0, 0.1) = 0.028;
uniform float joint_sombre : hint_range(-0.6, 1.0) = 0.24;   // négatif : mortier plus clair (brique)
// Écart de valeur d'un bloc à l'autre (± fraction de l'aplat).
uniform float variation : hint_range(0.0, 0.3) = 0.07;
// Salissure du pied de mur : hauteur (m, depuis l'origine du modèle) et force.
uniform float salissure_h : hint_range(0.0, 5.0) = 1.6;
uniform float salissure : hint_range(0.0, 0.5) = 0.12;

varying vec3 wpos;
varying vec3 wnrm;
varying float hauteur;

float pr_h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	hauteur = VERTEX.y;
}

void fragment() {
	vec3 n = abs(wnrm);
	// Plan du mur : abscisse horizontale le long de la face, ordonnée = hauteur. Faces horizontales : dalles carrées.
	vec2 m;
	float rang_h = assise;
	if (n.y > 0.7) {
		m = wpos.xz;
		rang_h = longueur;
	} else if (n.x > n.z) {
		m = vec2(wpos.z, wpos.y);
	} else {
		m = vec2(wpos.x, wpos.y);
	}
	float rang = floor(m.y / rang_h);
	// Assises décalées d'un demi-bloc, avec un petit écart propre à chaque assise : l'appareil n'a pas l'air tiré à la règle.
	float decal = mod(rang, 2.0) * 0.5 + (pr_h(vec2(rang, 3.7)) - 0.5) * 0.3;
	float u = m.x / longueur + decal;
	float col = floor(u);
	float fu = fract(u);
	float fv = fract(m.y / rang_h);
	float dj = min(min(fu, 1.0 - fu) * longueur, min(fv, 1.0 - fv) * rang_h);
	// Anti-crénelage et fondu de loin : quand un pixel couvre plus que le joint, le motif s'efface vers l'aplat.
	float aa = max(fwidth(m.x), fwidth(m.y));
	float pres = 1.0 - smoothstep(joint * 0.6, joint * 2.5, aa);
	float j = 1.0 - smoothstep(joint - aa, joint + aa, dj);
	float bloc = pr_h(vec2(col, rang));
	vec3 c = couleur.rgb * (1.0 + (bloc - 0.5) * 2.0 * variation * pres);
	// Dérive chaude / froide (très légère) : la pierre n'est jamais d'un seul gris.
	c *= mix(vec3(1.0), mix(vec3(1.03, 1.0, 0.95), vec3(0.97, 0.99, 1.03), pr_h(vec2(col * 1.7, rang + 9.1))), pres);
	// Arête haute de chaque bloc, juste sous le joint : touche claire (faces verticales seulement).
	float arete = step(n.y, 0.7) * (1.0 - smoothstep(joint + 0.03 - aa, joint + 0.03 + aa, (1.0 - fv) * rang_h)) * (1.0 - j);
	c *= 1.0 + 0.07 * arete * pres;
	c *= 1.0 - joint_sombre * j * pres;
	// Salissure du pied de mur, en deux paliers francs (pas de dégradé photo).
	float sal = step(hauteur, salissure_h) * 0.5 + step(hauteur, salissure_h * 0.45) * 0.5;
	c *= 1.0 - salissure * sal * step(n.y, 0.7);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float p = toon_palier(ndl, ATTENUATION, seuil_mi_teinte, seuil_plein, mi_teinte_force);
	vec3 direct = LIGHT_COLOR * gain * p * toon_hachure(FRAGCOORD, p);
	float bord = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(1.0 - rim_largeur - 0.01, 1.0 - rim_largeur + 0.01, bord) * smoothstep(-0.1, 0.3, ndl) * rim_force;
	DIFFUSE_LIGHT += direct + LIGHT_COLOR * rim;
}
