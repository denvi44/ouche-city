class_name LoadingScreen
extends CanvasLayer
## Écran de chargement : fond sombre, logo, texte et points animés. Il s'affiche avant la construction d'un monde (au moins une image dessinée avant le
## travail lourd) puis s'efface en fondu quand le monde est prêt. Durée minimale : pas de flash si le chargement est rapide.
## Absent en headless (serveur dédié, tests).

const MIN_SECONDS := 1.2
const FADE := 0.45

var text := "Chargement…"
var _t := 0.0
var _done := false
var _label: Label
var _root: Control


static func open(tree: SceneTree, message := "Chargement…") -> LoadingScreen:
	if DisplayServer.get_name() == "headless":
		return null
	var ls := LoadingScreen.new()
	ls.text = message
	tree.root.add_child(ls)
	return ls


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 28)
	_root.add_child(box)
	var logo := load("res://assets/ui/logo_frouch_city.png") as Texture2D
	if logo != null:
		var tr := TextureRect.new()
		tr.texture = logo
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(520, 520.0 * logo.get_height() / logo.get_width())
		box.add_child(tr)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8))
	box.add_child(_label)
	_label.text = text


func _process(delta: float) -> void:
	_t += delta
	_label.text = text + ".".repeat(int(_t * 2.5) % 4)
	if _done and _t >= MIN_SECONDS:
		var a := 1.0 - clampf((_t - MIN_SECONDS) / FADE, 0.0, 1.0)
		_root.modulate.a = a
		if a <= 0.0:
			queue_free()


## Le monde est prêt : l'écran s'efface (après la durée minimale).
func finish() -> void:
	_done = true
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
