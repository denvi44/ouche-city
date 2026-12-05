class_name PopStyle
extends RefCounted
## Style « bande dessinée pop-art » (variante B validée) : contour d'encre épais, aplat de couleur, trame de points (halftone)
## et ombre portée dure décalée en bas à droite. Les boîtes sont des 9-patch générés au premier usage, puis mis en cache.

const INK := Color(0.078, 0.063, 0.118)          # #14101e
const YELLOW := Color(1.0, 0.882, 0.302)         # #ffe14d
const PINK := Color(0.878, 0.133, 0.373)         # #e0225f : rose un peu plus sombre que la maquette, pour garder un texte blanc lisible
const CYAN := Color(0.133, 0.827, 0.773)         # #22d3c5
const VIOLET := Color(0.165, 0.122, 0.302)       # #2a1f4d : fond sombre des barres de menu
const NIGHT := Color(0.114, 0.086, 0.212)        # #1d1636 : fond des panneaux
const PAPER := Color(1, 1, 1)

const FONT_TITLE := "res://assets/fonts/Bangers-Regular.ttf"      # Bangers, SIL OFL 1.1
const FONT_BODY := "res://assets/fonts/LilitaOne-Regular.ttf"     # Lilita One, SIL OFL 1.1

const SIZE := 48
const BORDER := 4
const SHADOW := 6
const PERIOD := 8.0

static var _cache := {}
static var _fonts := {}


static func font(path: String) -> Font:
	if not _fonts.has(path):
		_fonts[path] = load(path) if ResourceLoader.exists(path) else null
	return _fonts[path]


## Image 9-patch : boîte (contour + aplat + trame) avec l'ombre dure dans les SHADOW derniers pixels à droite et en bas.
static func make_image(fill: Color, dots: Color, edge: Color, shadow := true) -> Image:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var box := SIZE - SHADOW
	for y in SIZE:
		for x in SIZE:
			var c := Color(0, 0, 0, 0)
			var in_box := x < box and y < box
			var in_shadow := shadow and x >= SHADOW and y >= SHADOW and x < SIZE and y < SIZE and not in_box
			if in_shadow:
				c = INK
			if in_box:
				var border := x < BORDER or y < BORDER or x >= box - BORDER or y >= box - BORDER
				if border:
					c = edge
				else:
					c = fill
					if dots.a > 0.0:
						# Trame en quinconce : disque de rayon 1,9 px tous les PERIOD px, une rangée sur deux décalée.
						var row := int(floor(float(y) / PERIOD * 2.0))
						var ox := PERIOD * 0.5 if row % 2 == 1 else 0.0
						var cx := fmod(float(x) + ox, PERIOD) - PERIOD * 0.5
						var cy := fmod(float(y), PERIOD * 0.5) - PERIOD * 0.25
						var d := Vector2(cx, cy).length()
						var a := clampf(2.0 - d, 0.0, 1.0) * dots.a
						c = c.lerp(Color(dots.r, dots.g, dots.b), a)
				if border and edge.a < 1.0:
					c = edge
			img.set_pixel(x, y, c)
	return img


## Boîte pop-art. `margin_v` et `margin_h` : marges du contenu (sans compter le contour). `edge` : couleur du contour.
static func box(fill: Color, dots := Color(0, 0, 0, 0), margin_v := 8, margin_h := 16, edge := INK, shadow := true) -> StyleBoxTexture:
	var key := [fill, dots, edge, shadow]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(make_image(fill, dots, edge, shadow))
	var sb := StyleBoxTexture.new()
	sb.texture = _cache[key]
	sb.texture_margin_left = BORDER + 4
	sb.texture_margin_top = BORDER + 4
	sb.texture_margin_right = BORDER + 4 + (SHADOW if shadow else 0)
	sb.texture_margin_bottom = BORDER + 4 + (SHADOW if shadow else 0)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.content_margin_left = BORDER + margin_h
	sb.content_margin_top = BORDER + margin_v
	sb.content_margin_right = BORDER + margin_h + (SHADOW if shadow else 0)
	sb.content_margin_bottom = BORDER + margin_v + (SHADOW if shadow else 0)
	return sb


## Raccourcis : jaune (action, survol), rose (étiquette, appui), sombre (barres, panneaux), blanc (papier).
## Aucune trame de points derrière le texte (demande du 05/12 : illisible) : aplats unis, contour net, ombre dure. La trame reste réservée aux onomatopées.
const NO_DOTS := Color(0, 0, 0, 0)

static func yellow(mv := 8, mh := 16) -> StyleBoxTexture:
	return box(YELLOW, NO_DOTS, mv, mh)

static func pink(mv := 8, mh := 16) -> StyleBoxTexture:
	return box(PINK, NO_DOTS, mv, mh)

static func dark(mv := 8, mh := 16, alpha := 1.0) -> StyleBoxTexture:
	return box(Color(VIOLET, alpha), NO_DOTS, mv, mh, Color(1, 1, 1))

static func panel(mv := 22, mh := 26) -> StyleBoxTexture:
	return box(Color(NIGHT, 0.94), NO_DOTS, mv, mh, YELLOW)

static func paper(mv := 8, mh := 16) -> StyleBoxTexture:
	return box(PAPER, NO_DOTS, mv, mh)
