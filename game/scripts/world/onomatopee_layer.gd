class_name OnomaLayer
extends Node3D
## Bulles d'onomatopées façon bande dessinée (agent 03 / 08) : « POUET POUET ! », « BOUM ! », « CRAAAC ! »…
## Écoute `Sfx.onomatopee` : chaque son important a ainsi un équivalent visuel (accessibilité), au-dessus du joueur local
## ou à la position du son. Typographie BD seule (style pop-art B) : lettrage coloré selon le ton, contour d'encre, ombre décalée, rebond et tremblement.
## Désactivable (`Settings.onomatopees`). Sans rendu en mode headless : seul le journal de `Sfx` compte.

const MAX_BUBBLES := 6
const LIFE := 1.25
const INK := Color(0.078, 0.063, 0.118)
const TONES := {
	"loud": Color(1.0, 0.24, 0.5), "soft": Color(0.13, 0.83, 0.77), "good": Color(1.0, 0.88, 0.3), "bad": Color(0.55, 0.42, 1.0),
}

var _bubbles: Array = []
var _star_cache := {}
var shown := 0                       ## nombre de bulles affichées (tests)


func _ready() -> void:
	name = "Onomatopees"
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.onomatopee.connect(_on_onomatopee)


## Étoile à `spikes` pointes (rayon `r` / `r * 0.62`), éventail de triangles dans le plan XY.
static func star_mesh(spikes := 11, r := 1.0, seed := 0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := spikes * 2
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + 17
	var radii: Array = []
	for i in n:
		# Pointes de longueurs inégales (1,0 à 1,12), creux entre 0,6 et 0,68 : l'étoile fait « dessinée à la main ».
		radii.append(r * (rng.randf_range(0.98, 1.12) if i % 2 == 0 else rng.randf_range(0.6, 0.68)))
	for i in n:
		var a0 := TAU * float(i) / float(n)
		var a1 := TAU * float(i + 1) / float(n)
		var r0: float = radii[i]
		var r1: float = radii[(i + 1) % n]
		var p0 := Vector3(cos(a0) * r0, sin(a0) * r0 * 0.72, 0)
		var p1 := Vector3(cos(a1) * r1, sin(a1) * r1 * 0.72, 0)
		st.set_normal(Vector3(0, 0, 1))
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(Vector3.ZERO)
		st.set_normal(Vector3(0, 0, 1))
		st.set_uv(Vector2(0.5, 0.5) + Vector2(p1.x, p1.y) * 0.5)
		st.add_vertex(p1)
		st.set_normal(Vector3(0, 0, 1))
		st.set_uv(Vector2(0.5, 0.5) + Vector2(p0.x, p0.y) * 0.5)
		st.add_vertex(p0)
	return st.commit()


func _anchor(pos: Variant) -> Vector3:
	if pos is Vector3:
		return (pos as Vector3) + Vector3(0, 1.6, 0)
	var world := get_parent()
	var players: Node = world.get("players_root") if world else null
	if players and multiplayer.has_multiplayer_peer():
		var me := players.get_node_or_null(str(multiplayer.get_unique_id())) as Node3D
		if me:
			# Fin de mission : le titre du résultat occupe le haut de l'écran, la bulle descend à hauteur de poitrine pour ne pas le cacher.
			return me.global_position + Vector3(0, 1.0 if _result_shown() else 2.9, 0)
	return Vector3(0, 3.0, 0)


func _result_shown() -> bool:
	var world := get_parent()
	var m = world.get("mission") if world else null
	return m != null and str(m.get("step")) in ["done", "failed"]


## Décalage latéral (vers la droite de l'écran) pour qu'une nouvelle bulle ne recouvre pas celles encore affichées.
func _side_offset() -> Vector3:
	var alive := 0
	for b in _bubbles:
		if is_instance_valid(b) and (b as Node3D).scale.x > 0.05:
			alive += 1
	if alive == 0:
		return Vector3.ZERO
	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	var right := cam.global_transform.basis.x if cam else Vector3.RIGHT
	return right * (2.2 * float(alive) * (1.0 if alive % 2 == 1 else -1.0))


## Réglage d'accessibilité lu sans identifiant d'autoload (compatible avec les scripts de test `-s`).
func _enabled() -> bool:
	var st := get_node_or_null("/root/Settings")
	return st == null or bool(st.get("onomatopees"))


func _on_onomatopee(text: String, pos: Variant, tone: String) -> void:
	if DisplayServer.get_name() == "headless" or not _enabled():
		return
	spawn(text, _anchor(pos), tone)


## Pose une bulle à une position monde (public pour les tests et les captures).
func spawn(text: String, at: Vector3, tone := "loud") -> Node3D:
	while _bubbles.size() >= MAX_BUBBLES:
		var old = _bubbles.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var root := Node3D.new()
	root.name = "Onoma"
	add_child(root)
	var side := _side_offset()
	root.global_position = at + side + Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5))
	var color: Color = TONES.get(tone, TONES.loud)
	var w := clampf(0.9 + float(text.length()) * 0.2, 1.6, 4.6)
	# Style BD pop-art, typographie seule (pas de cadre ni d'étoile : ça prenait tout l'écran) :
	# lettrage Bangers gras, couleur vive du ton, contour d'encre épais, ombre portée dure décalée.
	var fnt := PopStyle.font(PopStyle.FONT_TITLE)
	for layer in [["shadow", Vector3(0.07, -0.07, -0.01), INK, 12], ["text", Vector3(0, 0, 0.01), color, 14]]:
		var label := Label3D.new()
		label.text = text
		label.font_size = 112
		label.pixel_size = 0.0042
		label.outline_size = 26
		label.outline_modulate = INK
		label.outline_render_priority = int(layer[3]) - 1
		if fnt:
			label.font = fnt
		label.modulate = layer[2]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.render_priority = int(layer[3])
		label.position = layer[1]
		root.add_child(label)
	root.scale = Vector3.ZERO
	# Punch : le mot jaillit (rebond), tremble un instant, monte puis s'efface.
	var base_x := root.position.x
	var sh := root.create_tween()
	for k in 6:
		sh.tween_property(root, "position:x", base_x + (0.09 if k % 2 == 0 else -0.09) * (1.0 - float(k) / 6.0), 0.035)
	sh.tween_property(root, "position:x", base_x, 0.03)
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE * 1.4, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "scale", Vector3.ONE, 0.1)
	tw.parallel().tween_property(root, "position:y", root.position.y + 0.6, LIFE)
	tw.tween_property(root, "scale", Vector3.ZERO, 0.25).set_delay(maxf(LIFE - 0.47, 0.0))
	tw.tween_callback(root.queue_free)
	_bubbles.append(root)
	shown += 1
	return root
