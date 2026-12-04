extends SceneTree
## Escalade des murs : un mur de moins de 2 fois la taille du personnage (capsule 1,8 m → 3,6 m) se franchit en marchant dessus ;
## un mur plus haut, un surplomb ou un toit en pente arrêtent. Usage : godot --headless --path game -s ../qa/integration/mantle_audit.gd
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, label: String) -> bool:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)
	return cond


func _box(pos: Vector3, size: Vector3, layer := 1) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	b.position = pos
	root.add_child(b)
	return b


## Fait marcher un joueur neuf vers −Z depuis (0,0,0) contre un mur de hauteur h ; renvoie sa position après 4 s.
func _walk(h: float, roof_tilt := 0.0, ceiling := false) -> Vector3:
	var wall := _box(Vector3(0, h / 2.0, -4.3), Vector3(6, h, 5.0))
	if roof_tilt != 0.0:
		wall.rotation.x = roof_tilt
	var extra: Array[Node] = []
	if ceiling:
		extra.append(_box(Vector3(0, h + 1.0, -3.2), Vector3(6, 0.3, 3)))
	var p = load("res://scripts/player/player.gd").new()
	p.name = "1"
	root.add_child(p)
	p.global_position = Vector3.ZERO
	for i in 20:
		await physics_frame
	for i in 240:
		p.simulate({"move": Vector2(0, -1), "yaw": 0.0, "sprint": false, "jump": false}, 1.0 / 60.0)
		await physics_frame
	var pos: Vector3 = p.global_position
	p.queue_free()
	wall.queue_free()
	for e in extra:
		e.queue_free()
	await process_frame
	return pos


func _run() -> void:
	_box(Vector3(0, -0.5, -3), Vector3(40, 1, 40))
	var p1 := await _walk(1.0)
	check(p1.z < -2.3 and p1.z > -4 and absf(p1.y - 1.0) < 0.1, "mur de 1 m : franchi (z=%.2f y=%.2f)" % [p1.z, p1.y])
	var p2 := await _walk(3.0)
	check(p2.z < -2.3 and absf(p2.y - 3.0) < 0.1, "mur de 3 m (< 2 × 1,8 m) : franchi (z=%.2f y=%.2f)" % [p2.z, p2.y])
	var p3 := await _walk(3.9)
	check(p3.z > -1.8 and p3.y < 0.1, "mur de 3,9 m (> 3,6 m) : bloque (z=%.2f y=%.2f)" % [p3.z, p3.y])
	var p5 := await _walk(2.5, 0.6)
	check(p5.y < 0.1, "dessus en pente : pas d'escalade (y=%.2f)" % p5.y)
	print("mantle_audit : ", "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(1 if fails > 0 else 0)
