class_name StealthSenses
extends RefCounted
## Sens des gardiens pour l'infiltration (mission 15 « Splinter Tuning », réutilisable par la mission 14) : vision en cône, lumière, bruit, ouïe et jauge de détection.
## Que des fonctions pures et déterministes : testées sans scène (qa/unit/run_stealth_tests.gd). Les positions sont en 2D (x, z du monde).

enum Gait { CROUCH, WALK, RUN }
enum Alert { CALM, INTRIGUED, SEARCH, ALARM }

const GAIT_NOISE := {Gait.CROUCH: 0.25, Gait.WALK: 0.6, Gait.RUN: 1.0}
## Facteur de bruit selon le sol (herbe, terre, gravier, tôle, flaque, dalle).
const SURFACE_NOISE := {"herbe": 0.3, "terre": 0.5, "gravier": 1.0, "tole": 1.5, "flaque": 0.8, "dalle": 0.6}
const DETECTION_FALL := 0.25         # /s : la jauge redescend quand on n'est plus vu
const HEARING_WALL_FACTOR := 0.5     # un mur entre la source et l'oreille réduit de moitié la portée


## Le point `target` est-il dans le cône de vision du gardien (position, direction du regard, angle total en degrés, portée en m) ?
static func in_cone(guard: Vector2, facing: Vector2, target: Vector2, fov_deg: float, vision_range: float) -> bool:
	var to := target - guard
	var d := to.length()
	if d > vision_range:
		return false
	if d < 0.4:
		return true                           # collé au gardien : toujours vu
	if facing.length() < 0.001:
		return false
	return facing.normalized().dot(to / d) >= cos(deg_to_rad(fov_deg * 0.5))


## Part de lumière qui tombe sur le joueur (0 = noir total, 1 = plein phare) : diviser par deux accroupi, par quatre derrière un couvert bas.
static func light_exposure(light: float, crouched: bool, behind_low_cover: bool) -> float:
	var e := clampf(light, 0.0, 1.0)
	if crouched:
		e *= 0.5
	if behind_low_cover:
		e *= 0.25
	return e


## Bruit d'un pas (0 à 1,5) selon l'allure et le sol ; immobile = silence.
static func step_noise(gait: int, surface: String, moving: bool) -> float:
	if not moving:
		return 0.0
	return float(GAIT_NOISE.get(gait, 0.6)) * float(SURFACE_NOISE.get(surface, 0.5))


## Un bruit d'intensité `noise` émis en `source` est-il entendu en `listener` ? Portée = rayon d'ouïe × intensité, réduite si un mur s'interpose.
static func heard(source: Vector2, noise: float, listener: Vector2, hearing_radius: float, wall_between: bool) -> bool:
	if noise <= 0.0:
		return false
	var reach := hearing_radius * noise * (HEARING_WALL_FACTOR if wall_between else 1.0)
	return source.distance_to(listener) <= reach


## Vitesse de montée de la jauge de détection (par seconde) : plus on est proche et éclairé, plus elle monte vite ; `recognition` = temps (s) avant de commencer à être « vu ».
static func detection_rate(distance: float, vision_range: float, exposure: float, recognition: float) -> float:
	if distance > vision_range or exposure <= 0.0:
		return 0.0
	var near := 1.0 - clampf(distance / vision_range, 0.0, 1.0)
	return (0.35 + 0.65 * near) * exposure / maxf(recognition, 0.1)


## Nouvelle valeur de la jauge (0 à 1) : monte au taux donné si le gardien voit, redescend sinon.
static func update_detection(value: float, rate: float, seeing: bool, delta: float) -> float:
	if seeing:
		return clampf(value + rate * delta, 0.0, 1.0)
	return clampf(value - DETECTION_FALL * delta, 0.0, 1.0)


## Machine à états d'alerte d'un gardien. `detection` : sa jauge ; `heard_noise` : il vient d'entendre quelque chose ; `since_contact` : s depuis le dernier contact
## (vue ou bruit) ; `time_in_state` : s passées dans l'état actuel. Calme → intrigué → recherche → alarme, et retour au calme après 45 s sans contact.
static func next_alert(state: int, detection: float, heard_noise: bool, since_contact: float, time_in_state: float) -> int:
	match state:
		Alert.CALM:
			if detection >= 1.0:
				return Alert.ALARM
			if detection >= 0.35 or heard_noise:
				return Alert.INTRIGUED
		Alert.INTRIGUED:
			if detection >= 1.0:
				return Alert.ALARM
			if detection >= 0.7:
				return Alert.SEARCH
			if since_contact > 6.0 and detection < 0.35:
				return Alert.CALM
		Alert.SEARCH:
			if detection >= 1.0:
				return Alert.ALARM
			if since_contact > 20.0:
				return Alert.INTRIGUED
		Alert.ALARM:
			if since_contact > 45.0:
				return Alert.SEARCH          # on ne retombe pas d'un coup : recherche, puis intrigué, puis calme
	return state


## Libellé de l'état pour le HUD / les sous-titres.
static func alert_name(state: int) -> String:
	return ["calme", "intrigué", "recherche", "alerte générale"][clampi(state, 0, 3)]
