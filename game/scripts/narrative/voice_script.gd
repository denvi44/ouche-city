class_name VoiceScript
extends RefCounted
## Voix marmonnée des personnages : une réplique devient une suite de syllabes (« blips ») réparties sur toute sa durée, avec
## des pauses aux virgules et aux points, une mélodie qui monte sur les questions et une hauteur propre à chaque voix.
## Fonctions pures (testées) : la lecture est faite par VoicePlayer.

const BASE_PITCH := {
	"Gégé": 0.78, "Tonton Gégé": 0.78, "Ginette": 1.15, "Kévin": 1.3, "Kévin Radio": 1.05, "Mémé Odette": 1.28, "Inspectrice Hautefeuille": 1.1,
	"Dylan": 1.0, "Josette": 1.22, "Breton": 0.9, "Parisien": 0.95, "Parisienne": 1.2, "Mme Hubert": 1.18, "Gendarme": 0.85,
}
const VOWELS := "aeiouyàâäéèêëîïôöùûüœ"
const MAX_BLIPS := 70
const FILL := 0.92                 # part de la durée de la réplique réellement parlée


static func base_pitch(speaker: String) -> float:
	if BASE_PITCH.has(speaker):
		return float(BASE_PITCH[speaker])
	return 0.82 + float(absi(speaker.hash()) % 40) / 100.0       # voix inconnue : hauteur stable tirée du nom


## Plan de parole : [{t: date (s), pitch: hauteur, db: volume relatif}], trié par date, tout dans [0, seconds].
static func plan(text: String, seconds: float, speaker: String) -> Array:
	var units: Array = []             # {pitch_k, db, weight} : weight = place prise dans le temps (syllabe = 1, pause = vide)
	var lower := text.to_lower()
	var in_vowel := false
	var last_syllable := -1
	for i in lower.length():
		var c := lower[i]
		if VOWELS.contains(c):
			if not in_vowel:
				units.append({"k": 1.0, "db": 0.0, "w": 1.0})
				last_syllable = units.size() - 1
			in_vowel = true
		else:
			in_vowel = false
			if c in [",", ";", ":"]:
				units.append({"k": 0.0, "db": 0.0, "w": 1.6})
			elif c in [".", "!", "?", "…"]:
				if last_syllable >= 0 and c == "!":
					units[last_syllable].db = 2.5
				if last_syllable >= 0 and c == "?":
					for j in range(maxi(last_syllable - 2, 0), last_syllable + 1):      # la question monte sur ses trois dernières syllabes
						if float(units[j].k) > 0.0:
							units[j].k = 1.0 + 0.1 * float(j - (last_syllable - 3))
				units.append({"k": 0.0, "db": 0.0, "w": 2.6})
	var voiced := units.filter(func(u): return float(u.k) > 0.0).size()
	if voiced == 0 and text.strip_edges() != "":
		for _i in maxi(text.length() / 4, 1):
			units.append({"k": 1.0, "db": 0.0, "w": 1.0})
	var total_w := 0.0
	for u in units:
		total_w += float(u.w)
	var out: Array = []
	if total_w <= 0.0 or seconds <= 0.0:
		return out
	var base := base_pitch(speaker)
	var seed := float(absi(speaker.hash()) % 100) * 0.1
	var t := 0.0
	var step := seconds * FILL / total_w
	var skip := 1 + int(float(voiced) / float(MAX_BLIPS))            # très longue réplique : une syllabe sur skip
	var n := 0
	for u in units:
		if float(u.k) > 0.0:
			if n % skip == 0:
				var wobble := 1.0 + 0.11 * sin(float(n) * 1.7 + seed) + 0.05 * sin(float(n) * 4.3 + seed * 2.0)
				out.append({"t": t, "pitch": base * float(u.k) * wobble, "db": float(u.db) + 1.5 * sin(float(n) * 2.3)})
			n += 1
		t += float(u.w) * step
	return out
