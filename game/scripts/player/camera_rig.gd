extends Node3D
## Caméra à la troisième personne : souris ou stick droit, bras à ressort contre les murs.

var target: Node3D
var yaw := 0.0
var pitch := -0.25
var camera: Camera3D
var _arm: SpringArm3D


var distance := 4.5


func _ready() -> void:
	top_level = true
	_arm = SpringArm3D.new()
	_arm.spring_length = distance
	_arm.margin = 0.1
	var ball := SphereShape3D.new()
	ball.radius = 0.3                    # une sphère plutôt qu'un rayon : la caméra (et son plan proche) ne glisse plus à travers l'angle d'un mur
	_arm.shape = ball
	_arm.add_excluded_object(target.get_rid())
	add_child(_arm)
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.near = 0.08
	camera.far = 1500.0
	_arm.add_child(camera)
	camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Change la cible suivie (joueur ↔ véhicule) et la distance du bras.
func set_target(node: Node3D, dist: float) -> void:
	target = node
	distance = dist
	if _arm:
		_arm.clear_excluded_objects()
		if node is CollisionObject3D:
			_arm.add_excluded_object((node as CollisionObject3D).get_rid())


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mouse_t = Time.get_ticks_msec() / 1000.0
		yaw -= event.relative.x * Settings.mouse_sensitivity
		var dy: float = event.relative.y * Settings.mouse_sensitivity
		pitch += dy if Settings.invert_y else -dy
	elif event is InputEventMouseButton and event.pressed and not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


var _mouse_t := -10.0


func _mouse_recent() -> bool:
	return Time.get_ticks_msec() / 1000.0 - _mouse_t < 1.2


func _process(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	yaw -= stick.x * 2.5 * delta
	pitch += (stick.y if Settings.invert_y else -stick.y) * 2.0 * delta
	pitch = clampf(pitch, -1.2, 0.5)
	if _arm:
		_arm.spring_length = lerpf(_arm.spring_length, distance, clampf(4.0 * delta, 0.0, 1.0))
	# En voiture, la caméra se range doucement derrière le véhicule quand il avance.
	if target is Vehicle and absf((target as Vehicle).speed) > 2.0 and stick.length() < 0.2 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not _mouse_recent():
		yaw = lerp_angle(yaw, target.rotation.y + (PI if (target as Vehicle).speed < 0.0 else 0.0), clampf(1.6 * delta, 0.0, 1.0))
		pitch = lerpf(pitch, -0.22, clampf(2.0 * delta, 0.0, 1.0))
	if target:
		var pivot := target.global_position + Vector3(0, 1.7, 0)
		# Apparition ou téléportation (début de mission, rendez-vous) : on choisit l'angle d'où l'on voit le personnage.
		if _last_pivot == Vector3.INF or pivot.distance_to(_last_pivot) > 8.0:
			_reframe_left = 3
		_last_pivot = pivot
		global_position = pivot
		if _reframe_left > 0 and is_inside_tree():
			_reframe_left -= 1
			if _reframe_left == 0:
				reframe()
	rotation = Vector3(pitch, yaw, 0)


var _last_pivot := Vector3.INF
var _reframe_left := 0
const REFRAME_MASK := 1 | 2          # décor solide et mobilier (lampadaires, stands)


## Part libre du bras de caméra (0 à 1) pour un angle donné : une boule de 0,9 m glissée du joueur vers la caméra, qui touche aussi
## les troncs (donc le feuillage autour) et les poteaux qu'un simple rayon raterait.
func arm_clearance(y: float, p: float) -> float:
	var space := get_world_3d().direct_space_state if get_world_3d() else null
	if space == null:
		return 1.0
	var from := global_position
	var to := from + Basis.from_euler(Vector3(p, y, 0)) * Vector3(0, 0, distance + 0.8)
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.9
	q.shape = ball
	q.transform = Transform3D(Basis(), from)
	q.motion = to - from
	q.collision_mask = REFRAME_MASK
	if target is CollisionObject3D:
		q.exclude = [(target as CollisionObject3D).get_rid()]
	var r := space.cast_motion(q)
	return 1.0 if r.is_empty() else float(r[0])


## Objets visibles entre la caméra (pour cet angle) et le joueur, même sans collision (feuillage, stands, auvents) :
## lancer de rayon du moteur de rendu sur les boîtes des maillages ; le sol, les routes et les grands blocs sont ignorés.
func occluders(y: float, p: float, free: float) -> int:
	if get_world_3d() == null or target == null:
		return 0
	var head := target.global_position + Vector3(0, 1.2, 0)
	var cam := global_position + Basis.from_euler(Vector3(p, y, 0)) * Vector3(0, 0, distance * clampf(free, 0.2, 1.0))
	var n := 0
	# Sous une tente ou un auvent (sa boîte contient la tête du joueur), une caméra plus haute que la tête finit dans la toile.
	for id in RenderingServer.instances_cull_aabb(AABB(head - Vector3(0.1, 0.1, 0.1), Vector3(0.2, 0.2, 0.2)), get_world_3d().scenario):
		var o := instance_from_id(id)
		if not (o is GeometryInstance3D) or o is Label3D or not (o as Node3D).is_visible_in_tree() or target.is_ancestor_of(o):
			continue
		var gb: AABB = (o as GeometryInstance3D).global_transform * (o as GeometryInstance3D).get_aabb()
		if maxf(gb.size.x, maxf(gb.size.y, gb.size.z)) <= 30.0 and gb.end.y < head.y + 4.0 and cam.y > head.y + 0.5:
			n += 1
	for id in RenderingServer.instances_cull_ray(cam, head, get_world_3d().scenario):
		var o := instance_from_id(id)
		if not (o is GeometryInstance3D) or o is Label3D or not (o as Node3D).is_visible_in_tree() or target.is_ancestor_of(o):
			continue
		var gi := o as GeometryInstance3D
		var bb: AABB = gi.global_transform * gi.get_aabb()
		if maxf(bb.size.x, maxf(bb.size.y, bb.size.z)) > 30.0 or bb.size.y < 0.4 or (bb.grow(0.05).has_point(head) and maxf(bb.size.x, bb.size.z) > 6.0):      # grande tente autour du joueur : traitée plus haut
			continue
		n += 1
	return n


## Choisit, autour de l'angle actuel, l'angle de caméra le plus dégagé (à dégagement égal, le plus proche de l'angle voulu).
func reframe() -> void:
	var best := yaw
	var best_p := pitch
	var best_score := -INF
	for pp in [pitch, 0.08, -0.6]:      # aussi plongeante : au-dessus d'un stand ou d'un étal          # caméra à hauteur d'homme : sous un auvent ou une tente, la vue plongeante finit dans la toile
		for i in 12:
			var off := (floorf(float(i + 1) / 2.0) * PI / 6.0) * (1.0 if i % 2 == 1 else -1.0)
			var free := arm_clearance(yaw + off, pp)
			var score := free - 0.12 * absf(off) / PI - 0.3 * float(occluders(yaw + off, pp, free)) - (0.25 if pp != pitch else 0.0)
			if score > best_score + 0.001:
				best_score = score
				best = yaw + off
				best_p = pp
	yaw = best
	pitch = best_p
	if _arm:
		_arm.spring_length = distance
