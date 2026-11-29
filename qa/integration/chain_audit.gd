extends SceneTree
## Enchaînement des missions en solo, sans touche Entrée : après une victoire le point de rendez-vous de la mission suivante apparaît (dans chaque saison : 1-9, 10-19, 20-30),
## après un échec celui de la même ; l'atteindre (à pied, en voiture, ou en vol pour l'oie) charge la mission, sans repasser par le menu.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/chain_audit.gd
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var fails := 0


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(1200.0).timeout.connect(func(): printerr("ÉCHEC délai"); quit(2))
	var net = root.get_node("Net")
	for i in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 16, 17, 28, 29, 30]:       # 1 à 9 : scripts dédiés ; 10, 16, 17, 28, 29, 30 : moteur générique et mission 17 (stade)
		var key := "m%02d" % i
		net.leave()
		net.mission_id = key
		check(net.host_solo() == OK, "%s : serveur solo lancé" % key)
		var world = load(WORLD).instantiate()
		root.add_child(world)
		for f in 60:
			await physics_frame
		var hud = load("res://ui/hud.gd").new()          # absent en headless : on le crée pour tester sa logique
		world.add_child(hud)
		await physics_frame
		check(hud != null and world.mission != null, "%s : monde et interface présents" % key)
		var want := "m%02d" % (i + 1) if not (i in [9, 19, 30]) else ""        # fin de saison après 9, 19 et 30
		check(world.after.next_key_for(key, "done") == want, "%s gagnée : suite = %s" % [key, want if want != "" else "aucune (fin de saison)"])
		check(world.after.next_key_for(key, "failed") == key, "%s ratée : on rejoue %s" % [key, key])
		check(world.after.next_key_for(key, "defend" if i == 9 else "parts") == "", "%s en cours : pas de rendez-vous" % key)
		var after = world.after
		var me = after.local_player()
		check(after != null and me != null and not after.active, "%s : balade fermée pendant la mission" % key)
		world.mission.step = "done"
		for f in 200:                    # le bandeau se lit (DELAY) puis la balade s'ouvre seule
			await physics_frame
			if after.active:
				break
		check(after.active, "%s : balade ouverte après la victoire" % key)
		check(hud._next.text != "" and not ("Entrée" in hud._next.text), "%s : bandeau sans Entrée : %s" % [key, hud._next.text])
		if want != "":
			check(after.markers().size() == 1 and after.rdv != Vector3.ZERO, "%s : balise du rendez-vous posée" % key)
			check(me.avatar == "oie" or after._vehicle() != null, "%s : un véhicule est disponible pour l'humain" % key)
			me.global_position = after.rdv + Vector3(0, 1.0, 40.0)          # hors du cercle, puis dedans
			for f in 3:
				await physics_frame
			me.global_position = after.rdv + Vector3(0, 1.0, 0)
			if me.avatar == "oie":
				for f in 10:
					await physics_frame
				check(net.mission_id == key, "%s : l'oie à pied au rendez-vous ne lance rien" % key)
				after.interact(1)
				check(me.flying, "%s : l'oie s'envole (E)" % key)
			for f in 10:
				await physics_frame
			check(net.mission_id == want, "%s : le rendez-vous charge %s (mission_id = %s)" % [key, want, net.mission_id])
			for f in 30:                 # laisse le chargement aboutir avant de passer à la suite
				await physics_frame
			var nw = current_scene
			if nw != null and nw.get("spawn_point") != null:          # la table générée (MissionStarts) suit le vrai départ : sinon tools/gen_mission_starts.gd
				var sp: Vector3 = nw.spawn_point
				check(Vector2(sp.x - after.rdv.x, sp.z - after.rdv.z).length() < 3.0, "%s : le rendez-vous est bien le départ de %s (écart %.1f m)" % [key, want, Vector2(sp.x - after.rdv.x, sp.z - after.rdv.z).length()])
		for c in root.get_children():          # l'ancien monde et celui que le rendez-vous vient de charger
			if c.get("mission") != null or c == world:
				c.queue_free()
		current_scene = null
		for f in 3:
			await physics_frame
	print("--- chain_audit : ", "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(1 if fails > 0 else 0)
