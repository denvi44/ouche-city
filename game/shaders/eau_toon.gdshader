// Eau « toon » de Frouch City.
// Basé sur « Stylized Toon Water » de Renka (https://renka-exe.itch.io/), licence MIT (texte : LICENSES/MIT-RenkaToonWater.txt).
// Modifications : renommé ; suppression de la texture d'écran (paramètre see_through), inutile ici et coûteuse (copie du tampon d'écran à chaque image).
// Les paramètres de notre palette sont dans game/assets/materials/eau.tres. Rendu Forward+ : la mousse de rive lit le tampon de profondeur.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_toon, specular_toon;

// =====================================================================
//  Stylized Toon Water - toon ocean com malha de espuma celular orgânica
//  Godot 4.7 / Forward+
// =====================================================================

group_uniforms Ocean_Colors;
uniform vec4 shallow_color : source_color = vec4(0.03, 0.40, 0.86, 1.0); // Azul costeiro
uniform vec4 deep_color : source_color = vec4(0.01, 0.26, 0.72, 1.0);    // Azul mar profundo
uniform float depth_distance : hint_range(0.05, 10.0, 0.05) = 0.6;       // Profundidade onde chega no azul fundo
uniform int color_bands : hint_range(0, 5, 1) = 0;                       // 0 = gradiente suave, 1+ = degraus cel-shaded

group_uniforms Foam_Cells;
uniform vec4 foam_web_color : source_color = vec4(0.93, 0.97, 1.0, 1.0); // Branco levemente azulado
uniform float foam_cell_size : hint_range(0.2, 6.0, 0.05) = 1.5;          // Tamanho médio da célula em metros
uniform vec2 foam_stretch = vec2(1.0, 1.35);                              // Alonga as células (bolhas)
uniform float foam_line_width : hint_range(0.005, 0.2, 0.001) = 0.022;    // Espessura da linha (unidades de célula)
uniform float foam_corner_round : hint_range(0.005, 0.2, 0.005) = 0.08;   // Arredonda cantos / engrossa junções
uniform float foam_width_variation : hint_range(0.0, 1.0, 0.05) = 0.55;   // Linhas mais finas/grossas ao longo do traço
uniform float foam_web_speed : hint_range(0.0, 1.0, 0.01) = 0.05;         // Deriva da malha pelo mar
uniform float foam_cell_wobble : hint_range(0.0, 0.45, 0.01) = 0.40;      // Irregularidade/movimento dos pontos das células

group_uniforms Foam_Shape;
uniform float foam_web_distortion : hint_range(0.0, 1.0, 0.01) = 0.30;    // Curvatura grande (entorta a malha toda)
uniform float foam_warp_scale : hint_range(0.1, 3.0, 0.05) = 0.5;         // Frequência da curvatura grande
uniform float foam_bend : hint_range(0.0, 0.3, 0.005) = 0.07;             // Curvatura fina: elimina trechos retos dentro das células
uniform float foam_bend_scale : hint_range(0.5, 6.0, 0.1) = 1.8;          // Frequência da curvatura fina
uniform float foam_edge_wiggle : hint_range(0.0, 0.06, 0.001) = 0.012;    // Serrilhado orgânico do contorno
uniform float foam_edge_wiggle_scale : hint_range(1.0, 30.0, 0.5) = 7.0;  // Frequência do serrilhado
uniform float foam_inner_band : hint_range(0.0, 0.5, 0.01) = 0.10;        // Faixa mais escura dentro da célula
uniform float foam_inner_glow : hint_range(0.0, 0.5, 0.01) = 0.04;        // Clareia a água junto das linhas

group_uniforms Shore_Foam;
uniform vec4 shore_foam_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);  // Espuma sólida no contato
uniform float shore_foam_width : hint_range(0.02, 1.5, 0.01) = 0.16;      // Largura (em profundidade)
uniform float shore_foam_wobble : hint_range(0.0, 0.3, 0.005) = 0.06;     // Quebra o contorno low-poly das pedras
uniform float shore_ripple_count : hint_range(0.0, 6.0, 0.5) = 0.0;       // Anéis de onda em volta (0 = desligado)

group_uniforms Wave_Motion;
uniform float wave_height : hint_range(0.0, 0.2, 0.005) = 0.024;
uniform float wave_speed : hint_range(0.1, 4.0, 0.1) = 1.0;

group_uniforms Specular_and_Fresnel;
uniform float toon_specular_strength : hint_range(0.0, 2.0, 0.05) = 0.0; // 0.0 = desligado (mar puro, sem mancha gigante de reflexo)
uniform float toon_specular_size : hint_range(0.95, 0.9999, 0.0005) = 0.998;
uniform vec3 fresnel_tint : source_color = vec3(0.40, 0.72, 0.95);
uniform float fresnel_power : hint_range(1.0, 8.0, 0.1) = 4.2;

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;

// ---------------------------------------------------------------------
// Ruído
// ---------------------------------------------------------------------

// Hashes sem sin() (Dave Hoskins): estáveis em qualquer GPU
vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

// Gradient noise com interpolação quíntica (C2 contínua): sem vincos de grade
// ao usar como domain warp. Retorna aprox. [-1, 1].
float gnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	vec2 ga = hash22(i) * 2.0 - 1.0;
	vec2 gb = hash22(i + vec2(1.0, 0.0)) * 2.0 - 1.0;
	vec2 gc = hash22(i + vec2(0.0, 1.0)) * 2.0 - 1.0;
	vec2 gd = hash22(i + vec2(1.0, 1.0)) * 2.0 - 1.0;
	float va = dot(ga, f);
	float vb = dot(gb, f - vec2(1.0, 0.0));
	float vc = dot(gc, f - vec2(0.0, 1.0));
	float vd = dot(gd, f - vec2(1.0, 1.0));
	return 1.6 * mix(mix(va, vb, u.x), mix(vc, vd, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 3; i++) {
		v += amp * gnoise(p);
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.02 + vec2(1.7, 9.2); // rotação quebra alinhamento de grade
		amp *= 0.5;
	}
	return v / 0.875;
}

// ---------------------------------------------------------------------
// Voronoi com bordas arredondadas
// ---------------------------------------------------------------------

vec2 cell_point(vec2 cell, float t) {
	vec2 h = hash22(cell);
	return 0.5 + foam_cell_wobble * sin(t + 6.2831853 * h);
}

// Passo 1: ponto mais próximo. Passo 2: distância a cada bissetriz vizinha
// combinada com smooth-min -> cantos arredondados e junções mais grossas.
float rounded_cell_border(vec2 x, float t, float k) {
	vec2 n = floor(x);
	vec2 f = fract(x);

	vec2 mg = vec2(0.0);
	vec2 mr = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + cell_point(n + g, t) - f;
			float d = dot(r, r);
			if (d < md) {
				md = d;
				mr = r;
				mg = g;
			}
		}
	}

	float acc = 0.0;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 g = mg + vec2(float(i), float(j));
			vec2 r = g + cell_point(n + g, t) - f;
			vec2 diff = r - mr;
			float l2 = dot(diff, diff);
			if (l2 > 0.00001) {
				float e = dot(0.5 * (mr + r), diff * inversesqrt(l2));
				acc += exp(-max(e, 0.0) / k);
			}
		}
	}
	return -k * log(max(acc, 1e-6));
}

// Máscara com anti-aliasing analítico: 1 onde value < edge
float aa_below(float value, float edge) {
	float w = clamp(fwidth(value), 0.0005, 0.08); // clamp evita "estouros" em descontinuidades
	return 1.0 - smoothstep(edge - w, edge + w, value);
}

vec3 reconstruct_view_pos(vec2 uv, float raw_depth, mat4 inv_proj) {
	vec4 clip = vec4(uv * 2.0 - 1.0, raw_depth, 1.0);
	vec4 view = inv_proj * clip;
	return view.xyz / view.w;
}

// ---------------------------------------------------------------------

void vertex() {
	float t = TIME * wave_speed;
	float w1 = sin(VERTEX.x * 0.85 + t) * cos(VERTEX.z * 0.65 + t * 0.8);
	float w2 = sin(VERTEX.x * 1.6 - t * 0.65 + VERTEX.z * 1.3) * 0.3;
	VERTEX.y += (w1 + w2) * wave_height;
}

void fragment() {
	// 1. Profundidade da água sob o pixel
	float raw_depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec3 view_pos = reconstruct_view_pos(SCREEN_UV, raw_depth, INV_PROJECTION_MATRIX);
	vec3 world_pos = (INV_VIEW_MATRIX * vec4(view_pos, 1.0)).xyz;
	vec3 surface_world_pos = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;

	float vert_depth = max(0.0, surface_world_pos.y - world_pos.y);
	float ray_depth = max(0.0, VERTEX.z - view_pos.z);
	float water_depth = mix(vert_depth, ray_depth, 0.3);

	// Ruído de mundo usado para quebrar os contornos low-poly vindos da profundidade
	vec2 shore_uv = surface_world_pos.xz * 2.2;
	float shore_noise = gnoise(shore_uv + vec2(TIME * 0.2, -TIME * 0.15)) * 0.6 + gnoise(shore_uv * 2.7) * 0.4;
	float soft_depth = max(0.0, water_depth + shore_noise * shore_foam_wobble);

	// 2. Cor da água: gradiente suave (ou degraus anti-aliased)
	float depth_norm = clamp(soft_depth / depth_distance, 0.0, 1.0);
	depth_norm = 1.0 - exp(-depth_norm * 3.0);
	if (color_bands > 0) {
		float bands = float(color_bands);
		float x = depth_norm * bands;
		float fw = max(fwidth(x), 0.001);
		float stepped = floor(x) + smoothstep(1.0 - fw, 1.0, fract(x));
		depth_norm = clamp(stepped / bands, 0.0, 1.0);
	}
	vec3 base_water = mix(shallow_color.rgb, deep_color.rgb, depth_norm);


	// 3. Malha de espuma
	vec2 p = surface_world_pos.xz / (foam_cell_size * foam_stretch);
	p += vec2(TIME * foam_web_speed, TIME * foam_web_speed * 0.6);

	// Curvatura grande: entorta a malha toda
	float wt = TIME * 0.06;
	vec2 wp = p * foam_warp_scale;
	vec2 warp = vec2(
		fbm(wp + vec2(wt, -wt * 0.7)),
		fbm(wp + vec2(5.2, 1.3) - vec2(wt * 0.8, wt))
	) * foam_web_distortion;

	// Curvatura fina: dobra cada segmento por dentro da célula (adeus retas)
	vec2 bp = (p + warp) * foam_bend_scale;
	vec2 bend = vec2(
		gnoise(bp + vec2(3.7, -wt)),
		gnoise(bp + vec2(-8.1, 2.9 + wt))
	) * foam_bend;

	vec2 q = p + warp + bend;
	float border = rounded_cell_border(q, TIME * 0.5, foam_corner_round);

	// Serrilhado orgânico do contorno (duas oitavas suaves, sem grade)
	vec2 wig_p = q * foam_edge_wiggle_scale;
	float wiggle = gnoise(wig_p + vec2(TIME * 0.15, 0.0)) * 0.65 + gnoise(wig_p * 2.3 - vec2(0.0, TIME * 0.2)) * 0.35;
	border += wiggle * foam_edge_wiggle;

	// Espessura variando ao longo das linhas
	float width_noise = gnoise(p * 0.8 + vec2(3.1, 7.4)) * 0.5 + 0.5;
	float line_w = foam_line_width * mix(1.0, mix(0.35, 1.6, width_noise), foam_width_variation);

	float web_foam_mask = aa_below(border, line_w);
	// Linhas mais finas que um pixel ao longe: atenua em vez de cintilar
	float px = clamp(fwidth(border), 0.0005, 0.08);
	web_foam_mask *= clamp(line_w / (px * 1.5), 0.0, 1.0);
	// Some suavemente na água muito rasa
	web_foam_mask *= smoothstep(0.04, 0.25, soft_depth);

	// Brilho junto das linhas + faixa interna escura (ambos anti-aliased)
	float near_line = 1.0 - smoothstep(line_w, line_w + 0.08, border);
	base_water += vec3(0.06, 0.10, 0.12) * near_line * (foam_inner_glow / 0.12);
	float band_in = (1.0 - aa_below(border, line_w + 0.06)) * aa_below(border, line_w + 0.12);
	base_water *= 1.0 - band_in * foam_inner_band;

	// 4. Espuma de contato com pedras e praia (anti-aliased, contorno orgânico)
	float shore_foam = aa_below(soft_depth, shore_foam_width);
	if (shore_ripple_count > 0.0) {
		float ring_d = soft_depth - shore_foam_width;
		float ring = sin(ring_d * shore_ripple_count * 14.0 - TIME * 3.6) * 0.5 + 0.5;
		float ring_mask = (1.0 - aa_below(ring, 0.86)) * (1.0 - smoothstep(0.0, shore_foam_width * 2.0, ring_d)) * step(0.0, ring_d);
		shore_foam = max(shore_foam, ring_mask);
	}

	// 5. Fresnel sutil
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), fresnel_power);
	base_water = mix(base_water, fresnel_tint, fresnel * 0.35);

	// 6. Composição
	vec3 final_color = mix(base_water, foam_web_color.rgb, web_foam_mask * foam_web_color.a);
	final_color = mix(final_color, shore_foam_color.rgb, shore_foam * shore_foam_color.a);

	ALBEDO = final_color;
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}

void light() {
	float NdotL = dot(NORMAL, LIGHT);
	float toon_diffuse = smoothstep(-0.02, 0.05, NdotL) * 0.3 + 0.7;

	DIFFUSE_LIGHT += LIGHT_COLOR * ALBEDO * toon_diffuse * ATTENUATION;

	if (toon_specular_strength > 0.0) {
		vec3 H = normalize(VIEW + LIGHT);
		float NdotH = dot(NORMAL, H);
		float toon_spec = smoothstep(toon_specular_size - 0.0005, toon_specular_size + 0.0005, NdotH);
		SPECULAR_LIGHT += LIGHT_COLOR * toon_spec * toon_specular_strength * ATTENUATION;
	}
}
