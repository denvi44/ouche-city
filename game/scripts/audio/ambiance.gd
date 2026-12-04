class_name Ambiance
extends Node
## Ambiance sonore de la ville (agent 08) : vent permanent, rumeur du village (feuillages, voix au loin : AUCUNE circulation), chants
## d'oiseaux le jour, cloches de l'église à l'heure pile seulement (coups spatialisés près de l'église, volée lointaine partout) et
## petits bruits de fond au hasard (chien au loin).
## Les voitures ne sont jamais tirées au sort ici : chaque voiture de la vie ambiante porte son propre bruit de moteur (AmbientLife),
## donc on n'entend une voiture que s'il y en a une, là où elle roule.
## L'ambiance continue pendant les cinématiques (le jeu est en pause en solo) pour habiller les dialogues ; elle s'efface au studio
## de Radio Pommiers et se tait sous le menu pause.

const BIRD_HOURS := Vector2(6.0, 21.0)
const VILLAGE_DB := -4.0                 ## rumeur du village le jour (la nuit : 10 dB de moins)
## Bruits de fond tirés au sort : nom du son -> poids du tirage. Ni voiture, ni klaxon, ni cloche (ils ne sonnent que s'ils existent dans la scène).
const STREET := {"dog_far": 1.0}
const STREET_GAP := Vector2(14.0, 30.0)  ## secondes entre deux bruits de fond
## Ambiance du lieu de la mission, en boucle par-dessus la rumeur du village (res://assets/audio/amb_<lieu>.ogg, ElevenLabs).
const PLACES := {
	"m04": "kermesse", "m05": "ferme", "m07": "kermesse", "m08": "ferme", "m10": "kermesse", "m11": "kermesse",
	"m13": "foret_nuit", "m14": "kermesse", "m16": "foret_nuit", "m21": "kermesse", "m23": "foret_nuit",
	"m25": "kermesse", "m26": "plage", "m28": "kermesse", "m30": "ferme",
}
const PLACE_DB := -6.0
const VILLAGE_UNDER_PLACE_DB := -8.0     ## la rumeur du village se fait discrète sous l'ambiance d'un lieu

var day_night: DayNight
var mission_key := ""                    ## m01… : choisit l'ambiance du lieu (PLACES)
var _place: AudioStreamPlayer
var church_pos := Vector3.ZERO
var has_church := false
var _wind: AudioStreamPlayer
var _village: AudioStreamPlayer
var _street: AudioStreamPlayer
var _street_t := 4.0
var street_played: Array[String] = []     ## événements de rue joués (tests)
var _bird_t := 5.0
var _last_hour := -1
var _strikes_left := 0
var _strike_t := 0.0


var _sfx                   ## services du jeu (autoloads), lus à l'exécution pour que la classe se compile aussi dans les tests
var _settings


func _ready() -> void:
	_sfx = get_node("/root/Sfx")
	_settings = get_node("/root/Settings")
	process_mode = Node.PROCESS_MODE_ALWAYS           # l'ambiance habille aussi les cinématiques (jeu en pause en solo)
	if _sfx.enabled:
		_wind = AudioStreamPlayer.new()
		_wind.stream = _sfx.stream_for("wind")
		_wind.bus = "Ambiance"
		_wind.volume_db = -14.0
		add_child(_wind)
		_wind.play()
		var v: AudioStream = _sfx.stream_for("village")
		if v is AudioStreamOggVorbis:
			(v as AudioStreamOggVorbis).loop = true
		_village = AudioStreamPlayer.new()
		_village.stream = v
		_village.bus = "Ambiance"
		_village.volume_db = VILLAGE_DB
		add_child(_village)
		_village.play()
		_street = AudioStreamPlayer.new()
		_street.bus = "Ambiance"
		add_child(_street)
		var place := place_of(mission_key)
		var path := "res://assets/audio/amb_%s.ogg" % place
		if place != "" and ResourceLoader.exists(path):
			var ps: AudioStream = load(path)
			if ps is AudioStreamOggVorbis:
				(ps as AudioStreamOggVorbis).loop = true
			_place = AudioStreamPlayer.new()
			_place.stream = ps
			_place.bus = "Ambiance"
			_place.volume_db = PLACE_DB
			add_child(_place)
			_place.play()


## Lieu sonore d'une mission ("" = le village seul ; fonction pure, testée).
static func place_of(key: String) -> String:
	return str(PLACES.get(key, ""))


## Événement de rue tiré au sort selon les poids (`roll` dans [0, 1[ ; fonction pure, testée).
static func pick_street(roll: float) -> String:
	var total := 0.0
	for k in STREET:
		total += float(STREET[k])
	var acc := 0.0
	for k in STREET:
		acc += float(STREET[k]) / total
		if roll < acc:
			return k
	return STREET.keys().back()


## Niveau de la rumeur du village selon l'heure et la scène (dB).
static func village_db(hour: float, in_studio: bool) -> float:
	var db := VILLAGE_DB if hour >= 6.0 and hour <= 22.0 else VILLAGE_DB - 10.0
	return db - 22.0 if in_studio else db


func _play_street(name: String) -> void:
	street_played.append(name)
	if _street == null:
		return
	_street.stream = _sfx.stream_for(name)
	_street.volume_db = randf_range(-9.0, -3.0) - (22.0 if CinematicPlayer.studio else 0.0)
	_street.pitch_scale = randf_range(0.94, 1.06)
	_street.play()
	var catalog: Dictionary = (_sfx.get_script() as Script).get_script_constant_map().get("CATALOG", {})
	var cap: String = catalog.get(name, {}).get("caption", "")
	if cap != "" and _settings.subtitles and not CinematicPlayer.studio:
		_sfx.caption.emit(cap, 2.6)


## Nombre de coups à l'heure donnée (cadran de 12 h, plafonné pour ne pas sonner trop longtemps).
static func strikes_for(hour: int) -> int:
	var h := hour % 12
	return mini(12 if h == 0 else h, 4)


func _process(delta: float) -> void:
	var menu := get_tree().paused and not CinematicPlayer.active          # menu pause : l'ambiance se tait
	for pl in [_wind, _village, _street, _place]:
		if pl:
			(pl as AudioStreamPlayer).stream_paused = menu
	if menu or day_night == null:
		return
	if _village:
		var target := village_db(day_night.hour, CinematicPlayer.studio) + (VILLAGE_UNDER_PLACE_DB if _place else 0.0)
		_village.volume_db = move_toward(_village.volume_db, target, delta * 20.0)
	if _place:
		_place.volume_db = move_toward(_place.volume_db, PLACE_DB - (22.0 if CinematicPlayer.studio else 0.0), delta * 20.0)
	_street_t -= delta
	if _street_t <= 0.0:
		_street_t = randf_range(STREET_GAP.x, STREET_GAP.y)
		if _street == null or not _street.playing:
			_play_street(pick_street(randf()))
	var h := int(floor(day_night.hour))
	if _last_hour < 0:
		_last_hour = h
	elif h != _last_hour:
		_last_hour = h
		if h >= 8 and h <= 20 and has_church:
			_strikes_left = strikes_for(h)
			_strike_t = 0.0
			_play_street("church_peal")                 # la volée s'entend de partout, au loin
	if _strikes_left > 0:
		_strike_t -= delta
		if _strike_t <= 0.0:
			_strikes_left -= 1
			_strike_t = 1.8
			_sfx.play_at("bell", church_pos + Vector3(0, 25.0, 0))
	# Oiseaux : le jour seulement, à intervalles irréguliers.
	_bird_t -= delta
	if _bird_t <= 0.0:
		_bird_t = randf_range(6.0, 14.0)
		if day_night.hour >= BIRD_HOURS.x and day_night.hour <= BIRD_HOURS.y:
			_sfx.play("bird", randf_range(-3.0, 2.0), randf_range(0.85, 1.25))
