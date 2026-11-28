// Frouch City — contour « inverted hull » pour personnages et véhicules (agent 03).
// À utiliser en next_pass d'un matériau toon : on gonfle le maillage le long des normales
// et on n'affiche que les faces arrière, en aplat sombre.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;

uniform vec4 couleur_contour : source_color = vec4(0.12, 0.09, 0.08, 1.0);
// Épaisseur du contour en mètres (personnage : 0.025 ; véhicule : 0.04).
uniform float epaisseur : hint_range(0.0, 0.2) = 0.025;
// De près, le contour s'amincit (au plus `par_metre` × distance à la caméra) : en gros plan il gardait ses 3 cm et faisait « jouet ».
// De loin (au-delà de ~7 m pour un personnage) on retrouve l'épaisseur pleine.
uniform float par_metre : hint_range(0.0, 0.02) = 0.0045;

void vertex() {
	float dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * min(epaisseur, max(dist * par_metre, epaisseur * 0.3));
}

void fragment() {
	ALBEDO = couleur_contour.rgb;
}
