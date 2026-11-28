class_name LabelCarnet
extends CanvasLayer
## Carnet d'épreuves du Label « Village Enchanté » (fil rouge de la saison 1) : huit cases, une par mission (1 à 8). Après la réussite d'une
## mission, l'inspectrice Hautefeuille passe (cinématique mNN_label) puis ce carnet s'ouvre et le tampon de la mission tombe sur sa case ; au
## huitième, le Label est obtenu. Consultable aussi depuis le menu pause (sans animation).
## Purement visuel et local à chaque joueur : les tampons se déduisent de la sauvegarde (missions terminées), rien n'est stocké en plus.

signal finished

const MISSIONS := ["m01", "m02", "m03", "m04", "m05", "m06", "m07", "m08"]
## Pour chaque mission : titre court, épreuve du Label (narrative/histoire.md), mention du tampon, encre.
const CASES := {
	"m01": ["Le Calva de Tonton Gégé", "TRADITION", "VU · FROUCH", Color(0.18, 0.29, 0.54)],
	"m02": ["Tuning du samedi soir", "JEUNESSE", "VU · FROUCH", Color(0.48, 0.16, 0.43)],
	"m03": ["Battle de sono", "MUSIQUE", "VU · FROUCH", Color(0.18, 0.42, 0.23)],
	"m04": ["Le méchoui de la Saint-Jean", "TABLE", "VU · FROUCH", Color(0.7, 0.15, 0.16)],
	"m05": ["Les vaches sont de sortie", "CAMPAGNE", "VU · FROUCH", Color(0.18, 0.29, 0.54)],
	"m06": ["Les courses de 8 h", "TROISIÈME ÂGE", "VIVANT !", Color(0.48, 0.16, 0.43)],
	"m07": ["Le jus de pomme de Gégé", "CONVIVIALITÉ", "VU · FROUCH", Color(0.18, 0.42, 0.23)],
	"m08": ["Les oies font grève", "ACCUEIL", "LABEL !", Color(0.7, 0.15, 0.16)],
}
const EPREUVES := ["Tradition", "Jeunesse", "Musique", "Table", "Campagne", "Troisième âge", "Convivialité", "Accueil"]
const TILT := [-8.0, 6.0, -4.0, 9.0, -11.0, -6.0, 7.0, -13.0]
const CELL := Vector2(250, 196)       # taille d'une case : titre en haut, tampon en bas
const PAPER := Color(0.965, 0.933, 0.84)
const INK := Color(0.12, 0.09, 0.08)
const RED := Color(0.7, 0.15, 0.16)
const GOLD := Color(0.79, 0.64, 0.2)
const DROP_AT := 1.1           # instant où le tampon tombe (s)
const DURATION := 5.2          # durée de l'écran animé (s) ; 6,5 s quand le Label est obtenu

var mission_id := ""           # mission qui vient d'être réussie (tampon animé) ; vide : simple consultation
var browse := false
var _stamps: Array = []        # bool par case
var _stamp_nodes := {}
var _t := 0.0
var _dropped := false
var _done := false
var _we_paused := false
var _sheet: Control
var _count: Label
var _next: Label
var _bar: ProgressBar
var _banner: Label
var _font: Font


# --- Données (fonctions pures, testées) --------------------------------------------------------------------------------------------------

## Cases tamponnées d'après les missions de la sauvegarde (`Progress.data.missions`) ; `current` (la mission qui vient d'être réussie)
## compte toujours, même si la sauvegarde ne l'a pas encore (joueur en ligne qui n'est pas l'hôte).
static func stamps_from(missions: Dictionary, current := "") -> Array:
	var out := []
	for m in MISSIONS:
		var done: bool = m == current
		for k in missions:
			if str(k).begins_with(m + "_") or str(k) == m:
				done = done or str((missions[k] as Dictionary).get("state", "")) == "done"
		out.append(done)
	return out


static func count(stamps: Array) -> int:
	return stamps.filter(func(b): return b).size()


static func next_text(n: int) -> String:
	if n >= MISSIONS.size():
		return "LABEL « VILLAGE ENCHANTÉ » OBTENU !"
	var left := MISSIONS.size() - n
	return "ENCORE %d ÉPREUVE%s AVANT LE LABEL" % [left, "S" if left > 1 else ""]


## La clé de mission d'un identifiant (« m06_courses_de_8h » → « m06 ») ; vide si ce n'est pas une mission du carnet.
static func key_of(id: String) -> String:
	var k: String = id.substr(0, 3)
	return k if k in MISSIONS else ""


# --- Affichage ---------------------------------------------------------------------------------------------------------------------------------

## Ouvre le carnet. `current` : mission qui vient d'être réussie (son tampon tombe), ou vide pour une simple consultation (menu pause).
func open(current: String, missions: Dictionary) -> void:
	mission_id = key_of(current)
	browse = mission_id == ""
	_stamps = stamps_from(missions, mission_id)
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists(ThemeUtil.BAR_FONT):
		_font = load(ThemeUtil.BAR_FONT)
	if not browse:
		CinematicPlayer.active = true          # le joueur local reste immobile (en ligne, le monde continue)
	if not browse and get_node("/root/Net").can_pause() and not get_tree().paused:
		get_tree().paused = true
		_we_paused = true
	_build()
	if browse:
		_dropped = true


func _ts() -> float:
	return float(get_node("/root/Settings").text_scale)


func _lab(parent: Node, text: String, size: int, color: Color, bebas := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(size * _ts()))
	l.add_theme_color_override("font_color", color)
	if bebas and _font:
		l.add_theme_font_override("font", _font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _box(bg: Color, border: Color, bw: int, radius: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(bw)
	b.set_corner_radius_all(radius)
	return b


func _build() -> void:
	var veil := ColorRect.new()
	veil.color = Color(0.04, 0.03, 0.04, 0.72)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(veil)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var sheet := PanelContainer.new()
	var st := _box(PAPER, Color(0.36, 0.17, 0.13), 0, 10)
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 26
	st.shadow_offset = Vector2(0, 12)
	st.content_margin_left = 44
	st.content_margin_right = 44
	st.content_margin_top = 30
	st.content_margin_bottom = 30
	st.border_width_left = 14          # reliure du carnet
	sheet.add_theme_stylebox_override("panel", st)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(sheet)
	_sheet = sheet
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(v)
	_lab(v, "CARNET D'ÉPREUVES · INSPECTION DU LABEL", 30, RED)
	_lab(v, "FROUCH · LABEL « VILLAGE ENCHANTÉ »", 60, INK)
	var sub := _lab(v, "Un tampon par épreuve réussie. Au huitième, le Label est décerné.", 19, Color(0.35, 0.29, 0.25), false)
	sub.add_theme_constant_override("line_spacing", 0)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(grid)
	for i in MISSIONS.size():
		grid.add_child(_cell(i))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	v.add_child(gap)
	_bar = ProgressBar.new()
	_bar.max_value = MISSIONS.size()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 30)
	_bar.add_theme_stylebox_override("background", _box(Color(0.89, 0.84, 0.71), Color(0.23, 0.17, 0.15), 2, 15))
	_bar.add_theme_stylebox_override("fill", _box(RED, Color(0.23, 0.17, 0.15), 2, 15))
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_bar)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(row)
	_count = _lab(row, "", 52, INK)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	_next = _lab(row, "", 32, RED)
	_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var Bindings = preload("res://scripts/core/input_bindings.gd")
	var hint := _lab(v, "[%s] %s" % [Bindings.key_text(Bindings.key_of("dialogue_skip")), "Fermer" if browse else "Passer"], 20, Color(0.35, 0.29, 0.25))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# Bandeau « Label obtenu » (huitième tampon) : par-dessus le carnet.
	_banner = Label.new()
	_banner.text = "LABEL « VILLAGE ENCHANTÉ » !"
	_banner.add_theme_font_size_override("font_size", int(96 * _ts()))
	if _font:
		_banner.add_theme_font_override("font", _font)
	_banner.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_banner.add_theme_color_override("font_outline_color", INK)
	_banner.add_theme_constant_override("outline_size", 14)
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.rotation_degrees = -6.0
	_banner.modulate.a = 0.0
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner)
	_refresh_count(count(_stamps) - (0 if browse else 1))
	sheet.modulate.a = 0.0 if not browse else 1.0
	sheet.rotation_degrees = 1.0


func _cell(i: int) -> Control:
	var m: String = MISSIONS[i]
	var info: Array = CASES[m]
	var last := i == MISSIONS.size() - 1
	var cell := PanelContainer.new()
	var b := _box(Color(GOLD, 0.14) if last else Color(1, 1, 1, 0.0), GOLD if last else Color(0.24, 0.18, 0.15, 0.35), 3 if last else 2, 6)
	b.content_margin_left = 12
	b.content_margin_top = 8
	b.content_margin_right = 12
	b.content_margin_bottom = 8
	if m == mission_id:
		b.border_color = RED
		b.border_width_left = 4
		b.border_width_right = 4
		b.border_width_top = 4
		b.border_width_bottom = 4
	cell.add_theme_stylebox_override("panel", b)
	cell.custom_minimum_size = CELL
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(v)
	_lab(v, "%02d%s" % [i + 1, "  ★" if last else ""], 26, GOLD if last else Color(0.54, 0.48, 0.42))
	var t := _lab(v, str(info[0]), 16, Color(0.35, 0.29, 0.25), false)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(220, 0)
	_lab(v, "Épreuve : " + EPREUVES[i], 14, Color(0.54, 0.48, 0.42), false)
	# Le tampon : ovale d'encre incliné, posé par-dessus la case.
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	cell.add_child(holder)
	var stamp := _stamp(info, float(TILT[i]), m == mission_id)
	holder.add_child(stamp)
	stamp.visible = bool(_stamps[i]) and (m != mission_id or browse)
	_stamp_nodes[m] = stamp
	return cell


func _stamp(info: Array, tilt: float, big: bool) -> Control:
	var ink: Color = info[3]
	var size := Vector2(200, 100) if big else Vector2(180, 88)
	var p := PanelContainer.new()
	var b := _box(Color(ink, 0.06), Color(ink, 0.88), 6 if big else 5, 48)
	b.content_margin_top = 4
	b.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", b)
	p.custom_minimum_size = size
	p.size = size
	p.position = Vector2((CELL.x - 24 - size.x) * 0.5, CELL.y - 16 - size.y - 4)
	p.pivot_offset = size * 0.5
	p.rotation_degrees = tilt
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var word := str(info[1])
	var a := _lab(v, word, (40 if word.length() <= 9 else 28) + (4 if big else 0), Color(ink, 0.92))
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var c := _lab(v, str(info[2]), 18, Color(ink, 0.92))
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return p


func _refresh_count(n: int) -> void:
	n = maxi(n, 0)
	_count.text = "%d / %d TAMPONS" % [n, MISSIONS.size()]
	_next.text = next_text(n)
	_bar.value = n


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if not browse:
		_sheet.modulate.a = clampf(_t / 0.35, 0.0, 1.0)
		if not _dropped and _t >= DROP_AT:
			_drop()
		var shake := 0.0
		if _dropped and _t - DROP_AT < 0.3:
			shake = sin((_t - DROP_AT) * 70.0) * (0.3 - (_t - DROP_AT)) * 6.0
		_sheet.rotation_degrees = 1.0 + shake * 0.3
		if count(_stamps) >= MISSIONS.size() and _t > DROP_AT + 0.9:
			_banner.modulate.a = clampf((_t - DROP_AT - 0.9) / 0.3, 0.0, 1.0)
			_banner.scale = Vector2.ONE * lerpf(1.6, 1.0, _banner.modulate.a)
		if _t >= _duration():
			_end()


func _duration() -> float:
	return DURATION + (1.3 if count(_stamps) >= MISSIONS.size() else 0.0)


## Le tampon de la mission tombe sur sa case (grossit puis s'écrase), avec le son « CHTAK ! ».
func _drop() -> void:
	_dropped = true
	var s: Control = _stamp_nodes.get(mission_id)
	if s == null:
		return
	s.visible = true
	s.scale = Vector2.ONE * 2.4
	s.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(s, "modulate:a", 1.0, 0.1)
	get_node("/root/Sfx").play("stamp")
	_refresh_count(count(_stamps))
	if count(_stamps) >= MISSIONS.size():
		get_tree().create_timer(0.9, true, false, true).timeout.connect(func(): get_node("/root/Sfx").play("fanfare"))


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed("dialogue_skip") or (browse and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"))):
		get_viewport().set_input_as_handled()
		if not _dropped:
			_drop()
		_end()


func _end() -> void:
	if _done:
		return
	_done = true
	if not browse:
		CinematicPlayer.active = false
	if _we_paused:
		get_tree().paused = false
	finished.emit()
	queue_free()
