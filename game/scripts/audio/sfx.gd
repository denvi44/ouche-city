extends Node
## Gestionnaire audio de Frouch City (agent 08) — autoload « Sfx ».
##
## - Sons courts : `play(nom)` (2D) ou `play_at(nom, position)` (3D, atténué avec la distance).
## - Boucles tenues par leur propriétaire (moteur, tracteur) : `make_loop`.
## - Bus de mixage : Effets, Musique, Ambiance, réglés par `Settings`.
## - Accessibilité : tout son important émet `caption` (sous-titre sonore) ; le HUD l'affiche.
## - Tests : `played` garde la trace des sons demandés, même sans carte son (serveur, CI).
## Les sons viennent de `Synth` ; un fichier `res://assets/audio/<nom>.ogg|.wav` le remplace s'il existe.

signal caption(text: String, seconds: float)
## Onomatopée à afficher en bulle : `pos` = null (au-dessus du joueur local) ou Vector3 (monde) ; `tone` : loud, soft, good, bad.
signal onomatopee(text: String, pos: Variant, tone: String)

## nom -> {gen: fonction de Synth, caption: sous-titre (vide = aucun), db: niveau, bus}
const CATALOG := {
	"klaxon": {"gen": "klaxon", "caption": "[Klaxon]", "db": -2.0, "bus": "Effets"},
	"klaxon_tuning": {"gen": "klaxon", "caption": "[Klaxon : la Cucaracha]", "db": -2.0, "bus": "Effets"},
	"car_horn": {"gen": "klaxon", "caption": "[Une voiture klaxonne]", "db": -3.0, "bus": "Effets"},
	"thud": {"gen": "thud", "caption": "[Choc dans un nid-de-poule]", "db": 0.0, "bus": "Effets"},
	"stamp": {"gen": "thud", "caption": "[Coup de tampon]", "db": 0.0, "bus": "Effets"},
	"glass": {"gen": "glass", "caption": "[Verre brisé]", "db": -1.0, "bus": "Effets"},
	"crate": {"gen": "crate", "caption": "", "db": -3.0, "bus": "Effets"},
	"moo": {"gen": "moo", "caption": "[Meuglement]", "db": -2.0, "bus": "Effets"},
	"moo_charge": {"gen": "moo", "caption": "[Titine meugle en chargeant]", "db": 0.0, "bus": "Effets"},          # enregistrement (assets/audio), synthèse en repli
	"chime": {"gen": "chime", "caption": "", "db": -5.0, "bus": "Effets"},
	"fail": {"gen": "fail", "caption": "[Échec]", "db": -4.0, "bus": "Effets"},
	"jingle_win": {"gen": "jingle_win", "caption": "[Jingle : mission réussie]", "db": -3.0, "bus": "Effets"},
	"jingle_radio": {"gen": "jingle_win", "caption": "[Jingle : Radio Pommiers]", "db": -3.0, "bus": "Effets"},          # enregistrement (assets/audio, ElevenLabs), fanfare synthétisée en repli
	"step_ok": {"gen": "step_ok", "caption": "[Jingle : étape réussie]", "db": -4.0, "bus": "Effets"},
	"jingle_fail": {"gen": "jingle_fail", "caption": "[Jingle : mission ratée]", "db": -3.0, "bus": "Effets"},
	"fanfare": {"gen": "fanfare", "caption": "[Fanfare de victoire]", "db": -4.0, "bus": "Effets"},
	"step": {"gen": "step", "caption": "", "db": -12.0, "bus": "Effets"},
	"radio_blip": {"gen": "radio_blip", "caption": "[Radio : Paulo parle]", "db": -6.0, "bus": "Effets"},
	"bell": {"gen": "bell", "caption": "[Cloches de l'église]", "db": -6.0, "bus": "Ambiance"},
	"bark": {"gen": "bark", "caption": "[Aboiement]", "db": -3.0, "bus": "Effets"},
	"sizzle": {"gen": "sizzle", "caption": "", "db": -9.0, "bus": "Effets"},
	"firework": {"gen": "firework", "caption": "[Feu d'artifice]", "db": -4.0, "bus": "Effets"},
	"whistle": {"gen": "whistle", "caption": "[Sifflet du berger]", "db": -3.0, "bus": "Effets"},
	"beep": {"gen": "beep", "caption": "[Bip de caisse]", "db": -6.0, "bus": "Effets"},
	"coin": {"gen": "coin", "caption": "", "db": -5.0, "bus": "Effets"},
	"groan": {"gen": "groan", "caption": "[Gémissement de douleur]", "db": -3.0, "bus": "Effets"},
	"sigh": {"gen": "sigh", "caption": "[Soupir agacé d'un client]", "db": -4.0, "bus": "Effets"},
	"babble": {"gen": "babble", "caption": "", "db": -12.0, "bus": "Effets"},
	"gurgle": {"gen": "gurgle", "caption": "[Gargouillis inquiétant]", "db": -3.0, "bus": "Effets"},
	"toot": {"gen": "toot", "caption": "[Un petit bruit… discret]", "db": -3.0, "bus": "Effets"},
	"toot_big": {"gen": "toot_big", "caption": "[Un bruit sans équivoque]", "db": -1.0, "bus": "Effets"},
	"cow_fart_1": {"gen": "toot_big", "caption": "[Pet de vache]", "db": 0.0, "bus": "Effets"},          # enregistrements (assets/audio), synthèse en repli
	"cow_fart_2": {"gen": "toot_big", "caption": "[Pet de vache]", "db": 0.0, "bus": "Effets"},
	"cow_jet_1": {"gen": "splash", "caption": "[Jet de diarrhée]", "db": 0.0, "bus": "Effets"},          # enregistrements (assets/audio), éclaboussure en repli
	"cow_jet_2": {"gen": "splash", "caption": "[Jet de diarrhée]", "db": 0.0, "bus": "Effets"},
	"honk": {"gen": "honk", "caption": "[HONK d'oie]", "db": -2.0, "bus": "Effets"},
	"train_horn": {"gen": "train_horn", "caption": "[Klaxon du train]", "db": -3.0, "bus": "Effets"},
	"bird": {"gen": "bird", "caption": "", "db": -10.0, "bus": "Ambiance"},
	"splash": {"gen": "splash", "caption": "[Éclaboussure de boue]", "db": -3.0, "bus": "Effets"},
	# Ambiance de la ville (enregistrements dans res://assets/audio, générés par ElevenLabs ; la synthèse sert de repli).
	"church_peal": {"gen": "bell", "caption": "[Cloches de l'église au loin]", "db": 0.0, "bus": "Ambiance"},
	"car_pass": {"gen": "thud", "caption": "", "db": 0.0, "bus": "Ambiance"},
	"van_pass": {"gen": "thud", "caption": "", "db": 0.0, "bus": "Ambiance"},
	"horn_far": {"gen": "klaxon", "caption": "[Klaxon au loin]", "db": 0.0, "bus": "Ambiance"},
	"dog_far": {"gen": "bark", "caption": "[Chien qui aboie au loin]", "db": 0.0, "bus": "Ambiance"},
}
## Onomatopée de chaque son (texte, ton) : le bruitage a toujours un équivalent écrit, façon bande dessinée.
const ONOMA := {
	"klaxon": ["POUUUT !", "loud"], "klaxon_tuning": ["TA-TA-TA TAAA TAAA !", "loud"], "car_horn": ["TUT TUUUT !", "loud"], "thud": ["BOUM !", "loud"], "stamp": ["CHTAK !", "loud"], "glass": ["CRAAAC !", "bad"], "crate": ["TOC !", "soft"],
	"moo": ["MEUUUH !", "soft"], "moo_charge": ["MEUUUUH !!", "loud"], "chime": ["DING !", "good"], "fail": ["OUPS…", "bad"], "fanfare": ["TADAAAA !", "good"], "jingle_win": ["TADAAAA !", "good"], "jingle_radio": ["POMM-POMM-POMMIERS !", "good"], "step_ok": ["TADA !", "good"], "jingle_fail": ["OUPS…", "bad"],
	"radio_blip": ["KSSSH…", "soft"], "bell": ["DING DONG !", "good"], "bark": ["OUAF OUAF !", "loud"], "sizzle": ["TSSSSS", "soft"],
	"firework": ["BOUM ! PSCHIIIT", "loud"], "whistle": ["FIIIIIT !", "loud"], "beep": ["BIP !", "soft"], "coin": ["CLING !", "good"],
	"sigh": ["PFFFF…", "bad"], "groan": ["AÏÏÏE…", "bad"], "gurgle": ["GRRRBLOUP !", "bad"], "splash": ["SPLOTCH !", "soft"], "toot": ["PFRRT !", "bad"], "toot_big": ["PRRRRRRRT !!", "loud"], "cow_fart_1": ["PRRRRRRT !", "loud"], "cow_fart_2": ["PRRRRRRT !", "loud"], "cow_jet_1": ["SPLOUTCHHHH !", "loud"], "cow_jet_2": ["PFFLOUSSSH !", "loud"], "honk": ["HONK !", "loud"], "train_horn": ["POUUUT POUUUT !", "loud"],
	"church_peal": ["DING… DONG…", "soft"], "horn_far": ["TUUT TUUT !", "soft"], "dog_far": ["OUAF !", "soft"],
}
const ONOMA_COOLDOWN := 8.0                 # s minimum entre deux onomatopées du même son
const ONOMA_GLOBAL_COOLDOWN := 3.0          # s minimum entre deux onomatopées quelles qu'elles soient : elles ne couvrent plus l'écran
const ONOMA_PRIORITY := ["stamp", "fail", "glass", "sigh", "fanfare", "thud", "jingle_win", "jingle_fail"]     # événements de jeu importants : ignorent le délai global
const ONOMA_QUIET := ["radio_blip", "beep", "bell", "sizzle", "crate", "moo", "coin", "bark"]     # sons fréquents ou discrets : pas d'onomatopée (le sous-titre [..] reste)
const LOOPS := {
	"engine": {"gen": "engine_loop", "bus": "Effets"},
	"tractor": {"gen": "tractor_loop", "bus": "Effets"},
	"wind": {"gen": "wind_loop", "bus": "Ambiance"},
	"village": {"gen": "wind_loop", "bus": "Ambiance"},      # rumeur du village (enregistrement, boucle)
}
const BUSES := ["Effets", "Musique", "Ambiance"]
const POOL_2D := 6
const POOL_3D := 12

var enabled := true             ## faux en mode headless : on journalise sans jouer
var played: Array[String] = []  ## derniers sons demandés (tests, sous-titres)
var counts := {}                ## nombre de fois où chaque son a été demandé (tests)
var onoma_log: Array[String] = []     ## dernières onomatopées émises (tests)
var _onoma_t := {}
var _onoma_last := -100.0

var _cache := {}
var _pool_2d: Array[AudioStreamPlayer] = []
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _mission_player: AudioStreamPlayer
## Musique de mission : elle attend la fin de la cinématique d'introduction pour démarrer (en fondu depuis le silence), puis se fait basse
## pendant les cinématiques suivantes (scène pendant la mission, scène de fin) et remonte quand le jeu reprend la main.
const MUSIC_DB_LOW := -26.0
const MUSIC_DB_GAME := -9.0
const MUSIC_DB_START := -40.0         ## niveau de départ du fondu d'entrée, après l'introduction
const MUSIC_UP := 6.0                 ## dB/s à la montée (≈ 5 s de -40 à -9 dB)
const MUSIC_DOWN := 14.0              ## dB/s à la descente
const MUSIC_HOLD_MAX := 120.0         ## s : filet de sécurité, la musique démarre quoi qu'il arrive si personne ne la libère
var music_held := false               ## vrai tant que la musique de la mission attend la fin de l'introduction (CinematicDirector la libère)
var _hold_t := 0.0
var mission_category := ""            ## catégorie de musique d'ambiance en cours (tests)
var _mission_track := ""


func _ready() -> void:
	enabled = DisplayServer.get_name() != "headless"
	if not enabled:
		return
	for b in BUSES:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, b)
			AudioServer.set_bus_send(idx, "Master")
	for i in POOL_2D:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool_2d.append(p)
	for i in POOL_3D:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 8.0
		p.max_distance = 140.0
		add_child(p)
		_pool_3d.append(p)
	apply_volumes()


## Applique les volumes des réglages aux bus (à rappeler après modification).
func apply_volumes() -> void:
	if not enabled:
		return
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Settings.volume_master, 0.0001)))
	var vols := {"Effets": Settings.volume_sfx, "Musique": Settings.volume_music, "Ambiance": Settings.volume_ambience}
	for b in vols:
		var idx := AudioServer.get_bus_index(b)
		if idx >= 0:
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(vols[b], 0.0001)))
			AudioServer.set_bus_mute(idx, vols[b] <= 0.001)


## Flux d'un son (fichier de remplacement s'il existe, sinon synthèse mise en cache).
func stream_for(name: String) -> AudioStream:
	if _cache.has(name):
		return _cache[name]
	var info: Dictionary = CATALOG.get(name, LOOPS.get(name, {}))
	if info.is_empty():
		return null
	var stream: AudioStream = null
	for ext in ["ogg", "wav"]:
		var path := "res://assets/audio/%s.%s" % [name, ext]
		if ResourceLoader.exists(path):
			stream = load(path)
			break
	if stream == null:
		stream = Synth.to_stream(Callable(Synth, info.gen).call(), LOOPS.has(name))
	_cache[name] = stream
	return stream


func _log(name: String, pos: Variant = null) -> void:
	_onoma(name, pos)
	counts[name] = counts.get(name, 0) + 1
	played.append(name)
	if played.size() > 80:
		played.pop_front()
	var cap: String = CATALOG.get(name, {}).get("caption", "")
	if cap != "" and Settings.subtitles:
		caption.emit(cap, 2.6)


## Émet l'onomatopée d'un son (au plus une fois par 0,35 s et par son), si l'option est active.
func _onoma(name: String, pos: Variant) -> void:
	if not ONOMA.has(name) or not Settings.onomatopees or name in ONOMA_QUIET:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_onoma_t.get(name, -100.0)) < ONOMA_COOLDOWN or (now - _onoma_last < ONOMA_GLOBAL_COOLDOWN and not name in ONOMA_PRIORITY):
		return
	_onoma_t[name] = now
	_onoma_last = now
	say_onoma(ONOMA[name][0], pos, ONOMA[name][1])


## Onomatopée libre (étiquette `#onoma:` d'une réplique, événements) : journal + signal pour les bulles.
func say_onoma(text: String, pos: Variant = null, tone := "loud") -> void:
	if not Settings.onomatopees:
		return
	onoma_log.append(text)
	if onoma_log.size() > 60:
		onoma_log.pop_front()
	onomatopee.emit(text, pos, tone)


## Son non spatialisé (interface, carillons).
func play(name: String, volume_db := 0.0, pitch := 1.0) -> void:
	_log(name)
	if not enabled:
		return
	var s := stream_for(name)
	if s == null:
		return
	var p := _free_2d()
	p.stream = s
	p.bus = CATALOG[name].bus
	p.volume_db = CATALOG[name].db + volume_db
	p.pitch_scale = pitch
	p.play()


## Son spatialisé à une position du monde.
func play_at(name: String, pos: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	_log(name, pos)
	if not enabled:
		return
	var s := stream_for(name)
	if s == null:
		return
	var p := _free_3d()
	p.stream = s
	p.bus = CATALOG[name].bus
	p.volume_db = CATALOG[name].db + volume_db
	p.pitch_scale = pitch
	p.global_position = pos
	p.play()


func _free_2d() -> AudioStreamPlayer:
	for p in _pool_2d:
		if not p.playing:
			return p
	return _pool_2d[0]


func _free_3d() -> AudioStreamPlayer3D:
	for p in _pool_3d:
		if not p.playing:
			return p
	return _pool_3d[0]


## Boucle spatialisée gérée par son propriétaire (null si l'audio est désactivé).
func make_loop(kind: String, volume_db := -8.0) -> AudioStreamPlayer3D:
	if not enabled or not LOOPS.has(kind):
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = stream_for(kind)
	p.bus = LOOPS[kind].bus
	p.volume_db = volume_db
	p.unit_size = 7.0
	p.max_distance = 110.0
	return p


## Playlist de la battle de sono (mission 03) : boucle de 8 s, générée une fois puis gardée.
const TRACK_CAPTIONS := {"musette_remix": "[Sono : musette remixée]", "techno_foraine": "[Sono : techno foraine]", "tube_ete_2003": "[Sono : tube de l'été 2003]"}
## Décalage (s) du 1er temps de « Under A Thousand Suns » : on démarre la lecture un peu plus loin pour que les temps tombent sur la grille du jeu.
const RHYTHM_TRACK_OFFSET := 0.054
var current_track := ""
var _track_cache := {}
var _track_player: AudioStreamPlayer


const TRACK_DB_QUIET := -20.0       # décompte et début de manche
const TRACK_DB_FULL := -4.0         # plein volume pour le rythme


## Volume de la musique de manche (dB) : la mission l'ajuste en continu (douce au début, pleine pour le rythme).
func set_track_db(db: float) -> void:
	if _track_player:
		_track_player.volume_db = db


func play_track(id: String) -> void:
	current_track = id
	var tag := "track_" + id
	counts[tag] = counts.get(tag, 0) + 1
	played.append(tag)
	if Settings.subtitles and TRACK_CAPTIONS.has(id):
		caption.emit(TRACK_CAPTIONS[id], 3.0)
	if not enabled:
		return
	if _track_player == null:
		_track_player = AudioStreamPlayer.new()
		_track_player.bus = "Musique"
		_track_player.volume_db = TRACK_DB_QUIET
		add_child(_track_player)
	_track_player.volume_db = TRACK_DB_QUIET
	_apply_mission_pause()
	# Musique des manches : « m03_rythme » (la même pour toutes les playlists) ou, à défaut, celle de la playlist choisie.
	var perso: Array = MusicLibrary.tracks("m03_rythme")
	var shared := not perso.is_empty()
	if not shared:
		perso = MusicLibrary.tracks("m03_" + id)
	if not perso.is_empty():
		counts["track_perso"] = counts.get("track_perso", 0) + 1
		var st := MusicLibrary.load_stream(perso[0], true)
		if st != null:
			_track_player.stream = st
			_track_player.play(RHYTHM_TRACK_OFFSET if shared else 0.0)
			return
	if not _track_cache.has(id):
		_track_cache[id] = Synth.to_stream(Synth.track(id), true)
	_track_player.stream = _track_cache[id]
	_track_player.play()


func stop_track() -> void:
	current_track = ""
	_apply_mission_pause()
	if _track_player:
		_track_player.stop()


# --- Musique d'ambiance des missions (fichiers livrés avec le jeu) ---------------------------------------------------------------

## Musique d'ambiance d'une mission (ou « titre ») : les fichiers du dossier de la catégorie, en boucle sur la liste.
## `hold` : la musique est choisie mais ne démarre qu'à `release_mission_music()` (fin de la cinématique d'introduction).
func play_mission_music(category: String, hold := false) -> void:
	stop_mission_music()
	var list: Array = MusicLibrary.tracks(category)
	if list.is_empty():
		return
	mission_category = category
	_mission_track = list[0]
	counts["musique_" + category] = counts.get("musique_" + category, 0) + 1
	played.append("musique_" + category)
	if hold:
		music_held = true
		_hold_t = 0.0
		return
	_play_mission_track()


## Fin de l'introduction (ou pas d'introduction) : la musique de la mission démarre, en fondu.
func release_mission_music() -> void:
	if not music_held:
		return
	music_held = false
	if mission_category != "" and _mission_track != "":
		_play_mission_track(true)


func _play_mission_track(fade_in := false) -> void:
	if Settings.subtitles and _mission_track != "":
		caption.emit("[Musique : %s]" % MusicLibrary.title_of(_mission_track), 3.0)
	if not enabled or _mission_track == "":
		return
	var st := MusicLibrary.load_stream(_mission_track)
	if st == null:
		counts["musique_illisible"] = counts.get("musique_illisible", 0) + 1
		return
	if _mission_player == null:
		_mission_player = AudioStreamPlayer.new()
		_mission_player.bus = "Musique"
		_mission_player.volume_db = -9.0
		_mission_player.finished.connect(func():
			var list: Array = MusicLibrary.tracks(mission_category)
			if mission_category != "" and not list.is_empty():
				_mission_track = MusicLibrary.next_after(list, _mission_track)
				_play_mission_track())
		add_child(_mission_player)
	_mission_player.stream = st
	_mission_player.stream_paused = false
	if fade_in:                           # après l'introduction : la musique entre en fondu depuis le silence
		_mission_player.volume_db = MUSIC_DB_START
	_mission_player.play()
	_apply_mission_pause()


## Niveau visé (dB) de la musique de mission : bas pendant une cinématique, normal en jeu.
static func music_target_db(cinematic: bool) -> float:
	return MUSIC_DB_LOW if cinematic else MUSIC_DB_GAME


func _process(delta: float) -> void:
	if music_held:
		_hold_t += delta
		if _hold_t > MUSIC_HOLD_MAX and not CinematicPlayer.active and not CinematicPlayer.chain:
			release_mission_music()
		return
	if _mission_player == null or not _mission_player.playing:
		return
	var target := music_target_db(CinematicPlayer.active)
	var cur := _mission_player.volume_db
	_mission_player.volume_db = move_toward(cur, target, (MUSIC_UP if target > cur else MUSIC_DOWN) * delta)


func stop_mission_music() -> void:
	music_held = false
	mission_category = ""
	_mission_track = ""
	if _mission_player:
		_mission_player.stop()


## La musique d'ambiance se tait pendant la battle de sono.
func _apply_mission_pause() -> void:
	if _mission_player:
		_mission_player.stream_paused = current_track != ""
