class_name ElasticFx
extends RefCounted
## L'élastique du slip pendant le « tir de slip » (mission 14) : une bande blanche à liseré bleu, tendue entre deux points du monde.
## Plus on tire, plus elle s'allonge et s'affine (le volume reste à peu près constant), comme un vrai élastique.

const WIDTH := 0.1          # largeur au repos (m)
const THICK := 0.03          # épaisseur au repos (m)
const REST_LEN := 0.35        # longueur à laquelle la bande garde sa largeur de repos


## Bande d'un mètre le long de +Z local (mise à l'échelle par `span`) : le tissu blanc (largeur sur Y) et deux liserés bleus, sans ombre portée.
static func make() -> Node3D:
	var root := Node3D.new()
	root.name = "Elastique"
	var body := MeshInstance3D.new()
	body.name = "Bande"
	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, 1.0, 1.0)
	body.mesh = bm
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.98, 0.98, 1.0)
	body.material_override = white
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(body)
	for side in [-1.0, 1.0]:
		var edge := MeshInstance3D.new()
		edge.name = "Liseret"
		var em := BoxMesh.new()
		em.size = Vector3(1.15, 0.18, 1.0)
		edge.mesh = em
		edge.position = Vector3(0, 0.45 * side, 0)
		var blue := StandardMaterial3D.new()
		blue.albedo_color = Color(0.25, 0.45, 0.85)
		edge.material_override = blue
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(edge)
	return root


## Largeur et épaisseur de la bande étirée à `length` m : section ∝ 1/√(étirement), jamais moins de 35 % du repos.
static func section(length: float) -> Vector2:
	var k := clampf(sqrt(REST_LEN / maxf(length, 0.01)), 0.35, 1.0)
	return Vector2(WIDTH * k, THICK * k)


## Tend la bande de a à b (coordonnées du monde). Le nœud doit être dans l'arbre.
static func span(band: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.01:
		band.visible = false
		return
	var up := Vector3.UP if absf(d.normalized().dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
	var sec := section(length)
	band.global_transform = Transform3D(Basis.looking_at(d / length, up), (a + b) * 0.5)
	var body := band.get_node("Bande") as Node3D
	body.scale = Vector3(sec.y, sec.x, length)          # la face large reste verticale : on la voit de profil, comme la caméra du gros plan
