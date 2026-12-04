class_name AnnexesHud
extends Node
## Affichage des missions annexes, à part du HUD de mission (aucun élément de `hud.gd` n'est modifié) :
## - pastille « CALVA 37 / 100 » sous la minicarte, avec la jauge « Flair à calva » quand une bouteille est proche ;
## - jauge de nausée en haut au centre pendant le transport du fromage, et voile vert sur l'écran qui monte avec elle ;
## - annonces (bouteille trouvée, paliers, réussite, échec) ;
## - dans le menu pause : la liste des annexes et où on en est.
## Accessibilité : tailles suivant `Settings.text_scale`, tout ce qui passe par le son a son texte (sous-titres de `Sfx`).

const HUD_LAYER := 10              # celui de hud.gd

var annexes: Node                  # Annexes
var _veil_layer: CanvasLayer
var _veil: TextureRect
var _ui: CanvasLayer
var _chip: PanelContainer
var _count: Label
var _flair: HudWidgets.GaugeBar
var _nausea_box: PanelContainer
var _nausea: HudWidgets.GaugeBar
var _toast: Label
var _toast_t := 0.0
var _pause_panel: PanelContainer
var _pause_text: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ts: float = Settings.text_scale
	_veil_layer = CanvasLayer.new()
	_veil_layer.layer = HUD_LAYER - 1
	add_child(_veil_layer)
	_veil = TextureRect.new()          # voile vert : bords d'écran qui verdissent (dégradé radial), plus un léger fond vert
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_veil.stretch_mode = TextureRect.STRETCH_SCALE
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.4, 0.75, 1.0])
	g.colors = PackedColorArray([Color(0.55, 0.78, 0.1, 0.16), Color(0.55, 0.78, 0.1, 0.3), Color(0.5, 0.72, 0.05, 0.75), Color(0.42, 0.62, 0.02, 1.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 1.0)
	gt.width = 256
	gt.height = 256
	_veil.texture = gt
	_veil.visible = false
	_veil_layer.add_child(_veil)
	_ui = CanvasLayer.new()
	_ui.layer = HUD_LAYER + 1
	add_child(_ui)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = ThemeUtil.make_material_theme()
	_ui.add_child(root)
	# Pastille du compteur (haut droite, sous le rappel de la grande carte).
	_chip = PanelContainer.new()
	_chip.add_theme_stylebox_override("panel", ThemeUtil.hud_bar(ThemeUtil.BAR_BLACK, 6, 14))
	_chip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_chip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_chip.position += Vector2(-18, 262)
	root.add_child(_chip)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	_chip.add_child(vb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)
	var icon := _BottleIcon.new()
	icon.custom_minimum_size = Vector2(16, 34) * ts
	row.add_child(icon)
	_count = Label.new()
	_count.add_theme_font_size_override("font_size", int(28 * ts))
	_count.add_theme_color_override("font_color", ThemeUtil.CREAM)
	_count.add_theme_constant_override("outline_size", 0)
	row.add_child(_count)
	_flair = HudWidgets.GaugeBar.new()
	_flair.custom_minimum_size = Vector2(250, 40 * ts)
	vb.add_child(_flair)
	# Jauge de nausée (haut centre).
	_nausea_box = PanelContainer.new()
	_nausea_box.add_theme_stylebox_override("panel", ThemeUtil.hud_bar(ThemeUtil.BAR_BLACK, 8, 18))
	_nausea_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_nausea_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_nausea_box.position.y += 54
	_nausea_box.visible = false
	root.add_child(_nausea_box)
	_nausea = HudWidgets.GaugeBar.new()
	_nausea.custom_minimum_size = Vector2(520, 50 * ts)
	_nausea_box.add_child(_nausea)
	# Annonces.
	_toast = Label.new()
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.grow_vertical = Control.GROW_DIRECTION_BOTH
	_toast.position.y -= 150
	_toast.add_theme_font_size_override("font_size", int(34 * ts))
	_toast.add_theme_color_override("font_color", ThemeUtil.CREAM)
	_toast.add_theme_color_override("font_outline_color", ThemeUtil.INK)
	_toast.add_theme_constant_override("outline_size", 10)
	_toast.visible = false
	root.add_child(_toast)
	# Encart du menu pause.
	_pause_panel = PanelContainer.new()
	_pause_panel.add_theme_stylebox_override("panel", ThemeUtil.hud_bar(ThemeUtil.BAR_BLACK, 10, 18))
	_pause_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_pause_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_pause_panel.position += Vector2(24, -24)
	_pause_panel.visible = false
	root.add_child(_pause_panel)
	_pause_text = Label.new()
	_pause_text.add_theme_font_size_override("font_size", int(22 * ts))
	_pause_text.add_theme_color_override("font_color", ThemeUtil.CREAM)
	_pause_panel.add_child(_pause_text)


func show_toast(text: String, tone: String) -> void:
	_toast.text = text
	_toast.add_theme_color_override("font_color", {"good": Color(1.0, 0.9, 0.5), "bad": Color(0.75, 0.95, 0.45), "warn": ThemeUtil.CREAM}.get(tone, ThemeUtil.CREAM))
	_toast.visible = true
	_toast_t = 3.5 + text.count("\n") * 1.5


func _hud_canvas() -> CanvasLayer:
	for c in get_parent().get_children() if get_parent() else []:
		if c is CanvasLayer and c.get("_bigmap") != null:
			return c
	return null


func _process(delta: float) -> void:
	if annexes == null:
		return
	var paused := get_tree().paused
	var hud := _hud_canvas()
	var big = hud.get("_bigmap") if hud else null
	var map_open: bool = big != null and (big as Control).visible
	var pause_open := false
	if hud and hud.get("_pause") != null:
		pause_open = (hud.get("_pause") as Control).visible
	var st: Dictionary = annexes.hud_state()
	var on: bool = not st.is_empty()
	var ts: float = Settings.text_scale
	_chip.visible = on and not paused and not pause_open and not map_open
	_pause_panel.visible = pause_open and not (annexes.pause_lines() as Array).is_empty()
	if _pause_panel.visible:
		_pause_text.text = "\n".join(["Missions annexes"] + annexes.pause_lines())
	if on:
		_count.text = "%s  %d / %d" % [str(st.title).to_upper(), int(st.count), int(st.total)]
		var fl := float(st.get("flair", 0.0))
		_flair.visible = fl > 0.0 and int(st.count) < int(st.total)
		if _flair.visible:
			_flair.set_spec({"id": "flair", "label": "Flair à calva", "value": fl, "color": Color(0.86, 0.55, 0.18), "text": "ça sent la pomme" if fl > 0.6 else ""}, ts)
	var carrying: bool = on and bool(st.get("carrying", false))
	var n := float(st.get("nausea", 0.0)) / 100.0 if carrying else 0.0
	_nausea_box.visible = carrying and not paused and not pause_open and not map_open
	if carrying:
		_nausea.set_spec({"id": "nausee", "label": "Nausée · " + str(st.nausea_text), "value": n, "color": Color(0.55, 0.78, 0.2).lerp(Color(0.85, 0.25, 0.2), clampf((n - 0.5) * 2.0, 0.0, 1.0)),
			"text": "%d %%" % int(st.nausea), "danger": true, "danger_from": 0.75, "shake": n > 0.75}, ts)
	_veil.visible = carrying and n > 0.2 and not map_open
	if _veil.visible:
		var tt := Time.get_ticks_msec() / 1000.0
		_veil.modulate.a = clampf((n - 0.2) / 0.7, 0.0, 1.0) * (0.88 + 0.12 * sin(tt * 3.1))
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast.modulate.a = clampf(_toast_t / 0.6, 0.0, 1.0)
		_toast.visible = _toast_t > 0.0 and not map_open and not pause_open


## Petite bouteille de calva dessinée (icône de la pastille).
class _BottleIcon:
	extends Control

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var amber := Color(0.86, 0.5, 0.16)
		draw_rect(Rect2(w * 0.12, h * 0.38, w * 0.76, h * 0.62), amber)
		draw_rect(Rect2(w * 0.34, h * 0.12, w * 0.32, h * 0.3), amber.darkened(0.1))
		draw_rect(Rect2(w * 0.3, 0, w * 0.4, h * 0.14), Color(0.75, 0.12, 0.12))
		draw_rect(Rect2(w * 0.18, h * 0.55, w * 0.64, h * 0.22), Color(0.96, 0.9, 0.75))
