// Frouch City — balancement des feuillages au vent. Le pied (sous 1 m) reste fixe, la cime oscille ; la phase dépend de l'origine
// de chaque instance (MODEL_MATRIX[3]) : les arbres d'un même alignement ne balancent pas ensemble.
// Le corps et son contour appellent la même fonction avec le même sommet : ils restent parfaitement collés.
vec3 vent_deplacement(vec3 v, vec3 origine, float force, float t) {
	float h = max(v.y - 1.0, 0.0);
	float ph = origine.x * 0.21 + origine.z * 0.17;
	float x = sin(t * 1.3 + ph) + 0.5 * sin(t * 2.9 + ph * 1.7);
	float z = 0.7 * cos(t * 1.1 + ph * 0.8);
	return vec3(x, 0.0, z) * force * 0.03 * h;
}
