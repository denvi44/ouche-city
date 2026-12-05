class_name StadeMatch
extends Node3D
## Les vingt-deux joueurs sur la pelouse du stade (mission 17 « Le Picogny FC ») et la seconde mi-temps : les joueurs du Picogny qui ont bu le breuvage pètent de plus en plus
## souvent et de plus en plus fort, puis courent aux toilettes sèches un par un. Visuel et déterministe (pas de hasard : mêmes scènes chez tous les pairs).
## Repère : celui du stade (origine au centre du terrain, +X le long du terrain, +Z côté tribune).

const HALF_L := 48.0
const HALF_W := 29.0
const RUN_SPEED := 5.6

var toilets_at := Vector3(58.0, 0.0, 49.0)       # devant les cabines (repère local du stade)
var home: Array = []                             # AS Frouch (bleu et blanc)
var away: Array = []                             # Picogny FC (rouge et noir) : {model, base, phase, events, state, t, served}
var second_half_t := -1.0
var occupied := 0                                # nombre de joueurs enfermés aux toilettes
signal player_left(index: int)


## Calendrier des pets d'un joueur : [{t, s}] (secondes depuis la reprise, force 0..1). Plus la puissance du breuvage (0..100) est grande, plus il y en a ;
## les intervalles raccourcissent (3,2 s → 0,5 s) et la force monte (0,15 → 1).
static func fart_schedule(power: float, index: int) -> Array:
	var n := 3 + int(clampf(power, 0.0, 100.0) / 25.0)
	var out: Array = []
	var t := 2.0 + float(index % 5) * 1.3
	for k in n:
		var u := float(k) / float(maxi(n - 1, 1))
		t += lerpf(3.2, 0.5, u)
		out.append({"t": t, "s": lerpf(0.15, 1.0, u)})
	return out


## Date (s) à laquelle le joueur file aux toilettes : juste après son dernier pet.
static func run_time(power: float, index: int) -> float:
	var sched := fart_schedule(power, index)
	return float(sched[sched.size() - 1].t) + 1.0


static func formation(sign: float) -> Array:
	# 4-4-2 : gardien, quatre défenseurs, quatre milieux, deux attaquants ; sign = -1 (ouest) ou +1 (est). x négatif = côté de son propre but.
	var pts := [Vector2(-44, 0)]
	for z in [-18.0, -6.0, 6.0, 18.0]:
		pts.append(Vector2(-32, z))
	for z in [-20.0, -7.0, 7.0, 20.0]:
		pts.append(Vector2(-16, z))
	for z in [-8.0, 8.0]:
		pts.append(Vector2(-3, z))
	return pts.map(func(v): return Vector2(v.x * sign * -1.0, v.y))


func setup() -> void:
	for side in [-1.0, 1.0]:
		var pts := formation(side)
		for i in pts.size():
			var blue: bool = side < 0.0
			var shirt := Color(0.18, 0.4, 0.8) if blue else Color(0.8, 0.15, 0.15)
			var shorts := Color(0.95, 0.95, 0.95) if blue else Color(0.12, 0.12, 0.14)
			var m := CharacterModel.make(shirt, shorts, shirt, {"hair": Color(0.2 + 0.1 * float(i % 3), 0.15, 0.1), "shoes": Color(0.1, 0.1, 0.12), "headgear": "none", "shorts": shorts, "socks": shirt})
			m.name = "%s_%d" % ["ASF" if blue else "PIC", i + 1]
			add_child(m)
			m.position = Vector3(pts[i].x, 0.0, pts[i].y)
			m.rotation.y = -PI * 0.5 * side
			var label := Label3D.new()                      # numéro dans le dos
			label.text = str(i + 1)
			label.font_size = 56
			label.pixel_size = 0.006
			label.modulate = Color(1, 1, 1)
			label.outline_size = 0
			label.double_sided = false
			label.position = Vector3(0, 1.25, 0.24)
			label.rotation.y = PI
			m.add_child(label)
			var rec := {"model": m, "base": m.position, "phase": float(i) * 0.7 + (0.0 if blue else 1.3), "events": [], "state": "play", "t": 0.0, "served": false}
			(home if blue else away).append(rec)


## Seconde mi-temps : `power` (0..100) et, pour chaque joueur du Picogny (11), s'il a été servi (bool). Les non-servis jouent normalement.
func start_second_half(power: float, served: Array) -> void:
	second_half_t = 0.0
	occupied = 0
	for i in away.size():
		var r: Dictionary = away[i]
		r.state = "play"
		r.served = i < served.size() and bool(served[i])
		r.events = fart_schedule(power, i) if r.served else []
		r.next = 0
		r.model.visible = true


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for rec in home + away:
		if str(rec.state) == "play":                       # petit footing autour de la position de base
			var m: CharacterModel = rec.model
			var ph: float = rec.phase
			var tgt: Vector3 = (rec.base as Vector3) + Vector3(sin(t * 0.35 + ph) * 3.5, 0.0, cos(t * 0.27 + ph) * 3.0)
			var d := tgt - m.position
			var spd := minf(d.length() * 1.5, 2.4)
			if d.length() > 0.05:
				m.position += d.normalized() * spd * delta
				m.rotation.y = lerp_angle(m.rotation.y, atan2(-d.x, -d.z), clampf(6.0 * delta, 0.0, 1.0))
	if second_half_t < 0.0:
		return
	second_half_t += delta
	for i in away.size():
		var r: Dictionary = away[i]
		var m: CharacterModel = r.model
		match str(r.state):
			"play":
				if r.served and int(r.next) < r.events.size() and second_half_t >= float(r.events[int(r.next)].t):
					m.play_fart(float(r.events[int(r.next)].s))
					r.next = int(r.next) + 1
				if r.served and int(r.next) >= r.events.size() and second_half_t >= float(r.events[r.events.size() - 1].t) + 1.0:
					r.state = "run"
			"run":
				var tgt := toilets_at + Vector3(float(i % 3 - 1) * 0.5, 0.0, 0.0)
				var d := tgt - m.position
				d.y = 0.0
				if d.length() < 0.6:
					m.visible = false                      # entré dans la cabine
					r.state = "wc"
					occupied += 1
					player_left.emit(i)
				else:
					m.position += d.normalized() * RUN_SPEED * delta
					m.rotation.y = lerp_angle(m.rotation.y, atan2(-d.x, -d.z), clampf(10.0 * delta, 0.0, 1.0))
					if fmod(second_half_t * 3.0 + float(i), 2.0) < delta * 3.0:           # il continue de péter en courant
						m.play_fart(1.0)
