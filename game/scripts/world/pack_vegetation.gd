class_name PackVegetation
extends RefCounted
## Végétation détaillée posée avec les packs d'assets privés (herbes, pierres, champignons, haies de bocage, clôtures, arbres et mousses de marais) : un plan de POSITIONS calculé hors du jeu
## (`tools/plan_vegetation.py` -> `res://assets/city/pack_vegetation.json`, qui évite bâtiments, chaussées et eau) est instancié en `MultiMesh`, par carreaux de 80 m avec une portée de visibilité par catégorie.
## Les packs (licence EmacEArt : pas de redistribution) vivent dans `res://assets/packs_privees/` (copiés par `make packs`, jamais dans le dépôt public) : sans eux, `available()` est faux
## et la ville garde sa végétation d'origine. Le rendu garde le style du jeu : shader toon à atlas (`toon_atlas.gdshader`) + contour (sauf herbes et pierres, trop fines).

const MESH_DIR := "res://assets/packs_privees/SwampRemake/Meshes/"
const ATLAS := "res://assets/packs_privees/SwampRemake/Textures/Colorsheet.png"
const PLAN := "res://assets/city/pack_vegetation.json"
const CHUNK := 80.0
## Portée de visibilité (m), contour, ombre portée et balancement au vent, par catégorie.
const REGLAGES := {
	"herbe": {"portee": 60.0, "contour": false, "ombre": false, "vent": 0.5},
	"pierre": {"portee": 75.0, "contour": false, "ombre": false, "vent": 0.0},
	"champi": {"portee": 45.0, "contour": false, "ombre": false, "vent": 0.0},
	"mousse": {"portee": 60.0, "contour": false, "ombre": false, "vent": 0.0},
	"roche": {"portee": 110.0, "contour": true, "ombre": true, "vent": 0.0},
	"buisson": {"portee": 85.0, "contour": true, "ombre": true, "vent": 0.35},
	"cloture": {"portee": 95.0, "contour": true, "ombre": true, "vent": 0.0},
	"arbre": {"portee": 180.0, "contour": true, "ombre": true, "vent": 0.2},
	"branche": {"portee": 55.0, "contour": false, "ombre": false, "vent": 0.0},
	"racine": {"portee": 55.0, "contour": false, "ombre": false, "vent": 0.0},
	"caillou": {"portee": 60.0, "contour": false, "ombre": false, "vent": 0.0},
	"planche": {"portee": 50.0, "contour": false, "ombre": false, "vent": 0.0},
	"pieu": {"portee": 65.0, "contour": false, "ombre": false, "vent": 0.0},
	"pomme": {"portee": 40.0, "contour": false, "ombre": false, "vent": 0.0},
}

## Catégories jamais affichées, même si un plan ancien les contient : rochers, gros cailloux et pierres (mal placés : routes, bâtiments, piste de drag).
const MASQUES := ["roche", "caillou", "pierre"]

static var _plan: Dictionary = {}
static var _meshes := {}          # nom -> {"mesh": Mesh, "xf": Transform3D}
static var _mats := {}            # (contour, vent) -> ShaderMaterial


## Les packs privés sont-ils présents dans ce build ?
static func available() -> bool:
	return ResourceLoader.exists(MESH_DIR + "EA_Bush1c.glb") and ResourceLoader.exists(PLAN)


static func _load_plan() -> Dictionary:
	if _plan.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(PLAN))
		_plan = d if d is Dictionary else {"tiles": {}, "meshes": {}}
	return _plan


static func _mesh_of(name: String) -> Dictionary:
	if _meshes.has(name):
		return _meshes[name]
	var out := {}
	var path := MESH_DIR + name + ".glb"
	if ResourceLoader.exists(path):
		var scene: Node = (load(path) as PackedScene).instantiate()
		for mi in scene.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh != null:
				out = {"mesh": m.mesh, "xf": _relative_transform(m, scene)}
				break
		scene.free()
	_meshes[name] = out
	return out


static func _relative_transform(n: Node3D, root: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != root:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


static func _material(contour: bool, vent: float) -> ShaderMaterial:
	var key := "%s|%.2f" % [contour, vent]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toon_atlas.gdshader")
	m.set_shader_parameter("atlas", load(ATLAS))
	m.set_shader_parameter("vent", vent)
	if contour:
		var o := ShaderMaterial.new()
		o.shader = load("res://shaders/contour_coque.gdshader")
		o.set_shader_parameter("epaisseur", 0.02)
		m.next_pass = o
	_mats[key] = m
	return m


## Instancie la végétation d'une tuile (clé « x_y ») sous `parent` ; `height_at` : Callable (x, z) -> altitude du sol ; `skip` : Callable (x, z) -> vrai pour ne rien poser (zones dégagées). Renvoie le nombre d'instances posées.
static func add_to_tile(parent: Node3D, tile_key: String, height_at: Callable, skip := Callable()) -> int:
	var plan := _load_plan()
	var tiles: Dictionary = plan.get("tiles", {})
	if not tiles.has(tile_key):
		return 0
	var names: Dictionary = plan.get("meshes", {})
	var groups := {}                  # "cat|variante|cx|cz" -> [[x, z, lacet, échelle], …]
	for cat in tiles[tile_key]:
		if cat in MASQUES:
			continue
		for e in tiles[tile_key][cat]:
			if skip.is_valid() and bool(skip.call(float(e[0]), float(e[1]))):
				continue                  # zone dégagée (stade, piste) : rien n'y pousse
			var k := "%s|%d|%d|%d" % [cat, int(e[4]), int(floor(float(e[0]) / CHUNK)), int(floor(float(e[1]) / CHUNK))]
			if not groups.has(k):
				groups[k] = []
			groups[k].append(e)
	var total := 0
	for k in groups:
		var parts: PackedStringArray = str(k).split("|")
		var cat := parts[0]
		var variant := int(parts[1])
		var info := _mesh_of(str((names[cat] as Array)[variant]))
		if info.is_empty():
			continue
		var set_: Dictionary = REGLAGES[cat]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = info.mesh
		var list: Array = groups[k]
		mm.instance_count = list.size()
		for i in list.size():
			var e: Array = list[i]
			var sc := float(e[3])
			var basis := Basis(Vector3.UP, float(e[2])) * Basis.from_scale(Vector3.ONE * sc)
			mm.set_instance_transform(i, Transform3D(basis, Vector3(float(e[0]), float(height_at.call(float(e[0]), float(e[1]))), float(e[1]))) * (info.xf as Transform3D))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Pack_%s" % str(k).replace("|", "_")
		mmi.multimesh = mm
		mmi.material_override = _material(bool(set_.contour), float(set_.vent))
		mmi.visibility_range_end = float(set_.portee)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(set_.ombre) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mmi)
		total += list.size()
	return total
