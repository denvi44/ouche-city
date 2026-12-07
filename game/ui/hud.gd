extends CanvasLayer
## Interface en jeu : état de la partie, heure, mention OSM obligatoire, menu pause.

var _info: Label
var _pause: PanelContainer
var _open_btn: Button
var _mission_label: Label
var _card: PanelContainer
var _title: Label
var _objective: Label
var _gauge_box: VBoxContainer
var _gauges := {}                   # id -> HudWidgets.GaugeBar
var _status: Label
var _status_chip: Control
const JOURNAL_LINES := 2          # lignes de journal visibles à l'écran (le reste est dans la pause)
var _minimap: HudWidgets.Minimap
var _map_places = null            # lieux de la mission pour la grande carte (calculés à la première ouverture)
var _bigmap: HudWidgets.BigMap
var _rhythm: HudWidgets.RhythmTrack
var _markers: HudWidgets.MarkerLayer
var _prompt: PanelContainer
var _key: Label
var _prompt_text: Label
var _speed_box: PanelContainer
var _speed: Label
var _speed_lines: SpeedLines
var _hint: Label
var _result: Label
var _next: Label
var _captions: Label
var _dialogue: Label
var _dialogue_until := 0.0
var _caption_lines: Array = []      # [texte, instant d'expiration (s)]


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = ThemeUtil.make_material_theme()          # même thème que le menu principal : Bebas Neue, barres penchées, noir translucide et crème
	add_child(root)
	_info = Label.new()
	_info.position = Vector2(24, 18)
	_info.add_theme_color_override("font_color", ThemeUtil.CREAM)
	_info.add_theme_color_override("font_outline_color", ThemeUtil.INK)
	_info.add_theme_constant_override("outline_size", 8)
	root.add_child(_info)
	var osm := Label.new()
	osm.text = map_credit(CityBuilder.load_manifest())
	osm.visible = osm.text != ""
	osm.add_theme_font_size_override("font_size", int(18 * Settings.text_scale))
	osm.add_theme_color_override("font_color", ThemeUtil.CREAM)
	osm.add_theme_color_override("font_outline_color", ThemeUtil.INK)
	osm.add_theme_constant_override("outline_size", 6)
	osm.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	osm.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	osm.grow_vertical = Control.GROW_DIRECTION_BEGIN
	osm.position -= Vector2(16, 10)
	root.add_child(osm)
	_build_mission(root)
	_build_captions(root)
	_build_dialogue(root)
	_build_pause(root)
	Sfx.caption.connect(_on_caption)
	var dlg := get_parent().get_node_or_null("Dialogues") as DialoguePlayer
	if dlg:
		dlg.line_started.connect(_on_dialogue_line)
		dlg.line_interrupted.connect(func(): _dialogue_until = 0.0)


func _outlined(l: Label, size: int) -> void:
	l.add_theme_font_size_override("font_size", int(size * Settings.text_scale))
	l.add_theme_color_override("font_color", ThemeUtil.CREAM)
	l.add_theme_color_override("font_outline_color", ThemeUtil.INK)
	l.add_theme_constant_override("outline_size", 8)


func _panel_style(bg: Color, border := ThemeUtil.INK, radius := 12, width := 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(12)
	return sb


func _build_mission(root: Control) -> void:
	var ts: float = Settings.text_scale
	# Carte de mission (haut gauche), dans le style du menu principal : un titre sur étiquette rouge pomme, la consigne sur une barre noire translucide,
	# des jauges fines, et au plus deux lignes de journal. (Beaucoup moins de texte qu'avant : le détail est dans la pause.)
	_card = PanelContainer.new()
	_card.position = Vector2(20, 58)
	_card.theme_type_variation = &"Card"
	root.add_child(_card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.custom_minimum_size = Vector2(500 * ts, 0)
	_card.add_child(box)
	var tag := PanelContainer.new()
	tag.theme_type_variation = &"Tag"
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(tag)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", int(36 * ts))
	_title.add_theme_font_override("font", PopStyle.font(PopStyle.FONT_TITLE))
	_title.add_theme_color_override("font_color", Color(1, 1, 1))
	_title.add_theme_constant_override("outline_size", 0)
	tag.add_child(_title)
	var obj_bar := PanelContainer.new()
	obj_bar.add_theme_stylebox_override("panel", ThemeUtil.hud_bar(ThemeUtil.BAR_BLACK, 6, 14))
	box.add_child(obj_bar)
	_objective = Label.new()
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective.custom_minimum_size = Vector2(470 * ts, 0)
	_objective.add_theme_font_size_override("font_size", int(26 * ts))
	_objective.add_theme_color_override("font_color", Color(1, 0.98, 0.92))
	_objective.add_theme_constant_override("outline_size", 0)
	obj_bar.add_child(_objective)
	_gauge_box = VBoxContainer.new()
	_gauge_box.add_theme_constant_override("separation", 2)
	box.add_child(_gauge_box)
	var chip := PanelContainer.new()
	chip.theme_type_variation = &"Chip"
	box.add_child(chip)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(470 * ts, 0)
	_status.theme_type_variation = &"ChipLabel"
	_status.add_theme_font_size_override("font_size", int(20 * ts))
	chip.add_child(_status)
	_status_chip = chip
	_mission_label = _status
	# Minicarte (haut droite) et balises d'objectif sur l'écran.
	_minimap = HudWidgets.Minimap.new()
	_minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_minimap.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_minimap.position += Vector2(-18, 18)
	root.add_child(_minimap)
	var map_hint := Label.new()            # rappel de la touche de la grande carte, sous la minicarte (la touche suit le remappage)
	var bindings = load("res://scripts/core/input_bindings.gd")
	var map_key: String = bindings.key_text(bindings.key_of("map_toggle"))
	map_hint.text = "%s · grande carte" % map_key
	map_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	map_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	map_hint.position += Vector2(-18, 18 + 214)
	map_hint.add_theme_font_size_override("font_size", 15)
	map_hint.add_theme_color_override("font_color", HudWidgets.CREAM)
	map_hint.add_theme_color_override("font_outline_color", HudWidgets.INK)
	map_hint.add_theme_constant_override("outline_size", 5)
	root.add_child(map_hint)
	_bigmap = HudWidgets.BigMap.new()
	_bigmap.key_label = map_key
	var wb = get_parent().get("builder") if get_parent() else null
	_bigmap.island = (wb as CityBuilder).bounds.grow(CityBuilder.SHORE_GROW) if wb else Rect2()
	root.add_child(_bigmap)
	_rhythm = HudWidgets.RhythmTrack.new()
	_rhythm.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_rhythm.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rhythm.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_rhythm.position += Vector2(-380, -250)
	_rhythm.visible = false
	root.add_child(_rhythm)
	_markers = HudWidgets.MarkerLayer.new()
	root.add_child(_markers)
	root.move_child(_markers, 0)
	# Bulle d'action (bas centre) : touche + consigne.
	_prompt = PanelContainer.new()
	_prompt.add_theme_stylebox_override("panel", ThemeUtil.hud_bar(ThemeUtil.BAR_LIGHT, 8, 18))
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt.position.y -= 70
	_prompt.visible = false
	root.add_child(_prompt)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	_prompt.add_child(hb)
	var cap := PanelContainer.new()
	cap.add_theme_stylebox_override("panel", ThemeUtil.hud_bar(ThemeUtil.APPLE, 2, 12))
	hb.add_child(cap)
	_key = Label.new()
	_key.add_theme_font_size_override("font_size", int(30 * ts))
	_key.add_theme_color_override("font_color", Color(1, 1, 1))
	_key.add_theme_constant_override("outline_size", 0)
	cap.add_child(_key)
	_prompt_text = Label.new()
	_prompt_text.add_theme_font_size_override("font_size", int(28 * ts))
	_prompt_text.add_theme_color_override("font_color", ThemeUtil.INK)
	_prompt_text.add_theme_constant_override("outline_size", 0)
	_prompt_text.custom_minimum_size = Vector2(0, 0)
	hb.add_child(_prompt_text)
	_hint = _prompt_text
	# Compteur de vitesse (bas droite, au volant).
	_speed_lines = SpeedLines.new()
	add_child(_speed_lines)
	_speed_box = PanelContainer.new()
	_speed_box.add_theme_stylebox_override("panel", ThemeUtil.hud_bar(ThemeUtil.BAR_BLACK, 8, 18))
	_speed_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_speed_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_speed_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_speed_box.position -= Vector2(20, 50)
	_speed_box.visible = false
	root.add_child(_speed_box)
	_speed = Label.new()
	_speed.add_theme_font_size_override("font_size", int(34 * ts))
	_speed.add_theme_color_override("font_color", ThemeUtil.CREAM)
	_speed_box.add_child(_speed)
	_result = Label.new()
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_result.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_result.position.y += 140
	_outlined(_result, 54)
	root.add_child(_result)
	_next = Label.new()
	_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_next.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_next.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_next.position.y += 230
	_outlined(_next, 30)
	root.add_child(_next)


## Sous-titres sonores : toute information importante transmise par le son a un équivalent écrit.
func _build_captions(root: Control) -> void:
	_captions = Label.new()
	_captions.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_captions.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_captions.position += Vector2(24, -24)
	_outlined(_captions, 30)           # Bebas Neue est plus petite à corps égal : on grossit pour garder des sous-titres lisibles
	root.add_child(_captions)


## Réplique en cours, en bas au centre : « Locuteur : texte » (le texte reste lisible même sans bulle ni son).
func _build_dialogue(root: Control) -> void:
	_dialogue = Label.new()
	_dialogue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue.custom_minimum_size = Vector2(900, 0)
	_dialogue.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_dialogue.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_dialogue.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dialogue.position.y -= 150
	_outlined(_dialogue, 36)
	root.add_child(_dialogue)


func _on_dialogue_line(speaker: String, text: String, _id: String, seconds: float, _tags: Dictionary) -> void:
	_dialogue.text = "%s : %s" % [speaker, text]
	_dialogue_until = Time.get_ticks_msec() / 1000.0 + seconds + 0.3


func _on_caption(text: String, seconds: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_caption_lines.append([text, now + seconds])
	if _caption_lines.size() > 4:
		_caption_lines.pop_front()


## Texte des sous-titres encore valables à l'instant `now` (fonction pure, testée).
static func caption_text(lines: Array, now: float) -> String:
	var out: PackedStringArray = []
	for l in lines:
		if l[1] > now:
			out.append(l[0])
	return "\n".join(out)


static func format_time(seconds: float) -> String:
	return MissionBase.format_time(seconds)


static func companions_of(m: MissionBase) -> Array:
	return m.companions()


## Texte du panneau de mission (fonction pure, testée).
static func mission_text(m: MissionBase) -> String:
	return "\n".join(m.hud_lines())


## Crédit de la carte affiché en jeu : seulement OpenStreetMap quand le manifeste le déclare (ODbL). La carte du jeu est celle d'un village de fiction : plus de mention IGN à l'écran
## (la source de départ reste consignée dans `LICENSES/ATTRIBUTIONS.md`). Chaîne vide = pas de crédit.
static func map_credit(manifest: Dictionary) -> String:
	for a in manifest.get("attribution", []):
		if "OpenStreetMap" in a:
			return "Carte : © contributeurs OpenStreetMap"
	return ""


func _build_pause(root: Control) -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	_pause = PanelContainer.new()
	_pause.theme = ThemeUtil.make_material_theme()          # menus en barres (même style que l'écran titre)
	_pause.theme.default_font_size = int(26 * Settings.text_scale)
	_pause.theme_type_variation = &"MenuPanel"
	_pause.visible = false
	center.add_child(_pause)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size = Vector2(460, 0)
	_pause.add_child(box)
	var title := Label.new()
	title.text = "Pause"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var resume := Button.new()
	resume.text = "Reprendre"
	resume.pressed.connect(_toggle_pause)
	box.add_child(resume)
	# Carnet d'épreuves du Label (missions 1 à 8, saison 1 seulement) : combien de tampons, combien avant le Label.
	var carnet := Button.new()
	var carnet_text := func() -> String:
		return "Carnet du Label : %d / %d tampons" % [LabelCarnet.count(LabelCarnet.stamps_from(Progress.data.get("missions", {}))), LabelCarnet.MISSIONS.size()]
	carnet.text = carnet_text.call()
	var refresh := func():
		if is_instance_valid(carnet):
			carnet.text = carnet_text.call()
	Progress.changed.connect(refresh)
	tree_exiting.connect(func():          # le HUD disparaît avec le monde : on ne garde pas de lien vers un bouton libéré
		if Progress.changed.is_connected(refresh):
			Progress.changed.disconnect(refresh))
	carnet.pressed.connect(func():
		var c := LabelCarnet.new()
		add_child(c)
		c.open("", Progress.data.get("missions", {})))
	carnet.visible = Seasons.of(str(Net.arg("mission", Net.mission_id))) == 1     # le carnet du Label est le fil rouge de la saison 1
	box.add_child(carnet)
	# Réglages audio : volumes par bus et sous-titres sonores.
	for spec in [["Volume général", "volume_master"], ["Effets", "volume_sfx"], ["Musique", "volume_music"], ["Ambiance", "volume_ambience"]]:
		var row := HBoxContainer.new()
		var lab := Label.new()
		lab.text = spec[0]
		lab.custom_minimum_size = Vector2(230, 0)
		row.add_child(lab)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = Settings.get(spec[1])
		sl.custom_minimum_size = Vector2(190, 28)
		sl.value_changed.connect(func(v: float):
			Settings.set(spec[1], v)
			Sfx.apply_volumes()
			Settings.save_settings())
		row.add_child(sl)
		box.add_child(row)
	var ono := CheckButton.new()
	ono.text = "Onomatopées en bulles (POUET !, BOUM !)"
	ono.button_pressed = Settings.onomatopees
	ono.toggled.connect(func(on: bool):
		Settings.onomatopees = on
		Settings.save_settings())
	box.add_child(ono)
	var sl := CheckButton.new()
	sl.text = "Lignes de vitesse en véhicule"
	sl.button_pressed = Settings.speed_lines
	sl.toggled.connect(func(on: bool):
		Settings.speed_lines = on
		Settings.save_settings())
	box.add_child(sl)
	var voi := CheckButton.new()
	voi.text = "Voix des personnages (marmonnements)"
	voi.button_pressed = Settings.voices
	voi.toggled.connect(func(on: bool):
		Settings.voices = on
		Settings.save_settings())
	box.add_child(voi)
	var sub := CheckButton.new()
	sub.text = "Sous-titres sonores"
	sub.button_pressed = Settings.subtitles
	sub.toggled.connect(func(on: bool):
		Settings.subtitles = on
		Settings.save_settings())
	box.add_child(sub)
	var cin := CheckButton.new()
	cin.text = "Cinématiques d'introduction et de fin"
	cin.button_pressed = Settings.cinematics
	cin.toggled.connect(func(on: bool):
		Settings.cinematics = on
		Settings.save_settings())
	box.add_child(cin)
	var pace := Button.new()
	var pace_names := {1.0: "rapides", 1.6: "lents", 2.4: "très lents"}
	pace.text = "Dialogues : %s" % pace_names.get(snappedf(Settings.dialogue_pace, 0.1), "lents")
	pace.pressed.connect(func():
		Settings.dialogue_pace = 2.4 if Settings.dialogue_pace < 1.3 else (1.0 if Settings.dialogue_pace > 2.0 else 1.6)
		pace.text = "Dialogues : %s" % pace_names[Settings.dialogue_pace]
		Settings.save_settings())
	box.add_child(pace)
	var help := CheckButton.new()
	help.text = "Compagnons IA qui me suivent et font les tâches à ma place (sinon : aucun)"
	help.button_pressed = Settings.companions_help
	help.toggled.connect(func(on: bool):
		Settings.companions_help = on
		Settings.save_settings())
	box.add_child(help)
	var amb := CheckButton.new()
	amb.text = "Vie ambiante : passants et voitures (décor)"
	amb.button_pressed = Settings.ambient_life
	amb.toggled.connect(func(on: bool):
		Settings.ambient_life = on
		Settings.save_settings()
		var w := get_tree().current_scene
		for n in ["VieAmbiante", "Commercants"]:
			var al := w.get_node_or_null(n) if w else null
			if al:
				al.set_enabled(on))
	box.add_child(amb)
	var keys := Button.new()
	keys.text = "Touches et souris"
	keys.pressed.connect(func(): root.add_child(preload("res://ui/controls_menu.gd").new()))
	box.add_child(keys)
	_open_btn = Button.new()
	_open_btn.text = "Ouvrir la partie aux amis"
	_open_btn.pressed.connect(func():
		Net.open_to_friends()
		_open_btn.text = "Ouverte sur le port %d" % Net.port
		_open_btn.disabled = true)
	_open_btn.visible = Net.ONLINE_ENABLED                # jeu en ligne masqué pour le moment
	box.add_child(_open_btn)
	var unstuck := Button.new()          # sortie de secours : coincé dans un décor, on repart de la route la plus proche
	unstuck.text = "Me débloquer (repartir de la route la plus proche)"
	unstuck.pressed.connect(func():
		_toggle_pause()
		var w = get_tree().current_scene if get_tree().current_scene and get_tree().current_scene.has_method("request_unstuck") else get_node_or_null("/root/World")
		if w and w.has_method("request_unstuck"):
			w.request_unstuck())
	box.add_child(unstuck)
	var quit := Button.new()
	quit.text = "Retour au menu"
	quit.pressed.connect(func():
		Net.leave()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main.tscn"))
	box.add_child(quit)
	ThemeUtil.align_bars(box)


## Fin de mission en solo : plus de touche Entrée, le joueur va au point de rendez-vous (voir AfterMission).
func _after() -> AfterMission:
	return get_parent().get("after") as AfterMission


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map_toggle"):
		_bigmap.visible = not _bigmap.visible
		_bigmap.reset_view()
		# La souris se libère pour pointer les icônes et glisser la carte ; elle est reprise à la fermeture.
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _bigmap.visible else Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return
	if _bigmap.visible:
		if event is InputEventMouseMotion:
			if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
				_bigmap.pan_by(event.relative)
			else:
				_bigmap.queue_redraw()                # l'infobulle des icônes suit le pointeur
			get_viewport().set_input_as_handled()
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_bigmap.zoom_by(1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8)
			get_viewport().set_input_as_handled()
		elif event is InputEventKey and event.pressed and event.keycode in [KEY_PLUS, KEY_KP_ADD, KEY_EQUAL, KEY_MINUS, KEY_KP_SUBTRACT]:
			_bigmap.zoom_by(1.25 if event.keycode in [KEY_PLUS, KEY_KP_ADD, KEY_EQUAL] else 0.8)
			get_viewport().set_input_as_handled()
	if event.is_action_pressed("pause"):
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _toggle_pause() -> void:
	_pause.visible = not _pause.visible
	_open_btn.visible = Net.ONLINE_ENABLED and Net.mode == Net.Mode.SOLO
	# Le monde ne se fige qu'en solo sans invité ; en ligne, le menu s'ouvre par-dessus.
	get_tree().paused = _pause.visible and Net.can_pause()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _pause.visible else Input.MOUSE_MODE_CAPTURED
	if _pause.visible:
		_pause.get_child(0).get_child(1).grab_focus()


func _process(_delta: float) -> void:
	var dn := get_parent().get_node_or_null("CycleJourNuit") as DayNight
	var h: float = dn.hour if dn else 12.0
	var mode_txt: String = {Net.Mode.SOLO: "Solo", Net.Mode.HOST: "Hôte", Net.Mode.CLIENT: "En ligne", Net.Mode.DEDICATED: "Serveur"}.get(Net.mode, "—")
	var world := get_parent()
	var mission := world.get("mission") as MissionBase if world else null
	var me: Player = null
	if mission:
		me = world.players_root.get_node_or_null(str(multiplayer.get_unique_id())) as Player
		var lines := mission.hud_lines()
		var gauges := mission.hud_gauges()
		_title.text = str(lines[0]) if lines.size() > 0 else ""
		_objective.text = str(lines[1]) if lines.size() > 1 else ""
		_update_gauges(gauges)
		var journal := status_lines(lines, not gauges.is_empty())
		_status.text = "\n".join(journal_view(journal))
		_status_chip.visible = _status.text != ""
		_card.visible = true
		var markers := mission.focus_markers()
		var af := _after()
		if af and af.active:
			markers = markers.duplicate()
			markers.append_array(af.markers())
		var ax = world.get("annexes")
		if ax:
			markers = markers.duplicate()
			markers.append_array(ax.markers())
		_markers.markers = markers
		_markers.text_scale = Settings.text_scale
		_markers.queue_redraw()
		_minimap.markers = markers
		var rv: Dictionary = mission.rhythm_view() if mission.has_method("rhythm_view") else {}
		_rhythm.view = rv
		_rhythm.text_scale = Settings.text_scale
		_rhythm.visible = not rv.is_empty()
		_rhythm.queue_redraw()
		_bigmap.markers = markers
		if _bigmap.visible and _map_places == null:           # calculés à la première ouverture de la carte, une seule fois
			var places := mission.map_places()
			if places.is_empty():
				var wd := get_parent()
				places = MapData.mission_places(wd.mission_full_id() if wd.has_method("mission_full_id") else "")
			_map_places = places
			_bigmap.places = places
		_bigmap.mission_mode = mission.step != "done"          # mission terminée : la carte rend tous les lieux de la ville, ceux de la mission disparaissent
		if me:
			_minimap.player_pos = Vector2(me.global_position.x, me.global_position.z)
			_minimap.player_yaw = HudWidgets.heading_of(me.facing, me.vehicle.rotation.y if is_instance_valid(me.vehicle) and me.is_driving() else null)
			_bigmap.player_pos = _minimap.player_pos
			_bigmap.player_yaw = _minimap.player_yaw          # même cap : la grande carte tourne aussi avec le joueur
		_minimap.queue_redraw()
		if _bigmap.visible and Engine.get_process_frames() % 6 == 0:          # la carte est riche : 10 redessins par seconde suffisent (le pointeur et le zoom redessinent aussitôt)
			_bigmap.queue_redraw()
		_prompt.visible = false
		_speed_box.visible = false
		if me:
			var r := mission.resolve(me.peer_id, me.global_position)
			if not r.has("label") and world.get("annexes"):
				r = world.annexes.resolve(me.peer_id, me.global_position)
			if not r.has("label") and af and af.active:
				r = af.resolve(me.peer_id, me.global_position)
			var wd = mission.get_parent()
			if wd and wd.get("parked") != null and wd.parked_first(me.peer_id, me.global_position):
				r = wd.parked.resolve(me.peer_id, me.global_position)          # véhicule garé à emprunter (ou à rendre)
			if r.has("label"):
				_prompt.visible = true
				_key.get_parent().visible = r.kind != "none"
				_key.text = "E"
				_prompt_text.text = str(r.label)
			if me.is_driving() and me.vehicle:
				_speed_box.visible = true
				_speed.text = "%d km/h" % int(me.vehicle.speed_kmh())
		_speed_lines.drive(me.vehicle.speed_kmh() if me and me.is_driving() and me.vehicle and not _bigmap.visible else 0.0, get_process_delta_time())
		_result.text = mission.result_text()
		_next.text = af.hint_text() if af else ""
		_result.visible = not _bigmap.visible          # la grande carte reste lisible
		_next.visible = not _bigmap.visible
	_captions.text = caption_text(_caption_lines, Time.get_ticks_msec() / 1000.0) if Settings.subtitles else ""
	if _dialogue and Time.get_ticks_msec() / 1000.0 > _dialogue_until:
		_dialogue.text = ""
	_info.text = "%02d h %02d · %s · %d joueur(s)" % [int(h), int(fmod(h, 1.0) * 60), mode_txt, maxi(Net.players.size(), 1)]


## Ce qui s'affiche vraiment : un menu ouvert (« Menu… » et ses « [n] … ») reste entier, sinon on ne voit que sa dernière option et l'on ne sait
## pas quoi choisir ; le reste du journal se limite aux dernières lignes (fonction pure, testée).
static func journal_view(journal: PackedStringArray) -> PackedStringArray:
	var menu := PackedStringArray()
	var rest := PackedStringArray()
	for l in journal:
		if l.begins_with("Menu") or l.begins_with("  ["):
			menu.append(l)
		else:
			rest.append(l)
	var keep := maxi(JOURNAL_LINES - (1 if not menu.is_empty() else 0), 0)
	var out := menu.duplicate()
	out.append_array(rest.slice(maxi(rest.size() - keep, 0)))
	return out


## Lignes d'état affichées sous les jauges : le journal et les compagnons (« • … ») et les menus ; les lignes de chiffres sont
## remplacées par les jauges quand il y en a (fonction pure, testée).
static func status_lines(lines: PackedStringArray, has_gauges: bool) -> PackedStringArray:
	var out := PackedStringArray()
	for i in range(2, lines.size()):
		var l := lines[i]
		if not has_gauges or l.begins_with("•") or l.begins_with("Menu") or l.begins_with("  ["):
			out.append(l)
	return out


func _update_gauges(specs: Array) -> void:
	var ids := []
	for sp in specs:
		ids.append(sp.id)
	if ids != _gauges.keys():
		for c in _gauge_box.get_children():
			c.queue_free()
		_gauges.clear()
		for sp in specs:
			var g := HudWidgets.GaugeBar.new()
			_gauge_box.add_child(g)
			_gauges[sp.id] = g
	for sp in specs:
		(_gauges[sp.id] as HudWidgets.GaugeBar).set_spec(sp, Settings.text_scale)
