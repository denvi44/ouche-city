class_name Annexes
extends Node3D
## Missions annexes : de petits défis jouables pendant la balade libre entre deux missions (voir `AfterMission`), jamais pendant une mission
## (les 30 missions, leurs temps et leurs trajets ne changent pas). Chaque annexe est ouverte dans une ou plusieurs saisons ; sa progression est UNE pour tout le jeu
## (`Progress.annexe_state`, user://saves/annexes.json, contracts/annexes.schema.json), pas une par saison.
##   - Saisons 1, 2 et 3 : « Les 100 bouteilles de calva » (`AnnexeCalva`), récompense : le fromage le plus pourri de la région, à rapporter sans vomir.
## Comme la balade, les annexes n'existent qu'en solo (serveur local, même code) ; en ligne, rien ne change.
## Interface d'une annexe : setup(world), set_active(bool), resolve(peer, pos), interact(peer), markers(), hud_state(), signal toast.

## Saison de chaque annexe (une annexe peut être ouverte dans plusieurs saisons : mettre plusieurs numéros).
const SEASONS := {"calva_100": [1, 2, 3]}

var world: Node3D
var calva: AnnexeCalva
var hud: AnnexesHud
## Forcer l'ouverture (tests, captures) : `--annexes` sur la ligne de commande, ou true depuis un script.
var force := false


func setup(p_world: Node3D) -> void:
	world = p_world
	calva = AnnexeCalva.new()
	calva.name = "Calva"
	add_child(calva)
	calva.setup(world)
	if DisplayServer.get_name() != "headless":
		hud = AnnexesHud.new()
		hud.name = "AnnexesHud"
		hud.annexes = self
		world.add_child.call_deferred(hud)
		calva.toast.connect(hud.show_toast)
	for a in OS.get_cmdline_user_args():
		if a == "--annexes":
			force = true


## Saison chargée (Progress), 1 par défaut.
func season() -> int:
	var pr := get_node_or_null("/root/Progress")
	return int(pr.season) if pr else 1


static func open_in(id: String, season_n: int) -> bool:
	return season_n in SEASONS.get(id, [])


## Les annexes sont ouvertes pendant la balade d'après-mission, en solo.
func roaming() -> bool:
	if force:
		return true
	var net := get_node_or_null("/root/Net")
	if net == null or int(net.mode) != int(net.Mode.SOLO):
		return false
	var after = world.get("after") if world else null
	return after != null and bool(after.active)


func _process(_delta: float) -> void:
	if calva:
		calva.set_active(roaming() and open_in(AnnexeCalva.ID, season()))


func _open() -> Array:
	return [calva] if calva and calva.active else []


func resolve(peer: int, pos: Vector3) -> Dictionary:
	for a in _open():
		var r: Dictionary = a.resolve(peer, pos)
		if r.has("label"):
			return r
	return {}


func interact(peer: int) -> void:
	for a in _open():
		var p := world.players_root.get_node_or_null(str(peer)) as Node3D if world else null
		if p and (a.resolve(peer, p.global_position) as Dictionary).has("label"):
			a.interact(peer)
			return


func markers() -> Array:
	var out := []
	for a in _open():
		out.append_array(a.markers())
	return out


## Bandeau de l'annexe en cours (vide si aucune n'est ouverte).
func hud_state() -> Dictionary:
	for a in _open():
		return a.hud_state()
	return {}


## Lignes du menu pause : où l'on en est de chaque annexe de la saison.
func pause_lines() -> Array:
	var out := []
	if calva and open_in(AnnexeCalva.ID, season()):
		out.append(str(calva.hud_state().line) + ("" if calva.active else "  (entre deux missions)"))
	return out


## Endroits tenus par un personnage d'annexe (la fromagère) : le décor n'y plante pas de commerçant (`TradeFolk`), pour ne pas avoir deux
## fromagères sur le même pas de porte.
func reserved_spots() -> Array:
	var out := []
	if calva and calva.data.has("fromagere"):
		out.append(Vector2(float(calva.data.fromagere.x), float(calva.data.fromagere.z)))
	return out
