class_name CinematicPlayer
extends CanvasLayer
## Lecteur de cinématiques (agent 08, narration) : bandes noires, travelling de caméra entre des lieux de la carte (points
## d'intérêt de poi.json), légendes sous-titrées, carton de titre, fondu. Purement visuel et local à chaque joueur ; en solo le
## jeu est mis en pause pendant la scène (le chrono de mission ne tourne pas), en ligne le monde continue.
## Données : narrative/cinematics/*.json (contrat contracts/cinematic.schema.json). Passage : touche « passer le dialogue ».

signal finished(id: String)

## Vrai pendant qu'une cinématique est jouée : le joueur local ne bouge plus.
static var active := false
static var shot_index := -1          # plan en cours de la scène active (-1 : aucune) ; la mission 1 s'en sert pour lever la barrière au dernier plan
static var studio := false        ## vrai pendant une scène au studio de Radio Pommiers (l'ambiance de la rue s'efface)
static var chain := false         ## vrai pendant tout un enchaînement de scènes du metteur en scène (attente avant la scène de fin, carnet compris) : les répliques du jeu attendent

const DIR := "res://assets/cinematics/"
const BAR := 0.12                 # hauteur des bandes (part de l'écran)
const FADE := 0.7

var def := {}
var anchors := {}                 # id -> {"pos": Vector3, "facing": float}
var live_anchors := Callable()   ## facultatif : renvoie des ancres qui bougent (ex. « bretons » en mission 9), fusionnées à chaque image
var _cam: Camera3D
var _prev_cam: Camera3D
var _hidden: Array = []
var _markers: Array = []        # faisceaux et libellés de lieux de mission : masqués pendant la scène (les décors restent)
var _bars: Array = []
var _fade: ColorRect
var _who: Label
var _text: Label
var _title: Label
var _cards := {}                 # plan -> carton plein écran (logo de mission, « mission terminée / ratée », jingle radio, « À suivre »), sur un plan sans légende
var _card_logos := {}            # plan -> TextureRect du carton (logo principal, puis titre de la mission suivante pour « À suivre »)
var _card_paths := {}            # plan -> chemins des logos (venant de plan_cards)
var _studio: Node3D              # décor du studio de Radio Pommiers (scènes « studio »)
var _studio_bed: AudioStreamPlayer      # fond musical du studio : Paulo scratche ses platines pendant qu'il parle
## Fond musical du studio de Radio Pommiers (boucle de scratch DJ, ElevenLabs) et ses niveaux : sous la voix de Paulo, un peu plus fort entre deux répliques.
const STUDIO_BED := "res://assets/audio/studio_scratch.ogg"
const STUDIO_BED_DB := -11.0
const STUDIO_BED_UNDER_VOICE_DB := -17.0
const STUDIO_BED_FADE := 12.0            ## dB/s
var _dial: Control               # cadran FM des scènes radio
var _sub: Label
var _hint: Label
var _shot := -1
var _shot_t := 0.0
var _t := 0.0
var _total := 0.0
var _pace := 1.0
var _done := false
var _we_paused := false
var _actors: Array = []          # marionnettes du plan en cours : l'orateur (et l'interlocuteur du plan précédent)
var _hidden_bodies: Array = []   # vrais personnages du monde, masqués pendant la scène (les marionnettes jouent à leur place)
var _voice: VoicePlayer
var _last_who := ""
var _last_spot := Vector3.ZERO

## Tempérament de parole de chaque voix (voir CharacterModel.TALK_STYLES) et identifiant de tenue des personnages connus.
const STYLE_OF := {"Gégé": "exuberant", "Tonton Gégé": "exuberant", "Dylan": "exuberant", "Breton": "exuberant", "Josette": "exuberant",
	"Ginette": "precise", "Mémé Odette": "precise", "Inspectrice Hautefeuille": "precise",
	"Paulo": "exuberant", "Kévin": "nervous", "La Cindy": "exuberant", "Cindy": "exuberant", "Parisien": "nervous", "Parisienne": "nervous"}
const OUTFIT_OF := {"Gégé": -1, "Tonton Gégé": -1, "Ginette": -2, "Paulo": -3, "Kévin": -4, "Mémé Odette": -5, "La Cindy": -6, "Cindy": -6}
const ACTOR_MAX_DIST := 30.0      # au-delà (plan aérien, vue lointaine), pas de marionnette : on ne verrait qu'un point


# --- Données et géométrie (fonctions pures, testées) ----------------------------------------------------------------------------

static func load_def(id: String) -> Dictionary:
	var path := DIR + id + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


## Points d'ancrage : tous les POI (position au sol + cap). Le repère local d'un lieu : +Z vers la rue, +X à droite, +Y en haut.
static func anchors_from_pois(pois: Array, height_at: Callable) -> Dictionary:
	var out := {}
	for p in pois:
		var x := float(p.position[0])
		var z := float(p.position[1])
		out[str(p.id)] = {"pos": Vector3(x, float(height_at.call(x, z)), z), "facing": float(p.get("facing", 0.0))}
	return out


## Hauteur du sol pour les ancres : le terrain, ou le dessus du socle d'un lieu de mission qui le surplombe (place du méchoui en pente…) ;
## sans ça la caméra d'un plan ancré là se retrouvait dans le socle.
static func world_ground(world: Node) -> Callable:
	var city = world.get("city")
	var places: Node = (city as Node).get_node_or_null("LieuxDeMission") if city is Node else null
	var h: Callable = world.builder.height_at
	return func(x: float, z: float) -> float: return maxf(float(h.call(x, z)), CityBuilder.plinth_surface(places, x, z))


static func resolve(ref: Dictionary, anchors: Dictionary) -> Variant:
	var a = anchors.get(str(ref.get("at", "")), null)
	if a == null:
		return null
	var off: Array = ref.get("off", [0, 0, 0])
	return (a.pos as Vector3) + Basis(Vector3.UP, float(a.facing)) * Vector3(float(off[0]), float(off[1]), float(off[2]))


## Marionnette d'un locuteur : la tenue du personnage s'il est connu (Gégé, Ginette…), sinon des couleurs tirées de son nom.
static func make_actor(who: String) -> CharacterModel:
	var m: CharacterModel
	if who == "Inspectrice Hautefeuille":      # tailleur bleu nuit, chignon gris, lunettes et foulard : l'inspectrice du Label
		m = CharacterModel.make(Color(0.14, 0.2, 0.4), Color(0.2, 0.2, 0.25), Color(0.2, 0.2, 0.25), {"hair": Color(0.75, 0.75, 0.78), "hair_style": "bun", "headgear": "none", "feminine": true, "glasses": true, "stamp": true, "crop": false, "scarf": Color(0.85, 0.2, 0.3), "detail": 2})
	elif OUTFIT_OF.has(who):
		var o: Dictionary = load("res://scripts/player/player.gd").OUTFITS[int(OUTFIT_OF[who])]
		var st: Dictionary = (o.style as Dictionary).duplicate()
		st["detail"] = 2          # gros plans : maillages deux fois plus fins (réglage du style, donc propre à cette marionnette)
		m = CharacterModel.make(o.shirt, o.trousers, o.hat, st)
	else:
		var h := who.hash()
		var shirts: Array = [Color(0.75, 0.3, 0.25), Color(0.3, 0.45, 0.65), Color(0.4, 0.6, 0.4), Color(0.6, 0.4, 0.6), Color(0.5, 0.35, 0.25)]
		m = CharacterModel.make(shirts[absi(h) % shirts.size()], Color(0.22, 0.24, 0.3), Color(0.3, 0.25, 0.2), {"hair": Color(0.3, 0.22, 0.16), "detail": 2})
	m.talk_style = str(STYLE_OF.get(who, "precise"))
	m.process_mode = Node.PROCESS_MODE_ALWAYS          # le monde est en pause pendant la scène : les marionnettes jouent quand même
	return m


## Position au sol de la marionnette pour un plan, ou null : la caméra doit regarder un lieu à hauteur de tête (≈ 1,4 m) et rester proche.
static func actor_spot(shot: Dictionary, anchors: Dictionary, cam: Vector3) -> Variant:
	if not shot.has("caption") or str(shot.caption.get("who", "")) in ["", "Vous", "Jingle"]:
		return null
	var look = resolve(shot.look, anchors)
	if look == null:
		return null
	var off: Array = shot.look.get("off", [0, 0, 0])
	if float(off[1]) < 0.8 or float(off[1]) > 2.2:
		return null
	var p: Vector3 = look
	if Vector2(cam.x - p.x, cam.z - p.z).length() > ACTOR_MAX_DIST:
		return null
	return Vector3(p.x, p.y - 1.4, p.z)


## Où se tient celui qui parle quand le plan est trop large ou trop haut pour `actor_spot` (vue aérienne, caméra lointaine) : au sol, sous le point regardé.
static func speaker_spot(shot: Dictionary, anchors: Dictionary) -> Variant:
	if not shot.has("caption") or str(shot.caption.get("who", "")) in ["", "Vous", "Jingle"]:
		return null
	var look = resolve(shot.look, anchors)
	var anc = anchors.get(str(shot.look.get("at", "")), null)
	if look == null or anc == null:
		return null
	return Vector3((look as Vector3).x, float((anc as Dictionary).pos.y), (look as Vector3).z)


const CLOSE_FAR := 12.0           # au-delà, le plan d'ensemble garde le début du plan puis la caméra s'approche de l'orateur
const CLOSE_SPLIT := 0.4

## Gros plan sur celui qui parle : visage plein cadre, trois quarts, léger travelling avant. `cam0` : caméra du début du plan. Null pendant la
## partie « plan d'ensemble » (un plan lointain montre d'abord le lieu, puis se resserre sur l'orateur).
static func closeup_state(u: float, spot: Vector3, cam0: Vector3, variant := 0, wide := false) -> Variant:
	var d := Vector2(cam0.x - spot.x, cam0.z - spot.z)
	var split := CLOSE_SPLIT if d.length() > CLOSE_FAR else 0.0
	if u < split:
		return null
	var k := smooth((u - split) / maxf(1.0 - split, 0.01))
	d = d.normalized() if d.length() > 0.5 else Vector2(0.0, 1.0)
	var lat := Vector2(-d.y, d.x)
	# Cadrage : le visage tombe au tiers de l'image (pas pile au centre), vu de trois quarts ; d'un plan à l'autre le côté alterne (champ / contrechamp),
	# la caméra monte ou descend un peu, et pousse lentement vers l'orateur.
	var s := 1.0 if variant % 2 == 0 else -1.0
	# `wide` : plan taille (de la tête aux mains), pour voir un geste ; l'inspectrice qui tamponne son carnet.
	var head := spot + Vector3(0, 1.32 if wide else 1.6, 0)
	var dist := lerpf(3.3, 2.9, k) if wide else lerpf(2.4, 1.9, k)
	var cam := head + Vector3(d.x, 0.0, d.y) * dist + Vector3(lat.x, 0.0, lat.y) * (-0.75 * s) + Vector3(0, 0.14 * s, 0)
	var look := head + Vector3(lat.x, 0.0, lat.y) * (0.45 * s) + Vector3(0, -0.04, 0)
	return {"cam": cam, "look": look, "fov": 36.0}


static func smooth(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


## État de la caméra pendant le plan `shot` à l'avancement u (0..1) ; null si un lieu est inconnu.
static func shot_state(shot: Dictionary, u: float, anchors: Dictionary) -> Variant:
	var a = resolve(shot.cam, anchors)
	var look = resolve(shot.look, anchors)
	if a == null or look == null:
		return null
	var b = resolve(shot.cam_to, anchors) if shot.has("cam_to") else a
	if b == null:
		return null
	var l2 = resolve(shot.look_to, anchors) if shot.has("look_to") else look
	if l2 == null:
		return null
	var e := smooth(u)
	return {"cam": (a as Vector3).lerp(b, e), "look": (look as Vector3).lerp(l2, e), "fov": float(shot.get("fov", 55.0))}


## Plans allongés pour que chaque réplique doublée soit dite en entier (le plan ne coupe jamais la voix). Copie : `d` n'est pas modifié.
static func fit_to_voices(d: Dictionary, pace := 1.0) -> Dictionary:
	var out := d.duplicate(true)
	var id := str(out.get("id", ""))
	for s in out.get("shots", []):
		var cap: Dictionary = s.get("caption", {})
		if cap.has("text") and str(cap.get("who", "")) != "Jingle":
			var key := VoiceLines.cinematic_key(id, str(cap.text))
			s.dur = VoiceLines.fit(float(s.dur) * pace, key) / pace
	return out


static func total_duration(d: Dictionary) -> float:
	var t := 0.0
	for s in d.get("shots", []):
		t += float(s.dur)
	return t


# --- Lecture ---------------------------------------------------------------------------------------------------------------------------------

func start(definition: Dictionary, anchor_map: Dictionary) -> void:
	var plan := plan_cards(definition)
	_card_paths = plan.cards
	anchors = anchor_map
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pace = _read_pace()
	def = fit_to_voices(plan.def, _pace)
	_total = total_duration(def) * _pace
	active = true
	studio = bool(def.get("studio", false))
	var host := get_parent()
	if bool(def.get("studio", false)):
		_studio = RadioStudio.new()
		host.add_child(_studio)
		anchors.merge(RadioStudio.anchors(), true)
		_start_studio_bed()
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.name = "CameraCinematique"
	host.add_child(_cam)
	PoiBeacon.hide_from_camera(_cam)          # aucune balise de mission dans une cinématique
	_cam.make_current()
	for c in host.get_children():
		if c is CanvasLayer and c != self and (c as CanvasLayer).visible:
			(c as CanvasLayer).visible = false
			_hidden.append(c)
	var places := host.get_node_or_null("Ville/LieuxDeMission")
	if places:
		for lieu in places.get_children():
			for c in lieu.get_children():
				if (c is Label3D or (c is MeshInstance3D and (c as MeshInstance3D).mesh is CylinderMesh)) and (c as Node3D).visible:
					(c as Node3D).visible = false
					_markers.append(c)
	var pr = host.get("players_root")
	if pr != null:
		for body in (pr as Node).get_children():
			if body is Node3D and (body as Node3D).visible:
				(body as Node3D).visible = false
				_hidden_bodies.append(body)
	if get_node("/root/Net").can_pause() and not get_tree().paused and not bool(def.get("live_world", false)):   # « live_world » : le monde continue (le tir de la catapulte)
		get_tree().paused = true
		_we_paused = true
	_voice = VoicePlayer.new()
	add_child(_voice)
	_build_ui()
	_next_shot()


## Lance la boucle de scratch du studio (bus Musique), en fondu, pour habiller les répliques de Paulo.
func _start_studio_bed() -> void:
	if DisplayServer.get_name() == "headless" or not ResourceLoader.exists(STUDIO_BED):
		return
	var st: AudioStream = load(STUDIO_BED)
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	_studio_bed = AudioStreamPlayer.new()
	_studio_bed.name = "FondStudio"
	_studio_bed.stream = st
	if AudioServer.get_bus_index("Musique") >= 0:
		_studio_bed.bus = "Musique"
	_studio_bed.volume_db = -40.0
	add_child(_studio_bed)
	_studio_bed.play()


## Niveau visé (dB) du fond de studio : plus bas quand Paulo parle (fonction pure, testée).
static func studio_bed_db(speaking: bool) -> float:
	return STUDIO_BED_UNDER_VOICE_DB if speaking else STUDIO_BED_DB


func _build_ui() -> void:
	for top in [true, false]:
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.anchor_top = 0.0 if top else 1.0 - BAR
		r.anchor_bottom = BAR if top else 1.0
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		_bars.append(r)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	box.anchor_top = 0.70
	box.anchor_bottom = 1.0 - BAR - 0.02
	box.offset_left = 120
	box.offset_right = -120
	box.alignment = BoxContainer.ALIGNMENT_END
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_who = _label(box, 26, Color(1.0, 0.82, 0.3))
	_text = _label(box, 30, Color(0.98, 0.96, 0.9))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var tbox := VBoxContainer.new()
	tbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(tbox)
	_title = _label(tbox, 68, Color(1.0, 0.9, 0.55))
	_sub = _label(tbox, 30, Color(0.97, 0.95, 0.9))
	_title.text = str(def.get("title", ""))
	_sub.text = str(def.get("subtitle", ""))
	_title.modulate.a = 0.0
	_sub.modulate.a = 0.0
	for idx in _card_paths:
		_build_card(int(idx), _card_paths[idx])
	if not _cards.is_empty():
		_title.visible = false
		_sub.visible = false
	if bool(def.get("studio", false)):
		_dial = RadioDial.new()
		_dial.set_anchors_preset(Control.PRESET_FULL_RECT)
		_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dial.bar = BAR
		add_child(_dial)
	_hint = Label.new()
	var Bindings = preload("res://scripts/core/input_bindings.gd")
	_hint.text = "[%s] Passer" % Bindings.key_text(Bindings.key_of("dialogue_skip"))
	_hint.add_theme_font_size_override("font_size", int(20 * get_node("/root/Settings").text_scale))
	_hint.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 0.8))
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.offset_left = -240
	_hint.offset_top = -64
	_hint.offset_right = -40
	_hint.offset_bottom = -24
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_hint)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)


func _label(parent: Node, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", int(size * get_node("/root/Settings").text_scale))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03))
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _next_shot() -> void:
	_shot += 1
	shot_index = _shot
	_shot_t = 0.0
	var shots: Array = def.get("shots", [])
	if _shot >= shots.size():
		_end()
		return
	var s: Dictionary = shots[_shot]
	var cap: Dictionary = s.get("caption", {})
	if str(cap.get("who", "")) == "Jingle" or (_cards.has(_shot) and str(def.get("when", "")) == "intro"):
		get_node("/root/Sfx").play("jingle_radio")          # indicatif de Radio Pommiers : sur le titre de la mission et dans les flashs de Paulo
	_who.text = str(cap.get("who", ""))
	_text.text = str(cap.get("text", ""))
	if s.has("onoma") and get_node("/root/Settings").onomatopees:
		get_node("/root/Sfx").say_onoma(str(s.onoma), null, "loud")
	_spawn_actors(s)
	if cap.has("text") and _voice and str(cap.get("who", "")) != "Jingle":          # « Jingle » : l'indicatif de la radio, sans voix ni marionnette
		_voice.speak(str(cap.get("who", "")), str(cap.text), float(s.dur) * _pace, VoiceLines.cinematic_key(str(def.get("id", "")), str(cap.text)))   # voix enregistrée, sinon marmonnement pendant tout le plan
	_apply(0.0)


func _clear_actors() -> void:
	for a in _actors:
		if is_instance_valid(a):
			(a as Node).queue_free()
	_actors.clear()


## L'orateur apparaît face à la caméra et gesticule ; celui qui parlait au plan précédent l'écoute à côté, tourné vers lui.
func _spawn_actors(shot: Dictionary) -> void:
	_clear_actors()
	if live_anchors.is_valid():
		anchors.merge(live_anchors.call(), true)
	var a = resolve(shot.cam, anchors)
	if a == null:
		return
	var spot = actor_spot(shot, anchors, a)
	if spot == null:
		spot = speaker_spot(shot, anchors)          # plan large : l'orateur est quand même posé là, la caméra viendra le cadrer
		var host0 := get_parent()
		if spot != null and host0 != null and host0.get("builder") != null:
			var sp: Vector3 = spot
			spot = Vector3(sp.x, float(host0.builder.height_at(sp.x, sp.z)), sp.z)      # au sol réel (ex. Dylan dans la rue, trente mètres sous le point d'ancrage)
	var who := str(shot.get("caption", {}).get("who", ""))
	if spot == null:
		_last_who = ""
		return
	var host := get_parent()
	var p: Vector3 = _free_spot(spot)
	var to_cam := Vector2(a.x - p.x, a.z - p.z)
	var speaker := make_actor(who)
	speaker.talk = 1.0
	if shot.has("pose"):
		speaker.pose_override["mood"] = str(shot.pose)       # « stamp » : l'inspectrice tamponne son carnet
	var cap_s: Dictionary = shot.get("caption", {})
	var expr := ExpressionCues.for_line(who, str(cap_s.get("text", "")), "%s#%d" % [str(def.get("id", "")), _shot])
	if expr != "":
		speaker.expression_manual = expr          # visage de la réplique (joie, haine, dégoût…) : voir ExpressionCues
	host.add_child(speaker)
	speaker.global_position = p
	speaker.rotation.y = atan2(-to_cam.x, -to_cam.y)
	_actors.append(speaker)
	if str(def.get("id", "")) == "m22_scene_visage":          # pastèque en pleine figure (pas de champ dédié : le contrat des cinématiques reste inchangé)
		_splat_face(speaker)
	# Interlocuteur : celui qui parlait au plan précédent, sinon celui qui répondra au plan suivant. Il se tient du côté vide du cadre (là où la caméra décentre
	# l'orateur), un peu en retrait, et les deux se regardent : l'orateur tourne le corps et la tête vers lui, lui vers l'orateur.
	var listener_who := ""
	if _last_who != "" and _last_who != who and _last_spot.distance_to(p) < ACTOR_MAX_DIST:
		listener_who = _last_who
	else:
		var shots_all: Array = def.get("shots", [])
		if _shot + 1 < shots_all.size():
			var nw := str((shots_all[_shot + 1] as Dictionary).get("caption", {}).get("who", ""))
			if nw != "" and nw != "Vous" and nw != "Jingle" and nw != who:
				listener_who = nw
	if listener_who != "":
		var dn := to_cam.normalized() if to_cam.length() > 0.01 else Vector2(0, 1)
		var lat := Vector2(-dn.y, dn.x)
		var sgn := 1.0 if _shot % 2 == 0 else -1.0
		var lp := _listener_spot(p, dn, lat, sgn)
		var listener := make_actor(listener_who)
		host.add_child(listener)
		listener.global_position = lp
		listener.rotation.y = atan2(-(p.x - listener.global_position.x), -(p.z - listener.global_position.z))
		_actors.append(listener)
		var to_l := Vector2(listener.global_position.x - p.x, listener.global_position.z - p.z)
		if to_l.length() > 0.1:
			var v := (dn * 0.9 + to_l.normalized() * 0.5).normalized()          # trois quarts : à la fois vers la caméra et vers l'interlocuteur
			speaker.rotation.y = atan2(-v.x, -v.y)
	_last_who = who
	_last_spot = p


## Pastèque écrasée sur le visage (plan « splat ») : jus rose sur le front et les joues, quelques morceaux de chair et d'écorce.
func _splat_face(m: CharacterModel) -> void:
	var head: Node3D = m._head
	if head == null:
		return
	var pink := StandardMaterial3D.new()
	pink.albedo_color = Color(0.97, 0.3, 0.45)
	var rind := StandardMaterial3D.new()
	rind.albedo_color = Color(0.16, 0.46, 0.2)
	for sp in [[0.0, 0.02, 0.05, 1.0], [-0.09, 0.07, 0.03, 0.7], [0.09, -0.05, 0.03, 0.7], [0.02, -0.1, 0.02, 0.6], [-0.1, -0.06, 0.02, 0.5]]:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.11 * float(sp[3])
		sm.height = sm.radius * 1.2
		mi.mesh = sm
		mi.material_override = pink
		mi.position = CharacterModel.on_head(float(sp[0]), float(sp[1]), float(sp[2]) * 0.3)
		mi.scale = Vector3(1.0, 1.0, 0.45)
		head.add_child(mi)
	var piece := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.1, 0.03, 0.06)
	piece.mesh = bm
	piece.material_override = rind
	piece.position = CharacterModel.on_head(0.1, 0.13, 0.04)
	piece.rotation = Vector3(0.2, 0.0, 0.5)
	head.add_child(piece)


## Place de l'interlocuteur : côte à côte avec l'orateur (écart LISTENER_GAP_MIN..LISTENER_GAP_MAX), côté préféré puis côté opposé, puis plus loin, puis un peu
## plus en retrait. Jamais sur l'orateur ni dans un décor ; s'il n'y a vraiment pas de place, le moins mauvais emplacement libre à distance correcte.
const LISTENER_GAP_MIN := 0.85
const LISTENER_GAP_MAX := 2.2


func _listener_spot(p: Vector3, dn: Vector2, lat: Vector2, sgn: float) -> Vector3:
	var best := Vector3.INF
	var best_d := INF
	for back in [0.35, 0.0, 0.7]:
		for gap in [0.95, 1.15, 1.4, 1.8]:
			for side in [sgn, -sgn]:
				var c := Vector3(p.x + lat.x * gap * side - dn.x * back, p.y, p.z + lat.y * gap * side - dn.y * back)
				var f := _free_spot(c, p, LISTENER_GAP_MIN, 0.6 * 3.0)
				var d := Vector2(f.x - p.x, f.z - p.z).length()
				if d >= LISTENER_GAP_MIN and d <= LISTENER_GAP_MAX and Vector2(f.x - c.x, f.z - c.z).length() < 0.35:
					return f          # tombé à peu près là où on le voulait
				if d >= LISTENER_GAP_MIN and absf(d - gap) < best_d:
					best_d = absf(d - gap)
					best = f
	if best != Vector3.INF:
		return best
	return _free_spot(Vector3(p.x + lat.x * 1.2 * sgn, p.y, p.z + lat.y * 1.2 * sgn), p, LISTENER_GAP_MIN)


## Emplacement libre le plus proche de `want` (spirale de 0,6 m) : un orateur ne se tient jamais DANS une camionnette, une barrière, un stand ou un mur (les objets
## et bâtiments solides comptent ; les joueurs, masqués pendant la scène, non).
func _free_spot(want: Vector3, avoid := Vector3.INF, avoid_dist := 0.0, max_radius := 4.8) -> Vector3:
	var host := get_parent()
	if host == null or not host.has_method("find_free_spawn") or host.get("builder") == null:
		return want
	var space: PhysicsDirectSpaceState3D = host.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = 1.75
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 0xFFFFF
	q.exclude = _player_rids()
	for ring in range(0, int(max_radius / 0.6) + 1):
		var count := maxi(1, ring * 8)
		for k in count:
			var ang := TAU * float(k) / float(count)
			var c := Vector3(want.x + cos(ang) * float(ring) * 0.6, 0.0, want.z + sin(ang) * float(ring) * 0.6)
			if avoid != Vector3.INF and Vector2(c.x - avoid.x, c.z - avoid.z).length() < avoid_dist:
				continue          # trop près de l'autre personnage : les deux se chevaucheraient
			c.y = maxf(float(host.builder.height_at(c.x, c.z)), want.y - 0.6)
			c.y = maxf(c.y, _socle_y(space, c))          # terrain de foot, place du méchoui… : le sol surélevé, pas le terrain dessous (orateur enterré jusqu'au buste)
			q.transform = Transform3D(Basis(), c + Vector3(0, 1.15, 0))
			if space.intersect_shape(q, 1).is_empty():
				return c
	return want


## Sol praticable sous `c` jusqu'à 3,2 m au-dessus du terrain (socle surélevé d'un lieu de mission, pelouse du stade, estrade…), ou -INF.
## Plus haut, c'est un toit : on ne l'y pose pas.
func _socle_y(space: PhysicsDirectSpaceState3D, c: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(c.x, c.y + 3.2, c.z), Vector3(c.x, c.y - 0.5, c.z))
	q.exclude = _player_rids()
	var r := space.intersect_ray(q)
	if not r.is_empty() and (r.normal as Vector3).y > 0.7:
		return float(r.position.y)
	return -INF


## Corps physiques des joueurs et compagnons (masqués pendant la scène) : jamais des obstacles pour l'orateur ni pour la caméra.
func _player_rids() -> Array[RID]:
	var ex: Array[RID] = []
	var pr = get_parent().get("players_root") if get_parent() != null else null
	if pr != null:
		for b in (pr as Node).get_children():
			if b is CollisionObject3D:
				ex.append((b as CollisionObject3D).get_rid())
	return ex


func _apply(u: float) -> void:
	var shots: Array = def.get("shots", [])
	if _shot >= shots.size():
		return
	if live_anchors.is_valid():
		anchors.merge(live_anchors.call(), true)
	var st = shot_state(shots[_shot], u, anchors)
	if st == null:
		return
	if _actors.size() > 0 and is_instance_valid(_actors[0]) and not bool((shots[_shot] as Dictionary).get("wide", false)):      # « wide » : plan d'ensemble gardé, pas de gros plan
		var cu = closeup_state(u, (_actors[0] as Node3D).global_position, (shot_state(shots[_shot], 0.0, anchors).cam as Vector3), _shot, shots[_shot].has("pose"))
		if cu != null:
			var head: Vector3 = (_actors[0] as Node3D).global_position + Vector3(0, 1.6, 0)      # le rayon part du visage, pas du point visé (décalé au tiers)
			var rq := PhysicsRayQueryParameters3D.create(head, cu.cam)
			rq.collision_mask = 0xFFFFF & ~SoloSolids.LAYER          # ni les figurants solides ni les joueurs masqués ne comptent comme mur
			rq.exclude = _player_rids()
			var hit := _cam.get_world_3d().direct_space_state.intersect_ray(rq)
			if not hit.is_empty():                 # un mur ou une camionnette entre le visage et la caméra : on la rapproche (jamais à l'intérieur)
				var dist: float = maxf(head.distance_to(hit.position) - 0.25, 0.9)
				cu.cam = head + (cu.cam - head).normalized() * dist
			st = cu
	if (st.cam as Vector3).distance_to(st.look) < 0.01:
		return
	_cam.fov = st.fov
	_cam.look_at_from_position(st.cam, st.look, Vector3.UP)
	if _actors.size() > 0 and is_instance_valid(_actors[0]):
		if _actors.size() > 1 and is_instance_valid(_actors[1]):
			(_actors[0] as CharacterModel).look_target = (_actors[1] as Node3D).global_position + Vector3(0, 1.5, 0)      # l'orateur regarde son interlocuteur
		else:
			(_actors[0] as CharacterModel).look_target = st.cam                                      # seul : il regarde la caméra
		if _actors.size() > 1 and is_instance_valid(_actors[1]):
			(_actors[1] as CharacterModel).look_target = (_actors[0] as Node3D).global_position + Vector3(0, 1.5, 0)      # l'autre le regarde


func _read_pace() -> float:
	var st := get_node_or_null("/root/Settings")
	return float(st.dialogue_pace) if st else 1.0


func _process(delta: float) -> void:
	if _done:
		return
	if _studio_bed:
		var target := studio_bed_db(_voice != null and _voice.is_speaking())
		if _total - _t < FADE * 3.0:
			target = -40.0                     # fin de la scène : le fond s'efface avec l'image
		_studio_bed.volume_db = move_toward(_studio_bed.volume_db, target, STUDIO_BED_FADE * delta)
	_t += delta
	_shot_t += delta
	var shots: Array = def.get("shots", [])
	if _shot < shots.size():
		var dur := float(shots[_shot].dur) * _pace
		_apply(_shot_t / dur)
		if _shot_t >= dur:
			_next_shot()
	# Fondus d'ouverture et de fermeture, bandes, carton de titre (premier plan).
	_fade.color.a = clampf(1.0 - _t / FADE, 0.0, 1.0) if _t < FADE else clampf((_t - (_total - FADE)) / FADE, 0.0, 1.0)
	if _shot == 0 and _cards.is_empty():
		var a := clampf((_shot_t - 0.5) / 0.8, 0.0, 1.0) * clampf((3.6 - _shot_t) / 0.8, 0.0, 1.0)
		_title.modulate.a = a
		_sub.modulate.a = a
	else:
		_title.modulate.a = 0.0
		_sub.modulate.a = 0.0
	for idx in _cards:
		var card: Control = _cards[idx]
		if _shot == idx and _shot < shots.size():
			var dur := float(shots[_shot].dur) * _pace
			card.modulate.a = card_alpha(_shot_t, dur)
			var logos: Array = _card_logos[idx]
			for i in logos.size():
				(logos[i] as TextureRect).scale = Vector2.ONE * card_scale(_shot_t - 0.25 * i)   # arrivée en « tampon » : un peu trop grand, puis se pose ; le second logo suit
		else:
			card.modulate.a = 0.0
	_text.modulate.a = clampf(_shot_t / 0.4, 0.0, 1.0)


## Cartons : un plan sans légende ajouté à la scène, où un logo plein écran se pose sur l'image assombrie. En ouverture : le titre de la mission
## (intro), « mission terminée / ratée » (done / failed), le jingle de Radio Pommiers (radio). En clôture de la dernière scène qui suit une
## réussite (épilogue s'il y en a un, sinon liaison, sinon flash radio) : « À suivre » puis le titre de la mission suivante.
## Renvoie {"def": scène avec les plans cartons, "cards": {indice du plan: [chemins des logos]}}.
const CARD_DUR := 3.4
const UI := "res://assets/ui/"

static func opening_logo(d: Dictionary) -> String:
	var m := str(d.get("mission", ""))
	match str(d.get("when", "")):
		"intro":
			return UI + "missions/%s_titre.png" % m
		"done":
			return UI + "missions/mission_terminee.png"
		"failed":
			return UI + "missions/mission_ratee.png"
		"radio":
			return UI + "radio_pommiers.png"
	return ""


static func next_mission(m: String) -> String:
	return "m%02d" % (int(m.substr(1)) + 1) if m.length() == 3 else ""


## Dernière scène jouée après la réussite de la mission `m` : celle qui porte le carton « À suivre ».
static func last_after_done(m: String) -> String:
	for w in ["epilogue", "bridge", "radio"]:
		if FileAccess.file_exists(DIR + "%s_%s.json" % [m, w]):
			return w
	return ""


static func closing_logos(d: Dictionary) -> Array:
	var m := str(d.get("mission", ""))
	var when := str(d.get("when", ""))
	if not when in ["epilogue", "bridge", "radio"] or last_after_done(m) != when:
		return []
	var nxt := UI + "missions/%s_titre.png" % str(d.get("next", next_mission(m)))
	if not ResourceLoader.exists(nxt) or not ResourceLoader.exists(UI + "missions/a_suivre.png"):
		return []
	return [UI + "missions/a_suivre.png", nxt]


static func plan_cards(d: Dictionary) -> Dictionary:
	var shots: Array = d.get("shots", [])
	if shots.is_empty():
		return {"def": d, "cards": {}}
	var open := opening_logo(d)
	var close := closing_logos(d)
	if not ResourceLoader.exists(open):
		open = ""
	if open == "" and close.is_empty():
		return {"def": d, "cards": {}}
	var out := d.duplicate(true)
	var all: Array = out.shots
	var cards := {}
	if open != "":
		var first: Dictionary = all[0]
		var card := {"dur": CARD_DUR, "cam": first.cam, "look": first.look, "fov": float(first.get("fov", 55.0)), "card": true}
		for k in ["cam_to", "look_to"]:
			if first.has(k):
				card[k] = first[k]
		all.insert(0, card)
		cards[0] = [open]
	if not close.is_empty():                # en clôture : la caméra reste sur la fin du dernier plan
		var last: Dictionary = all[all.size() - 1]
		all.append({"dur": CARD_DUR + 0.6, "cam": last.get("cam_to", last.cam), "look": last.get("look_to", last.look), "fov": float(last.get("fov", 55.0)), "card": true})
		cards[all.size() - 1] = close
	return {"def": out, "cards": cards}


## Opacité du carton pendant son plan : arrivée rapide, tenue, sortie en fondu.
static func card_alpha(t: float, dur: float) -> float:
	return clampf(t / 0.3, 0.0, 1.0) * clampf((dur - t) / 0.5, 0.0, 1.0)


## Échelle du logo : arrive à 118 %, rebondit sous 100 %, se pose (t en secondes depuis le début du carton).
static func card_scale(t: float) -> float:
	if t <= 0.0:
		return 1.18
	var k := clampf(t / 0.55, 0.0, 1.0)
	return 1.0 + 0.18 * (1.0 - k) * cos(k * PI * 1.5)


func _build_card(idx: int, paths: Array) -> void:
	var card := Control.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.modulate.a = 0.0
	add_child(card)
	_cards[idx] = card
	_card_logos[idx] = []
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.06, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(center)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(box)
	var m := str(def.get("mission", ""))
	if idx == 0 and str(def.get("when", "")) == "intro" and m.length() == 3:
		var num := _label(box, 34, Color(1.0, 0.85, 0.4))
		num.text = "MISSION %d" % int(m.substr(1))
	for i in paths.size():
		var tex := load(paths[i]) as Texture2D
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var w := 900.0 if i == 0 else 560.0
		var h := minf(w * tex.get_height() / tex.get_width(), 440.0 if i == 0 else 260.0)
		tr.custom_minimum_size = Vector2(h * tex.get_width() / tex.get_height(), h)
		tr.pivot_offset = tr.custom_minimum_size * 0.5
		box.add_child(tr)
		(_card_logos[idx] as Array).append(tr)


## Cadran de poste à lampes dans la bande du haut (scènes radio) : l'aiguille rouge balaie la bande FM et se cale sur 98.3,
## et un voyant « À L'ANTENNE » clignote dans la bande du bas.
class RadioDial extends Control:
	var bar := 0.12
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var sz := size
		var bh := sz.y * bar
		var r := Rect2(sz.x * 0.2, bh * 0.2, sz.x * 0.6, bh * 0.6)
		draw_rect(r.grow(6), Color(0.42, 0.26, 0.14))               # cadre bois
		draw_rect(r, Color(0.96, 0.9, 0.72))                         # verre crème
		var font := get_theme_default_font()
		for f in range(88, 109):
			var x := r.position.x + (f - 88) / 20.0 * r.size.x
			var big := f % 2 == 0
			draw_line(Vector2(x, r.end.y - (r.size.y * (0.42 if big else 0.22))), Vector2(x, r.end.y - 4), Color(0.3, 0.2, 0.12), 2.0 if big else 1.0)
			if big and f > 88 and f < 108:
				draw_string(font, Vector2(x - 24, r.position.y + 22), str(f), HORIZONTAL_ALIGNMENT_CENTER, 48, 18, Color(0.3, 0.2, 0.12))
		# Aiguille : balaie depuis 88, dépasse un peu et se cale sur 98.3.
		var k := clampf(t / 1.4, 0.0, 1.0)
		var f := 88.0 + 10.3 * (1.0 - pow(1.0 - k, 3.0)) + 0.6 * sin(k * PI * 3.0) * (1.0 - k)
		var nx := r.position.x + (f - 88.0) / 20.0 * r.size.x
		draw_line(Vector2(nx, r.position.y - 4), Vector2(nx, r.end.y + 4), Color(0.85, 0.1, 0.08), 4.0)
		draw_string(font, Vector2(r.position.x - 250, r.position.y + r.size.y * 0.7), "RADIO POMMIERS", HORIZONTAL_ALIGNMENT_RIGHT, 230, 26, Color(0.98, 0.85, 0.45))
		draw_string(font, Vector2(r.end.x + 20, r.position.y + r.size.y * 0.7), "98.3 FM", HORIZONTAL_ALIGNMENT_LEFT, 230, 26, Color(0.98, 0.85, 0.45))
		# Voyant « À L'ANTENNE » en bas à gauche.
		var on := fmod(t, 1.0) < 0.6
		var c := Vector2(60, sz.y - bh * 0.5)
		draw_circle(c, 11.0, Color(1.0, 0.15, 0.1) if on else Color(0.35, 0.08, 0.06))
		draw_string(font, c + Vector2(22, 9), "À L'ANTENNE", HORIZONTAL_ALIGNMENT_LEFT, 300, 24, Color(1.0, 0.92, 0.85))


func _input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed("dialogue_skip") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_end()


func skip() -> void:
	_end()


func _end() -> void:
	if _done:
		return
	_done = true
	active = false
	studio = false
	shot_index = -1
	if _we_paused:
		get_tree().paused = false
	_clear_actors()
	if is_instance_valid(_studio):
		_studio.queue_free()
	if _studio_bed:
		_studio_bed.stop()
	if _voice:
		_voice.stop()
	for b in _hidden_bodies:
		if is_instance_valid(b):
			(b as Node3D).visible = true
	for m in _markers:
		if is_instance_valid(m):
			(m as Node3D).visible = true
	for c in _hidden:
		if is_instance_valid(c):
			(c as CanvasLayer).visible = true
	if is_instance_valid(_prev_cam):
		_prev_cam.make_current()
	if is_instance_valid(_cam):
		_cam.queue_free()
	finished.emit(str(def.get("id", "")))
	queue_free()
