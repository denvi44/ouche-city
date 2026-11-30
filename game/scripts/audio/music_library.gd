class_name MusicLibrary
extends RefCounted
## Musiques livrées avec le jeu : `res://assets/musique_perso/<catégorie>/` (mp3, ogg, wav). Plus de dossier du joueur ni de radio de véhicule (retirés à la demande du propriétaire).
## Catégories : titre (écran titre), m01 … m08 (musique d'ambiance de la mission),
## m03_rythme (musique de TOUTES les manches de rythme de la battle de sono, calée sur 128 BPM ; la première par ordre de nom est jouée : 00_fiesta_de_la_sono, ElevenLabs, recalée à 128 BPM sur la phase de l'ancienne) ;
## m03_musette_remix / m03_techno_foraine / m03_tube_ete_2003 (une musique par playlist, si m03_rythme est vide).

const EXTENSIONS := ["mp3", "ogg", "wav"]
const BUNDLED_DIR := "res://assets/musique_perso"
const CATEGORIES := ["titre", "m01", "m02", "m03", "m04", "m05", "m06", "m07", "m08",
	"m03_rythme", "m03_musette_remix", "m03_techno_foraine", "m03_tube_ete_2003"]

## Musiques d'ambiance des missions qui n'ont pas de dossier à elles : l'humeur de la mission -> dossiers essayés dans l'ordre (le premier qui contient des morceaux gagne).
## `bonus_course` (tension, western nerveux), `bonus_ferme` (ferme, bal), `bonus_fete` (kermesse), `bonus_calme` (soir doux), `bonus_comique`, `bonus_western` : les trois derniers viennent
## du pack privé (`packs_privees/Musique/`, absents des builds publics : retombée sur l'humeur suivante, sinon silence). Pas de musique sur les missions de rythme (m24, m25, m27 : elles ont leur battement).
const MOODS := {
	"m04": ["bonus_fete"], "m06": ["bonus_calme", "bonus_ferme"], "m07": ["bonus_ferme"], "m10": ["bonus_fete"], "m11": ["bonus_course"], "m12": ["bonus_ferme"],
	"m13": ["bonus_calme", "bonus_ferme"], "m14": ["bonus_comique", "bonus_fete"], "m15": ["m02"], "m16": ["bonus_western", "bonus_course"], "m17": ["bonus_ferme"],
	"m18": ["bonus_comique", "bonus_fete"], "m19": ["bonus_course"], "m20": ["bonus_comique", "bonus_ferme"], "m21": ["m09"], "m22": ["bonus_comique", "bonus_fete"],
	"m23": ["bonus_western", "bonus_course"], "m26": ["bonus_calme", "bonus_fete"], "m28": ["m09"], "m29": ["bonus_calme", "bonus_ferme"], "m30": ["bonus_course"],
}

## Dossiers racines (modifiable par les tests) : les musiques livrées, puis celles du pack privé s'il est présent.
static var roots: Array = [BUNDLED_DIR, "res://assets/packs_privees/Musique"]


## Chemins des fichiers audio d'une catégorie, triés par nom.
static func tracks(category: String) -> Array:
	if MOODS.has(category):
		for mood in MOODS[category]:
			var t := _tracks_in(mood)
			if not t.is_empty():
				return t
		return []
	return _tracks_in(category)


static func _tracks_in(category: String) -> Array:
	var out: Array = []
	for root in roots:
		var dir := DirAccess.open("%s/%s" % [root, category])
		if dir == null:
			continue
		var names := []
		for f in dir.get_files():
			var name := f.trim_suffix(".import")        # les fichiers livrés dans res:// sont listés avec leur .import
			if name.get_extension().to_lower() in EXTENSIONS and not names.has(name):
				names.append(name)
		names.sort()
		for n in names:
			out.append("%s/%s/%s" % [root, category, n])
	return out


## Titre lisible d'un fichier : « 01_ma_chanson.mp3 » -> « ma chanson ».
static func title_of(path: String) -> String:
	var base := path.get_file().get_basename()
	var i := 0
	while i < base.length() and (base[i] >= "0" and base[i] <= "9"):
		i += 1
	if i > 0 and i < base.length() and base[i] in ["_", "-", " ", "."]:
		base = base.substr(i + 1)
	return base.replace("_", " ").strip_edges()


## Piste qui suit `current` dans la liste (retour au début en fin de liste) ; "" si la liste est vide.
static func next_after(list: Array, current: String) -> String:
	if list.is_empty():
		return ""
	var i := list.find(current)
	return str(list[(i + 1) % list.size()])


## Charge un fichier audio ; null si illisible (fichier abîmé, format inconnu) : le jeu garde alors sa musique d'origine.
static func load_stream(path: String, loop := false) -> AudioStream:
	var ext := path.get_extension().to_lower()
	if path.begins_with("res://"):
		var res = ResourceLoader.load(path.trim_suffix(".import"))
		if res is AudioStream:
			_set_loop(res, loop)
			return res
		return null
	if not FileAccess.file_exists(path):
		return null
	var stream: AudioStream = null
	match ext:
		"mp3":
			stream = AudioStreamMP3.load_from_file(path)
		"ogg":
			stream = AudioStreamOggVorbis.load_from_file(path)
		"wav":
			var bytes := FileAccess.get_file_as_bytes(path)
			if bytes.size() > 44:
				stream = _wav_from_bytes(bytes)
	if stream != null:
		_set_loop(stream, loop)
	return stream


static func _set_loop(stream: AudioStream, loop: bool) -> void:
	if "loop" in stream:
		stream.loop = loop


## WAV 16 bits PCM simple (en-tête de 44 octets) ; tout autre WAV est ignoré.
static func _wav_from_bytes(bytes: PackedByteArray) -> AudioStreamWAV:
	if bytes.slice(0, 4).get_string_from_ascii() != "RIFF" or bytes.slice(8, 12).get_string_from_ascii() != "WAVE":
		return null
	var channels := bytes.decode_u16(22)
	var rate := bytes.decode_u32(24)
	var bits := bytes.decode_u16(34)
	if bits != 16 or channels < 1 or channels > 2:
		return null
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = channels == 2
	w.data = bytes.slice(44)
	return w
