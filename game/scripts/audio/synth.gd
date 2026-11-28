class_name Synth
extends RefCounted
## Synthèse sonore de Frouch City (agent 08) : tous les sons sont générés par le code.
## Pourquoi : aucun fichier binaire à versionner (LFS), aucune question de licence, et chaque
## son est reproductible à partir de ses paramètres, écrits ici. Remplaçable plus tard par des
## enregistrements (`Sfx` cherche d'abord `res://assets/audio/<nom>.ogg|wav`).
##
## Toutes les fonctions `static` renvoient des échantillons flottants mono dans [-1, 1] à `RATE` Hz
## (pures, donc testables). `to_stream` les convertit en AudioStreamWAV 16 bits.

const RATE := 22050
const TABLE_SIZE := 1024

static var _tables := {}
static var _rng := RandomNumberGenerator.new()


# --- Outils ---------------------------------------------------------------------------------------

static func _buf(seconds: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(maxi(int(seconds * RATE), 1))
	return a


## Table d'onde d'un cycle : somme d'harmoniques (amplitudes données), normalisée.
static func table(name: String, harmonics: Array) -> PackedFloat32Array:
	if _tables.has(name):
		return _tables[name]
	var t := PackedFloat32Array()
	t.resize(TABLE_SIZE)
	var peak := 0.0001
	for i in TABLE_SIZE:
		var ph := TAU * float(i) / TABLE_SIZE
		var v := 0.0
		for k in harmonics.size():
			v += float(harmonics[k]) * sin(ph * (k + 1))
		t[i] = v
		peak = maxf(peak, absf(v))
	for i in TABLE_SIZE:
		t[i] /= peak
	_tables[name] = t
	return t


static func _sine() -> PackedFloat32Array:
	return table("sine", [1.0])


## Anche d'accordéon : riche en harmoniques impaires et paires, timbre nasillard.
static func _reed() -> PackedFloat32Array:
	return table("reed", [1.0, 0.55, 0.7, 0.3, 0.45, 0.2, 0.25, 0.12, 0.1])


static func _square() -> PackedFloat32Array:
	return table("square", [1.0, 0.0, 0.33, 0.0, 0.2, 0.0, 0.14])


static func _saw() -> PackedFloat32Array:
	return table("saw", [1.0, 0.5, 0.33, 0.25, 0.2, 0.166, 0.14, 0.125])


static func _lookup(t: PackedFloat32Array, phase: float) -> float:
	var x: float = (phase - floorf(phase)) * float(TABLE_SIZE)
	var i: int = int(x)
	var f: float = x - float(i)
	return lerpf(t[i], t[(i + 1) % TABLE_SIZE], f)


## Enveloppe attaque / maintien / relâchement (en secondes) évaluée au temps `t` d'une durée `dur`.
static func _env(t: float, dur: float, attack := 0.01, release := 0.05) -> float:
	var a := clampf(t / maxf(attack, 0.0001), 0.0, 1.0)
	var r := clampf((dur - t) / maxf(release, 0.0001), 0.0, 1.0)
	return a * r


static func _noise() -> float:
	return _rng.randf() * 2.0 - 1.0


## Normalise au pic donné (pour que tous les sons aient des niveaux comparables).
static func normalized(a: PackedFloat32Array, peak := 0.9) -> PackedFloat32Array:
	var m := 0.0001
	for v in a:
		m = maxf(m, absf(v))
	var g := peak / m
	var out := a.duplicate()
	for i in out.size():
		out[i] = a[i] * g
	return out


static func to_stream(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


# --- Effets sonores ---------------------------------------------------------------------------------

## Klaxon de voiture : un seul coup long et tenu, deux notes en tierce (sol4 + si4), attaque et coupure franches (pas de « pouet » qui évoque une oie).
static func klaxon() -> PackedFloat32Array:
	var out := _buf(0.7)
	var t := _square()
	for i in out.size():
		var s := float(i) / RATE
		var v := _lookup(t, 392.0 * s) * 0.5 + _lookup(t, 494.0 * s) * 0.5
		out[i] = v * _env(s, 0.66, 0.004, 0.02)
	return normalized(out, 0.8)


## Moteur de camionnette : boucle de 0,5 s à 50 Hz (cycles entiers : raccord sans clic),
## modulée par les « cylindres » à 20 Hz. La hauteur se règle avec `pitch_scale`.
static func engine_loop() -> PackedFloat32Array:
	var out := _buf(0.5)
	var t := _saw()
	for i in out.size():
		var s := float(i) / RATE
		var base := _lookup(t, 50.0 * s) * 0.6 + _lookup(_sine(), 100.0 * s) * 0.4
		var am := 0.65 + 0.35 * sin(TAU * 20.0 * s)
		out[i] = base * am
	return normalized(out, 0.7)


## Tracteur : « teuf-teuf » grave et lent, 1 s en boucle (6 coups).
static func tractor_loop() -> PackedFloat32Array:
	var out := _buf(1.0)
	for i in out.size():
		var s := float(i) / RATE
		var beat := fmod(s * 6.0, 1.0)
		var decay := exp(-beat * 7.0)
		var v := _lookup(_sine(), 62.0 * s) * 0.7 + _lookup(_saw(), 124.0 * s) * 0.3
		out[i] = v * decay
	return normalized(out, 0.75)


## Choc dans un nid-de-poule : coup sourd qui retombe de 90 à 45 Hz + un peu de gravier.
static func thud() -> PackedFloat32Array:
	var out := _buf(0.35)
	var ph := 0.0
	for i in out.size():
		var s := float(i) / RATE
		var f := lerpf(90.0, 45.0, clampf(s / 0.25, 0.0, 1.0))
		ph += f / RATE
		out[i] = (sin(TAU * ph) * exp(-s * 9.0) + _noise() * 0.25 * exp(-s * 40.0))
	return normalized(out, 0.9)


## Bouteille qui casse : claquement de bruit, puis des éclats cristallins aigus qui s'éteignent.
static func glass() -> PackedFloat32Array:
	_rng.seed = 7
	var out := _buf(0.7)
	var freqs := [2300.0, 3100.0, 3900.0, 4700.0, 5600.0]
	var starts := [0.0, 0.04, 0.09, 0.15, 0.22]
	for i in out.size():
		var s := float(i) / RATE
		var v := _noise() * 0.5 * exp(-s * 55.0)
		for k in freqs.size():
			var ls: float = s - float(starts[k])
			if ls > 0.0:
				v += sin(TAU * float(freqs[k]) * ls) * 0.3 * exp(-ls * 14.0)
		out[i] = v
	return normalized(out, 0.85)


## Caisse de bois : deux coups secs, résonance de planche vers 190 Hz.
static func crate() -> PackedFloat32Array:
	_rng.seed = 11
	var out := _buf(0.3)
	for i in out.size():
		var s := float(i) / RATE
		var v := 0.0
		for hit in [0.0, 0.11]:
			var ls: float = s - float(hit)
			if ls > 0.0:
				v += (sin(TAU * 190.0 * ls) * 0.8 + sin(TAU * 410.0 * ls) * 0.3) * exp(-ls * 28.0)
				v += _noise() * 0.2 * exp(-ls * 90.0)
		out[i] = v
	return normalized(out, 0.85)


## Meuglement : voix grave qui monte puis retombe, vibrato lent, timbre d'anche filtré.
static func moo() -> PackedFloat32Array:
	var out := _buf(1.3)
	var ph := 0.0
	var ph2 := 0.0
	for i in out.size():
		var s := float(i) / RATE
		var shape := sin(PI * clampf(s / 1.3, 0.0, 1.0))
		var f := 96.0 + 26.0 * sin(PI * clampf(s / 0.7, 0.0, 1.0)) - 14.0 * clampf((s - 0.7) / 0.6, 0.0, 1.0)
		f *= 1.0 + 0.015 * sin(TAU * 5.5 * s)
		ph += f / RATE
		ph2 += f * 2.01 / RATE
		var v := _lookup(_reed(), ph) * 0.8 + _lookup(_sine(), ph2) * 0.3
		out[i] = v * pow(shape, 0.7) * _env(s, 1.3, 0.05, 0.25)
	return normalized(out, 0.85)


## Petit carillon d'arpège (ramasser, charger, valider).
static func chime() -> PackedFloat32Array:
	var out := _buf(0.5)
	var notes := [523.25, 659.25, 783.99]
	for i in out.size():
		var s := float(i) / RATE
		var v := 0.0
		for k in notes.size():
			var ls := s - k * 0.09
			if ls > 0.0:
				v += sin(TAU * float(notes[k]) * ls) * exp(-ls * 6.0) * 0.6
				v += sin(TAU * float(notes[k]) * 2.0 * ls) * exp(-ls * 9.0) * 0.15
		out[i] = v
	return normalized(out, 0.7)


## Échec : deux notes qui descendent.
static func fail() -> PackedFloat32Array:
	var out := _buf(0.7)
	for i in out.size():
		var s := float(i) / RATE
		var f := 330.0 if s < 0.3 else 247.0
		var ls := s if s < 0.3 else s - 0.3
		out[i] = _lookup(_square(), f * s) * 0.5 * _env(ls, 0.38 if s >= 0.3 else 0.3, 0.01, 0.12)
	return normalized(out, 0.6)


## Fanfare de médaille : do-mi-sol-do, timbre de cuivre (dents de scie).
static func fanfare() -> PackedFloat32Array:
	var out := _buf(1.4)
	var notes := [261.63, 329.63, 392.0, 523.25]
	var starts := [0.0, 0.18, 0.36, 0.55]
	for i in out.size():
		var s := float(i) / RATE
		var v := 0.0
		for k in notes.size():
			var ls: float = s - float(starts[k])
			var dur := 0.25 if k < 3 else 0.8
			if ls > 0.0 and ls < dur:
				v += _lookup(_saw(), float(notes[k]) * ls) * _env(ls, dur, 0.015, 0.1) * 0.6
		out[i] = v
	return normalized(out, 0.75)


## Jingle de mission réussie (3,4 s) : arpège do-mi-sol-do en cuivres, puis accord plein tenu et petite cadence finale.
static func jingle_win() -> PackedFloat32Array:
	var out := _buf(3.4)
	var seq := [[0.0, 261.63, 0.22], [0.2, 329.63, 0.22], [0.4, 392.0, 0.22], [0.6, 523.25, 0.4], [1.05, 392.0, 0.2], [1.25, 523.25, 0.2], [1.45, 659.25, 0.55]]
	var chord := [261.63, 329.63, 392.0, 523.25, 659.25]
	for i in out.size():
		var s := float(i) / RATE
		var v := 0.0
		for n in seq:
			var ls: float = s - float(n[0])
			if ls > 0.0 and ls < float(n[2]) + 0.1:
				v += _lookup(_saw(), float(n[1]) * ls) * _env(ls, float(n[2]) + 0.1, 0.012, 0.08) * 0.5
		var cs: float = s - 2.05
		if cs > 0.0 and cs < 1.3:
			for f in chord:
				v += _lookup(_saw(), float(f) * cs) * _env(cs, 1.3, 0.02, 0.5) * 0.22
				v += _lookup(_sine(), float(f) * 0.5 * cs) * _env(cs, 1.3, 0.02, 0.5) * 0.08
		out[i] = v
	return normalized(out, 0.75)


## Petit jingle de réussite d'étape (1,3 s) : trois notes de cuivre qui montent, la dernière tenue (barrage franchi, dernier checkpoint, livraison).
static func step_ok() -> PackedFloat32Array:
	var out := _buf(1.3)
	var seq := [[0.0, 392.0, 0.16], [0.13, 523.25, 0.16], [0.26, 659.25, 0.16], [0.42, 783.99, 0.8]]
	for i in out.size():
		var s := float(i) / RATE
		var v := 0.0
		for n in seq:
			var ls: float = s - float(n[0])
			if ls > 0.0 and ls < float(n[2]) + 0.1:
				v += _lookup(_saw(), float(n[1]) * ls) * _env(ls, float(n[2]) + 0.1, 0.01, 0.12) * 0.45
				v += _lookup(_sine(), float(n[1]) * 2.0 * ls) * _env(ls, float(n[2]) + 0.1, 0.01, 0.2) * 0.12
		out[i] = v
	return normalized(out, 0.72)


## Jingle de mission ratée (2,6 s) : quatre notes qui descendent en glissando de trombone « wah wah », la dernière traînante.
static func jingle_fail() -> PackedFloat32Array:
	var out := _buf(2.6)
	var seq := [[0.0, 311.13, 0.45], [0.5, 293.66, 0.45], [1.0, 277.18, 0.45], [1.5, 233.08, 1.0]]
	for i in out.size():
		var s := float(i) / RATE
		var v := 0.0
		for n in seq:
			var ls: float = s - float(n[0])
			var dur: float = float(n[2])
			if ls > 0.0 and ls < dur:
				var slide := 1.0 - 0.06 * ls / dur * (3.0 if float(n[0]) > 1.4 else 1.0)
				var vib := 1.0 + 0.012 * sin(ls * 38.0) * (1.0 if float(n[0]) > 1.4 else 0.0)
				v += _lookup(_square(), float(n[1]) * slide * vib * ls) * _env(ls, dur, 0.03, 0.15) * 0.45
		out[i] = v
	return normalized(out, 0.7)


## Pas sur le bitume : un souffle très court.
static func step() -> PackedFloat32Array:
	_rng.seed = 3
	var out := _buf(0.09)
	var lp := 0.0
	for i in out.size():
		var s := float(i) / RATE
		lp = lerpf(lp, _noise(), 0.25)
		out[i] = lp * exp(-s * 45.0) + sin(TAU * 120.0 * s) * 0.3 * exp(-s * 60.0)
	return normalized(out, 0.5)


## « Bip » de radio : un son de 1 kHz et un peu de grésillement (Kévin Radio prend la parole).
static func radio_blip() -> PackedFloat32Array:
	_rng.seed = 5
	var out := _buf(0.22)
	for i in out.size():
		var s := float(i) / RATE
		var v := sin(TAU * 1000.0 * s) * 0.5 * _env(s, 0.1, 0.004, 0.02) if s < 0.1 else 0.0
		v += _noise() * 0.12 * _env(s, 0.22, 0.01, 0.08)
		out[i] = v
	return normalized(out, 0.55)


## Cloche d'église : partiels inharmoniques qui s'éteignent lentement (440 Hz).
static func bell() -> PackedFloat32Array:
	var out := _buf(2.6)
	var partials := [[0.5, 1.0, 1.1], [1.0, 0.9, 1.4], [1.19, 0.6, 1.8], [1.56, 0.4, 2.4], [2.0, 0.5, 3.0], [2.51, 0.25, 4.0]]
	for i in out.size():
		var s := float(i) / RATE
		var v := 0.0
		for p in partials:
			v += sin(TAU * 440.0 * float(p[0]) * s) * float(p[1]) * exp(-s * float(p[2]))
		out[i] = v * _env(s, 2.6, 0.003, 0.3)
	return normalized(out, 0.6)


## Vent : bruit passe-bas qui respire, boucle de 4 s (le bout est mélangé au début pour raccorder).
static func wind_loop() -> PackedFloat32Array:
	_rng.seed = 21
	var n := int(4.0 * RATE)
	var raw := PackedFloat32Array()
	raw.resize(n)
	var lp := 0.0
	for i in n:
		lp = lerpf(lp, _noise(), 0.04)
		raw[i] = lp
	var out := PackedFloat32Array()
	out.resize(n)
	var xf := int(0.5 * RATE)               # fondu enchaîné de 0,5 s pour une boucle sans couture
	for i in n:
		var s := float(i) / RATE
		var swell := 0.7 + 0.3 * sin(TAU * 0.25 * s)
		var v := raw[i]
		if i < xf:
			var k := float(i) / xf
			v = raw[i] * k + raw[n - xf + i] * (1.0 - k)
		out[i] = v * swell
	return normalized(out, 0.35)


## Oiseau : trois pépiements en glissando.
static func bird() -> PackedFloat32Array:
	var out := _buf(0.6)
	for i in out.size():
		var s := float(i) / RATE
		var v := 0.0
		for k in 3:
			var ls := s - k * 0.17
			if ls > 0.0 and ls < 0.1:
				var f := 3200.0 + 900.0 * ls / 0.1 + 250.0 * k
				v += sin(TAU * f * ls) * sin(PI * ls / 0.1) * 0.6
		out[i] = v
	return normalized(out, 0.4)


# --- Notes (utilisées par les playlists de la battle de sono) ---------------------------------------------------

static func _hz(midi: int) -> float:
	return 440.0 * pow(2.0, (midi - 69) / 12.0)


static func _note(out: PackedFloat32Array, midi: int, start: float, dur: float, gain: float, detune := 0.006) -> void:
	var t := _reed()
	var f1 := _hz(midi)
	var f2 := f1 * (1.0 + detune)
	var i0 := int(start * RATE)
	var n := int(dur * RATE)
	var p1 := 0.0
	var p2 := 0.0
	for k in n:
		var idx := i0 + k
		if idx >= out.size():
			break
		p1 += f1 / RATE
		p2 += f2 / RATE
		var s := float(k) / RATE
		out[idx] += (_lookup(t, p1) + _lookup(t, p2)) * 0.5 * gain * _env(s, dur, 0.02, 0.07)


# --- Playlists de la battle de sono (mission 03) ------------------------------------------------------
# Trois boucles originales à 128 pulsations par minute (1 temps = 0,469 s), 16 temps (7,5 s). Les coups de
# grosse caisse tombent exactement sur les temps : le beat que le joueur doit suivre s'entend.

const TRACK_BPM := 128.0
const TRACK_BEATS := 16
const TRACK_IDS := ["musette_remix", "techno_foraine", "tube_ete_2003"]


static func BEAT_T() -> float:
	return 60.0 / TRACK_BPM


static func track_length() -> float:
	return TRACK_BEATS * 60.0 / TRACK_BPM


static func _kick(out: PackedFloat32Array, t0: float, gain := 0.9) -> void:
	var i0 := int(t0 * RATE)
	for k in int(0.22 * RATE):
		if i0 + k >= out.size():
			break
		var s := float(k) / RATE
		var f := 48.0 + 90.0 * exp(-s * 28.0)
		out[i0 + k] += sin(TAU * f * s) * exp(-s * 12.0) * gain


static func _hat(out: PackedFloat32Array, t0: float, gain := 0.25) -> void:
	var i0 := int(t0 * RATE)
	for k in int(0.05 * RATE):
		if i0 + k >= out.size():
			break
		out[i0 + k] += _noise() * exp(-float(k) / RATE * 70.0) * gain


static func _clap(out: PackedFloat32Array, t0: float, gain := 0.5) -> void:
	var i0 := int(t0 * RATE)
	for k in int(0.16 * RATE):
		if i0 + k >= out.size():
			break
		var s := float(k) / RATE
		out[i0 + k] += _noise() * (exp(-s * 40.0) + 0.6 * exp(-maxf(s - 0.02, 0.0) * 40.0)) * gain


## Boucle de 8 s d'une playlist : « musette_remix », « techno_foraine » ou « tube_ete_2003 ».
static func track(id: String) -> PackedFloat32Array:
	_rng.seed = 303
	var beat := 60.0 / TRACK_BPM
	var out := _buf(track_length())
	for b in TRACK_BEATS:
		var t0 := b * beat
		match id:
			"musette_remix":
				_kick(out, t0, 0.7)
				if b % 2 == 1:
					_hat(out, t0 + beat * 0.5, 0.18)
				# Accordéon : accord la mineur / ré mineur / mi majeur, deux temps sur quatre.
				var chord: Array = [[57, 60, 64], [62, 65, 69], [56, 59, 64], [57, 60, 64]][b / 4]
				if b % 2 == 0:
					for n in chord:
						_note(out, int(n), t0, beat * 0.9, 0.16, 0.005)
				_note(out, int(chord[0]) - 12, t0, beat * 0.45, 0.3, 0.002)
			"techno_foraine":
				_kick(out, t0, 1.0)
				_hat(out, t0 + beat * 0.5, 0.3)
				if b % 4 == 3:
					_hat(out, t0 + beat * 0.25, 0.2)
				_note(out, [33, 33, 36, 31][b / 4], t0 + beat * 0.5, beat * 0.4, 0.3, 0.012)
			"tube_ete_2003":
				_kick(out, t0, 0.6)
				if b % 2 == 1:
					_clap(out, t0, 0.4)
				var arp := [69, 72, 76, 72, 67, 71, 74, 71, 65, 69, 72, 69, 67, 71, 74, 71]
				_note(out, int(arp[b]) + 12, t0, beat * 0.9, 0.2, 0.004)
				_note(out, int(arp[b]) + 12, t0 + beat * 0.5, beat * 0.4, 0.1, 0.004)
	return normalized(out, 0.85)



# --- Méchoui de la Saint-Jean (mission 04) ----------------------------------------------------------------------------

## Aboiement : deux « ouaf » brefs, un timbre rauque (anche grave + bruit).
static func bark() -> PackedFloat32Array:
	_rng.seed = 404
	var out := _buf(0.55)
	for i in out.size():
		var s := float(i) / RATE
		var v := 0.0
		for start in [0.0, 0.26]:
			var ls: float = s - float(start)
			if ls > 0.0 and ls < 0.2:
				var f := 420.0 - 700.0 * ls
				v += (_lookup(_reed(), f * ls) * 0.8 + _noise() * 0.35) * _env(ls, 0.2, 0.005, 0.12)
		out[i] = v
	return normalized(out, 0.8)


## Crépitement de braises : bruit haché, fort au départ puis décroissant.
static func sizzle() -> PackedFloat32Array:
	_rng.seed = 405
	var out := _buf(0.45)
	for i in out.size():
		var s := float(i) / RATE
		var crack := 1.0 if _rng.randf() < 0.04 else 0.25
		out[i] = _noise() * crack * exp(-s * 6.0)
	return normalized(out, 0.7)


## Feu d'artifice : sifflement montant puis éclatement et pluie d'étincelles.
static func firework() -> PackedFloat32Array:
	_rng.seed = 406
	var out := _buf(1.6)
	var ph := 0.0
	for i in out.size():
		var s := float(i) / RATE
		var v := 0.0
		if s < 0.55:
			ph += (500.0 + 2600.0 * s) / RATE
			v += sin(TAU * ph) * 0.35 * (0.3 + s)
		if s >= 0.55:
			var ls := s - 0.55
			v += _noise() * exp(-ls * 7.0) * 0.9
			v += sin(TAU * 70.0 * ls) * exp(-ls * 9.0) * 0.8
			if _rng.randf() < 0.012 * exp(-ls * 1.6):
				v += _noise() * 0.8
		out[i] = v
	return normalized(out, 0.85)


## Sifflet de berger : deux notes aiguës montantes puis une longue descendante, vibrato léger.
static func whistle() -> PackedFloat32Array:
	var out := _buf(1.1)
	var ph := 0.0
	for i in out.size():
		var s := float(i) / RATE
		var f: float
		if s < 0.18:
			f = 1900.0 + 600.0 * s / 0.18
		elif s < 0.36:
			f = 2100.0 + 700.0 * (s - 0.18) / 0.18
		else:
			f = 2800.0 - 1500.0 * clampf((s - 0.36) / 0.7, 0.0, 1.0)
		f *= 1.0 + 0.012 * sin(TAU * 18.0 * s)
		ph += f / RATE
		var gate := 1.0 if (s < 0.16 or (s > 0.2 and s < 0.34) or s > 0.38) else 0.0
		out[i] = (sin(TAU * ph) * 0.8 + sin(TAU * ph * 2.0) * 0.12) * gate * _env(s, 1.1, 0.01, 0.2)
	return normalized(out, 0.75)


# --- Supermarché (mission 06) -------------------------------------------------------------------------------------------------------------

## Bip de scanner : une note aiguë brève.
static func beep() -> PackedFloat32Array:
	var out := _buf(0.14)
	for i in out.size():
		var s := float(i) / RATE
		out[i] = sin(TAU * 1750.0 * s) * _env(s, 0.14, 0.004, 0.04)
	return normalized(out, 0.7)


## Pièce de monnaie qui tombe : tintement métallique qui rebondit.
static func coin() -> PackedFloat32Array:
	var out := _buf(0.5)
	for i in out.size():
		var s := float(i) / RATE
		var v := 0.0
		for hit in [0.0, 0.14, 0.24]:
			var ls: float = s - float(hit)
			if ls > 0.0:
				var f := 2400.0 if hit == 0.0 else 2000.0
				v += (sin(TAU * f * ls) + 0.5 * sin(TAU * f * 2.76 * ls)) * exp(-ls * 18.0) * (0.7 if hit > 0.0 else 1.0)
		out[i] = v
	return normalized(out, 0.7)


## Soupir agacé : souffle grave qui retombe.
## Gémissement de douleur (« ouiiille… ») : la voix monte d'un coup puis retombe en vibrant, un peu de souffle.
static func groan() -> PackedFloat32Array:
	_rng.seed = 818
	var out := _buf(1.15)
	var ph := 0.0
	for i in out.size():
		var s := float(i) / RATE
		var rise := clampf(s / 0.22, 0.0, 1.0)
		var f := 200.0 + 190.0 * sin(PI * 0.5 * rise) - 150.0 * clampf((s - 0.22) / 0.9, 0.0, 1.0)
		f += 7.0 * sin(TAU * 6.5 * s)
		ph += f / RATE
		out[i] = (_lookup(_reed(), ph) * 0.62 + _noise() * 0.08) * _env(s, 1.15, 0.03, 0.4)
	return normalized(out, 0.7)


static func sigh() -> PackedFloat32Array:
	_rng.seed = 606
	var out := _buf(0.9)
	var ph := 0.0
	for i in out.size():
		var s := float(i) / RATE
		var f := 190.0 - 70.0 * clampf(s / 0.8, 0.0, 1.0)
		ph += f / RATE
		var shape := sin(PI * clampf(s / 0.9, 0.0, 1.0))
		out[i] = (_lookup(_reed(), ph) * 0.5 + _noise() * 0.35) * shape * _env(s, 0.9, 0.08, 0.3)
	return normalized(out, 0.7)


## Marmonnement de réplique : une courte syllabe voisée (le pas de voix change avec `pitch` à la lecture).
static func babble() -> PackedFloat32Array:
	_rng.seed = 707
	var out := _buf(0.16)
	var ph := 0.0
	for i in out.size():
		var s := float(i) / RATE
		ph += (210.0 + 40.0 * sin(TAU * 9.0 * s)) / RATE
		out[i] = (_lookup(_reed(), ph) * 0.8 + _noise() * 0.05) * _env(s, 0.16, 0.015, 0.07)
	return normalized(out, 0.6)


# --- Jus de pomme un peu trop fermenté (mission 07) ------------------------------------------------------------------------------------------

## Gargouillis : bulles graves qui montent et éclatent, souffle sourd.
static func gurgle() -> PackedFloat32Array:
	_rng.seed = 808
	var out := _buf(1.0)
	for i in out.size():
		var s := float(i) / RATE
		var v := _noise() * 0.12 * (0.5 + 0.5 * sin(TAU * 2.0 * s))
		for b in [0.05, 0.27, 0.46, 0.7]:
			var ls: float = s - float(b)
			if ls > 0.0 and ls < 0.22:
				var f := 80.0 + 260.0 * ls
				v += sin(TAU * f * ls) * exp(-ls * 12.0) * 0.8
		out[i] = v * _env(s, 1.0, 0.03, 0.2)
	return normalized(out, 0.8)


## Éclaboussure de boue : un « splotch » grave (le pneu qui tape la flaque) puis un bruit d'eau qui retombe en gouttes.
static func splash() -> PackedFloat32Array:
	_rng.seed = 4242
	var out := _buf(0.7)
	var low := 0.0
	for i in out.size():
		var s := float(i) / RATE
		var ph := TAU * lerpf(140.0, 60.0, clampf(s / 0.12, 0.0, 1.0)) * s
		var thump := sin(ph) * exp(-s * 22.0) * 0.9
		low = lerpf(low, _noise(), 0.18)                       # bruit filtré (passe-bas) : de l'eau, pas un souffle
		var spray := low * 1.6 * exp(-s * 5.0) * smoothstep(0.0, 0.03, s)
		var drops := 0.0
		for d in [0.16, 0.27, 0.35, 0.48, 0.57]:
			var ls: float = s - float(d)
			if ls > 0.0 and ls < 0.06:
				drops += sin(TAU * (700.0 + 900.0 * float(d)) * ls * (1.0 - ls * 6.0)) * exp(-ls * 70.0) * 0.25
		out[i] = thump + spray + drops
	return normalized(out, 0.8)


## Petit « prout » discret : une fuite brève, grave, qui vibre.
static func toot() -> PackedFloat32Array:
	_rng.seed = 909
	var out := _buf(0.38)
	var ph := 0.0
	for i in out.size():
		var s := float(i) / RATE
		ph += (118.0 - 80.0 * s + 14.0 * sin(TAU * 11.0 * s)) / RATE
		var flutter := 0.55 + 0.45 * sin(TAU * 42.0 * s)
		out[i] = (_lookup(_saw(), ph) * 0.7 * flutter + _noise() * 0.12) * _env(s, 0.38, 0.01, 0.12)
	return normalized(out, 0.75)


## Grand « PRRRRRT » : long, qui ronfle, descend et chevrote (l'accident de la mission 07).
static func toot_big() -> PackedFloat32Array:
	_rng.seed = 910
	var out := _buf(1.25)
	var ph := 0.0
	for i in out.size():
		var s := float(i) / RATE
		ph += (128.0 - 62.0 * s / 1.25 + 16.0 * sin(TAU * 9.0 * s) + 9.0 * sin(TAU * 23.0 * s)) / RATE
		var flutter := 0.5 + 0.5 * sin(TAU * (34.0 + 12.0 * s) * s)
		out[i] = (_lookup(_saw(), ph) * 0.8 * flutter + _noise() * 0.14) * _env(s, 1.25, 0.02, 0.35)
	return normalized(out, 0.85)


# --- Les oies font grève (mission 08) ------------------------------------------------------------------------------------------------------

## « HONK ! » d'oie : voix nasale qui monte puis retombe, grain rauque (modulation d'amplitude rapide) et un souffle.
static func honk() -> PackedFloat32Array:
	_rng.seed = 1010
	var out := _buf(0.55)
	var ph := 0.0
	for i in out.size():
		var s := float(i) / RATE
		var f := 380.0 + 190.0 * sin(PI * clampf(s / 0.5, 0.0, 1.0)) - 50.0 * s
		ph += f / RATE
		var rough := 0.62 + 0.38 * sin(TAU * 34.0 * s)
		var v := _lookup(_saw(), ph) * 0.55 + _lookup(_reed(), ph * 2.0) * 0.35 + _noise() * 0.07
		out[i] = v * rough * _env(s, 0.55, 0.025, 0.14)
	return normalized(out, 0.85)


## Klaxon de train : accord de trois notes tenues, léger vibrato, attaque franche.
static func train_horn() -> PackedFloat32Array:
	var out := _buf(1.5)
	var ph := [0.0, 0.0, 0.0]
	var freqs := [196.0, 247.0, 294.0]
	for i in out.size():
		var s := float(i) / RATE
		var v := 0.0
		for k in 3:
			ph[k] += (freqs[k] * (1.0 + 0.004 * sin(TAU * 5.0 * s))) / RATE
			v += _lookup(_reed(), ph[k]) * (0.5 - 0.1 * k)
		out[i] = v * _env(s, 1.5, 0.03, 0.35)
	return normalized(out, 0.8)
