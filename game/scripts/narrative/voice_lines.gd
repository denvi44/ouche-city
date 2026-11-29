class_name VoiceLines
extends RefCounted
## Répliques doublées (voix enregistrées, générées par tools/voix_elevenlabs.py) : res://assets/voix/<clé>.ogg.
## Clé d'une réplique Yarn : son identifiant `#line:`. Clé d'une légende de cinématique : `<id de la scène>_<md5 du texte, 8 car.>`,
## si bien qu'un texte modifié perd sa voix (on retombe sur le marmonnement) au lieu de dire autre chose que le sous-titre.
## Sans fichier pour une clé, rien ne change : le marmonnement syllabique (VoiceScript) reste la voix par défaut.

const DIR := "res://assets/voix/"
const TAIL := 0.35                  # silence laissé après la voix avant la réplique ou le plan suivant

static var _lengths := {}           # clé -> durée en secondes (0 : pas de voix), mis en cache


static func cinematic_key(scene_id: String, text: String) -> String:
	return "%s_%s" % [scene_id, text.md5_text().substr(0, 8)]


static func path_for(key: String) -> String:
	return DIR + key + ".ogg"


static func has_voice(key: String) -> bool:
	return length_of(key) > 0.0


static func stream_for(key: String) -> AudioStream:
	if key == "" or not ResourceLoader.exists(path_for(key)):
		return null
	return load(path_for(key)) as AudioStream


## Durée de la voix enregistrée (0 si la réplique n'est pas doublée).
static func length_of(key: String) -> float:
	if key == "":
		return 0.0
	if not _lengths.has(key):
		var s := stream_for(key)
		_lengths[key] = s.get_length() if s else 0.0
	return float(_lengths[key])


## Temps à laisser à une réplique : au moins le temps de lecture prévu, et toute la voix si elle est plus longue.
static func fit(seconds: float, key: String) -> float:
	var l := length_of(key)
	return maxf(seconds, l + TAIL) if l > 0.0 else seconds
