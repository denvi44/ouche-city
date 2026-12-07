shader_type canvas_item;
// Lignes de vitesse façon BD : triangles blancs qui rayonnent depuis le centre, aplats nets (style pop-art du jeu).
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float aspect = 1.78;
uniform float t = 0.0;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(aspect, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	float n = 70.0;
	float slot = floor(t * 14.0);                 // les rayons « crépitent » à 14 images/s, comme dessinés à la main
	float cell = floor(a * n);
	float f = fract(a * n);
	float h = hash(cell + slot * 17.0);
	float live = step(0.35, h);                   // tous les rayons ne sont pas là
	float inner = mix(0.95, 0.40, intensity) + h * 0.22;
	float w = mix(0.10, 0.34, intensity) * (0.5 + h);
	// triangle : large vers le bord de l'écran, pointe vers le centre
	float spread = clamp((r - inner) / 0.45, 0.0, 1.0);
	float half_w = w * spread;
	float d = abs(f - 0.5);
	float m = live * step(d, half_w) * step(inner, r);
	COLOR = vec4(1.0, 1.0, 1.0, m * 0.88 * smoothstep(0.0, 0.25, intensity));
}
