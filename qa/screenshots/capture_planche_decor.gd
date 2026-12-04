extends SceneTree
## Planches de présentation du décor de bourg (HomeDressing) et des PNJ de métier (TradeFolk), sur un plateau neutre au-dessus de la ville.
## Usage : godot --path game -s ../qa/screenshots/capture_planche_decor.gd -- --out=DIR   (Vulkan requis)

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
const PROPS := ["mailbox_green", "mailbox_cream", "mailbox_red", "mailbox_grey", "mailbox_wall", "wheelie_bin_green", "wheelie_bin_yellow", "garden_gnome",
	"hedge", "hedge_low", "garden_wall", "gate_pillar", "thuja", "tree_lime", "clothesline", "glass_bank", "bus_shelter"]
const TRADES := ["boulangerie", "boucherie", "poissonnerie", "fromagerie", "fleuriste", "pharmacie", "garage", "cafe", "creperie", "epicerie", "cave",
	"coiffure", "banque", "presse", "brocante", "facteur", "gendarme", "agriculteur", "municipal", "infirmiere", "cure", "chantier"]


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(1200.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/planche_decor"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	root.get_node("Settings").ambient_life = false
	var world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(30)
	for n in world.get_children():
		if n is CanvasLayer:
			n.visible = false
	world.day_night.running = false
	world.day_night.hour = 15.0
	world.day_night.apply()
	for c in world.players_root.get_children():
		c.visible = false
		c.set_physics_process(false)
	var base := Vector3(world.spawn_point.x, 400.0, world.spawn_point.z)
	var stage := Node3D.new()
	world.add_child(stage)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 40)
	floor_mi.mesh = pm
	floor_mi.material_override = PropKit.material_for(Color(0.5, 0.68, 0.36))
	floor_mi.position = base
	stage.add_child(floor_mi)
	# Planche 1 : accessoires, sur deux rangs.
	for i in PROPS.size():
		var k := StreetFurniture.kit(PROPS[i])
		var mi := MeshInstance3D.new()
		mi.mesh = k.mesh()
		var hull := MeshInstance3D.new()
		hull.mesh = k.outline_mesh()
		var holder := Node3D.new()
		holder.add_child(mi)
		holder.add_child(hull)
		var row := 0 if i < 9 else 1
		var col := i if i < 9 else i - 9
		var spacing := 1.5 if row == 0 else 3.6
		holder.position = base + Vector3((col - (4.0 if row == 0 else 3.5)) * spacing, 0, row * 5.0)
		holder.rotation.y = PI          # l'avant des accessoires (+Z) vers la caméra, placée côté -Z
		stage.add_child(holder)
	var cars := Node3D.new()
	stage.add_child(cars)
	for j in 3:
		var ck := HomeDressing.car_kit(HomeDressing.CAR_COLORS[j * 2], j)
		var mi := MeshInstance3D.new()
		mi.mesh = ck.mesh()
		var hull := MeshInstance3D.new()
		hull.mesh = ck.outline_mesh()
		var h := Node3D.new()
		h.add_child(mi)
		h.add_child(hull)
		h.position = base + Vector3(-6.0 + j * 2.6, 0, 11.0)
		h.rotation.y = PI * 0.85
		var bay := MeshInstance3D.new()
		bay.mesh = StreetFurniture.kit("parking_bay").mesh()
		bay.position = h.position
		bay.rotation.y = PI
		cars.add_child(bay)
		cars.add_child(h)
	var cam := Camera3D.new()
	cam.fov = 45.0
	world.add_child(cam)
	cam.make_current()
	cam.look_at_from_position(base + Vector3(0, 7.5, -13.0), base + Vector3(0, 0.6, 4.0), Vector3.UP)
	await frames(20)
	root.get_texture().get_image().save_png(out_dir.path_join("planche_accessoires.png"))
	print("[planche] accessoires")
	stage.visible = false
	# Planche 2 : PNJ de métier, deux rangs de 11.
	var folk := Node3D.new()
	world.add_child(folk)
	var fl := MeshInstance3D.new()
	fl.mesh = pm
	fl.material_override = PropKit.material_for(Color(0.62, 0.6, 0.55))
	fl.position = base
	folk.add_child(fl)
	for i in TRADES.size():
		var o := TradeFolk.outfit(TRADES[i], 7 + i * 5)
		var m := CharacterModel.make(o[0], o[1], o[2], o[3])
		var row := i / 11
		var col := i % 11
		m.position = base + Vector3((col - 5.0) * 1.15, 0, row * 2.2)
		m.pose_override = {"speed": 0.0, "mood": "akimbo" if (i % 3) == 0 else ("wave" if i % 5 == 1 else "normal")}
		folk.add_child(m)
	cam.fov = 34.0
	cam.look_at_from_position(base + Vector3(0, 2.6, -12.5), base + Vector3(0, 0.95, 1.1), Vector3.UP)
	await frames(30)
	root.get_texture().get_image().save_png(out_dir.path_join("planche_metiers.png"))
	print("[planche] métiers")
	quit(0)
