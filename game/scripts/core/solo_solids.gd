class_name SoloSolids
extends RefCounted
## Solidité des figurants et des PNJ en SOLO. L'histoire se joue seule : le jeu local EST la simulation, donc les voitures et passants de décor (locaux à chaque joueur
## en ligne) et les PNJ de mission peuvent être de vrais obstacles sans désaccord réseau. En ligne, rien ne change (ils restent sans collision).
## Couche dédiée (4 : valeur 8), vue par les joueurs humains et les véhicules ; les rayons de mur (masque 1), les compagnons IA et les audits ne la voient pas.

const LAYER := 8


static func active() -> bool:
	var loop := Engine.get_main_loop() as SceneTree
	var net: Node = loop.root.get_node_or_null("Net") if loop != null else null
	if net == null:
		return false
	# L'énumération vient du script de l'autoload (le nom `Net` n'existe pas quand ce fichier est compilé hors du jeu : tests unitaires) : plus de valeur numérique en dur.
	var modes: Dictionary = (net.get_script() as Script).get_script_constant_map().get("Mode", {})
	return int(net.get("mode")) == int(modes.get("SOLO", -1))


## Bits à ajouter au masque d'un joueur humain ou d'un véhicule.
static func extra() -> int:
	return LAYER if active() else 0


## Corps solide mobile (AnimatableBody3D) attaché à `parent`, qui le déplace : capsule (passants, PNJ) ou boîte (voitures). Renvoie null hors solo.
static func attach_capsule(parent: Node3D, radius := 0.38, height := 1.75) -> AnimatableBody3D:
	if not active():
		return null
	var body := AnimatableBody3D.new()
	body.name = "Solide"
	body.collision_layer = LAYER
	body.collision_mask = 0
	body.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = height
	cs.shape = cap
	cs.position.y = height * 0.5
	body.add_child(cs)
	parent.add_child(body)
	return body


static func attach_box(parent: Node3D, size: Vector3) -> AnimatableBody3D:
	if not active():
		return null
	var body := AnimatableBody3D.new()
	body.name = "Solide"
	body.collision_layer = LAYER
	body.collision_mask = 0
	body.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position.y = size.y * 0.5 + 0.1
	body.add_child(cs)
	parent.add_child(body)
	return body
