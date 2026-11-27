class_name VoicePlayer
extends Node
## Joue le plan de parole d'une réplique (voir VoiceScript) : une syllabe à chaque échéance, même quand le jeu est en pause (cinématiques).
## Une nouvelle réplique coupe la précédente. Muet en headless et si les voix sont coupées dans les options.

var _plan: Array = []
var _t := 0.0
var _i := 0
var syllables_played := 0         ## syllabes jouées depuis le début (tests)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "Voix"


func speak(speaker: String, text: String, seconds: float) -> void:
	_plan = VoiceScript.plan(text, seconds, speaker)
	_t = 0.0
	_i = 0


func stop() -> void:
	_plan = []


func _process(delta: float) -> void:
	if _i >= _plan.size():
		return
	_t += delta
	var st := get_node_or_null("/root/Settings")
	var sfx := get_node_or_null("/root/Sfx")
	while _i < _plan.size() and float(_plan[_i].t) <= _t:
		var s: Dictionary = _plan[_i]
		_i += 1
		syllables_played += 1
		if sfx and DisplayServer.get_name() != "headless" and (st == null or bool(st.get("voices"))):
			sfx.play("babble", float(s.db), float(s.pitch))
