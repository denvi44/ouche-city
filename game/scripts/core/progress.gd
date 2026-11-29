extends Node
## Progression du joueur en solo (agent 12) — autoload « Progress ».
## Sauvegarde locale conforme à contracts/save.schema.json, écrite uniquement par le serveur local :
## argent, état et médaille de chaque mission, réputation, déblocages, véhicules.
## Le client ne décide jamais de ces valeurs. En mode headless (tests, serveur dédié) rien n'est
## écrit sur disque sauf si `--save=CHEMIN` est donné.
## Une sauvegarde par saison (voir `Seasons`) : user://saves/saison1.json, saison2.json, saison3.json. L'ancienne sauvegarde unique
## (solo.json) est répartie entre les saisons la première fois qu'on ouvre chacune, sans être effacée.

signal changed

const LEGACY_PATH := "user://saves/solo.json"      # sauvegarde unique d'avant le découpage en saisons
const SCHEMA_VERSION := 1

var season := 1
var path := Seasons.save_path(1)
var persist := true
var data := {}
var _custom := ""          # `--save=CHEMIN` : chemin imposé (tests) ; les saisons 2 et 3 y ajoutent « _saisonN »


func _ready() -> void:
	var wanted := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--save="):
			_custom = a.substr(7)
		elif a.begins_with("--saison=") and a.substr(9).is_valid_int():
			wanted = int(a.substr(9))
	persist = _custom != "" or DisplayServer.get_name() != "headless"
	if not Seasons.is_valid(wanted):
		wanted = Settings.last_season if Seasons.is_valid(Settings.last_season) else 1
		while wanted > 1 and not season_open(wanted):          # dernier choix devenu fermé (sauvegarde effacée) : on recule
			wanted -= 1
	set_season(wanted, false)


## Missions enregistrées d'une saison (celle chargée, sinon son fichier, sinon la part de l'ancienne sauvegarde unique).
func missions_of(s: int) -> Dictionary:
	if s == season:
		return data.get("missions", {})
	if not persist:
		return {}
	var p := path_for(s)
	if FileAccess.file_exists(p):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(p))
		return parsed.missions if is_valid(parsed) else {}
	if _custom == "" and FileAccess.file_exists(LEGACY_PATH):
		var legacy = JSON.parse_string(FileAccess.get_file_as_string(LEGACY_PATH))
		if is_valid(legacy):
			return Seasons.split_legacy(legacy, s).missions
	return {}


func season_finished(s: int) -> bool:
	return Seasons.finished(missions_of(s), s)


## La saison 1 est toujours ouverte ; chacune des suivantes s'ouvre quand la précédente est finie.
func season_open(s: int) -> bool:
	return s == 1 or (Seasons.is_valid(s) and season_finished(s - 1))


func path_for(s: int) -> String:
	if _custom == "":
		return Seasons.save_path(s)
	return _custom if s == 1 else "%s_saison%d.%s" % [_custom.get_basename(), s, _custom.get_extension() if _custom.get_extension() != "" else "json"]


## Change de saison : charge sa sauvegarde. `remember` garde le choix pour le prochain lancement.
func set_season(s: int, remember := true) -> void:
	if not Seasons.is_valid(s):
		return
	season = s
	path = path_for(s)
	if remember and Settings.last_season != s:
		Settings.last_season = s
		Settings.save_settings()
	load_save()
	changed.emit()


static func fresh() -> Dictionary:
	return {"schemaVersion": SCHEMA_VERSION, "playerId": "solo", "displayName": "Normand",
		"updatedAt": Time.get_datetime_string_from_system(true) + "Z", "protocolVersion": 1,
		"money": 0, "missions": {}, "reputation": {}, "unlocks": [], "vehicles": [], "position": [0.0, 0.0, 0.0]}


## Une sauvegarde lue est acceptée si elle a les clés obligatoires du contrat.
static func is_valid(d) -> bool:
	if not (d is Dictionary):
		return false
	for k in ["schemaVersion", "playerId", "updatedAt", "money", "missions", "reputation", "position"]:
		if not d.has(k):
			return false
	return int(d.schemaVersion) == SCHEMA_VERSION and d.missions is Dictionary and d.position is Array and d.position.size() == 3


func load_save() -> void:
	data = fresh()
	if not persist:
		return
	if not FileAccess.file_exists(path):
		_import_legacy()
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if is_valid(parsed):
		data = parsed
		data.money = int(data.money)
	else:
		push_warning("[progress] sauvegarde illisible, nouvelle partie : %s" % path)


## Première ouverture d'une saison : on reprend la partie de l'ancienne sauvegarde unique qui la concerne (rien n'est effacé).
func _import_legacy() -> void:
	if _custom != "" or not FileAccess.file_exists(LEGACY_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(LEGACY_PATH))
	if not is_valid(parsed):
		return
	data = Seasons.split_legacy(parsed, season)
	data.money = int(data.money)
	print("[progress] saison %d reprise de l'ancienne sauvegarde (%d mission(s))" % [season, data.missions.size()])
	save()


func save() -> void:
	data.updatedAt = Time.get_datetime_string_from_system(true) + "Z"
	data.displayName = Settings.player_name
	changed.emit()
	if not persist:
		return
	var dir := path.get_base_dir()
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "  ") + "\n")


func reset() -> void:
	data = fresh()
	save()


func money() -> int:
	return int(data.money)


func add_money(n: int) -> void:
	data.money = maxi(int(data.money) + n, 0)


func mission_state(id: String) -> String:
	return data.missions.get(id, {}).get("state", "locked")


func medal_of(id: String) -> String:
	var m = data.missions.get(id, {}).get("medal", null)
	return m if m != null else ""


func is_done(id: String) -> bool:
	return mission_state(id) == "done"


## Disponible si déjà débloquée, ou si toutes les missions requises sont terminées.
func is_available(id: String, requires: Array = []) -> bool:
	if mission_state(id) in ["available", "in_progress", "done"] or id in data.unlocks:
		return true
	for r in requires:
		if not is_done(r):
			return false
	return true


func start(id: String) -> void:
	if mission_state(id) != "done":
		data.missions[id] = {"state": "in_progress", "medal": null, "checkpoint": null}


## Fin d'une mission réussie : médaille, récompenses, déblocages. L'argent est ajouté par l'appelant.
func complete(id: String, medal: String, reputation: Dictionary = {}, unlocks: Array = [], vehicles: Array = []) -> void:
	var prev: String = medal_of(id)
	var order := ["", "bronze", "silver", "gold"]
	var best := medal if order.find(medal) >= order.find(prev) else prev      # on garde la meilleure médaille
	data.missions[id] = {"state": "done", "medal": best if best != "" else null, "checkpoint": null}
	for k in reputation:
		data.reputation[k] = int(data.reputation.get(k, 0)) + int(reputation[k])
	for u in unlocks:
		if not (u in data.unlocks):
			data.unlocks.append(u)
		if u.begins_with("m") and not data.missions.has(u):
			data.missions[u] = {"state": "available", "medal": null, "checkpoint": null}
	for v in vehicles:
		if not (v in data.vehicles):
			data.vehicles.append(v)
	save()
