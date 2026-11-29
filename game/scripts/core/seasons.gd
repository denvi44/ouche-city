class_name Seasons
extends RefCounted
## Les trois saisons de Frouch City : un « jeu » par saison, même code et mêmes assets (décision du 29/11/2026).
##   Saison 1 : missions 1 à 9 (le Label, carnet d'épreuves de l'inspectrice Hautefeuille, final : le siège des Bretons)
##   Saison 2 : missions 10 à 19
##   Saison 3 : missions 20 à 30
## Chaque saison a sa propre sauvegarde (`Progress`, user://saves/saisonN.json), s'ouvre sur sa première mission et son enchaînement
## s'arrête à sa dernière mission. Un seul jeu : l'écran titre propose les trois saisons, mais une saison ne s'ouvre que quand la
## précédente est finie (sa dernière mission réussie). La saison active vient de `--saison=N` (tests), sinon du dernier choix au menu.

const ALL := {
	1: {"first": 1, "last": 9, "title": "Saison 1", "subtitle": "Le Label"},
	2: {"first": 10, "last": 19, "title": "Saison 2", "subtitle": ""},
	3: {"first": 20, "last": 30, "title": "Saison 3", "subtitle": ""},
}


static func numbers() -> Array:
	return [1, 2, 3]


static func is_valid(n: int) -> bool:
	return ALL.has(n)


## Numéro d'une mission (« m12 » ou « m12_inspectrice_debarque » → 12) ; 0 si ce n'est pas une mission.
static func mission_number(key_or_id: String) -> int:
	if key_or_id.length() < 3 or not key_or_id.begins_with("m") or not key_or_id.substr(1, 2).is_valid_int():
		return 0
	return int(key_or_id.substr(1, 2))


## Saison d'une mission ; 0 si inconnue.
static func of(key_or_id: String) -> int:
	var n := mission_number(key_or_id)
	for s in ALL:
		if n >= int(ALL[s].first) and n <= int(ALL[s].last):
			return s
	return 0


static func contains(season: int, key_or_id: String) -> bool:
	return of(key_or_id) == season and season != 0


static func first_key(season: int) -> String:
	return "m%02d" % int(ALL[season].first) if ALL.has(season) else "m01"


static func last_key(season: int) -> String:
	return "m%02d" % int(ALL[season].last) if ALL.has(season) else "m09"


## Clés des missions de la saison, dans l'ordre (« m10 », « m11 », …).
static func keys(season: int) -> Array:
	var out := []
	if ALL.has(season):
		for n in range(int(ALL[season].first), int(ALL[season].last) + 1):
			out.append("m%02d" % n)
	return out


static func is_last(key_or_id: String) -> bool:
	var s := of(key_or_id)
	return s != 0 and mission_number(key_or_id) == int(ALL[s].last)


static func is_first(key_or_id: String) -> bool:
	var s := of(key_or_id)
	return s != 0 and mission_number(key_or_id) == int(ALL[s].first)


static func title(season: int) -> String:
	if not ALL.has(season):
		return ""
	var sub := str(ALL[season].subtitle)
	return str(ALL[season].title) + (" · " + sub if sub != "" else "")


static func save_path(season: int) -> String:
	return "user://saves/saison%d.json" % season


## Saison finie d'après les missions de sa sauvegarde : sa dernière mission est réussie.
static func finished(missions: Dictionary, season: int) -> bool:
	if not ALL.has(season):
		return false
	for id in missions:
		if mission_number(str(id)) == int(ALL[season].last) and missions[id] is Dictionary and str(missions[id].get("state", "")) == "done":
			return true
	return false


## Une ancienne sauvegarde unique (solo.json, avant le découpage) réduite aux missions d'une saison. L'argent, la réputation et les
## véhicules restent à la saison 1 (gagnés là pour l'essentiel) ; les autres saisons repartent de zéro, avec leurs seules missions.
static func split_legacy(legacy: Dictionary, season: int) -> Dictionary:
	var out: Dictionary = legacy.duplicate(true)
	var missions := {}
	for id in (legacy.get("missions", {}) as Dictionary):
		if contains(season, str(id)):
			missions[id] = legacy.missions[id]
	out["missions"] = missions
	out["unlocks"] = (legacy.get("unlocks", []) as Array).filter(func(u): return not str(u).begins_with("m") or contains(season, str(u)))
	if season != 1:
		out["money"] = 0
		out["reputation"] = {}
		out["vehicles"] = []
		out["position"] = [0.0, 0.0, 0.0]
	return out
