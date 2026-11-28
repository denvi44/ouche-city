// Frouch City — boue du circuit de motocross de la course de tracteurs (mission 11) : cel-shading à paliers, couleur par sommet
// (COLOR.rgb = teinte de la boue : ornières sombres, talus plus secs, bords qui reverdissent ; COLOR.a = humidité), taches de boue posterisées
// et mottes calculées dans le repère du monde (identiques sur tous les pairs, sous Vulkan comme Metal). Les zones mouillées prennent un reflet peint.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

#include "res://shaders/toon_bandes.gdshaderinc"

uniform float seuil_mi_teinte : hint_range(-1.0, 1.0) = 0.02;
uniform float seuil_plein : hint_range(-1.0, 1.0) = 0.5;
uniform float gain : hint_range(0.0, 2.0) = 0.6;
uniform float mi_teinte_force : hint_range(0.0, 1.0) = 0.56;
uniform float reflet_force : hint_range(0.0, 1.0) = 0.55;
uniform float reflet_taille : hint_range(0.0, 0.2) = 0.06;
// 0 : aplat uni (option d'accessibilité « sols simples »)
uniform float details : hint_range(0.0, 1.0) = 1.0;

varying vec3 wp;
varying float mouille;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mouille = COLOR.a;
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

void fragment() {
	vec3 c = COLOR.rgb;
	float n = vnoise(wp.xz * 0.32) * 0.6 + vnoise(wp.xz * 1.1 + 7.0) * 0.4;
	c *= mix(1.0, 0.86 + 0.24 * floor(n * 4.0) / 4.0, details);                   // grandes taches de boue, en aplats
	float motte = step(0.83, vnoise(wp.xz * 3.6 + 31.0)) * details;                 // mottes de terre et traces de crampons
	c = mix(c, c * 0.68, motte * 0.7);
	float flaque = step(0.78, vnoise(wp.xz * 0.9 + 13.0)) * smoothstep(0.35, 0.6, COLOR.a) * details;   // reflets d'eau dans les creux mouillés
	c = mix(c, c * 0.8 + vec3(0.03, 0.03, 0.04), flaque);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float p = toon_palier(ndl, ATTENUATION, seuil_mi_teinte, seuil_plein, mi_teinte_force);
	vec3 direct = LIGHT_COLOR * gain * p * toon_hachure(FRAGCOORD, p);
	vec3 h = normalize(LIGHT + VIEW);
	float spec = smoothstep(1.0 - reflet_taille - 0.005, 1.0 - reflet_taille + 0.005, dot(NORMAL, h)) * reflet_force * smoothstep(0.3, 0.8, mouille) * step(0.5, ATTENUATION);
	DIFFUSE_LIGHT += direct + LIGHT_COLOR * spec / max(ALBEDO.r + ALBEDO.g + ALBEDO.b, 0.3) * 1.2;
}
