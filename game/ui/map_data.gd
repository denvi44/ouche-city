class_name MapData
extends RefCounted
## Données de la grande carte (touche C) : bâtiments, eau, forêts et lieux d'intérêt tirés des tuiles et de poi.json, mis en cache à la première ouverture.
## Chaque lieu porte une icône (`icon_of`) dessinée par `MapIcons` ; sa position est celle de son bâtiment (centre de l'emprise) quand il en a un.

const ICON_COLOR := {
	"mairie": Color(0.25, 0.45, 0.85), "ecole": Color(0.25, 0.45, 0.85), "hopital": Color(0.85, 0.22, 0.25), "pharmacie": Color(0.2, 0.65, 0.4),
	"eglise": Color(0.62, 0.5, 0.78), "donjon": Color(0.62, 0.5, 0.78), "gare": Color(0.55, 0.35, 0.75), "rail": Color(0.55, 0.35, 0.75),
	"stade": Color(0.2, 0.68, 0.35), "garage": Color(0.55, 0.55, 0.6), "casse": Color(0.55, 0.55, 0.6), "usine": Color(0.7, 0.45, 0.2), "carriere": Color(0.6, 0.5, 0.4),
	"supermarche": Color(0.95, 0.55, 0.15), "commerce": Color(0.95, 0.55, 0.15), "pain": Color(0.95, 0.55, 0.15), "cafe": Color(0.95, 0.55, 0.15), "banque": Color(0.95, 0.55, 0.15),
	"objectif": Color(0.98, 0.78, 0.15),
	"wc": Color(0.2, 0.6, 0.75), "mare": Color(0.2, 0.6, 0.75), "ferme": Color(0.45, 0.7, 0.3), "maison": Color(0.95, 0.75, 0.2), "fete": Color(0.9, 0.35, 0.55),
}
const ICON_NAME := {
	"mairie": "Mairie", "ecole": "École", "hopital": "Hôpital", "pharmacie": "Pharmacie", "eglise": "Église", "donjon": "Donjon", "gare": "Gare", "rail": "Passage à niveau",
	"stade": "Stade", "garage": "Garage", "casse": "Casse auto", "usine": "Distillerie", "carriere": "Carrière", "supermarche": "Supermarché", "commerce": "Commerce",
	"objectif": "Objectif",
	"pain": "Boulangerie", "cafe": "Café, bar, resto", "banque": "Banque, agence", "wc": "Toilettes", "mare": "Mare des oies", "ferme": "Ferme", "maison": "Chez vous", "fete": "Comité des fêtes",
}
## Icônes toujours affichées ; les autres (commerces) apparaissent quand on zoome.
const MAJOR := ["mairie", "ecole", "hopital", "eglise", "donjon", "gare", "rail", "stade", "garage", "casse", "usine", "carriere", "supermarche", "wc", "mare", "ferme", "maison", "fete"]

static var _loaded := false
static var buildings: Array = []        # {id, ring: PackedVector2Array, box: Rect2}
static var water: Array = []            # {ring, tri: PackedInt32Array}
static var forest: Array = []
static var pois: Array = []             # {id, label, icon, pos: Vector2}
static var island := Rect2()


## Icône d'un lieu d'après son identifiant, son accessoire, son édifice et son nom ; "" si le lieu n'a pas sa place sur la carte (cibles de mission anonymes…).
static func icon_of(p: Dictionary) -> String:
	var id := str(p.get("id", ""))
	var prop := str(p.get("prop", ""))
	var fac := str(p.get("facility", ""))
	var label := str(p.get("label", "")).to_lower()
	if fac == "mairie" or id == "mairie":
		return "mairie"
	if fac == "ecole":
		return "ecole"
	if fac == "hopital":
		return "hopital"
	if fac == "eglise" or id == "eglise":
		return "eglise"
	if fac == "usine":
		return "usine"
	match prop:
		"gare":
			return "gare"
		"rail":
			return "rail"
		"stade":
			return "stade"
		"carriere":
			return "carriere"
		"garage":
			return "garage"
		"junkyard":
			return "casse"
		"supermarket":
			return "supermarche"
		"wc":
			return "wc"
		"pond":
			return "mare"
		"coop", "pen":
			return "ferme"
	if id == "donjon":
		return "donjon"
	if id == "chez_soi":
		return "maison"
	if id == "comite_fetes":
		return "fete"
	if str(p.get("kind", "")) != "shop":
		return ""
	if "pharmacie" in label:
		return "pharmacie"
	if "garage" in label or "mécanique" in label or "auto" in label.split(" ")[0]:
		return "garage"
	if "boulangerie" in label or "pâtisserie" in label or "crêperie" in label:
		return "pain"
	if "café" in label or "bar" in label or "pizzeria" in label or "restaurant" in label or "snack" in label:
		return "cafe"
	if "crédit" in label or "immo" in label or "banque" in label:
		return "banque"
	if "supérette" in label or "supermarché" in label:
		return "supermarche"
	return "commerce"


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var manifest = CityBuilder.read_json("res://assets/city/manifest.json")
	var centroids := {}
	for key in (manifest.get("tiles", []) if manifest is Dictionary else []):
		var t = CityBuilder.read_json("res://assets/city/tiles/%s.json" % key)
		if not (t is Dictionary):
			continue
		var r := Rect2(Vector2(float(t.origin[0]), float(t.origin[1])), Vector2(float(t.size), float(t.size)))
		island = r if island.size == Vector2.ZERO else island.merge(r)
		for b in t.buildings:
			var ring := PackedVector2Array()
			var c := Vector2.ZERO
			for v in b.footprint:
				ring.append(Vector2(float(v[0]), float(v[1])))
				c += ring[ring.size() - 1]
			if ring.size() < 3:
				continue
			var box := Rect2(ring[0], Vector2.ZERO)
			for q in ring:
				box = box.expand(q)
			buildings.append({"id": str(b.id), "ring": ring, "box": box, "tri": Geometry2D.triangulate_polygon(ring)})
			centroids[str(b.id)] = c / float(ring.size())
		for v in t.vegetation:
			var kind := str(v.kind)
			if kind != "water" and kind != "forest":
				continue
			var poly := PackedVector2Array()
			for q in v.polygon:
				poly.append(Vector2(float(q[0]), float(q[1])))
			var tri := Geometry2D.triangulate_polygon(poly)
			if tri.is_empty():
				continue
			(water if kind == "water" else forest).append({"ring": poly, "tri": tri})
	var data = CityBuilder.read_json("res://assets/city/poi.json")
	for p in (data.get("pois", []) if data is Dictionary else []):
		var ic := icon_of(p)
		if ic == "":
			continue
		var pos := Vector2(float(p.position[0]), float(p.position[1]))
		if p.has("building") and centroids.has(str(p.building)) and ic != "gare" and ic != "stade" and ic != "carriere" and ic != "rail":
			pos = centroids[str(p.building)]          # l'icône se pose sur le bâtiment, pas sur sa façade
		pois.append({"id": str(p.id), "label": str(p.get("label", "")), "icon": ic, "pos": pos})


## Lieux d'une mission des premiers épisodes (m01 à m09, m17) : les POI qui la listent dans `missions`. Chaque lieu garde l'icône de la ville s'il en a une, sinon « objectif ».
static func mission_places(mission_id: String) -> Array:
	ensure_loaded()
	var out: Array = []
	var data = CityBuilder.read_json("res://assets/city/poi.json")
	for p in (data.get("pois", []) if data is Dictionary else []):
		if mission_id in p.get("missions", []):
			var ic := icon_of(p)
			var pos := Vector2(float(p.position[0]), float(p.position[1]))
			for q in pois:
				if str(q.id) == str(p.id):
					pos = q.pos
			out.append({"label": str(p.get("label", "")), "icon": ic if ic != "" else "objectif", "pos": pos})
	return out
