class_name Cow
extends ScriptedBody
## Vache normande de la mission 01 (événement « cows »), tachetée de brun.
## Elle traverse la route en broutant du regard, s'arrête au milieu, et ne repart que
## quand elle en a envie — ou quand on klaxonne (voir `startle`).

const WALK := 0.9
const RUN := 2.6

## Traversée : axe perpendiculaire à la route, position cible au repos (m), distance de sortie (m).
var origin := Vector2.ZERO          # point de la route où se fait la traversée
var across := Vector2.RIGHT         # direction de traversée (unitaire, perpendiculaire à la route)
var rest_offset := 0.0              # où la vache s'arrête au milieu de la route (m le long de `across`)
var exit_offset := 7.0
var state := "waiting"              # waiting | to_road | grazing | leaving | gone
var graze_left := 0.0
var _off := -7.0                    # position le long de `across`
var _legs: Array[Node3D] = []
var _phase := 0.0
var _moo_t := 2.0


func _ready() -> void:
	radius = 0.9
	shape_node = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, 1.3, 1.9)
	shape_node.shape = box
	shape_node.position.y = 0.8
	add_child(shape_node)
	super._ready()


func script_input(delta: float) -> Dictionary:
	var here := Vector2(global_position.x, global_position.z)
	_off = (here - origin).dot(across)
	var heading := atan2(-across.x, -across.y)           # le nez vers la traversée
	match state:
		"to_road":
			if _off >= rest_offset:
				state = "grazing"
				graze_left = 14.0
			return {"speed": WALK, "yaw": heading}
		"grazing":
			graze_left -= delta
			if graze_left <= 0.0:
				state = "leaving"
			return {"speed": 0.0, "yaw": heading}
		"leaving":
			if _off >= exit_offset:
				state = "gone"
			return {"speed": RUN if graze_left < -1000.0 else WALK * 1.2, "yaw": heading}
	return {"speed": 0.0, "yaw": heading}


## Le klaxon les secoue : elles filent de l'autre côté.
func startle() -> void:
	if state == "grazing" or state == "to_road":
		state = "leaving"
		graze_left = -9999.0
		Sfx.play_at("moo", global_position + Vector3(0, 1.2, 0), 2.0, 1.15)


func _process(delta: float) -> void:
	super._process(delta)
	if active:
		_moo_t -= delta
		if _moo_t <= 0.0:
			_moo_t = randf_range(6.0, 11.0)
			Sfx.play_at("moo", global_position + Vector3(0, 1.2, 0), 0.0, randf_range(0.9, 1.1))
	_phase += speed_now * delta * 4.0
	var swing := sin(_phase) * 0.5 * clampf(speed_now / 1.0, 0.0, 1.0)
	for i in _legs.size():
		_legs[i].rotation.x = swing if (i == 0 or i == 3) else -swing


func _build_visual() -> void:
	visual = Node3D.new()
	visual.name = "Visuel"
	add_child(visual)
	# Même modèle que les vaches de la ferme (PropKit.cow) ; son avant est +Z, celui de Cow est -Z : on le retourne.
	var body := PropKit.cow(0, false).build()
	body.rotation.y = PI
	visual.add_child(body)
	for lx in [-0.27, 0.27]:
		for lz in [-0.58, 0.55]:
			var leg := Node3D.new()
			leg.position = Vector3(lx, PropKit.COW_HIP, lz)
			visual.add_child(leg)
			var kit := PropKit.cow_leg(0, lz > 0.0).build()
			kit.position.y = -PropKit.COW_HIP
			kit.rotation.y = PI
			leg.add_child(kit)
			_legs.append(leg)
