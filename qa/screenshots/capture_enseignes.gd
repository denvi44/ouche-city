extends SceneTree
## Captures des enseignes et devantures (une boutique par métier) : vue de trois quarts depuis le trottoir d'en face, à hauteur d'homme.
## Usage : godot --path game -s ../qa/screenshots/capture_enseignes.gd -- --out=DIR [--trades=boulangerie,cafe]   (Vulkan conseillé)

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var world
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	create_timer(1200.0).timeout.connect(func(): push_error("[enseignes] délai dépassé"); quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/enseignes"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	var only: PackedStringArray = str(args.get("trades", "")).split(",", false)
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(60)
	world.day_night.running = false
	world.day_night.hour = 15.5
	world.day_night.apply()
	for c in world.players_root.get_children():
		c.set_physics_process(false)
		c.global_position = Vector3(0, -300, 0)
	for h in world.get_children().filter(func(n): return n is CanvasLayer):
		h.visible = false
	cam = Camera3D.new()
	cam.fov = 55.0
	world.add_child(cam)
	cam.make_current()
	var signs: Array = world.find_children("Enseigne_*", "", true, false)
	var by_id := {}
	for s in signs:
		by_id[str(s.name).trim_prefix("Enseigne_")] = s
	var pois: Array = CityBuilder.read_json("res://assets/city/poi.json").pois
	var done := {}
	for p in pois:
		var trade := str(p.get("trade", ""))
		if trade == "" or done.has(trade) or not by_id.has(str(p.id)):
			continue
		if not only.is_empty() and not (trade in only):
			continue
		done[trade] = true
		var s: Node3D = by_id[str(p.id)]
		var xf: Transform3D = s.global_transform
		var fwd: Vector3 = xf.basis.z.normalized()
		var right: Vector3 = xf.basis.x.normalized()
		var target: Vector3 = xf.origin + Vector3(0, 2.0, 0) + fwd * 0.4
		cam.look_at_from_position(_free_eye(target, fwd * 6.5 + right * 3.2 + Vector3(0, -0.3, 0), fwd), target, Vector3.UP)
		await frames(12)
		root.get_texture().get_image().save_png(out_dir.path_join("%s.png" % trade))
		print("[enseignes] ", trade, " : ", p.label)
	# Nuit : la croix de pharmacie allumée.
	for p in pois:
		if str(p.get("trade", "")) == "pharmacie" and by_id.has(str(p.id)) and (only.is_empty() or "pharmacie" in only):
			world.day_night.hour = 22.5
			world.day_night.apply()
			var s2: Node3D = by_id[str(p.id)]
			var x2: Transform3D = s2.global_transform
			var t2: Vector3 = x2.origin + Vector3(0, 2.4, 0)
			cam.look_at_from_position(_free_eye(t2, x2.basis.z * 6.5 + x2.basis.x * 3.2 - Vector3(0, 0.7, 0), x2.basis.z), t2, Vector3.UP)
			await frames(20)
			root.get_texture().get_image().save_png(out_dir.path_join("pharmacie_nuit.png"))
			print("[enseignes] pharmacie_nuit")
			break
	print("[enseignes] terminé")
	quit(0)


## Œil de la caméra : le premier point dégagé (aucun mur entre lui et la boutique), en essayant les deux côtés puis de face.
func _free_eye(target: Vector3, off: Vector3, fwd: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var side := off - fwd * off.dot(fwd)
	for o in [off, off - side * 2.0, fwd * 6.0 + Vector3(0, off.y, 0), fwd * 4.0 + side * 0.5 + Vector3(0, off.y, 0)]:
		var eye: Vector3 = target + o
		var q := PhysicsRayQueryParameters3D.create(target + fwd * 0.6, eye)
		if space.intersect_ray(q).is_empty():
			return eye
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(target + fwd * 0.6, target + off))
	return (hit.position as Vector3) - (target + off - target).normalized() * 0.4 if not hit.is_empty() else target + off
