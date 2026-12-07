class_name ExpressionCues
extends RefCounted
## Quelle expression de visage pour une réplique de cinématique ? Le contrat des cinématiques reste inchangé : on décide ici,
## d'après le texte (mots-clés) et quelques exceptions par plan (`OVERRIDES` : « id_du_plan#numéro » → expression, "-" = visage neutre).
## Expressions connues de CharacterModel : joie, panique, haine, surprise, degout, grincheux, dragueur.

const OVERRIDES := {
	"m16_intro#2": "haine",          # « Kévin. Évidemment, Kévin. » : Dylan serre les dents
}

const RULES := [
	["panique", ["au secours", "fuyez", "courez", "sauve qui peut", "vite !", "aaah", "à l'aide", "ils arrivent", "ça explose", "elle charge"]],
	["degout", ["beurk", "pue ", "puanteur", "odeur", "vomi", "nausée", "écœur", "infect", "dégueu", "pourri"]],
	["haine", ["vengeance", "évidemment, kévin", "voleur", "je vais te", "rendez-moi", "dehors !", "maudit", "sale ", "cochon", "je vous hais", "fumier"]],
	["joie", ["bravo", "victoire", "youpi", "génial", "félicitations", "on a gagné", "on a réussi", "formidable", "hourra", "mission accomplie", "tamponné", "label"]],
	["dragueur", ["ma belle", "mesdames", "mesdemoiselles", "charmante", "ma jolie", "séduis", "beau gosse", "ravissante", "ces dames"]],
	["surprise", ["quoi ?", "comment ?", "hein ?", "?!", "pas possible", "incroyable", "mais...", "mais…", "ah bon", "vous plaisantez"]],
	["grincheux", ["de mon temps", "scandale", "quelle honte", "n'importe quoi", "toujours les mêmes", "ras-le-bol", "ça suffit", "pff", "tss"]],
]


static func for_line(who: String, text: String, shot_key := "") -> String:
	if OVERRIDES.has(shot_key):
		var o: String = OVERRIDES[shot_key]
		return "" if o == "-" else o
	if who in ["", "Vous", "Jingle", "Le speaker du stade"]:
		return ""
	var t := text.to_lower()
	for r in RULES:
		if r[0] == "dragueur" and who not in ["Gégé", "Tonton Gégé"]:
			continue
		for kw in r[1]:
			if t.contains(kw):
				return r[0]
	return ""
