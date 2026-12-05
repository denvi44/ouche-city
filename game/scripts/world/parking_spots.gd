class_name ParkingSpots
extends RefCounted
## Choix des places de stationnement de bord de rue où l'on gare un véhicule empruntable (fonctions pures, sans dépendance de nœud).
## ParkedVehicles (les véhicules) et HomeDressing (la dalle de bitume sous chacun) s'appuient sur ce même choix : ils retiennent exactement les mêmes places.

const MAX_RIDES := 18
const KEEP_CLEAR := 30.0                # m : rien de garé près d'un lieu de mission (on ne barre pas un décor ni un départ)


## Places retenues parmi les places de stationnement : loin des lieux de mission, espacées d'au moins 40 m, au plus MAX_RIDES.
static func pick(spots: Array, avoid: Array) -> Array:
	var out := []
	for t in spots:
		var p := Vector2((t as Transform3D).origin.x, (t as Transform3D).origin.z)
		var ok := true
		for a in avoid:
			if p.distance_to(a) < KEEP_CLEAR:
				ok = false
				break
		for o in out:
			if p.distance_to(Vector2((o as Transform3D).origin.x, (o as Transform3D).origin.z)) < 40.0:
				ok = false
				break
		if ok:
			out.append(t)
			if out.size() >= MAX_RIDES:
				break
	return out


## Lieux de mission à ne pas encombrer.
static func avoid_of(pois: Array) -> Array:
	var avoid := []
	for p in pois:
		if p.has("missions") or p.has("prop") or str(p.get("kind", "")) == "mission_target":
			avoid.append(Vector2(float(p.position[0]), float(p.position[1])))
	return avoid
