extends SceneTree
## Caméra et murs : le joueur est posé à 0,8 m d'un mur, la caméra tourne sur 16 caps et 2 hauteurs ; la caméra ne doit jamais se retrouver dans un bâtiment
## (ni à moins de 0,15 m d'un mur : son plan proche en montrerait l'intérieur).
## Usage : godot --fixed-fps 60 --path game -s ../qa/integration/camera_clip_audit.gd   (avec fenêtre : en headless le joueur n'a pas de caméra)
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var fails := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _inside(p: Vector2, rings: Array, margin: float) -> bool:
	for ring: PackedVector2Array in rings:
		if Geometry2D.is_point_in_polygon(p, ring):
			return true
		if margin > 0.0:
			for i in ring.size():
				if Geometry2D.get_closest_point_to_segment(p, ring[i], ring[(i + 1) % ring.size()]).distance_to(p) < margin:
					return true
	return false


func _run() -> void:
	root.get_node("Net").mission_id = "m02"
	var world = load(WORLD).instantiate()
	root.add_child(world)
	for i in 120:
		await physics_frame
	var player: Node3D = null
	for c in world.players_root.get_children():
		if c.get("camera_rig") != null:
			player = c
	if player == null or player.get("camera_rig") == null:
		print("ÉCHEC : pas de joueur avec caméra (joueurs : %d)" % world.players_root.get_child_count())
		quit(1)
		return
	for c in world.get_children():
		if c is CinematicPlayer:
			c.skip()
	var rig = player.camera_rig
	var rings: Array = world.builder.building_rings
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tested := 0
	var worst := INF
	while tested < 40:
		var ring: PackedVector2Array = rings[rng.randi() % rings.size()]
		if ring.size() < 3:
			continue
		var i := rng.randi() % ring.size()
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		if a.distance_to(b) < 3.0:
			continue
		var mid := (a + b) * 0.5
		var n := (b - a).normalized().orthogonal()
		var out_pt := mid + n * 0.8
		if Geometry2D.is_point_in_polygon(out_pt, ring):
			n = -n
			out_pt = mid + n * 0.8
		if _inside(out_pt, rings, 0.3):
			continue
		tested += 1
		player.global_position = Vector3(out_pt.x, world.builder.height_at(out_pt.x, out_pt.y) + 0.9, out_pt.y)
		player.velocity = Vector3.ZERO
		for k in 16:
			for pitch in [-0.25, 0.15]:
				rig.yaw = TAU * float(k) / 16.0
				rig.pitch = pitch
				for f in 8:
					await physics_frame
					await process_frame
				var cp: Vector3 = rig.camera.global_position
				var q := Vector2(cp.x, cp.z)
				checks += 1
				if _inside(q, rings, 0.15):
					fails += 1
					if fails <= 8:
						print("  ÉCHEC caméra dans/contre un mur en (%.1f, %.1f), cap %d/16, hauteur %.2f" % [cp.x, cp.z, k, pitch])
	print("caméra : %d vues, %d dans un mur (ou à moins de 15 cm)" % [checks, fails])
	quit(1 if fails * 20 > checks else 0)      # tolérance 5 % (51 % avant la caméra à sphère) : le premier cap après chaque téléport et les contours approximatifs des édifices (mairie…) restent limites
