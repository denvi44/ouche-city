class_name OnomaLayer
extends Node3D
## Bulles d'onomatopées façon bande dessinée (agent 03 / 08) : « POUET POUET ! », « BOUM ! », « CRAAAC ! »…
## Écoute `Sfx.onomatopee` : chaque son important a ainsi un équivalent visuel (accessibilité), au-dessus du joueur local
## ou à la position du son. Étoile « explosion » coloriée selon le ton, texte à contour, petit rebond puis disparition.
## Désactivable (`Settings.onomatopees`). Sans rendu en mode headless : seul le journal de `Sfx` compte.

const MAX_BUBBLES := 6
const LIFE := 1.25
const INK := Color(0.078, 0.063, 0.118)
const HALFTONE := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled;
uniform vec4 base : source_color;
uniform float density = 22.0;
uniform vec2 off = vec2(0.0);
uniform float flat_ink = 0.0;
varying vec2 pos;
void vertex() {
	pos = UV;
	VERTEX.xy += off;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	// Trame de points en quinconce (halftone), blanche et translucide sur l'aplat.
	vec2 g = pos * density;
	vec2 id = floor(g);
	if (mod(id.y, 2.0) > 0.5) { g.x += 0.5; }
	vec2 f = fract(g) - 0.5;
	float dot_ = 1.0 - smoothstep(0.22, 0.3, length(f));
	// Pas de points derrière le texte : la trame ne couvre que la couronne extérieure de l'étoile.
	dot_ *= smoothstep(0.5, 0.62, length((pos - 0.5) * 2.0));
	ALBEDO = mix(mix(base.rgb, vec3(1.0), 0.4 * dot_), base.rgb, flat_ink);
}
"""
const TONES := {
	"loud": Color(1.0, 0.24, 0.5), "soft": Color(0.13, 0.83, 0.77), "good": Color(1.0, 0.88, 0.3), "bad": Color(0.42, 0.3, 1.0),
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


func _material(color: Color, priority := 10) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	m.render_priority = priority
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _halftone_material(color: Color, priority := 11, off := Vector2.ZERO, flat_ink := false) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = HALFTONE
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("base", color)
	m.set_shader_parameter("off", off)
	m.set_shader_parameter("flat_ink", 1.0 if flat_ink else 0.0)
	m.render_priority = priority
	return m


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
	# Style BD pop-art : ombre portée dure (encre, décalée en bas à droite), contour d'encre épais, aplat à trame de points.
	var seed := text.hash() % 1000
	for layer in [["shadow", 1.0, Vector2(0.12, -0.12), 9, true], ["outline", 1.0, Vector2.ZERO, 10, true], ["fill", 0.96, Vector2.ZERO, 11, false]]:
		var mi := MeshInstance3D.new()
		mi.mesh = star_mesh(11, 1.0, seed)
		mi.scale = Vector3(w * 0.62, w * 0.5, 1.0) * float(layer[1])
		mi.material_override = _halftone_material(INK if layer[4] else color, int(layer[3]), layer[2], layer[4])
		mi.position.z = 0.0
		root.add_child(mi)
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.pixel_size = 0.0042
	label.outline_size = 16
	label.outline_modulate = INK
	label.outline_render_priority = 12
	var fnt := PopStyle.font(PopStyle.FONT_TITLE)
	if fnt:
		label.font = fnt
	label.modulate = Color(1, 1, 1) if tone != "good" else Color(1, 1, 1)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 13
	label.position.z = 0.02
	root.add_child(label)
	root.rotation_degrees.z = randf_range(-8.0, 8.0)
	root.scale = Vector3.ZERO
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE * 1.25, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "scale", Vector3.ONE, 0.1)
	tw.parallel().tween_property(root, "position:y", root.position.y + 0.6, LIFE)
	tw.tween_property(root, "scale", Vector3.ZERO, 0.25).set_delay(maxf(LIFE - 0.47, 0.0))
	tw.tween_callback(root.queue_free)
	_bubbles.append(root)
	shown += 1
	return root
