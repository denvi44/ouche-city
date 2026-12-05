class_name MissionRegistry
extends RefCounted
## Registre des missions « bonus » (à partir de la mission 10) : une entrée suffit à les brancher au monde, au menu et à la progression, sans toucher au code des missions 1 à 9.
## Pour ajouter une mission : une entrée ici, un fichier `missions/mNN_<slug>.json` (contrat), un script `scripts/world/missions/mission_mNN.gd` (hérite de MissionScripted),
## des dialogues `narrative/dialogues/`, des cinématiques `narrative/cinematics/` et un logo `assets/ui/missions/mNN_titre.png`.

## clé -> {id, script, on_foot (se joue à pied), title, requires (id de la mission qui l'ouvre, dans la même saison ; vide pour la première
## mission d'une saison : m10, m20)}
const EXTRA := {
	"m17": {"id": "m17_picogny_fc", "script": "res://scripts/world/missions/mission_m17.gd", "on_foot": true, "title": "Le Picogny FC", "requires": "m16_dylan_veut_ses_pieces"},
	"m10": {"id": "m10_foire_aux_fromages", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "La foire aux fromages", "requires": ""},
	"m11": {"id": "m11_course_de_tracteurs", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "Course de tracteurs", "requires": "m10_foire_aux_fromages"},
	"m12": {"id": "m12_inspectrice_debarque", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "L'Inspectrice débarque", "requires": "m11_course_de_tracteurs"},
	"m13": {"id": "m13_nuit_des_lanternes", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "La nuit des lanternes", "requires": "m12_inspectrice_debarque"},
	"m14": {"id": "m14_tir_de_slip", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "Le tir de slip", "requires": "m13_nuit_des_lanternes"},
	"m15": {"id": "m15_splinter_tuning", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "Splinter Tuning", "requires": "m14_tir_de_slip"},
	"m16": {"id": "m16_dylan_veut_ses_pieces", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "Dylan veut ses pièces", "requires": "m15_splinter_tuning"},
	"m18": {"id": "m18_miss_patelin_2027", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "Miss Patelin 2027", "requires": "m17_picogny_fc"},
	"m19": {"id": "m19_top_a_la_vachette", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "Top à la vachette", "requires": "m18_miss_patelin_2027"},
	"m20": {"id": "m20_cest_pas_mon_soutif", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "C'est pas mon soutif !", "requires": ""},
	"m21": {"id": "m21_kenavo_again", "script": "res://scripts/world/missions/mission_m21.gd", "on_foot": true, "title": "Kenavo again !", "requires": "m20_cest_pas_mon_soutif"},
	"m22": {"id": "m22_pasteque_en_pique", "script": "res://scripts/world/missions/mission_m22.gd", "on_foot": true, "title": "Pastèque en piqué", "requires": "m21_kenavo_again"},
	"m23": {"id": "m23_sangliers_contre_attaquent", "script": "res://scripts/world/missions/mission_m23.gd", "on_foot": true, "avatar": "sanglier", "title": "Les sangliers contre-attaquent", "requires": "m22_pasteque_en_pique"},
	"m24": {"id": "m24_ta_mere_la_caissiere", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "Ta mère la caissière", "requires": "m23_sangliers_contre_attaquent"},
	"m25": {"id": "m25_savonnette_les_bains", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "Savonnette les Bains", "requires": "m24_ta_mere_la_caissiere"},
	"m26": {"id": "m26_frouch_beach", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "Frouch Beach", "requires": "m25_savonnette_les_bains"},
	"m27": {"id": "m27_dj_musette", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "DJ Musette", "requires": "m26_frouch_beach"},
	"m28": {"id": "m28_kikinoa_clash", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "Kikinoa Clash", "requires": "m27_dj_musette"},
	"m29": {"id": "m29_cave_de_la_carriere", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "La cave de la carrière", "requires": "m28_kikinoa_clash"},
	"m30": {"id": "m30_assaut_poul_allie", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "avatar": "oie", "title": "Assaut Poul(allié)", "requires": "m29_cave_de_la_carriere"},
}


static func has(key: String) -> bool:
	return EXTRA.has(key)


static func keys() -> Array:
	var out: Array = EXTRA.keys()
	out.sort()
	return out


static func mission_id(key: String) -> String:
	return str(EXTRA[key].id) if EXTRA.has(key) else ""


static func on_foot(key: String) -> bool:
	return EXTRA.has(key) and bool(EXTRA[key].on_foot)


## Apparence des joueurs : « oie » (mission 30, comme la 8) ou « humain ».
static func avatar(key: String) -> String:
	return str(EXTRA[key].get("avatar", "humain")) if EXTRA.has(key) else "humain"


static func title(key: String) -> String:
	return str(EXTRA[key].title) if EXTRA.has(key) else ""


static func requires(key: String) -> String:
	return str(EXTRA[key].requires) if EXTRA.has(key) else ""


## Instance de la mission (null si la clé est inconnue).
static func create(key: String) -> Node:
	if not EXTRA.has(key):
		return null
	var scr = load(str(EXTRA[key].script))
	if scr == null:
		return null
	var inst = scr.new()
	if inst.has_method("configure"):
		inst.configure(key, str(EXTRA[key].id))
	return inst
