class_name MissionNumber
extends RefCounted
## Numéro de mission « MISSION N » dans le style des logos de titre : pastille rose pop-art pour le mot, chiffre en grand en lettres Bangers
## à dégradé coucher de soleil (orange en haut, magenta en bas, coupure nette), contour violet épais et liseré blanc d'autocollant.

const FONT := "res://assets/fonts/Bangers-Regular.ttf"
const OUTLINE := Color(0.2, 0.06, 0.3)            # violet foncé des logos
const SUNSET_TOP := Color(1.0, 0.64, 0.12)
const SUNSET_LOW := Color(0.88, 0.12, 0.42)
const SPLIT := 0.52                                # part de la hauteur où l'orange cède au magenta


## Texte à dégradé dessiné à la main : liseré blanc, contour violet, orange, puis le magenta dans un cadre qui ne montre que le bas des lettres.
class GradientText extends Control:
	var text := ""
	var font_size := 100
	var _font: Font
	var _pad := 0
	var _low: Control

	func _init(txt: String, px: int) -> void:
		text = txt
		font_size = px
		_font = PopStyle.font(MissionNumber.FONT)
		_pad = int(px * 0.2)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var h := _font.get_height(font_size)
		custom_minimum_size = Vector2(w + _pad * 2, h + _pad * 2)
		size = custom_minimum_size
		_low = Control.new()
		_low.clip_contents = true
		_low.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cut := floorf(custom_minimum_size.y * MissionNumber.SPLIT)
		_low.position = Vector2(0, cut)
		_low.size = Vector2(custom_minimum_size.x, custom_minimum_size.y - cut)
		_low.draw.connect(func(): _paint(_low, MissionNumber.SUNSET_LOW, -cut, false))
		add_child(_low)

	func _paint(c: CanvasItem, fill: Color, dy: float, outlines: bool) -> void:
		var base := Vector2(_pad, _pad + _font.get_ascent(font_size) + dy)
		if outlines:
			c.draw_string_outline(_font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, int(font_size * 0.34), Color.WHITE)
			c.draw_string_outline(_font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, int(font_size * 0.18), MissionNumber.OUTLINE)
		c.draw_string(_font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, fill)

	func _draw() -> void:
		_paint(self, MissionNumber.SUNSET_TOP, 0.0, true)


## Texte à dégradé stylisé.
static func styled_text(txt: String, px: int) -> Control:
	return GradientText.new(txt, px)


## Bandeau « MISSION N » : `scale` multiplie les tailles (réglage de taille de texte). Renvoie un Control prêt à placer dans un conteneur.
static func make(n: int, scale := 1.0) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var tag := PanelContainer.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_stylebox_override("panel", PopStyle.pink(4, 18))
	var word := Label.new()
	word.text = "MISSION"
	word.add_theme_font_override("font", PopStyle.font(FONT))
	word.add_theme_font_size_override("font_size", int(56 * scale))
	word.add_theme_color_override("font_color", Color.WHITE)
	word.add_theme_color_override("font_outline_color", PopStyle.INK)
	word.add_theme_constant_override("outline_size", int(10 * scale))
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(word)
	var tag_holder := CenterContainer.new()        # la pastille garde sa taille et se centre sur la hauteur du chiffre
	tag_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_holder.add_child(tag)
	row.add_child(tag_holder)
	row.add_child(styled_text(str(n), int(112 * scale)))
	return row
