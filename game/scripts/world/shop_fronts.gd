class_name ShopFronts
extends RefCounted
## Enseignes et devantures des commerces (maquettes validées le 2026-11-28) : trois familles selon le métier (`trade`, POI v19).
##   A. Bandeau peint sur bois au-dessus de la vitrine : couleur du métier, lettres crème, emblème en relief à chaque bout.
##   B. Enseigne drapeau en fer forgé : potence perpendiculaire à la façade, planche lisible des deux côtés, silhouette du métier.
##   C. Plaque émaillée et objet du métier : croix de pharmacie (allumée la nuit), plaque de garage, laiton de banque, annonces d'agence.
## Devant chaque boutique, quelques objets propres au métier (ardoise, étal, terrasse, tonneaux, pneus, présentoir…), posés contre
## la façade sans mordre sur la chaussée. Tout est original et construit en primitives (PropKit) : aucun logo ni marque réels.
## Repère local : origine au pied du mur, sous l'enseigne ; +Z sort de la façade vers la rue, +X le long du mur.

const FAMILY := {
	"boulangerie": "A", "boucherie": "A", "fromagerie": "A", "epicerie": "A", "poissonnerie": "A", "cave": "A",
	"creperie": "A", "restaurant": "A", "vetements": "A", "fleuriste": "A", "librairie": "A", "brocante": "A", "comite": "A",
	"cafe": "B", "quincaillerie": "B", "coiffure": "B", "cordonnerie": "B", "opticien": "B", "presse": "B",
	"pharmacie": "C", "garage": "C", "banque": "C", "immobilier": "C",
}

## Couleur du bandeau ou de la plaque, par métier.
const COLOR := {
	"boulangerie": Color(0.47, 0.13, 0.16), "boucherie": Color(0.55, 0.1, 0.1), "fromagerie": Color(0.24, 0.4, 0.26),
	"epicerie": Color(0.2, 0.33, 0.45), "poissonnerie": Color(0.15, 0.36, 0.5), "cave": Color(0.33, 0.12, 0.2),
	"creperie": Color(0.16, 0.25, 0.42), "restaurant": Color(0.2, 0.24, 0.2), "vetements": Color(0.36, 0.22, 0.4),
	"fleuriste": Color(0.3, 0.45, 0.28), "librairie": Color(0.18, 0.28, 0.3), "brocante": Color(0.42, 0.3, 0.18),
	"comite": Color(0.2, 0.3, 0.55), "cafe": Color(0.18, 0.3, 0.2), "quincaillerie": Color(0.36, 0.38, 0.4),
	"coiffure": Color(0.22, 0.24, 0.28), "cordonnerie": Color(0.35, 0.22, 0.14), "opticien": Color(0.16, 0.2, 0.3),
	"presse": Color(0.5, 0.15, 0.13), "pharmacie": Color(0.92, 0.94, 0.9), "garage": Color(0.14, 0.27, 0.55),
	"banque": Color(0.72, 0.6, 0.32), "immobilier": Color(0.2, 0.32, 0.3),
}

## Toile du store au-dessus de la porte (bandes alternées avec la crème), par métier.
const AWNING := {
	"boulangerie": "toile_bordeaux", "boucherie": "toile_rouge", "fromagerie": "toile_vert", "epicerie": "toile_vert",
	"poissonnerie": "toile_bleu", "cave": "toile_bordeaux", "creperie": "toile_bleu", "restaurant": "toile_vert",
	"vetements": "toile_bordeaux", "fleuriste": "toile_vert", "librairie": "toile_bleu", "brocante": "toile_jaune",
	"cafe": "toile_rouge", "quincaillerie": "toile_jaune", "coiffure": "toile_bleu", "cordonnerie": "toile_jaune",
	"opticien": "toile_bleu", "presse": "toile_rouge", "pharmacie": "toile_vert", "garage": "toile_bleu",
	"banque": "toile_bleu", "immobilier": "toile_vert", "comite": "toile_bleu",
}

## Le métier tel qu'il se lit sur le bandeau (famille A : le métier se lit avant le nom).
const TITLE := {
	"boulangerie": "BOULANGERIE", "boucherie": "BOUCHERIE", "fromagerie": "FROMAGERIE", "epicerie": "ÉPICERIE",
	"poissonnerie": "POISSONNERIE", "cave": "CAVE À CIDRE", "creperie": "CRÊPERIE", "restaurant": "RESTAURANT",
	"vetements": "VÊTEMENTS", "fleuriste": "FLEURS", "librairie": "LIBRAIRIE", "brocante": "BROCANTE", "comite": "",
	"cafe": "CAFÉ", "quincaillerie": "QUINCAILLERIE", "coiffure": "COIFFURE", "cordonnerie": "CORDONNERIE",
	"opticien": "OPTICIEN", "presse": "PRESSE", "pharmacie": "PHARMACIE", "garage": "GARAGE", "banque": "BANQUE",
	"immobilier": "IMMOBILIER",
}

## Premiers mots de nom qui disent déjà le métier : « Charcuterie Andouille & Fils » → CHARCUTERIE / Andouille & Fils.
const TRADE_WORDS := ["Boulangerie", "Boucherie", "Charcuterie", "Fromagerie", "Épicerie", "Poissonnerie", "Crêperie", "Pizzeria",
	"Brasserie", "Restaurant", "Boutique", "Librairie", "Brocante", "Antiquités", "Alimentation", "Supérette", "Pharmacie",
	"Garage", "Carrosserie", "Mécanique", "Quincaillerie", "Droguerie", "Cordonnerie", "Optique", "Presse", "Tabac-Presse",
	"Bar-Tabac", "Café", "Bar", "Salon", "Agence", "Banque", "Poissonnerie"]

const CREAM := Color(0.96, 0.91, 0.78)
const CHALK := Color(0.95, 0.95, 0.9)
const SLATE := Color(0.16, 0.18, 0.19)
const GOLD := Color(0.86, 0.68, 0.28)
const CROSS_GREEN := Color(0.2, 0.78, 0.35)
const SIGN_RANGE := 90.0          # m : au-delà, l'enseigne disparaît (le bandeau reste peint sur la façade par le shader)
const DRESS_RANGE := 45.0         # m : objets posés devant la porte


## [titre, sous-titre] d'un bandeau.
static func split_label(label: String, trade: String) -> Array:
	var title: String = TITLE.get(trade, "")
	if title == "":
		return [label.to_upper(), ""]
	var sp := label.find(" ")
	if sp > 0 and label.substr(0, sp) in TRADE_WORDS:
		return [label.substr(0, sp).to_upper(), label.substr(sp + 1)]
	return [title, label]


## Nœud complet d'un commerce : enseigne de sa famille + objets devant la porte. `ground` : altitude du pied de mur.
## `free_depth` : profondeur de trottoir libre devant la façade (m) : 0 = rien au sol, 0,5 = objets plaqués au mur, 1 = terrasse.
static func build(p: Dictionary, seed: int, free_depth: float) -> Node3D:
	var trade := str(p.get("trade", ""))
	var label := str(p.get("label", ""))
	var root := Node3D.new()
	root.name = "Enseigne_" + str(p.get("id", "commerce"))
	var k := PropKit.new()
	var labels: Array[Label3D] = []
	match FAMILY.get(trade, "A"):
		"A":
			_family_a(k, labels, label, trade)
		"B":
			_family_b(k, labels, label, trade)
		_:
			_family_c(k, labels, label, trade)
	var sign := k.build()
	_set_range(sign, SIGN_RANGE)
	sign.add_child(k.solid_body(1 | StreetFurniture.LAYER_FURNITURE, 6.0, 0.15))      # enseigne pleine : la caméra et les passants ne la traversent plus
	root.add_child(sign)
	for l in labels:
		l.visibility_range_end = SIGN_RANGE
		root.add_child(l)
	if free_depth >= 0.45:
		var d := PropKit.new()
		var dl: Array[Label3D] = []
		dressing(d, dl, trade, label, seed, free_depth >= 0.95)
		if d.part_count() > 0:
			var dn := d.build()
			dn.name = "Devanture"
			_set_range(dn, DRESS_RANGE)
			dn.add_child(d.solid_body(1 | StreetFurniture.LAYER_FURNITURE))      # étals, tonneaux, ardoises : on ne les traverse plus
			root.add_child(dn)
		for l in dl:
			l.visibility_range_end = DRESS_RANGE * 0.7
			root.add_child(l)
	return root


static func _set_range(n: Node, r: float) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).visibility_range_end = r


static func _label(text: String, pos: Vector3, px: float, color: Color, yaw := 0.0, width := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = px
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	l.rotation.y = yaw
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.double_sided = false
	if width > 0.0:
		var sz := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size)
		var w := sz.x * px
		if w > width:
			l.pixel_size = px * width / w
	return l


## Largeur (m) d'un texte en Label3D à `px` par pixel.
static func text_width(text: String, px: float) -> float:
	return ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * px


# --- Famille A : bandeau peint --------------------------------------------------------------------------------------------------------

static func _family_a(k: PropKit, labels: Array[Label3D], label: String, trade: String) -> void:
	var parts := split_label(label, trade)
	var col: Color = COLOR.get(trade, Color(0.3, 0.3, 0.3))
	var y := 3.35
	var tw := maxf(text_width(parts[0], 0.0062), text_width(parts[1], 0.0034))
	var w := clampf(tw + 1.0, 2.3, 3.8)
	var h := 0.66 if parts[1] != "" else 0.5
	k.add_box(Vector3(w + 0.12, h + 0.12, 0.06), Vector3(0, y, 0.03), col.darkened(0.45))               # cadre
	k.add_box(Vector3(w, h, 0.08), Vector3(0, y, 0.05), col)                                             # planche peinte
	k.add_box(Vector3(w + 0.2, 0.05, 0.14), Vector3(0, y + h * 0.5 + 0.08, 0.07), col.darkened(0.45))    # corniche
	k.add_box(Vector3(w - 0.1, 0.012, 0.01), Vector3(0, y - h * 0.5 + 0.06, 0.095), GOLD)                 # filet doré
	var inner := w - 1.0                                                                                  # place des emblèmes aux deux bouts
	if parts[1] == "":
		labels.append(_label(parts[0], Vector3(0, y, 0.1), 0.0062, CREAM, 0.0, inner))
	else:
		labels.append(_label(parts[0], Vector3(0, y + 0.12, 0.1), 0.0062, CREAM, 0.0, inner))
		labels.append(_label(parts[1], Vector3(0, y - 0.17, 0.1), 0.0034, CREAM.darkened(0.06), 0.0, inner))
	# Emblème en relief à chaque bout du bandeau (le même, en miroir).
	for sx in [-1.0, 1.0]:
		var e := PropKit.new()
		emblem(e, trade, label)
		k.append(e, Transform3D(Basis.from_scale(Vector3(0.85, 0.85, 0.85)), Vector3(sx * (w * 0.5 - 0.27), y - 0.02, 0.16)))


# --- Famille B : enseigne drapeau en fer forgé ----------------------------------------------------------------------------------------

static func _family_b(k: PropKit, labels: Array[Label3D], label: String, trade: String) -> void:
	var col: Color = COLOR.get(trade, Color(0.3, 0.3, 0.3))
	var iron := Color(0.12, 0.12, 0.13)
	var y := 3.75
	k.add_box(Vector3(0.22, 0.5, 0.05), Vector3(0, y - 0.1, 0.025), iron)                                 # platine scellée
	k.add_box(Vector3(0.04, 0.04, 1.35), Vector3(0, y, 0.68), iron)                                       # potence
	k.add_box(Vector3(0.03, 0.03, 0.75), Vector3(0, y - 0.24, 0.32), iron, Vector3(0.62, 0, 0))           # jambe de force
	k.add_torus(0.07, 0.1, Vector3(0, y + 0.1, 0.25), iron, Vector3(0, PI / 2.0, PI / 2.0), 10)           # volute
	k.add_torus(0.05, 0.075, Vector3(0, y + 0.08, 1.25), iron, Vector3(0, PI / 2.0, PI / 2.0), 10)
	# Planche suspendue par deux anneaux, perpendiculaire à la façade : lisible en remontant la rue des deux côtés.
	var bw := 0.95
	var bh := 0.5
	var bz := 0.82
	for z in [bz - 0.35, bz + 0.35]:
		k.add_box(Vector3(0.015, 0.12, 0.015), Vector3(0, y - 0.07, z), iron)
	k.add_box(Vector3(0.06, bh + 0.06, bw + 0.06), Vector3(0, y - 0.15 - bh * 0.5, bz), col.darkened(0.5))
	k.add_box(Vector3(0.08, bh, bw), Vector3(0, y - 0.15 - bh * 0.5, bz), col)
	var name := label
	if trade == "cafe" and label.begins_with("Bar-Tabac "):
		name = label.substr(10)
	var px := 0.0032
	var lines := _two_lines(name)
	for side in [-1.0, 1.0]:
		var yaw := PI / 2.0 if side > 0.0 else -PI / 2.0
		for i in lines.size():
			var ly := y - 0.15 - bh * 0.5 + (0.09 if lines.size() == 2 else 0.0) - 0.18 * float(i)
			labels.append(_label(lines[i], Vector3(side * 0.045, ly, bz), px, CREAM, yaw, bw - 0.1))
	# Silhouette du métier, posée sur la potence au-dessus de la planche.
	var e := PropKit.new()
	emblem(e, trade, label)
	k.append(e, Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(Vector3(1.5, 1.5, 1.5)), Vector3(0, y + 0.36, bz)))
	if trade == "cafe" and label.find("Tabac") >= 0:
		k.add_box(Vector3(0.05, 0.42, 0.42), Vector3(0, y - 0.95, 0.4), Color(0.8, 0.15, 0.12), Vector3(PI / 4.0, 0, 0))   # losange « tabac »
		labels.append(_label("TABAC", Vector3(0.03, y - 0.95, 0.4), 0.0022, CREAM, PI / 2.0))
		labels.append(_label("TABAC", Vector3(-0.03, y - 0.95, 0.4), 0.0022, CREAM, -PI / 2.0))


## Coupe un nom en deux lignes équilibrées s'il est long (planche de 95 cm).
static func _two_lines(s: String) -> Array:
	if s.length() <= 14:
		return [s]
	var words := s.split(" ")
	var best := [s]
	var best_d := 1 << 20
	for i in range(1, words.size()):
		var a := " ".join(words.slice(0, i))
		var b := " ".join(words.slice(i))
		var d := absi(a.length() - b.length())
		if d < best_d:
			best_d = d
			best = [a, b]
	return best


# --- Famille C : plaques et objets ---------------------------------------------------------------------------------------------------

static func _family_c(k: PropKit, labels: Array[Label3D], label: String, trade: String) -> void:
	var col: Color = COLOR.get(trade, Color(0.3, 0.3, 0.3))
	var y := 3.3
	match trade:
		"pharmacie":
			# Croix verte en drapeau (allumée la nuit, comme les lanternes) et plaque crème au petit donjon.
			var iron := Color(0.12, 0.12, 0.13)
			k.add_box(Vector3(0.05, 0.05, 0.6), Vector3(0, y + 0.55, 0.3), iron)
			k.add_box(Vector3(0.14, 0.62, 0.62), Vector3(0, y + 0.55, 0.85), Color(0.9, 0.92, 0.9))
			k.add_box(Vector3(0.16, 0.5, 0.17), Vector3(0, y + 0.55, 0.85), CROSS_GREEN, Vector3.ZERO, true)
			k.add_box(Vector3(0.16, 0.17, 0.5), Vector3(0, y + 0.55, 0.85), CROSS_GREEN, Vector3.ZERO, true)
			_plaque(k, labels, label, "", col, Color(0.1, 0.45, 0.22), Vector3(-0.9, y - 0.05, 0), 1.5)
		"garage":
			# Plaque émaillée bleue à liseré crème, bielles croisées, petite ligne d'humour.
			var w := 2.4
			k.add_box(Vector3(w + 0.1, 0.8, 0.04), Vector3(0, y, 0.02), CREAM)
			k.add_box(Vector3(w, 0.7, 0.06), Vector3(0, y, 0.03), col)
			var name := label.trim_prefix("Garage ")
			labels.append(_label("GARAGE" if label.begins_with("Garage") else name.to_upper(), Vector3(0.2, y + 0.16, 0.065), 0.005, CREAM, 0.0, w - 0.8))
			labels.append(_label(name if label.begins_with("Garage") else "Mécanique toutes marques", Vector3(0.2, y - 0.05, 0.065), 0.0032, CREAM, 0.0, w - 0.8))
			labels.append(_label("MÉCANIQUE · VIDANGE · PATIENCE", Vector3(0.2, y - 0.24, 0.065), 0.0019, GOLD, 0.0, w - 0.8))
			var e := PropKit.new()
			emblem(e, "garage", label)
			k.append(e, Transform3D(Basis.IDENTITY, Vector3(-w * 0.5 + 0.35, y, 0.07)))
		"banque":
			# Plaque de laiton gravée et distributeur encastré à hauteur de main.
			_plaque(k, labels, label, "BANQUE", Color(0.18, 0.2, 0.24), GOLD, Vector3(0, y, 0), 2.0)
			k.add_box(Vector3(0.62, 0.8, 0.06), Vector3(1.15, 1.25, 0.03), Color(0.5, 0.52, 0.55))
			k.add_box(Vector3(0.36, 0.24, 0.02), Vector3(1.15, 1.45, 0.065), Color(0.2, 0.4, 0.5), Vector3.ZERO, true)
			k.add_box(Vector3(0.3, 0.16, 0.06), Vector3(1.15, 1.15, 0.08), Color(0.3, 0.3, 0.32), Vector3(-0.4, 0, 0))
			k.add_box(Vector3(0.2, 0.02, 0.02), Vector3(1.15, 1.0, 0.07), Color(0.1, 0.1, 0.1))
		_:
			# Agence immobilière : plaque et vitrine d'annonces (petites fiches, maisons à colombages dessinées en deux traits).
			_plaque(k, labels, label, "IMMOBILIER", col, CREAM, Vector3(0, y, 0), 2.2)
			k.add_box(Vector3(1.3, 0.95, 0.03), Vector3(-1.2, 1.45, 0.02), Color(0.3, 0.26, 0.2))
			for i in 6:
				var cx := -1.6 + float(i % 3) * 0.4
				var cy := 1.67 - float(i / 3) * 0.44
				k.add_box(Vector3(0.32, 0.38, 0.01), Vector3(cx, cy, 0.04), Color(0.97, 0.96, 0.92))
				k.add_box(Vector3(0.2, 0.12, 0.01), Vector3(cx, cy + 0.04, 0.046), Color(0.85, 0.78, 0.62))
				k.add_box(Vector3(0.22, 0.05, 0.01), Vector3(cx, cy + 0.13, 0.046), Color(0.55, 0.25, 0.2))
				k.add_box(Vector3(0.2, 0.03, 0.01), Vector3(cx, cy - 0.1, 0.046), Color(0.2, 0.45, 0.35))
			labels.append(_label("À VENDRE", Vector3(-1.2, 1.97, 0.04), 0.0025, CREAM))


## Plaque murale : fond `col`, liseré `rim`, titre et nom.
static func _plaque(k: PropKit, labels: Array[Label3D], label: String, title: String, col: Color, rim: Color, at: Vector3, w: float) -> void:
	var h := 0.62
	k.add_box(Vector3(w + 0.08, h + 0.08, 0.04), at + Vector3(0, 0, 0.02), rim)
	k.add_box(Vector3(w, h, 0.06), at + Vector3(0, 0, 0.03), col)
	var ink := CREAM if col.get_luminance() < 0.5 else Color(0.1, 0.35, 0.2)
	if title != "":
		labels.append(_label(title, at + Vector3(0, 0.13, 0.065), 0.0042, rim if col.get_luminance() < 0.5 else ink, 0.0, w - 0.2))
		labels.append(_label(label, at + Vector3(0, -0.1, 0.065), 0.003, ink, 0.0, w - 0.2))
	else:
		labels.append(_label(label, at + Vector3(0, 0, 0.065), 0.0034, ink, 0.0, w - 0.2))


# --- Emblèmes : silhouettes du métier (≈ 40 cm, centrées sur l'origine, face vers +Z) -------------------------------------------

static func emblem(k: PropKit, trade: String, label := "") -> void:
	match trade:
		"boulangerie":
			for sx in [-0.06, 0.06]:                                                  # deux épis dorés
				k.add_box(Vector3(0.015, 0.4, 0.015), Vector3(sx, -0.05, 0), Color(0.7, 0.55, 0.25), Vector3(0, 0, -sx * 3.0))
				for i in 5:
					for s in [-1.0, 1.0]:
						k.add_sphere(0.03, Vector3(sx - sx * 0.6 * float(i) * 0.1 + s * 0.025, 0.04 + float(i) * 0.045, 0.0), GOLD, Vector3(0.8, 1.4, 0.8), 5)
		"boucherie":
			var pink := Color(0.95, 0.65, 0.62)                                       # le cochon qui sourit
			k.add_sphere(0.16, Vector3(0, 0, 0), pink, Vector3(1.3, 1.0, 0.7))
			k.add_sphere(0.1, Vector3(0.18, 0.06, 0.02), pink)
			k.add_cyl(0.045, 0.05, 0.05, Vector3(0.27, 0.05, 0.02), pink.darkened(0.12), Vector3(0, 0, PI / 2.0), 8)
			for sx in [0.13, 0.2]:
				k.add_box(Vector3(0.05, 0.06, 0.02), Vector3(sx, 0.15, 0.02), pink.darkened(0.1), Vector3(0, 0, 0.4))
			k.add_sphere(0.014, Vector3(0.2, 0.09, 0.09), Color(0.1, 0.08, 0.08), Vector3.ONE, 4)
			k.add_box(Vector3(0.06, 0.012, 0.01), Vector3(0.2, 0.0, 0.08), Color(0.5, 0.2, 0.2), Vector3(0, 0, -0.3))
			for sx in [-0.12, 0.1]:
				k.add_box(Vector3(0.05, 0.1, 0.05), Vector3(sx, -0.15, 0), pink)
			k.add_torus(0.015, 0.03, Vector3(-0.22, 0.05, 0), pink.darkened(0.1), Vector3(PI / 2.0, 0, 0), 8)
		"fromagerie":
			k.add_cyl(0.2, 0.2, 0.1, Vector3(0, -0.05, 0), Color(0.97, 0.95, 0.85), Vector3(PI / 2.0 - 0.35, 0, 0), 14)   # camembert entamé
			k.add_box(Vector3(0.1, 0.1, 0.1), Vector3(0.1, 0.02, 0.06), Color(0.98, 0.86, 0.45), Vector3(0.3, 0.6, 0))
		"epicerie":
			k.add_box(Vector3(0.36, 0.14, 0.18), Vector3(0, -0.08, 0), Color(0.6, 0.44, 0.24))                     # panier garni
			k.add_torus(0.15, 0.17, Vector3(0, 0.0, 0), Color(0.5, 0.36, 0.2), Vector3(PI / 2.0, 0, 0), 10)
			for i in 4:
				k.add_sphere(0.055, Vector3(-0.12 + float(i) * 0.08, 0.02, 0.03), [PropKit.APPLE_RED, PropKit.APPLE_GREEN, Color(0.95, 0.6, 0.15), PropKit.APPLE_RED][i])
		"poissonnerie":
			var fish := Color(0.55, 0.65, 0.72)
			k.add_sphere(0.12, Vector3(0, 0, 0), fish, Vector3(1.6, 0.8, 0.4))
			k.add_box(Vector3(0.12, 0.14, 0.02), Vector3(-0.24, 0, 0), fish.darkened(0.15), Vector3(0, 0, PI / 4.0))
			k.add_sphere(0.018, Vector3(0.12, 0.03, 0.045), Color(0.1, 0.1, 0.1), Vector3.ONE, 4)
		"cave":
			k.add_cyl(0.07, 0.07, 0.26, Vector3(0, -0.06, 0), Color(0.2, 0.32, 0.18), Vector3.ZERO, 10)             # bouteille de cidre bouché
			k.add_cyl(0.025, 0.06, 0.08, Vector3(0, 0.11, 0), Color(0.2, 0.32, 0.18), Vector3.ZERO, 10)
			k.add_cyl(0.026, 0.026, 0.06, Vector3(0, 0.18, 0), Color(0.86, 0.72, 0.4), Vector3.ZERO, 8)
			k.add_box(Vector3(0.1, 0.09, 0.15), Vector3(0, -0.06, 0.0), CREAM)
			k.add_sphere(0.06, Vector3(0.16, -0.12, 0.02), PropKit.APPLE_RED)
		"creperie":
			k.add_cyl(0.2, 0.2, 0.02, Vector3(0, 0, -0.02), Color(0.62, 0.42, 0.22), Vector3(PI / 2.0, 0, 0), 14)    # galette et bolée
			k.add_cyl(0.08, 0.06, 0.12, Vector3(0.05, -0.03, 0.06), Color(0.93, 0.9, 0.82), Vector3.ZERO, 10)
			k.add_torus(0.025, 0.04, Vector3(0.14, -0.03, 0.06), Color(0.93, 0.9, 0.82), Vector3(PI / 2.0, 0, 0), 8)
			k.add_cyl(0.07, 0.07, 0.01, Vector3(0.05, 0.025, 0.06), Color(0.9, 0.7, 0.3), Vector3.ZERO, 10)
		"restaurant":
			k.add_cyl(0.14, 0.14, 0.02, Vector3(0, 0, 0), CREAM, Vector3(PI / 2.0, 0, 0), 14)                         # assiette, fourchette, couteau
			k.add_box(Vector3(0.025, 0.34, 0.02), Vector3(-0.2, 0, 0.01), Color(0.75, 0.76, 0.78))
			k.add_box(Vector3(0.06, 0.08, 0.02), Vector3(-0.2, 0.15, 0.01), Color(0.75, 0.76, 0.78))
			k.add_box(Vector3(0.03, 0.34, 0.02), Vector3(0.2, 0, 0.01), Color(0.75, 0.76, 0.78))
		"vetements":
			k.add_cyl(0.07, 0.07, 0.2, Vector3(0, 0, 0), Color(0.75, 0.25, 0.3), Vector3(0, 0, PI / 2.0), 10)       # bobine de fil
			for sx in [-0.12, 0.12]:
				k.add_cyl(0.11, 0.11, 0.03, Vector3(sx, 0, 0), Color(0.7, 0.55, 0.35), Vector3(0, 0, PI / 2.0), 10)
			k.add_box(Vector3(0.012, 0.3, 0.012), Vector3(0.06, 0.02, 0.08), Color(0.8, 0.8, 0.82), Vector3(0, 0, 0.7))
		"fleuriste":
			k.add_box(Vector3(0.02, 0.24, 0.02), Vector3(0, -0.08, 0), PropKit.GREEN)                                 # marguerite
			k.add_box(Vector3(0.1, 0.04, 0.02), Vector3(0.05, -0.1, 0), PropKit.GREEN, Vector3(0, 0, 0.5))
			for i in 7:
				var a := TAU * float(i) / 7.0
				k.add_sphere(0.05, Vector3(cos(a) * 0.08, 0.1 + sin(a) * 0.08, 0), Color(0.97, 0.96, 0.95), Vector3(1.0, 1.0, 0.5), 6)
			k.add_sphere(0.045, Vector3(0, 0.1, 0.02), Color(0.98, 0.78, 0.2), Vector3.ONE, 6)
		"librairie":
			for s in [-1.0, 1.0]:                                                     # livre ouvert
				k.add_box(Vector3(0.2, 0.26, 0.02), Vector3(s * 0.1, 0, 0), CREAM, Vector3(0, s * 0.35, 0))
				k.add_box(Vector3(0.21, 0.27, 0.015), Vector3(s * 0.1, 0, -0.015), Color(0.5, 0.15, 0.15), Vector3(0, s * 0.35, 0))
		"brocante":
			k.add_box(Vector3(0.18, 0.1, 0.16), Vector3(0, -0.12, 0), Color(0.45, 0.3, 0.18))                        # phonographe
			k.add_box(Vector3(0.015, 0.14, 0.015), Vector3(0.04, -0.01, 0), Color(0.3, 0.3, 0.3))
			k.add_cyl(0.16, 0.02, 0.24, Vector3(0.1, 0.12, 0.02), GOLD, Vector3(0, 0, -0.8), 12)
		"cafe":
			k.add_cyl(0.025, 0.04, 0.34, Vector3(-0.04, -0.05, 0), Color(0.42, 0.28, 0.18), Vector3(0, 0, -0.35), 6)  # le pommier qui penche
			k.add_sphere(0.17, Vector3(0.06, 0.15, 0), Color(0.3, 0.55, 0.28), Vector3(1.2, 0.9, 0.6))
			for v in [Vector3(-0.02, 0.1, 0.09), Vector3(0.12, 0.18, 0.09), Vector3(0.1, 0.06, 0.09)]:
				k.add_sphere(0.03, v, PropKit.APPLE_RED, Vector3.ONE, 5)
		"quincaillerie":
			var steel := Color(0.62, 0.64, 0.66)                                     # clou géant et marteau croisés
			k.add_cyl(0.018, 0.012, 0.42, Vector3(0, 0, 0), steel, Vector3(0, 0, 0.7), 6)
			k.add_cyl(0.05, 0.05, 0.02, Vector3(-0.13, 0.16, 0), steel, Vector3(0, 0, 0.7), 8)
			k.add_box(Vector3(0.03, 0.38, 0.03), Vector3(0, 0, 0.01), Color(0.6, 0.42, 0.24), Vector3(0, 0, -0.7))
			k.add_box(Vector3(0.16, 0.06, 0.06), Vector3(0.12, 0.13, 0.01), Color(0.25, 0.26, 0.28), Vector3(0, 0, -0.7))
		"coiffure":
			var steel := Color(0.78, 0.8, 0.82)                                      # ciseaux ouverts aux anneaux rouge pomme
			for s in [-1.0, 1.0]:
				k.add_box(Vector3(0.03, 0.26, 0.015), Vector3(s * 0.03, 0.08, 0), steel, Vector3(0, 0, s * 0.3))
				k.add_torus(0.035, 0.055, Vector3(s * 0.08, -0.1, 0), PropKit.APPLE_RED, Vector3(PI / 2.0, 0, 0), 10)
		"cordonnerie":
			var leather := Color(0.4, 0.24, 0.14)                                    # botte
			k.add_box(Vector3(0.12, 0.24, 0.1), Vector3(-0.04, 0.05, 0), leather)
			k.add_box(Vector3(0.24, 0.08, 0.1), Vector3(0.02, -0.1, 0), leather)
			k.add_box(Vector3(0.26, 0.025, 0.11), Vector3(0.02, -0.15, 0), Color(0.15, 0.1, 0.08))
		"opticien":
			for s in [-1.0, 1.0]:                                                     # grosses lunettes
				k.add_torus(0.07, 0.09, Vector3(s * 0.11, 0, 0), Color(0.12, 0.12, 0.14), Vector3(PI / 2.0, 0, 0), 12)
				k.add_cyl(0.07, 0.07, 0.01, Vector3(s * 0.11, 0, -0.005), Color(0.7, 0.85, 0.9), Vector3(PI / 2.0, 0, 0), 12)
			k.add_box(Vector3(0.05, 0.02, 0.02), Vector3(0, 0.02, 0), Color(0.12, 0.12, 0.14))
		"presse":
			k.add_box(Vector3(0.3, 0.38, 0.03), Vector3(0, 0, 0), Color(0.95, 0.94, 0.9), Vector3(0, 0, -0.12))      # journal plié
			for i in 4:
				k.add_box(Vector3(0.22, 0.02, 0.01), Vector3(0.0 - 0.012 * float(i), 0.1 - float(i) * 0.06, 0.02), Color(0.2, 0.2, 0.22), Vector3(0, 0, -0.12))
		"garage":
			var steel := Color(0.85, 0.86, 0.82)                                     # bielles croisées
			for s in [-1.0, 1.0]:
				k.add_box(Vector3(0.04, 0.36, 0.03), Vector3(0, 0, 0), steel, Vector3(0, 0, s * 0.7))
				k.add_torus(0.03, 0.06, Vector3(s * 0.12, 0.14, 0), steel, Vector3(PI / 2.0, 0, 0), 10)
				k.add_torus(0.02, 0.04, Vector3(-s * 0.12, -0.14, 0), steel, Vector3(PI / 2.0, 0, 0), 10)
		"pharmacie":
			k.add_box(Vector3(0.1, 0.3, 0.04), Vector3.ZERO, CROSS_GREEN)
			k.add_box(Vector3(0.3, 0.1, 0.04), Vector3.ZERO, CROSS_GREEN)
		"banque":
			for i in 4:                                                               # pile de pièces
				k.add_cyl(0.11, 0.11, 0.04, Vector3(0.0 + 0.01 * float(i % 2), -0.12 + float(i) * 0.05, 0), GOLD, Vector3.ZERO, 12)
		"immobilier":
			k.add_box(Vector3(0.24, 0.18, 0.04), Vector3(0, -0.05, 0), CREAM)                                         # maison et clé
			k.add_box(Vector3(0.2, 0.06, 0.05), Vector3(-0.06, 0.08, 0), Color(0.55, 0.25, 0.2), Vector3(0, 0, 0.6))
			k.add_box(Vector3(0.2, 0.06, 0.05), Vector3(0.06, 0.08, 0), Color(0.55, 0.25, 0.2), Vector3(0, 0, -0.6))
			k.add_torus(0.03, 0.05, Vector3(0.16, -0.12, 0.04), GOLD, Vector3(PI / 2.0, 0, 0), 8)
		_:
			for i in 3:                                                               # comité : ballons de fête
				k.add_sphere(0.08, Vector3(-0.1 + float(i) * 0.1, 0.06 + 0.04 * float(i % 2), 0), [Color(0.85, 0.2, 0.2), Color(0.95, 0.8, 0.2), Color(0.25, 0.5, 0.85)][i], Vector3(0.9, 1.1, 0.9))
				k.add_box(Vector3(0.008, 0.2, 0.008), Vector3(-0.1 + float(i) * 0.1, -0.12, 0), Color(0.3, 0.3, 0.3))


# --- Devanture : ce qui est posé devant la porte ---------------------------------------------------------------------------------------

## Objets du métier devant la façade (repère local, au sol). `deep` : la place permet une petite terrasse (≈ 1 m).
## Rien ne dépasse 0,95 m le long du mur de part et d'autre du centre (les jardinières du trottoir sont plus loin).
static func dressing(k: PropKit, labels: Array[Label3D], trade: String, label: String, seed: int, deep: bool) -> void:
	var flip := 1.0 if seed % 2 == 0 else -1.0
	match trade:
		"boulangerie":
			_ardoise(k, labels, Vector3(flip * 0.75, 0, 0.45), ["Pain chaud", "Teurgoule", "du dimanche"])
			_bread_basket(k, Vector3(-flip * 0.55, 0, 0.3))
		"boucherie":
			_ardoise(k, labels, Vector3(flip * 0.75, 0, 0.45), ["Rôti du", "dimanche", "à commander"])
			var pig := PropKit.new()                                                   # cochon de faïence sur son socle
			emblem(pig, "boucherie")
			k.add_box(Vector3(0.36, 0.5, 0.3), Vector3(-flip * 0.6, 0.25, 0.3), CREAM.darkened(0.15))
			k.append(pig, Transform3D(Basis.from_scale(Vector3(1.1, 1.1, 1.1)), Vector3(-flip * 0.6, 0.72, 0.3)))
		"fromagerie":
			k.append(PropKit.barrel(), Transform3D(Basis.from_scale(Vector3(0.8, 0.8, 0.8)), Vector3(flip * 0.55, 0, 0.42)))
			for i in 3:
				k.add_cyl(0.16 - 0.03 * float(i), 0.16 - 0.03 * float(i), 0.08, Vector3(flip * 0.55, 0.76 + 0.08 * float(i), 0.42), Color(0.95, 0.85, 0.55).darkened(0.05 * float(i)), Vector3.ZERO, 12)
			_ardoise(k, labels, Vector3(-flip * 0.7, 0, 0.45), ["Camembert", "au lait cru", "bien fait"])
		"epicerie", "fleuriste":
			_stall(k, trade == "fleuriste", seed)
		"poissonnerie":
			k.add_box(Vector3(1.4, 0.75, 0.55), Vector3(0, 0.375, 0.38), Color(0.82, 0.84, 0.86))                     # étal à glace
			k.add_box(Vector3(1.36, 0.06, 0.6), Vector3(0, 0.8, 0.4), Color(0.92, 0.96, 0.98), Vector3(0.25, 0, 0))
			for i in 5:
				var f := PropKit.new()
				emblem(f, "poissonnerie")
				k.append(f, Transform3D(Basis.from_euler(Vector3(-PI / 2.0 + 0.25, 0, 0.3 * float(i % 2))) * Basis.from_scale(Vector3(0.8, 0.8, 0.8)), Vector3(-0.5 + float(i) * 0.25, 0.86, 0.42)))
		"cave":
			k.append(PropKit.barrel(), Transform3D(Basis.IDENTITY, Vector3(flip * 0.55, 0, 0.5)))
			k.append(PropKit.apple_crate(), Transform3D(Basis.IDENTITY, Vector3(-flip * 0.5, 0, 0.32)))
			for i in 4:
				k.add_cyl(0.04, 0.04, 0.28, Vector3(-flip * 0.5 - 0.18 + 0.12 * float(i), 0.3, 0.32), Color(0.2, 0.32, 0.18), Vector3.ZERO, 8)
		"creperie":
			_ardoise(k, labels, Vector3(flip * 0.75, 0, 0.45), ["Galette du jour", "Bolée de cidre", "Crêpe au sucre"])
			if deep:
				_bistro_table(k, Vector3(-flip * 0.45, 0, 0.6))
		"restaurant":
			_menu_stand(k, labels, Vector3(flip * 0.75, 0, 0.35), label)
			k.append(PropKit.flowerpot(), Transform3D(Basis.IDENTITY, Vector3(-flip * 0.75, 0, 0.3)))
			if deep:
				_bistro_table(k, Vector3(-flip * 0.15, 0, 0.62))
		"cafe":
			if deep:
				_bistro_table(k, Vector3(-0.5, 0, 0.62))
				_bistro_table(k, Vector3(0.55, 0, 0.62))
			else:
				_ardoise(k, labels, Vector3(flip * 0.75, 0, 0.45), ["Café 1 €", "Calva 2 €", "Tiercé ici"])
		"vetements":
			_mannequin(k, Vector3(flip * 0.65, 0, 0.35), seed)
			_rack(k, Vector3(-flip * 0.35, 0, 0.35), seed)
		"librairie":
			k.add_box(Vector3(0.8, 0.9, 0.35), Vector3(flip * 0.45, 0.45, 0.3), Color(0.45, 0.3, 0.18))                # bac à livres
			for i in 10:
				var c: Color = PropKit.PRODUCT_COLORS[(i + seed) % PropKit.PRODUCT_COLORS.size()]
				k.add_box(Vector3(0.05, 0.22, 0.16), Vector3(flip * 0.45 - 0.33 + float(i) * 0.072, 1.0, 0.3), c.darkened(0.15), Vector3(0, 0, 0.08 * float((i % 3) - 1)))
			_ardoise(k, labels, Vector3(-flip * 0.7, 0, 0.45), ["Le dernier", "roman du", "facteur"])
		"brocante":
			k.append(PropKit.chair(), Transform3D(Basis(Vector3.UP, 0.4 * flip), Vector3(flip * 0.6, 0, 0.45)))
			k.add_box(Vector3(0.55, 0.7, 0.35), Vector3(-flip * 0.5, 0.35, 0.28), Color(0.42, 0.28, 0.17))             # commode
			for y in [0.2, 0.45]:
				k.add_box(Vector3(0.5, 0.18, 0.02), Vector3(-flip * 0.5, y, 0.46), Color(0.5, 0.34, 0.2))
				k.add_sphere(0.02, Vector3(-flip * 0.5, y, 0.48), GOLD, Vector3.ONE, 4)
			var ph := PropKit.new()
			emblem(ph, "brocante")
			k.append(ph, Transform3D(Basis.IDENTITY, Vector3(-flip * 0.5, 0.88, 0.28)))
		"quincaillerie":
			for i in 3:                                                                # balais contre le mur
				var x := flip * (0.5 + float(i) * 0.16)
				k.add_cyl(0.018, 0.018, 1.25, Vector3(x, 0.72, 0.18), Color(0.65, 0.48, 0.28), Vector3(-0.12, 0, 0), 6)
				k.add_box(Vector3(0.14, 0.2, 0.06), Vector3(x, 0.1, 0.25), Color(0.75, 0.62, 0.3))
			for i in 2:                                                                # arrosoirs en zinc
				var x2 := -flip * (0.45 + float(i) * 0.35)
				k.add_cyl(0.12, 0.13, 0.26, Vector3(x2, 0.13, 0.35), PropKit.ZINC, Vector3.ZERO, 10)
				k.add_cyl(0.015, 0.02, 0.3, Vector3(x2 + 0.14, 0.24, 0.35), PropKit.ZINC, Vector3(0, 0, -0.8), 6)
				k.add_torus(0.07, 0.09, Vector3(x2, 0.3, 0.35), PropKit.ZINC, Vector3(PI / 2.0, 0, PI / 2.0), 8)
		"coiffure":
			_ardoise(k, labels, Vector3(flip * 0.75, 0, 0.45), ["Sans rendez-vous", "Brushing", "et papotage"])
		"cordonnerie":
			_ardoise(k, labels, Vector3(flip * 0.75, 0, 0.45), ["Clés minute", "Talons", "Ressemelage"])
			var boot := PropKit.new()
			emblem(boot, "cordonnerie")
			k.append(boot, Transform3D(Basis.from_scale(Vector3(1.4, 1.4, 1.4)), Vector3(-flip * 0.6, 0.22, 0.25)))
		"presse":
			_press_board(k, labels, Vector3(flip * 0.7, 0, 0.42), seed)
		"garage":
			for i in 3:                                                                # pile de pneus et fût d'huile
				k.add_torus(0.15, 0.32, Vector3(flip * 0.55, 0.1 + float(i) * 0.19, 0.42), Color(0.12, 0.12, 0.13), Vector3.ZERO, 14)
			k.add_cyl(0.28, 0.28, 0.85, Vector3(-flip * 0.6, 0.43, 0.4), Color(0.7, 0.18, 0.14), Vector3.ZERO, 12)
			for y in [0.25, 0.6]:
				k.add_cyl(0.29, 0.29, 0.03, Vector3(-flip * 0.6, y, 0.4), Color(0.55, 0.12, 0.1), Vector3.ZERO, 12)
		"comite":
			k.add_box(Vector3(1.2, 0.85, 0.05), Vector3(0, 1.55, 0.03), Color(0.45, 0.32, 0.2))                       # panneau d'affichage
			for i in 4:
				var c2: Color = [Color(0.95, 0.85, 0.3), Color(0.95, 0.95, 0.9), Color(0.6, 0.8, 0.95), Color(0.95, 0.6, 0.5)][i]
				k.add_box(Vector3(0.42, 0.32, 0.01), Vector3(-0.26 + float(i % 2) * 0.52, 1.75 - float(i / 2) * 0.4, 0.06), c2, Vector3(0, 0, 0.05 * float(i % 3 - 1)))
			labels.append(_label("Foire à la bolée", Vector3(-0.26, 1.78, 0.07), 0.0012, Color(0.2, 0.15, 0.1)))
			labels.append(_label("Concours de belote", Vector3(0.26, 1.78, 0.07), 0.0012, Color(0.2, 0.15, 0.1)))
		_:
			pass


## Ardoise sur chevalet, de biais pour être lue en remontant le trottoir ; craie des deux côtés.
static func _ardoise(k: PropKit, labels: Array[Label3D], at: Vector3, lines: Array) -> void:
	var yaw := 0.9 if at.x > 0.0 else -0.9
	var b := Basis(Vector3.UP, yaw)
	for s in [-1.0, 1.0]:
		var face: Basis = b * Basis(Vector3.RIGHT, s * 0.16)
		var center: Vector3 = at + b * Vector3(0, 0.5, s * 0.1)
		k.add_box(Vector3(0.52, 0.86, 0.04), center, Color(0.5, 0.36, 0.22), face.get_euler())
		k.add_box(Vector3(0.44, 0.7, 0.045), center + face * Vector3(0, 0.02, s * 0.004), SLATE, face.get_euler())
		# La craie suit la pente du panneau, juste devant l'ardoise (face avant pour s = +1, face arrière retournée pour s = -1).
		var lb: Basis = face if s > 0.0 else face * Basis(Vector3.UP, PI)
		for i in lines.size():
			var l := _label(str(lines[i]), center + face * Vector3(0, 0.22 - 0.15 * float(i), s * 0.03), 0.0016, CHALK, 0.0, 0.4)
			l.basis = lb
			labels.append(l)


static func _bread_basket(k: PropKit, at: Vector3) -> void:
	k.add_box(Vector3(0.5, 0.55, 0.36), at + Vector3(0, 0.275, 0), Color(0.6, 0.44, 0.24))
	for i in 5:
		k.add_cyl(0.035, 0.035, 0.6, at + Vector3(-0.16 + 0.08 * float(i), 0.75, 0.02 * float(i % 2)), Color(0.86, 0.62, 0.3), Vector3(0.15 * float(i % 3 - 1), 0, 0.12 * float(i % 2) - 0.06), 6)
	k.add_sphere(0.1, at + Vector3(0.12, 0.6, 0.1), Color(0.78, 0.52, 0.25), Vector3(1.2, 0.7, 1.0))


## Étal en gradins : cagettes de fruits et légumes (épicerie) ou seaux de fleurs (fleuriste).
static func _stall(k: PropKit, flowers: bool, seed: int) -> void:
	k.add_box(Vector3(1.7, 0.5, 0.5), Vector3(0, 0.25, 0.38), Color(0.5, 0.36, 0.22))
	k.add_box(Vector3(1.7, 0.4, 0.3), Vector3(0, 0.7, 0.24), Color(0.5, 0.36, 0.22))
	var cols := [PropKit.APPLE_RED, PropKit.APPLE_GREEN, Color(0.95, 0.6, 0.15), Color(0.6, 0.3, 0.55), Color(0.95, 0.85, 0.3)]
	if flowers:
		cols = [Color(0.95, 0.4, 0.5), Color(0.98, 0.95, 0.9), Color(0.95, 0.75, 0.2), Color(0.6, 0.45, 0.85), Color(0.9, 0.25, 0.25)]
	for row in 2:
		for i in 4:
			var x := -0.62 + float(i) * 0.41
			var y := 0.5 if row == 0 else 0.9
			var z := 0.45 if row == 0 else 0.24
			var c: Color = cols[(i + row * 2 + seed) % cols.size()]
			if flowers:
				k.add_cyl(0.13, 0.11, 0.22, Vector3(x, y + 0.11, z), PropKit.ZINC, Vector3.ZERO, 8)
				for j in 5:
					k.add_box(Vector3(0.012, 0.3, 0.012), Vector3(x - 0.06 + 0.03 * float(j), y + 0.3, z), PropKit.GREEN, Vector3(0, 0, 0.12 * float(j - 2)))
					k.add_sphere(0.045, Vector3(x - 0.1 + 0.05 * float(j), y + 0.45 + 0.03 * float(j % 2), z), c, Vector3.ONE, 5)
			else:
				k.add_box(Vector3(0.38, 0.12, 0.26), Vector3(x, y + 0.06, z), Color(0.72, 0.56, 0.34))
				for j in 3:
					k.add_sphere(0.06, Vector3(x - 0.1 + 0.1 * float(j), y + 0.15, z + 0.03 * float(j % 2)), c, Vector3.ONE, 6)
	k.add_box(Vector3(1.74, 0.03, 0.08), Vector3(0, 0.5, 0.64), CREAM)


static func _bistro_table(k: PropKit, at: Vector3) -> void:
	var iron := Color(0.15, 0.16, 0.17)
	k.add_cyl(0.3, 0.3, 0.03, at + Vector3(0, 0.74, 0), Color(0.72, 0.7, 0.66), Vector3.ZERO, 12)
	k.add_cyl(0.025, 0.025, 0.72, at + Vector3(0, 0.37, 0), iron, Vector3.ZERO, 6)
	k.add_cyl(0.2, 0.2, 0.03, at + Vector3(0, 0.015, 0), iron, Vector3.ZERO, 10)
	k.add_cyl(0.04, 0.035, 0.12, at + Vector3(0.08, 0.81, 0.05), Color(0.95, 0.75, 0.35), Vector3.ZERO, 8)
	for s in [-1.0, 1.0]:
		var c := PropKit.chair()
		k.append(c, Transform3D(Basis(Vector3.UP, s * PI / 2.0) * Basis.from_scale(Vector3(0.85, 0.85, 0.85)), at + Vector3(s * 0.48, 0, 0)))


static func _menu_stand(k: PropKit, labels: Array[Label3D], at: Vector3, label: String) -> void:
	k.add_box(Vector3(0.04, 1.1, 0.04), at + Vector3(0, 0.55, 0), Color(0.15, 0.15, 0.16))
	k.add_box(Vector3(0.36, 0.04, 0.3), at + Vector3(0, 0.02, 0), Color(0.15, 0.15, 0.16))
	k.add_box(Vector3(0.38, 0.5, 0.04), at + Vector3(0, 1.25, 0.02), Color(0.4, 0.28, 0.18), Vector3(-0.35, 0, 0))
	k.add_box(Vector3(0.32, 0.42, 0.02), at + Vector3(0, 1.25, 0.045), CREAM, Vector3(-0.35, 0, 0))
	var l := _label("Menu du jour", at + Vector3(0, 1.36, 0.07), 0.0012, Color(0.25, 0.15, 0.1), 0.0, 0.28)
	l.rotation.x = -0.35
	labels.append(l)
	var l2 := _label("Tripes · Teurgoule", at + Vector3(0, 1.22, 0.12), 0.001, Color(0.35, 0.2, 0.12), 0.0, 0.28)
	l2.rotation.x = -0.35
	labels.append(l2)


static func _mannequin(k: PropKit, at: Vector3, seed: int) -> void:
	var c: Color = PropKit.PRODUCT_COLORS[seed % PropKit.PRODUCT_COLORS.size()]
	k.add_cyl(0.14, 0.14, 0.03, at + Vector3(0, 0.015, 0), Color(0.2, 0.2, 0.22), Vector3.ZERO, 10)
	k.add_cyl(0.02, 0.02, 0.9, at + Vector3(0, 0.45, 0), Color(0.2, 0.2, 0.22), Vector3.ZERO, 6)
	k.add_sphere(0.17, at + Vector3(0, 1.15, 0), c, Vector3(1.0, 1.5, 0.7), 10)
	k.add_cyl(0.05, 0.06, 0.08, at + Vector3(0, 1.43, 0), Color(0.85, 0.8, 0.72), Vector3.ZERO, 8)
	k.add_cyl(0.18, 0.26, 0.4, at + Vector3(0, 0.82, 0), c.darkened(0.2), Vector3.ZERO, 10)


static func _rack(k: PropKit, at: Vector3, seed: int) -> void:
	var chrome := Color(0.7, 0.72, 0.74)
	for s in [-1.0, 1.0]:
		k.add_cyl(0.015, 0.015, 1.3, at + Vector3(s * 0.35, 0.65, 0), chrome, Vector3.ZERO, 6)
		k.add_box(Vector3(0.04, 0.03, 0.4), at + Vector3(s * 0.35, 0.02, 0), chrome)
	k.add_cyl(0.012, 0.012, 0.74, at + Vector3(0, 1.28, 0), chrome, Vector3(0, 0, PI / 2.0), 6)
	for i in 5:
		var c: Color = PropKit.PRODUCT_COLORS[(seed + i * 2) % PropKit.PRODUCT_COLORS.size()]
		k.add_box(Vector3(0.1, 0.62, 0.34), at + Vector3(-0.26 + 0.13 * float(i), 0.94, 0), c, Vector3(0, 0, 0.04 * float(i % 2)))


## Porte-affiche du marchand de journaux, avec la manchette du jour (tendre, jamais méchante).
const HEADLINES := ["RECORD : 3 BOLÉES EN 4 SECONDES", "LA VACHE DE GASTON ÉLUE MISS PRÉ", "LE MAIRE A PERDU SES LUNETTES",
	"LA FOIRE AUX OIES RETARDÉE PAR LES OIES", "BELOTE : LE COMITÉ CRIE AU SCANDALE"]


static func _press_board(k: PropKit, labels: Array[Label3D], at: Vector3, seed: int) -> void:
	var yaw := 0.9 if at.x > 0.0 else -0.9
	var b := Basis(Vector3.UP, yaw)
	k.add_box(Vector3(0.6, 0.9, 0.05), at + b * Vector3(0, 0.6, 0), Color(0.2, 0.2, 0.22), b.get_euler())
	k.add_box(Vector3(0.5, 0.7, 0.02), at + b * Vector3(0, 0.62, 0.03), Color(0.97, 0.96, 0.92), b.get_euler())
	k.add_box(Vector3(0.5, 0.7, 0.02), at + b * Vector3(0, 0.62, -0.03), Color(0.97, 0.96, 0.92), b.get_euler())
	for s in [-1.0, 1.0]:
		k.add_box(Vector3(0.04, 0.2, 0.04), at + b * Vector3(s * 0.25, 0.1, 0), Color(0.2, 0.2, 0.22), b.get_euler())
	var words := _two_lines(str(HEADLINES[seed % HEADLINES.size()]))
	for side in [1.0, -1.0]:
		labels.append(_label("L'ÉCHO DU BOCAGE", at + b * Vector3(0, 0.88, side * 0.045), 0.0013, Color(0.6, 0.12, 0.1), yaw + (0.0 if side > 0.0 else PI), 0.44))
		for i in words.size():
			labels.append(_label(str(words[i]), at + b * Vector3(0, 0.68 - 0.12 * float(i), side * 0.045), 0.0016, Color(0.1, 0.1, 0.12), yaw + (0.0 if side > 0.0 else PI), 0.44))
