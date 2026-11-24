class_name MapIcons
extends RefCounted
## Icônes de la grande carte, dans l'esprit des cartes d'open world : un médaillon rond coloré (selon la catégorie) à liseré sombre et un pictogramme blanc.
## Tout est dessiné en primitives (aucun fichier image), à la taille `r` (rayon du médaillon en pixels).

const INK := Color(0.08, 0.07, 0.1)
const WHITE := Color(1, 1, 1)


static func draw(ci: CanvasItem, icon: String, c: Vector2, r: float) -> void:
	var col: Color = MapData.ICON_COLOR.get(icon, Color(0.5, 0.5, 0.5))
	ci.draw_circle(c, r + 2.0, INK)
	ci.draw_circle(c, r, col)
	ci.draw_arc(c, r - 1.0, 0.0, TAU, 20, col.lightened(0.35), 1.2)
	var u := r / 10.0                     # unité : le pictogramme est dessiné sur une grille de 20 × 20
	match icon:
		"objectif":
			_poly(ci, c, u, [[0, -8], [2.2, -2.6], [8, -2.2], [3.5, 1.4], [5, 7], [0, 3.8], [-5, 7], [-3.5, 1.4], [-8, -2.2], [-2.2, -2.6]])
		"mairie":
			_poly(ci, c, u, [[-7, -2], [0, -7], [7, -2]])
			for x in [-5, -1.5, 2, 5.5]:
				ci.draw_rect(Rect2(c + Vector2(x - 0.8, -1.0) * u, Vector2(1.6, 6.0) * u), WHITE)
			ci.draw_rect(Rect2(c + Vector2(-7, 5.5) * u, Vector2(14, 1.8) * u), WHITE)
		"ecole":
			_poly(ci, c, u, [[0, -6], [8, -2], [0, 2], [-8, -2]])
			ci.draw_rect(Rect2(c + Vector2(-4, 1) * u, Vector2(8, 4) * u), WHITE)
			ci.draw_line(c + Vector2(7, -2) * u, c + Vector2(7, 5) * u, WHITE, 1.5)
		"hopital":
			ci.draw_rect(Rect2(c + Vector2(-2.2, -7) * u, Vector2(4.4, 14) * u), WHITE)
			ci.draw_rect(Rect2(c + Vector2(-7, -2.2) * u, Vector2(14, 4.4) * u), WHITE)
		"pharmacie":
			ci.draw_rect(Rect2(c + Vector2(-2, -6) * u, Vector2(4, 12) * u), WHITE)
			ci.draw_rect(Rect2(c + Vector2(-6, -2) * u, Vector2(12, 4) * u), WHITE)
		"eglise":
			ci.draw_rect(Rect2(c + Vector2(-1.5, -7) * u, Vector2(3, 14) * u), WHITE)
			ci.draw_rect(Rect2(c + Vector2(-5, -3.5) * u, Vector2(10, 3) * u), WHITE)
		"donjon":
			ci.draw_rect(Rect2(c + Vector2(-5, -2) * u, Vector2(10, 9) * u), WHITE)
			for x in [-5, -1.5, 2]:
				ci.draw_rect(Rect2(c + Vector2(x, -6) * u, Vector2(3, 4) * u), WHITE)
		"gare":
			ci.draw_rect(Rect2(c + Vector2(-6, -7) * u, Vector2(12, 11) * u), WHITE)
			for x in [-4, 0.5]:
				ci.draw_rect(Rect2(c + Vector2(x, -5) * u, Vector2(3.5, 4) * u), col)
			ci.draw_circle(c + Vector2(-3.5, 6.3) * u, 1.7 * u, WHITE)
			ci.draw_circle(c + Vector2(3.5, 6.3) * u, 1.7 * u, WHITE)
		"rail":
			ci.draw_line(c + Vector2(-6, -6) * u, c + Vector2(6, 6) * u, WHITE, 2.5)
			ci.draw_line(c + Vector2(6, -6) * u, c + Vector2(-6, 6) * u, WHITE, 2.5)
		"stade":
			ci.draw_rect(Rect2(c + Vector2(-8, -5) * u, Vector2(16, 10) * u), WHITE, false, 1.6)
			ci.draw_line(c + Vector2(0, -5) * u, c + Vector2(0, 5) * u, WHITE, 1.4)
			ci.draw_arc(c, 2.6 * u, 0.0, TAU, 14, WHITE, 1.4)
		"garage", "casse":
			ci.draw_rect(Rect2(c + Vector2(-7, -1) * u, Vector2(14, 5) * u), WHITE)
			_poly(ci, c, u, [[-4, -1], [-2.5, -5], [3, -5], [5, -1]])
			ci.draw_circle(c + Vector2(-4, 4.5) * u, 2.0 * u, INK)
			ci.draw_circle(c + Vector2(4, 4.5) * u, 2.0 * u, INK)
		"usine":
			ci.draw_rect(Rect2(c + Vector2(-7, -1) * u, Vector2(14, 8) * u), WHITE)
			ci.draw_rect(Rect2(c + Vector2(-5, -7) * u, Vector2(3, 6) * u), WHITE)
			ci.draw_rect(Rect2(c + Vector2(1, -5) * u, Vector2(3, 4) * u), WHITE)
		"carriere":
			_poly(ci, c, u, [[-8, 6], [-2, -5], [2, 1], [4, -2], [8, 6]])
		"supermarche":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-8, -6) * u, c + Vector2(-5, -6) * u, c + Vector2(-3, 3) * u, c + Vector2(5, 3) * u]), WHITE, 1.8)
			_poly(ci, c, u, [[-4.5, -3.5], [7, -3.5], [5, 1.5], [-3.5, 1.5]])
			ci.draw_circle(c + Vector2(-2, 6) * u, 1.3 * u, WHITE)
			ci.draw_circle(c + Vector2(4, 6) * u, 1.3 * u, WHITE)
		"commerce":
			_poly(ci, c, u, [[-6, -3], [6, -3], [7, 7], [-7, 7]])
			ci.draw_arc(c + Vector2(0, -3) * u, 3.0 * u, PI, TAU, 10, WHITE, 1.6)
		"pain":
			ci.draw_set_transform(c, -0.5, Vector2.ONE)
			_poly(ci, Vector2.ZERO, u, [[-8, -2.5], [-5, -4], [5, -4], [8, -2.5], [8, 2.5], [5, 4], [-5, 4], [-8, 2.5]])
			for x in [-3.5, 0, 3.5]:
				ci.draw_line(Vector2(x, -3) * u, Vector2(x, 3) * u, col, 1.4)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"cafe":
			_poly(ci, c, u, [[-5, -3], [4, -3], [3, 5], [-4, 5]])
			ci.draw_arc(c + Vector2(5, 0.5) * u, 2.5 * u, -PI / 2.0, PI / 2.0, 8, WHITE, 1.6)
			ci.draw_line(c + Vector2(-2, -4) * u, c + Vector2(-1, -7) * u, WHITE, 1.2)
			ci.draw_line(c + Vector2(1, -4) * u, c + Vector2(2, -7) * u, WHITE, 1.2)
		"banque":
			ci.draw_string(ThemeDB.fallback_font, c + Vector2(-5.5, 5.5) * u, "€", HORIZONTAL_ALIGNMENT_LEFT, -1, int(15.0 * u), WHITE)
		"wc":
			ci.draw_string(ThemeDB.fallback_font, c + Vector2(-7.5, 4.5) * u, "WC", HORIZONTAL_ALIGNMENT_LEFT, -1, int(11.0 * u), WHITE)
		"mare":
			ci.draw_arc(c + Vector2(-1, 1) * u, 5.0 * u, 0.0, TAU, 12, WHITE, 1.8)
			ci.draw_arc(c + Vector2(-1, 1) * u, 1.8 * u, 0.0, TAU, 8, WHITE, 1.4)
			_poly(ci, c, u, [[4, -6], [8, -4], [4, -3]])
		"ferme":
			ci.draw_circle(c + Vector2(-1, 2) * u, 5.0 * u, WHITE)
			ci.draw_circle(c + Vector2(4, -3) * u, 2.6 * u, WHITE)
			_poly(ci, c, u, [[6, -4], [9, -3], [6, -2]])
			_poly(ci, c, u, [[3, -7], [4, -9], [5, -7]])
		"maison":
			_poly(ci, c, u, [[-8, -1], [0, -8], [8, -1]])
			ci.draw_rect(Rect2(c + Vector2(-5.5, -1) * u, Vector2(11, 8) * u), WHITE)
			ci.draw_rect(Rect2(c + Vector2(-1.2, 2.5) * u, Vector2(2.4, 4.5) * u), col)
		"fete":
			ci.draw_line(c + Vector2(-8, -4) * u, c + Vector2(8, -4) * u, WHITE, 1.4)
			for x in [-6, -1.5, 3]:
				_poly(ci, c, u, [[x, -4], [x + 3.5, -4], [x + 1.75, 2]])
			ci.draw_line(c + Vector2(-7, -4) * u, c + Vector2(-7, 7) * u, WHITE, 1.4)
		_:
			ci.draw_circle(c, 3.0 * u, WHITE)


static func _poly(ci: CanvasItem, c: Vector2, u: float, pts: Array) -> void:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + Vector2(float(p[0]), float(p[1])) * u)
	ci.draw_colored_polygon(out, WHITE)
