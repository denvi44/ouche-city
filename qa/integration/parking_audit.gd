extends SceneTree
## Stationnement : aucune voiture (allée, place, bord de rue) ni aucun marquage dans l'eau, et tout stationnement posé sur une dalle de bitume.
## Pour chaque voiture garée du décor de bourg : les 5 points de son emprise sont hors des plans d'eau (étangs, mares, 1 m de rive) et dans une dalle `parking_pad` ;
## même contrôle pour chaque place marquée (`parking_bay`) et chaque place de bord de rue retenue par ParkedVehicles ; et aucune place de la ville dans l'eau.
## Usage : godot --headless --path game -s ../qa/integration/parking_audit.gd
const CITY := "res://assets/city"
var fails := 0


func check(ok: bool, label: String) -> void:
	print(("  ok  " if ok else "  ÉCHEC  ") + label)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


## Le point (x, z) est-il sur une dalle ? (pads : Transform3D, demi-emprise 1,45 × 2,6 m)
static func on_pad(p: Vector2, pads: Array) -> bool:
	for xf in pads:
		var t: Transform3D = xf
		var d := p - Vector2(t.origin.x, t.origin.z)
		var fwd := Vector2(t.basis.z.x, t.basis.z.z)
		var side := Vector2(t.basis.x.x, t.basis.x.z)
		if absf(d.dot(fwd)) <= HomeDressing.PAD_HZ + 0.05 and absf(d.dot(side)) <= HomeDressing.PAD_HX + 0.05:
			return true
	return false


func _run() -> void:
	var tiles: Array = []
	var manifest = CityBuilder.read_json(CITY + "/manifest.json")
	for key in manifest.tiles:
		tiles.append(CityBuilder.read_json(CITY + "/tiles/%s.json" % key))
	var builder := CityBuilder.new()
	var city := builder.build_city(CITY, "")
	var pois: Array = CityBuilder.read_json(CITY + "/poi.json").pois
	check(builder.water_basins.size() > 0, "plans d'eau connus (%d)" % builder.water_basins.size())
	var hd := HomeDressing.plan(tiles, pois, builder)
	var pads: Array = hd.out.get("parking_pad", [])
	var in_pond := 0
	var bare := 0
	for c in hd.car_xfs:
		var kb := HomeDressing.car_kit(c[1], int(c[2])).mesh().get_aabb()
		var xf: Transform3D = c[0]
		var ctr := kb.get_center()
		var e := kb.size * 0.5 * 0.9
		for q in [Vector3(ctr.x, 0, ctr.z), Vector3(ctr.x - e.x, 0, ctr.z - e.z), Vector3(ctr.x + e.x, 0, ctr.z - e.z), Vector3(ctr.x - e.x, 0, ctr.z + e.z), Vector3(ctr.x + e.x, 0, ctr.z + e.z)]:
			var w: Vector3 = xf * q
			var w2 := Vector2(w.x, w.z)
			if builder.in_water(w2, 1.0):
				in_pond += 1
			if not on_pad(w2, pads):
				bare += 1
	check(hd.car_xfs.size() > 20, "voitures garées du décor : %d" % hd.car_xfs.size())
	check(in_pond == 0, "aucune voiture garée dans l'eau (%d points dans l'eau)" % in_pond)
	check(bare == 0, "toute voiture garée est sur du bitume (%d points sur de l'herbe)" % bare)
	var bays_wet := 0
	var bays_bare := 0
	for xf in hd.out.get("parking_bay", []):
		for dz in [-2.4, 0.0, 2.4]:
			var w: Vector3 = (xf as Transform3D) * Vector3(0, 0, dz)
			if builder.in_water(Vector2(w.x, w.z), 1.0):
				bays_wet += 1
			if not on_pad(Vector2(w.x, w.z), pads):
				bays_bare += 1
	print("  places marquées : %d" % hd.out.get("parking_bay", []).size())
	check(bays_wet == 0, "aucune place marquée dans l'eau (%d)" % bays_wet)
	check(bays_bare == 0, "toute place marquée est goudronnée (%d points sur de l'herbe)" % bays_bare)
	var spots := ParkingSpots.pick(builder.parking_spots, ParkingSpots.avoid_of(pois))
	var spot_bad := 0
	var spot_wet := 0
	for t in spots:
		var tt: Transform3D = t
		var p := Vector2(tt.origin.x, tt.origin.z)
		if builder.in_water(p, 1.0):
			spot_wet += 1
		if not on_pad(p, pads):
			spot_bad += 1
	print("  places de bord de rue retenues : %d sur %d" % [spots.size(), builder.parking_spots.size()])
	check(spot_wet == 0, "aucune place de bord de rue dans l'eau (%d)" % spot_wet)
	check(spot_bad == 0, "toute place de bord de rue est goudronnée (%d)" % spot_bad)
	var wet_all := 0
	for t in builder.parking_spots:
		if builder.in_water(Vector2((t as Transform3D).origin.x, (t as Transform3D).origin.z), 1.0):
			wet_all += 1
	check(wet_all == 0, "aucune place de la ville dans l'eau (%d)" % wet_all)
	city.free()
	print("PARKING_AUDIT: %s" % ("OK" if fails == 0 else "%d échec(s)" % fails))
	quit(1 if fails > 0 else 0)
