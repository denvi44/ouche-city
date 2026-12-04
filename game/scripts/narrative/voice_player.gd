class_name VoicePlayer
extends Node
## Voix d'une réplique, même quand le jeu est en pause (cinématiques). Une nouvelle réplique coupe la précédente.
## Si la réplique est doublée (VoiceLines), on joue l'enregistrement ; sinon le plan de parole de VoiceScript, une syllabe marmonnée
## à chaque échéance. Muet en headless et si les voix sont coupées dans les options.

var _plan: Array = []
var _t := 0.0
var _i := 0
var _audio: AudioStreamPlayer
var syllables_played := 0         ## syllabes jouées depuis le début (tests)
var last_voiced_key := ""         ## dernière réplique doublée lancée (tests)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "Voix"
	_audio = AudioStreamPlayer.new()
	_audio.name = "Enregistrement"
	if AudioServer.get_bus_index("Effets") >= 0:
		_audio.bus = "Effets"
	add_child(_audio)


func _enabled() -> bool:
	var st := get_node_or_null("/root/Settings")
	return DisplayServer.get_name() != "headless" and (st == null or bool(st.get("voices")))


## `key` : clé de doublage (identifiant de réplique Yarn ou VoiceLines.cinematic_key) ; vide = pas de voix enregistrée.
func speak(speaker: String, text: String, seconds: float, key := "") -> void:
	stop()
	var stream := VoiceLines.stream_for(key)
	if stream:
		last_voiced_key = key
		if _enabled() and _audio:
			_audio.stream = stream
			_audio.play()
		return
	_plan = VoiceScript.plan(text, seconds, speaker)
	_t = 0.0
	_i = 0


## Une réplique est-elle en train d'être dite (enregistrement ou marmonnement) ?
func is_speaking() -> bool:
	return (_audio != null and _audio.playing) or _i < _plan.size()


func stop() -> void:
	_plan = []
	if _audio and _audio.playing:
		_audio.stop()


func _process(delta: float) -> void:
	if _i >= _plan.size():
		return
	_t += delta
	var sfx := get_node_or_null("/root/Sfx")
	while _i < _plan.size() and float(_plan[_i].t) <= _t:
		var s: Dictionary = _plan[_i]
		_i += 1
		syllables_played += 1
		if sfx and _enabled():
			sfx.play("babble", float(s.db), float(s.pitch))
