class_name AnnexeCalva
extends Node3D
## Mission annexe « Les 100 bouteilles de calva » (saison 1), jouable pendant la balade entre deux missions.
##
## 1. Chasse : 100 bouteilles cachées dans tout le village (assets/annexes/calva_bouteilles.json, `tools/plan_calva.py`). On les ramasse
##    en passant dessus, à pied ou au volant. Jauge « flair » quand une bouteille est proche, reflet sur la plus proche à moins de 12 m ;
##    les 10 dernières apparaissent sur la carte.
## 2. Récompense : la fromagère du Comptoir à Fromages offre le Vieux Fétide de Frouch, le fromage le plus pourri de la région.
## 3. Épreuve : le rapporter chez soi (maison de la mission 7) SANS VOMIR. La nausée monte doucement (le fromage s'affine), vite en courant,
##    et au volant à chaque coup d'accélérateur, freinage, virage serré, bosse ou choc. À 100 % : on vomit, la fromagère en garde un autre.
##
## Toute la logique tourne sur le serveur local (le solo est un serveur local, même code) ; l'annexe n'existe que dans la balade solo
## (comme `AfterMission`). Progression : `Progress.data.annexes.calva_100` (sauvegarde de la saison, contrat save v2).

signal toast(text: String, tone: String)

const ID := "calva_100"
const DATA_PATH := "res://assets/annexes/calva_bouteilles.json"
const PICK_FOOT := 1.4             # m : rayon de ramassage à pied
const PICK_CAR := 2.6              # m : au volant (centre du véhicule)
const FLAIR_RANGE := 40.0          # m : la jauge de flair se remplit en deçà
const GLINT_RANGE := 12.0          # m : reflet sur la bouteille la plus proche
const SHOW_LAST := 10              # les N dernières bouteilles apparaissent sur la carte
const TALK_RANGE := 3.2            # m : parler à la fromagère
const HOME_RANGE := 3.2            # m : arrivée à la maison (à pied)
const REWARD_MONEY := 150
const CHEESE_NAME := "le Vieux Fétide de Frouch"

# --- Réglage de la nausée (en points de jauge, 0 à 100) --------------------------------------------------------------------------
const N_BASE := 0.22               # /s : l'odeur, en permanence…
const N_RIPEN := 0.0022            # /s² : … et le fromage s'affine (attendre ne sert à rien)
const N_SPRINT := 3.2              # /s en courant (à pied)
const N_REST := 0.3                # /s de répit à l'arrêt, à pied (on respire un grand coup : ça compense à peine l'odeur)
const N_ACCEL_FREE := 3.5          # m/s² d'accélération horizontale tolérés au volant…
const N_ACCEL := 1.1               # … puis /s par m/s² en plus (démarrage, freinage, virage)
const N_SPEED_FREE := 45.0         # km/h tolérés…
const N_SPEED := 0.18              # … puis /s par km/h en plus
const N_BUMP_FREE := 5.0           # m/s² verticaux tolérés (bosses, trottoirs)…
const N_BUMP := 0.6                # … puis /s par m/s² en plus
const N_IMPACT := 3.0              # points par m/s perdus dans un choc
const WARN := [50.0, 75.0, 90.0]   # gargouillis d'avertissement

var world: Node3D
var data := {}                     # contenu de DATA_PATH
var bottles: Array = []            # [{id, x, z, y, yaw, lying, hint}]
var active := false
var nausea := 0.0
var carry_t := 0.0                 # s depuis qu'on porte le fromage
var _found := {}                   # id -> true (copie rapide de la sauvegarde)
var _mm_body: MultiMesh
var _mm_line: MultiMesh
var _glint: Node3D
var _npc: Node3D
var _trophy: Node3D
var _stink: Node3D
var _accel_f := 0.0
var _bump_f := 0.0
var _last_vel := Vector3.INF
var _last_pos := Vector3.INF
var _warned := {}
var _impact_acc := 0.0
var _impact_vehicle: Vehicle
var _flair := 0.0
var _nearest := -1
var _scan_t := 0.0


# --- Fonctions pures (testées) ---------------------------------------------------------------------------------------------------

## Nausée après un pas de `dt` secondes. `s` : {driving, accel (m/s² horizontaux, lissés), bump (m/s² verticaux), kmh, sprint, moving,
## t (s depuis la prise du fromage), impact (m/s perdus dans un choc pendant ce pas)}.
static func nausea_step(n: float, dt: float, s: Dictionary) -> float:
	var rate := N_BASE + N_RIPEN * float(s.get("t", 0.0))
	if bool(s.get("driving", false)):
		rate += maxf(float(s.get("accel", 0.0)) - N_ACCEL_FREE, 0.0) * N_ACCEL
		rate += maxf(float(s.get("kmh", 0.0)) - N_SPEED_FREE, 0.0) * N_SPEED
		rate += maxf(float(s.get("bump", 0.0)) - N_BUMP_FREE, 0.0) * N_BUMP
	elif bool(s.get("sprint", false)) and bool(s.get("moving", false)):
		rate += N_SPRINT
	elif not bool(s.get("moving", false)):
		rate -= N_REST
	return clampf(n + rate * dt + float(s.get("impact", 0.0)) * N_IMPACT, 0.0, 100.0)


## Palier de la jauge (texte affiché).
static func nausea_label(n: float) -> String:
	if n < 25.0:
		return "Ça va, ça va"
	if n < 50.0:
		return "Ça remonte un peu"
	if n < 75.0:
		return "Le teint verdit"
	if n < 90.0:
		return "Ça gargouille sévère"
	return "AU BORD DU GOUFFRE"


## Phrase de la fromagère selon le compte de bouteilles.
static func fromagere_line(found: int, total: int, cheese: String) -> String:
	if cheese == "home":
		return "Alors, il sent bon chez vous ? Ma cave est encore pleine, hein !"
	if found >= total:
		return "Cent bouteilles ! Vous méritez mon trésor : %s, affiné douze ans sous l'évier de Mémé Odette. Rentrez-le chez vous… sans rendre votre déjeuner." % CHEESE_NAME
	if found == 0:
		return "Cent bouteilles de calva cachées dans Frouch, qu'on dit. Ramenez-les toutes, et je vous donne le fromage le plus pourri de la région."
	return "%d bouteilles ? Encore %d, mon petit. Cherchez au pied des murs, dans les cours et sous les pommiers." % [found, total - found]


## Message à certains paliers de la chasse (vide sinon).
static func milestone_text(found: int, total: int) -> String:
	if found == total:
		return "Les %d bouteilles ! La fromagère du Comptoir à Fromages vous attend." % total
	if found == total - SHOW_LAST:
		return "Plus que %d : elles apparaissent sur la carte." % SHOW_LAST
	if found == 1:
		return "Une bouteille de calva ! Il en reste %d cachées dans Frouch." % (total - 1)
	if found % 25 == 0:
		return ["", "Un quart du calva de Frouch est à vous.", "La moitié ! Gégé n'en revient pas.", "Les trois quarts ! Ça sent la fin (et la pomme)."][found / 25] if found / 25 < 4 else ""
	return ""


# --- Mise en place ---------------------------------------------------------------------------------------------------------------

func setup(p_world: Node3D) -> void:
	world = p_world
	var d = CityBuilder.read_json(DATA_PATH)
	data = d if d is Dictionary else {}
	bottles.clear()
	for b in data.get("bottles", []):
		var x := float(b.x)
		var z := float(b.z)
		bottles.append({"id": int(b.id), "x": x, "z": z, "y": _ground(x, z), "yaw": float(b.get("yaw", 0.0)), "lying": bool(b.get("lying", false)), "hint": str(b.get("hint", ""))})
	var st := _state()
	if str(st.get("cheese", "none")) == "carrying":          # partie quittée pendant le transport : le fromage attend chez la fromagère
		st.cheese = "offered"
	for i in st.get("found", []):
		_found[int(i)] = true
	_build_bottles()
	_build_npc()
	_build_trophy()
	visible = false


func total() -> int:
	return bottles.size()


func found_count() -> int:
	return _found.size()


func cheese() -> String:
	return str(_state().get("cheese", "none"))


func carrying() -> bool:
	return active and cheese() == "carrying"


func _progress() -> Node:
	return get_node_or_null("/root/Progress")


## L'état de l'annexe dans la sauvegarde de la saison (créé au besoin).
func _state() -> Dictionary:
	var pr := _progress()
	if pr == null:
		return {}
	var d: Dictionary = pr.data
	if not (d.get("annexes") is Dictionary):
		d["annexes"] = {}
	var a: Dictionary = d.annexes
	if not (a.get(ID) is Dictionary):
		a[ID] = {"found": [], "cheese": "none", "tries": 0, "best_nausea": null}
	return a[ID]


func _save() -> void:
	var pr := _progress()
	if pr:
		pr.save()


## Hauteur du sol réel sous un point (chaussée, trottoir, socle : rayon physique), le relief sinon.
func _floor(at: Vector3) -> float:
	var g := _ground(at.x, at.z)
	if not is_inside_tree():
		return g
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, maxf(at.y, g) + 3.0, at.z), Vector3(at.x, g - 2.0, at.z))
	q.collision_mask = 1
	var me := local_player()
	if me:
		var ex: Array[RID] = [me.get_rid()]
		if me.vehicle:
			ex.append(me.vehicle.get_rid())
		q.exclude = ex
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return float(hit.position.y) if not hit.is_empty() else g


func _ground(x: float, z: float) -> float:
	var b = world.get("builder") if world else null
	return b.height_at(x, z) if b else 0.0


func set_active(on: bool) -> void:
	if on == active:
		return
	active = on
	visible = on
	if not on and cheese() == "carrying":
		_drop_cheese(false)


func _bottle_xf(b: Dictionary) -> Transform3D:
	var basis := Basis(Vector3.UP, float(b.yaw))
	var pos := Vector3(float(b.x), float(b.y), float(b.z))
	if bool(b.lying):                          # couchée dans l'herbe
		basis = basis * Basis(Vector3.RIGHT, PI / 2.0)
		pos.y += 0.08
	return Transform3D(basis.scaled(Vector3.ONE * 1.25), pos)


func _build_bottles() -> void:
	var k := AnnexeModels.bottle()
	_mm_body = _multimesh("Bouteilles_Corps", k.mesh(), true)
	_mm_line = _multimesh("Bouteilles_Contour", k.outline_mesh(), false)
	for i in bottles.size():
		_refresh_bottle(i)
	_glint = Node3D.new()
	_glint.name = "Reflet"
	var lbl := Label3D.new()
	lbl.text = "✦"
	lbl.font_size = 96
	lbl.pixel_size = 0.006
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = false
	lbl.modulate = Color(1.0, 0.92, 0.55)
	lbl.outline_size = 0
	lbl.position.y = 0.75
	_glint.add_child(lbl)
	_glint.visible = false
	add_child(_glint)


func _multimesh(n: String, mesh: Mesh, shadow: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = bottles.size()
	var mi := MultiMeshInstance3D.new()
	mi.name = n
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mm


func _refresh_bottle(i: int) -> void:
	var b: Dictionary = bottles[i]
	var xf := _bottle_xf(b)
	if _found.has(int(b.id)):
		xf = Transform3D(Basis().scaled(Vector3.ZERO), xf.origin)          # ramassée : instance réduite à rien
	_mm_body.set_instance_transform(i, xf)
	_mm_line.set_instance_transform(i, xf)


func _build_npc() -> void:
	var f: Dictionary = data.get("fromagere", {})
	if f.is_empty():
		return
	_npc = Node3D.new()
	_npc.name = "Fromagere"
	var x := float(f.x)
	var z := float(f.z)
	_npc.position = Vector3(x, _ground(x, z), z)
	_npc.rotation.y = float(f.get("yaw", 0.0))
	_npc.add_child(AnnexeModels.fromagere())
	var cheese_k := AnnexeModels.rotten_cheese().build()          # elle tient un fromage (le sien sent déjà)
	cheese_k.position = Vector3(0.0, 1.0, -0.38)
	_npc.add_child(cheese_k)
	var lbl := Label3D.new()
	lbl.name = "Nom"
	lbl.text = "La fromagère"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.006
	lbl.font_size = 44
	lbl.outline_size = 8
	lbl.modulate = Color(1, 0.97, 0.88)
	lbl.position.y = 2.25
	_npc.add_child(lbl)
	add_child(_npc)


func _build_trophy() -> void:
	var m: Dictionary = data.get("maison", {})
	if m.is_empty():
		return
	_trophy = Node3D.new()
	_trophy.name = "Trophee"
	var yaw := float(m.get("yaw", 0.0))
	var side := Vector3(cos(yaw), 0.0, -sin(yaw)) * 1.3          # un peu à côté de la porte
	var x := float(m.x) + side.x
	var z := float(m.z) + side.z
	_trophy.position = Vector3(x, _ground(x, z), z)
	_trophy.add_child(AnnexeModels.trophy_stand().build())
	var c := AnnexeModels.rotten_cheese().build()
	c.position.y = 0.68
	_trophy.add_child(c)
	var bell := MeshInstance3D.new()          # cloche de verre
	var sph := SphereMesh.new()
	sph.radius = 0.28
	sph.height = 0.56
	sph.is_hemisphere = true
	bell.mesh = sph
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.85, 0.95, 1.0, 0.22)
	glass.roughness = 0.1
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	bell.material_override = glass
	bell.position.y = 0.68
	bell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trophy.add_child(bell)
	var smell := AnnexeModels.stink(0.4)          # même sous cloche, ça passe
	smell.position.y = 0.95
	_trophy.add_child(smell)
	_trophy.visible = false
	add_child(_trophy)


# --- Joueur ----------------------------------------------------------------------------------------------------------------------

func local_player() -> Player:
	var root := world.get("players_root") as Node3D if world else null
	return root.get_node_or_null("1") as Player if root else null


func _player(peer: int) -> Player:
	var root := world.get("players_root") as Node3D if world else null
	return root.get_node_or_null(str(peer)) as Player if root else null


func _pos(p: Player) -> Vector3:
	return p.vehicle.global_position if p.is_driving() else p.global_position


func _flat(a: Vector3, x: float, z: float) -> float:
	return Vector2(a.x - x, a.z - z).length()


func npc_pos() -> Vector3:
	return _npc.global_position if _npc else Vector3.INF


func home_pos() -> Vector3:
	var m: Dictionary = data.get("maison", {})
	return Vector3(float(m.x), _ground(float(m.x), float(m.z)), float(m.z)) if not m.is_empty() else Vector3.INF


## Ce que ferait E ici (même forme que `MissionBase.resolve`) ; vide si rien.
func resolve(peer: int, pos: Vector3) -> Dictionary:
	if not active or _npc == null:
		return {}
	var p := _player(peer)
	if p == null or p.is_driving() or _flat(pos, _npc.global_position.x, _npc.global_position.z) > TALK_RANGE:
		return {}
	if p.avatar == "oie":
		return {"kind": "none", "label": "La fromagère ne sert pas les oies"}
	match cheese():
		"offered":
			return {"kind": "cheese", "label": "Recevoir le fromage le plus pourri de la région"}
		"carrying":
			return {}
	return {"kind": "talk", "label": "Parler à la fromagère"}


func interact(peer: int) -> void:
	var p := _player(peer)
	if p == null:
		return
	match str(resolve(peer, p.global_position).get("kind", "")):
		"talk":
			_say(fromagere_line(found_count(), total(), cheese()))
		"cheese":
			_give_cheese(p)


func _say(line: String) -> void:
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.caption.emit("La fromagère : « %s »" % line, 7.0)


# --- Boucle ----------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not active:
		return
	var me := local_player()
	if me == null:
		return
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = 0.1
		_scan(me)
	if cheese() == "carrying":
		_carry_tick(me, delta)


## Ramassage et flair (10 fois par seconde : 100 distances, rien de coûteux).
func _scan(me: Player) -> void:
	var pos := _pos(me)
	var reach := PICK_CAR if me.is_driving() else PICK_FOOT
	var best := INF
	_nearest = -1
	for i in bottles.size():
		var b: Dictionary = bottles[i]
		if _found.has(int(b.id)):
			continue
		var d := _flat(pos, float(b.x), float(b.z))
		if d < reach and absf(pos.y - float(b.y)) < 2.5 and not me.flying:
			collect(i)
			continue
		if d < best:
			best = d
			_nearest = i
	_flair = clampf(1.0 - best / FLAIR_RANGE, 0.0, 1.0) if _nearest >= 0 else 0.0
	if _nearest >= 0 and best < GLINT_RANGE:
		var b: Dictionary = bottles[_nearest]
		_glint.position = Vector3(float(b.x), float(b.y), float(b.z))
		_glint.visible = true
	else:
		_glint.visible = false
	if _npc:
		_npc.visible = true
	if _trophy:
		_trophy.visible = cheese() == "home"


## Ramasse la bouteille d'index `i` (public pour les tests).
func collect(i: int) -> void:
	var b: Dictionary = bottles[i]
	if _found.has(int(b.id)):
		return
	_found[int(b.id)] = true
	var st := _state()
	var lst: Array = st.get("found", [])
	lst.append(int(b.id))
	st["found"] = lst
	_refresh_bottle(i)
	var n := found_count()
	if n >= total() and cheese() == "none":
		st["cheese"] = "offered"
	_save()
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("coin")
		sfx.say_onoma("GLOU !", Vector3(float(b.x), float(b.y) + 0.6, float(b.z)), "good")
		if n >= total():
			sfx.play("fanfare")
	var extra := milestone_text(n, total())
	toast.emit("Calva : %d / %d%s" % [n, total(), ("\n" + extra) if extra != "" else ""], "good")


func flair() -> float:
	return _flair


func _give_cheese(p: Player) -> void:
	var st := _state()
	st["cheese"] = "carrying"
	st["tries"] = int(st.get("tries", 0)) + 1
	_save()
	nausea = 0.0
	carry_t = 0.0
	_warned.clear()
	_last_vel = Vector3.INF
	_last_pos = Vector3.INF
	_accel_f = 0.0
	_bump_f = 0.0
	p.carrying = true
	p.carry_kind = "fromage_pourri"
	_stink = AnnexeModels.stink(0.3)
	_stink.name = "OdeurFromage"
	add_child(_stink)
	_say(fromagere_line(total(), total(), "offered"))
	toast.emit("Rapportez %s chez vous sans vomir !" % CHEESE_NAME, "warn")


func _carry_tick(me: Player, delta: float) -> void:
	carry_t += delta
	var driving := me.is_driving()
	var s := {"driving": driving, "t": carry_t}
	var v: Vector3 = me.vehicle.velocity if driving else me.velocity
	if driving:
		_watch_impacts(me.vehicle)
		if _last_vel != Vector3.INF and delta > 0.0:
			var dv := (v - _last_vel) / delta
			var k := 1.0 - exp(-delta / 0.25)
			_accel_f = lerpf(_accel_f, Vector2(dv.x, dv.z).length(), k)
			_bump_f = lerpf(_bump_f, absf(dv.y), k)
		s["accel"] = _accel_f
		s["bump"] = _bump_f
		s["kmh"] = me.vehicle.speed_kmh()
		s["impact"] = _impact_acc
		_impact_acc = 0.0
	else:
		var hs := 0.0          # vitesse réelle (déplacement mesuré) : pousser contre un mur n'est pas courir
		if _last_pos != Vector3.INF and delta > 0.0:
			hs = Vector2(me.global_position.x - _last_pos.x, me.global_position.z - _last_pos.z).length() / delta
		s["moving"] = hs > 0.5
		s["sprint"] = hs > Player.WALK_SPEED * Player.CARRY_FACTOR * 1.2
		_accel_f = 0.0
		_bump_f = 0.0
		me.carrying = true
		me.carry_kind = "fromage_pourri"
	_last_vel = v
	_last_pos = Vector3.INF if driving else me.global_position
	nausea = nausea_step(nausea, delta, s)
	if _stink:
		var at := _pos(me) + Vector3(0, 1.0 if driving else 2.1, 0)          # à pied : au-dessus du fromage tenu à bout de bras
		_stink.global_position = at
		AnnexeModels.set_intensity(_stink, nausea / 100.0)
	for w in WARN:
		if nausea >= w and not _warned.has(w):
			_warned[w] = true
			var sfx := get_node_or_null("/root/Sfx")
			if sfx:
				sfx.play("gurgle")
			toast.emit(["Hmm… ça remonte.", "Ça gargouille… doucement !", "Plus un cahot, ou c'est la catastrophe !"][WARN.find(w)], "bad")
		elif nausea < w - 12.0 and _warned.has(w):
			_warned.erase(w)
	if nausea >= 100.0:
		_vomit(me)
		return
	if not driving and _flat(me.global_position, home_pos().x, home_pos().z) < HOME_RANGE:
		_arrive(me)


func _watch_impacts(v: Vehicle) -> void:
	if v == _impact_vehicle:
		return
	if _impact_vehicle and is_instance_valid(_impact_vehicle) and _impact_vehicle.impact.is_connected(_on_impact):
		_impact_vehicle.impact.disconnect(_on_impact)
	_impact_vehicle = v
	if v and not v.impact.is_connected(_on_impact):
		v.impact.connect(_on_impact)


func _on_impact(strength: float) -> void:
	if cheese() == "carrying":
		_impact_acc += strength


func _vomit(me: Player) -> void:
	var at := _pos(me)
	if me.is_driving():
		at -= me.vehicle.global_transform.basis.x * 2.2          # par la fenêtre, côté conducteur
	var puddle := AnnexeModels.puddle()
	puddle.name = "Flaque_%d" % int(_state().get("tries", 0))
	var fy := maxf(_floor(at), _ground(at.x, at.z))
	if not me.is_driving():
		fy = maxf(fy, me.global_position.y - 0.1)          # le maillage de la chaussée est un peu au-dessus de sa collision
	puddle.position = Vector3(at.x, fy + 0.07, at.z)
	puddle.rotation.y = randf() * TAU
	add_child(puddle)
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play_at("splash", at)
		sfx.say_onoma("BLEUAAARGH !", at + Vector3(0, 1.6, 0), "bad")
	_drop_cheese(true)
	toast.emit("Raté ! Vous avez rendu votre déjeuner.\nLa fromagère vous en garde un autre : retournez le chercher.", "bad")


func _arrive(me: Player) -> void:
	var st := _state()
	var n := int(round(nausea))
	var best = st.get("best_nausea")
	st["best_nausea"] = n if best == null else mini(int(best), n)
	st["cheese"] = "home"
	_clear_carry(me)
	var pr := _progress()
	if pr:
		pr.add_money(REWARD_MONEY)
	_save()
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("fanfare")
	if _trophy:
		_trophy.visible = true
	toast.emit("Le Vieux Fétide trône devant votre porte !\nNausée à l'arrivée : %d %%  ·  +%d €" % [n, REWARD_MONEY], "good")


## Le fromage est perdu (vomi ou balade interrompue) : il attend de nouveau chez la fromagère.
func _drop_cheese(_vomited: bool) -> void:
	var st := _state()
	if str(st.get("cheese", "")) == "carrying":
		st["cheese"] = "offered"
		_save()
	_clear_carry(local_player())


func _clear_carry(me: Player) -> void:
	nausea = 0.0
	carry_t = 0.0
	if me and me.carry_kind == "fromage_pourri":
		me.carrying = false
		me.carry_kind = "caisse"
	if _stink:
		_stink.queue_free()
		_stink = null


# --- HUD -------------------------------------------------------------------------------------------------------------------------

## Balises (même forme que `MissionBase.marker`) : la fromagère quand le fromage attend, la maison pendant le transport,
## les dernières bouteilles quand il en reste peu.
func markers() -> Array:
	if not active:
		return []
	var out := []
	match cheese():
		"offered":
			out.append(MissionBase.marker(npc_pos() + Vector3(0, 2.0, 0), "La fromagère", MissionBase.C_GOAL, true))
		"carrying":
			var m := MissionBase.marker(home_pos() + Vector3(0, 1.5, 0), "Chez vous", MissionBase.C_GOAL, true)
			m["map_label"] = "Chez vous : rapportez-y le fromage"
			out.append(m)
	if cheese() == "none" and total() - found_count() <= SHOW_LAST:
		for b in bottles:
			if not _found.has(int(b.id)):
				var bm := MissionBase.marker(Vector3(float(b.x), float(b.y) + 0.8, float(b.z)), "Calva", MissionBase.C_ITEM, true)
				bm["map_only"] = true          # minicarte et grande carte seulement (pas dix flèches au bord de l'écran)
				out.append(bm)
	return out


## État pour le bandeau des annexes (AnnexesHud).
func hud_state() -> Dictionary:
	return {"title": "Calva", "count": found_count(), "total": total(), "flair": _flair if cheese() == "none" else 0.0,
		"carrying": carrying(), "nausea": nausea, "nausea_text": nausea_label(nausea), "cheese": cheese(),
		"line": "Les 100 bouteilles de calva : %d / %d%s" % [found_count(), total(), {"offered": " · le fromage vous attend chez la fromagère", "carrying": " · rapportez le fromage chez vous sans vomir", "home": " · le Vieux Fétide trône chez vous"}.get(cheese(), "")]}
