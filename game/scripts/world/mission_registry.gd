class_name MissionRegistry
extends RefCounted
## Registre des missions « bonus » (à partir de la mission 10) : une entrée suffit à les brancher au monde, au menu et à la progression, sans toucher au code des missions 1 à 9.
## Pour ajouter une mission : une entrée ici, un fichier `missions/mNN_<slug>.json` (contrat), un script `scripts/world/missions/mission_mNN.gd` (hérite de MissionScripted),
## des dialogues `narrative/dialogues/`, des cinématiques `narrative/cinematics/` et un logo `assets/ui/missions/mNN_titre.png`.

## clé -> {id, script, on_foot (se joue à pied), title, requires (id de la mission qui l'ouvre)}
const EXTRA := {
	"m17": {"id": "m17_picogny_fc", "script": "res://scripts/world/missions/mission_m17.gd", "on_foot": true, "title": "Le Picogny FC", "requires": "m09_siege_des_bretons"},
}


static func has(key: String) -> bool:
	return EXTRA.has(key)


static func keys() -> Array:
	var out: Array = EXTRA.keys()
	out.sort()
	return out


static func mission_id(key: String) -> String:
	return str(EXTRA[key].id) if EXTRA.has(key) else ""


static func on_foot(key: String) -> bool:
	return EXTRA.has(key) and bool(EXTRA[key].on_foot)


static func title(key: String) -> String:
	return str(EXTRA[key].title) if EXTRA.has(key) else ""


static func requires(key: String) -> String:
	return str(EXTRA[key].requires) if EXTRA.has(key) else ""


## Instance de la mission (null si la clé est inconnue).
static func create(key: String) -> Node:
	if not EXTRA.has(key):
		return null
	var scr = load(str(EXTRA[key].script))
	return scr.new() if scr != null else null
