#!/usr/bin/env python3
"""Génère les missions bonus 10 à 28 (sauf 17, écrite à la main) : données de mission (contrat + bloc `gameplay`), dialogues Yarn, cinématiques, entrées du registre.
Tous les lieux de jeu sont recalés ici sur un sol libre (hors bâtiment et plan d'eau) d'après les tuiles du cartographe : le décalage choisi est écrit dans le JSON.
Usage : python3 tools/gen_bonus_missions.py   (puis `make city`, et tools/gen_bonus_logos.sh pour les logos)."""
import glob
import json
import math
import re
from pathlib import Path

from shapely.geometry import LineString, Point, Polygon
from shapely.strtree import STRtree

ROOT = Path(__file__).resolve().parents[1]
POIS = {p["id"]: p for p in json.loads((ROOT / "gis/out/poi.json").read_text(encoding="utf-8"))["pois"]}


ROUTE_DEMI = {"motorway": 6.0, "trunk": 6.0, "primary": 5.0, "secondary": 4.5, "tertiary": 4.0, "residential": 3.5, "service": 2.5, "track": 2.5, "path": 1.5, "footway": 1.5}


def _monde():
    bat, eau = [], []
    for f in sorted(glob.glob(str(ROOT / "gis/out/tiles/*.json"))):
        t = json.load(open(f, encoding="utf-8"))
        for b in t["buildings"]:
            p = Polygon(b["footprint"])
            bat.append((p if p.is_valid else p.buffer(0)).buffer(1.6))
        for v in t["vegetation"]:
            if v["kind"] == "water":
                p = Polygon(v["polygon"])
                eau.append((p if p.is_valid else p.buffer(0)).buffer(1.5))
    return STRtree(bat), bat, STRtree(eau), eau


TB, BAT, TE, EAU = _monde()


def _routes():
    out = []
    for f in sorted(glob.glob(str(ROOT / "gis/out/tiles/*.json"))):
        for r in json.load(open(f, encoding="utf-8"))["roads"]:
            if len(r["points"]) >= 2:
                out.append(LineString(r["points"]).buffer(ROUTE_DEMI.get(r["kind"], 3.5) + 0.5))
    return STRtree(out), out


TR, ROUTES = _routes()


def _axes():
    """Axes des voies carrossables (pas les sentiers) : servent à poser les balises et les véhicules sur une route."""
    from shapely.ops import unary_union
    out = []
    for f in sorted(glob.glob(str(ROOT / "gis/out/tiles/*.json"))):
        for r in json.load(open(f, encoding="utf-8"))["roads"]:
            if r["kind"] != "footway" and len(r["points"]) >= 2:
                out.append(LineString(r["points"]))
    return unary_union(out)


AXES = _axes()


_LARGE = {}


def _graphe_large(min_clear=2.4):
    """Graphe des rues carrossables dont l'axe est à au moins `min_clear` m de tout bâtiment (couloir libre de 2 × min_clear m) : ce que peut emprunter un tracteur de 2,3 m."""
    if _LARGE:
        return _LARGE
    import heapq
    g = json.loads((ROOT / "gis/out/road_graph.json").read_text(encoding="utf-8"))
    adj, clr = {}, {}
    for e in g["edges"]:
        if e["kind"] not in ("primary", "secondary", "tertiary", "residential", "service"):
            continue
        P = e["points"]
        dense = []
        for a, b in zip(P, P[1:]):
            n = max(1, int(math.dist(a, b) // 2))
            dense += [(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) for k in range(n)]
        dense.append(tuple(P[-1]))
        prev = None
        for q in dense:
            q = (round(q[0], 1), round(q[1], 1))
            if q not in clr:
                pt = Point(*q)
                clr[q] = min([BAT[i].distance(pt) + 1.6 for i in TB.query(pt.buffer(10))] or [99.0])    # BAT est tamponné de 1,6 m : on revient au contour réel
            if prev is not None and clr[q] >= min_clear and clr[prev] >= min_clear:
                adj.setdefault(prev, []).append(q)
                adj.setdefault(q, []).append(prev)
            prev = q
    _LARGE.update({"adj": adj, "heapq": heapq})
    return _LARGE


def route_large(a, b):
    """Itinéraire (liste de points x, z) entre deux lieux par les rues larges, ou None si le tracteur ne peut pas y aller."""
    G = _graphe_large()
    adj = G["adj"]
    near = lambda q: min(adj, key=lambda v: math.dist(v, q))
    s, t = near(xz(a)), near(xz(b))
    dist, prev, pq = {s: 0.0}, {}, [(0.0, s)]
    while pq:
        d, u = G["heapq"].heappop(pq)
        if u == t:
            break
        if d > dist[u]:
            continue
        for v in adj[u]:
            nd = d + math.dist(u, v)
            if nd < dist.get(v, 1e18):
                dist[v], prev[v] = nd, u
                G["heapq"].heappush(pq, (nd, v))
    if t not in dist or math.dist(t, xz(b)) > 15:
        return None
    out, u = [t], t
    while u != s:
        u = prev[u]
        out.append(u)
    return out[::-1]


def sur_axe(poi, dx=0, dz=0, label=None):
    """Lieu {poi, off} ramené sur l'axe de la voie carrossable la plus proche (balises de course, véhicules)."""
    from shapely.ops import nearest_points
    px, pz = POIS[poi]["position"]
    q = nearest_points(AXES, Point(px + dx, pz + dz))[0]
    out = {"poi": poi, "off": [round(q.x - px, 1), round(q.y - pz, 1)]}
    if label:
        out["label"] = label
    return out


def sur_route(x, z):
    pt = Point(x, z)
    return any(ROUTES[i].intersects(pt) for i in TR.query(pt))


def libre(x, z):
    pt = Point(x, z)
    return not any(BAT[i].intersects(pt) for i in TB.query(pt)) and not any(EAU[i].intersects(pt) for i in TE.query(pt))


def at(poi, dx=0, dz=0, label=None):
    """Lieu {poi, off} recalé sur un point libre (spirale de 2 m autour du point voulu)."""
    px, pz = POIS[poi]["position"]
    x, z = px + dx, pz + dz
    if not libre(x, z):
        for r in range(2, 60, 2):
            n = max(8, r * 2)
            ok = [(x + math.cos(2 * math.pi * k / n) * r, z + math.sin(2 * math.pi * k / n) * r) for k in range(n)]
            ok = [q for q in ok if libre(*q)]
            if ok:
                x, z = ok[0]
                break
        else:
            raise SystemExit(f"aucun point libre près de {poi} {dx},{dz}")
    out = {"poi": poi, "off": [round(x - px, 1), round(z - pz, 1)]}
    if label:
        out["label"] = label
    return out


GRIDS = {}
for _f in sorted(glob.glob(str(ROOT / "gis/out/tiles/*.json"))):
    _t = json.load(open(_f, encoding="utf-8"))
    GRIDS[(_t["tile"]["x"], _t["tile"]["y"])] = (_t["origin"], _t["size"], _t["ground"]["resolution"], _t["ground"]["heights"])


def sol(x, z):
    """Altitude du terrain (même interpolation que CityBuilder.height_at)."""
    size = 250.0
    key = (int(x // size), int(z // size))
    if key not in GRIDS:
        return 0.0
    (ox, oz), size, res, hs = GRIDS[key]
    step = size / (res - 1)
    gx = min(max((x - ox) / step, 0.0), res - 1.001)
    gz = min(max((z - oz) / step, 0.0), res - 1.001)
    i, j = int(gx), int(gz)
    fx, fz = gx - i, gz - j
    top = hs[j * res + i] * (1 - fx) + hs[j * res + i + 1] * fx
    bot = hs[(j + 1) * res + i] * (1 - fx) + hs[(j + 1) * res + i + 1] * fx
    return top * (1 - fz) + bot * fz


def zone(poi, dx, dz, r=4.4):
    """Centre d'un décor : tout le disque de r mètres est hors bâtiment, hors eau, hors route (largeur du type de voie + 0,5 m) et presque plat (pente < 0,7 m).
    Spirale de 2 m autour du point voulu ; renvoie {poi, off} comme `at`."""
    px, pz = POIS[poi]["position"]
    for rr in range(0, 80, 2):
        n = 1 if rr == 0 else max(8, rr * 2)
        for k in range(n):
            x = px + dx + math.cos(2 * math.pi * k / n) * rr
            z = pz + dz + math.sin(2 * math.pi * k / n) * rr
            pts = [(x, z)] + [(x + math.cos(a * math.pi / 8) * r, z + math.sin(a * math.pi / 8) * r) for a in range(16)] + [(x + math.cos(a * math.pi / 4) * r * 0.5, z + math.sin(a * math.pi / 4) * r * 0.5) for a in range(8)]
            if all(libre(*q) and not sur_route(*q) for q in pts):
                hs = [sol(*q) for q in pts]
                if max(hs) - min(hs) < 0.7:
                    return {"poi": poi, "off": [round(x - px, 1), round(z - pz, 1)]}
    raise SystemExit(f"aucune zone libre de {r} m près de {poi} {dx},{dz}")


def trajet_libre(a, b, marge=1.8):
    """Vrai si le segment a-b (x, z) ne rencontre aucun bâtiment (marge de chaque côté) : un PNJ qui le suit ne traverse pas de mur."""
    ls = LineString([a, b]).buffer(marge)
    return not any(BAT[i].intersects(ls) for i in TB.query(ls)) and not any(EAU[i].intersects(ls) for i in TE.query(ls))


def ligne_libre(poi, longueur, rayon=60, sur_route=True):
    """Segment de `longueur` m, rectiligne, sans bâtiment ni eau, de préférence sur une rue (trajet d'une voiture) ; renvoie (début, fin, milieu) comme lieux.
    Cherche en spirale autour du POI, toutes les 15°."""
    px, pz = POIS[poi]["position"]
    for rr in range(0, rayon, 4):
        for k in range(12 if rr else 1):
            cx = px + math.cos(2 * math.pi * k / 12) * rr
            cz = pz + math.sin(2 * math.pi * k / 12) * rr
            for deg in range(0, 180, 15):
                ux, uz = math.cos(math.radians(deg)), math.sin(math.radians(deg))
                a = (cx - ux * longueur / 2, cz - uz * longueur / 2)
                b = (cx + ux * longueur / 2, cz + uz * longueur / 2)
                if not trajet_libre(a, b):
                    continue
                if sur_route and not all(sur_route_pt(q) for q in (a, (cx, cz), b)):
                    continue
                mk = lambda q: {"poi": poi, "off": [round(q[0] - px, 1), round(q[1] - pz, 1)]}
                return mk(a), mk(b), mk((cx, cz))
    if sur_route:
        return ligne_libre(poi, longueur, rayon, False)
    raise SystemExit(f"aucune ligne libre de {longueur} m près de {poi}")


def sur_route_pt(q):
    return sur_route(*q)


def xz(place):
    px, pz = POIS[place["poi"]]["position"]
    return px + place["off"][0], pz + place["off"][1]


def cap(place, vers):
    """Angle (degrés, rotation Godot autour de Y) pour qu'un objet dont l'avant est -Z regarde `vers`."""
    (ax, az), (bx, bz) = xz(place), xz(vers)
    return round(math.degrees(math.atan2(-(bx - ax), -(bz - az))), 1)


def loc(c, yaw, lx, lz):
    """Point du repère du décor (x à droite, z vers l'arrière ; l'avant est -Z) exprimé en monde, relatif au POI de `c`."""
    a = math.radians(yaw)
    cx, cz = xz(c)
    px, pz = POIS[c["poi"]]["position"]
    return cx + lx * math.cos(a) + lz * math.sin(a) - px, cz - lx * math.sin(a) + lz * math.cos(a) - pz


def stand(poi, dx, dz, vers, **kw):
    """Décor « jury » (auvent, table, jurés assis) tourné vers `vers`. Renvoie (décor, dépôt à l'extrémité gauche de la table, point de présentation face aux jurés)."""
    c = zone(poi, dx, dz)
    yaw = cap(c, at(vers) if isinstance(vers, str) else vers)
    d = {"kind": "jury", "at": c, "yaw": yaw}
    d.update(kw)
    depot = at(poi, *loc(c, yaw, -2.7, -2.6))
    face = at(poi, *loc(c, yaw, 0.0, -2.0))
    return d, depot, face


def ring(poi, n, r, label, k="item", col="#e8a33c", acts=None, phase=0.0, cx=0, cz=0):
    """n objets répartis en cercle autour d'un lieu."""
    out = []
    for i in range(n):
        a = phase + 2 * math.pi * i / n
        it = {"at": at(poi, cx + math.cos(a) * r, cz + math.sin(a) * r), "label": label.format(i + 1), "k": k, "col": col}
        if acts:
            it["act"] = acts[i % len(acts)]
        out.append(it)
    return out


def guard(label, poi, pts, speed=1.5, rng=9.0, cone=70.0, col="#c0392b", phase=0.0):
    return {"label": label, "path": [at(poi, dx, dz) for dx, dz in pts], "speed": speed, "range": rng, "cone": cone, "col": col, "phase": phase}


def pest(label, frm, to="player", speed=2.0, every=10.0, mx=2, effect="mistake", col="#e8c820", total=999, repel=True, **kw):
    d = {"label": label, "from": frm, "to": to, "speed": speed, "every": every, "max": mx, "effect": effect, "col": col, "total": total, "repel": repel}
    d.update(kw)
    return d


def collect(sid, text, items, time, deliver=None, verb="Prendre", need=None, pests=None, log=None, done_log=None, photo=False, inspect=False, verdict=False, solve=None):
    s = {"id": sid, "kind": "collect", "text": text, "items": items, "time": time, "verb": verb}
    if verdict:
        s["verdict"] = True        # après l'examen d'un étendoir, deux touches : coupable / innocent (m20)
    if solve:
        s["solve"] = solve         # accuser la bonne coupable (coupable: true) termine l'étape si assez d'indices sont réunis (m20)
    if photo:
        s["photo"] = True          # les PNJ « photographiés » posent et reçoivent un flash (m18)
    if inspect:
        s["inspect"] = True        # examen d'indice : l'enquêtrice se penche, loupe à l'œil, gros plan (m20)
    if deliver:
        s["deliver"] = deliver
    if need:
        s["need"] = need
    if pests:
        s["pests"] = pests
    if log:
        s["intro_log"] = log
    if done_log:
        s["done_log"] = done_log
    return s


def goto(sid, text, points, time, pests=None, radius=3.6, log=None, drive=False):
    s = {"id": sid, "kind": "goto", "text": text, "points": [{"at": p, "label": p.get("label", "Étape")} for p in points], "time": time, "radius": radius}
    if drive:
        s["drive"] = True       # étape à conduire : on peut monter dans le véhicule de la mission (E)
    if pests:
        s["pests"] = pests
    if log:
        s["intro_log"] = log
    return s


def stealth(sid, text, items, guards, time, goal=None, deliver=None, verb="Prendre", rate=55.0, need=None, log=None, pests=None, victims=None):
    s = {"id": sid, "kind": "stealth", "text": text, "items": items, "guards": guards, "time": time, "verb": verb, "alert_rate": rate}
    if victims:
        s["victims"] = victims      # chaque PNJ visé a un cône de vision (radar) qui balaie, et ne se laisse saisir que par derrière (m14)
    if goal:
        s["goal"] = {"at": goal, "label": goal.get("label", "Sortie")}
    if deliver:
        s["deliver"] = deliver
    if need:
        s["need"] = need
    if log:
        s["intro_log"] = log
    if pests:
        s["pests"] = pests
    return s


def rhythm(sid, text, beats, period, at_place, window=0.32, need_frac=0.6, verb="Au rythme !", time=None, pests=None, log=None, wait_text=None, lead_text=None, start_log=None, lead=None):
    s = {"id": sid, "kind": "rhythm", "text": text, "beats": beats, "period": period, "window": window, "need_frac": need_frac, "at": at_place, "verb": verb}
    if time:
        s["time"] = time
    if pests:
        s["pests"] = pests
    if log:
        s["intro_log"] = log
    if lead:
        s["lead"] = lead                # secondes de décompte avant le premier temps (2,5 par défaut)
    if wait_text:
        s["wait_text"] = wait_text      # consigne tant qu'on n'est pas arrivé sur place
    if lead_text:
        s["lead_text"] = lead_text      # consigne pendant le décompte de départ ({n} = secondes restantes)
    if start_log:
        s["start_log"] = start_log      # message au top départ
    return s


def defend(sid, text, target, pests, need, time, max_leaks=4, verb="Repousser", reach=None, log=None, cow=False):
    s = {"id": sid, "kind": "defend", "text": text, "target": {"label": target[1], **target[0]}, "pests": pests, "need": need, "time": time, "max_leaks": max_leaks, "repel_label": verb}
    if reach:
        s["repel_reach"] = reach
    if cow:
        s["cow"] = True
    if log:
        s["intro_log"] = log
    return s


def takeoff(sid, text, at_place, heading_to, alt=22.0, time=140, radius=5.0, verb="Décoller en formation !", log=None):
    """Étape de décollage (oies) : on rejoint la piste d'envol (`at_place`), E fait décoller tous les joueurs en formation vers `heading_to`."""
    s = {"id": sid, "kind": "takeoff", "text": text, "at": at_place, "heading_to": heading_to, "alt": alt, "time": time, "radius": radius, "verb": verb, "label": "Piste d'envol"}
    if log:
        s["intro_log"] = log
    return s


def bombing(sid, text, target, ammo, need, time, allies=None, cooldown=1.0, verb="Larguer !", log=None):
    """Étape de largage (en vol) : E lâche une salve de fientes (une par oie de la formation) ; `need` impacts dans le rectangle `target` ({at, w, d, yaw, label}) ;
    les poules alliées (`allies`) arrivent à pied et ajoutent chacune `bonus` impact(s)."""
    s = {"id": sid, "kind": "bombing", "text": text, "target": target, "ammo": ammo, "need": need, "time": time, "cooldown": cooldown, "verb": verb}
    if allies:
        s["allies"] = allies
    if log:
        s["intro_log"] = log
    return s


def chase(sid, text, runners, need, time, speed=3.0, area=None, verb="Attraper", catch_text=None, log=None):
    s = {"id": sid, "kind": "chase", "text": text, "runners": runners, "need": need, "time": time, "speed": speed, "verb": verb}
    if area:
        s["area"] = area
    if catch_text:
        s["catch_text"] = catch_text
    if log:
        s["intro_log"] = log
    return s


def shoot(sid, text, path, aim, label, need, ammo, time, speed=4.5, radius=3.4, verb="Tirer", hit_text="Touché !", log=None, station=None, shape=None, col=None):
    s = {"id": sid, "kind": "shoot", "text": text, "path": path, "aim": aim, "label": label, "need": need, "ammo": ammo, "time": time, "speed": speed, "radius": radius, "verb": verb, "hit_text": hit_text}
    if station:
        s["station"] = station      # la fronde : on tire depuis cet endroit (à moins de 5,5 m)
    if shape:
        s["shape"] = shape          # modèle de la cible mobile (« voiture »)
    if col:
        s["col"] = col
    if log:
        s["intro_log"] = log
    return s


MEDALS_STD = {"gold": {"mistakes": 0, "time": 0.65}, "silver": {"mistakes": 2}, "bronze": {"win": True}}

# Chaque mission : clé, slug, titre, sous-titre néon, héros, résumé, rôles, étapes, nombre d'erreurs max, lignes (intro/done/failed : (poi, cam, regard, qui, texte)), répliques.
M = []


def add(**kw):
    kw.setdefault("medals", MEDALS_STD)
    kw.setdefault("max_mistakes", 4)
    kw.setdefault("reputation", {"campagne": 1})
    M.append(kw)


JURY, JURY_DEPOT, JURY_FACE = stand("place_fete", 10, 0, "stock_fromage_2", jures=[{"nom": "Josette", "col": "#c0392b"}, {"nom": "Tonton Raymond", "col": "#2e86c1"}, {"nom": "Mémé Odette", "col": "#8e44ad"}],
                                    titre="FOIRE AUX FROMAGES")

add(key="m10", slug="foire_aux_fromages", title="La foire aux fromages", sub="coulants, mais pas trop", hero="gege",
    summary="La foire ouvre à 14 h et la fromagerie est en panne de froid : rapatrier cinq camemberts jusqu'au stand du jury sans les laisser couler, pendant qu'un espion breton veut les « goûter pour vérifier ».",
    roles=["porteur", "guetteur"], spawn=at("stock_fromage_2", 3, 6), decor=[JURY],
    stages=[
        collect("fromages", "Rapportez les camemberts au stand du jury avant qu'ils ne coulent", ring("stock_fromage_2", 5, 12, "Camembert n°{}", col="#f1e3a1"), 420,
                deliver={"at": JURY_DEPOT, "label": "Plateau du jury", "what": "Camembert"}, verb="Prendre",
                pests=[pest("Espion breton", at("debarquement_bretons", -10, 5), speed=2.1, every=18, mx=1, col="#e8c820", hit_text="L'espion goûte un camembert « pour vérifier » !", repel_text="L'espion repart, vexé, avec un peu de croûte.",
                            only_carrying=True, empty_text="L'espion renifle vos mains vides et repart bredouille.")],
                log="Le jury ouvre dans sept minutes. Gare à l'espion en ciré jaune."),
        goto("jury", "Présentez-vous devant le jury, assis sous l'auvent", [dict(JURY_FACE, label="Jury de la foire")], 40, radius=1.8),
    ],
    intro=[("stock_fromage_2", (-14, 8, 16), (0, 1.5, 0), "Gégé", "Un camembert, c'est comme un secret : plus on le secoue, plus ça se répand."),
           ("place_fete", (-12, 6, 14), (0, 2, 0), "Le speaker du stade", "La foire aux fromages ouvre dans sept minutes. Le jury a faim."),
           ("debarquement_bretons", (-10, 5, 14), (0, 1.5, 0), "Ginette", "Regarde, là-bas, un ciré jaune. Les Bretons nous ont envoyé un espion.")],
    done=[("place_fete", (-12, 6, 14), (0, 2, 0), "Josette", "Cœur coulant, croûte fleurie : première place pour Gégé !"), ("place_fete", (14, 5, 10), (0, 2, 0), "Gégé", "Je ne le dis pas souvent, mais là, j'ai mérité ma tartine.")],
    failed=[("place_fete", (-12, 6, 14), (0, 2, 0), "Josette", "Ce jury est mou, comme les camemberts. Recommençons demain."), ("place_fete", (14, 5, 10), (0, 2, 0), "Gégé", "Un camembert ne se bouscule pas. J'aurais dû prendre la brouette.")],
    lines={"intro": [("Gégé", "Dix camemberts pour le jury, et la fromagerie qui tombe en panne de froid. Pile le bon jour."), ("Ginette", "Dépêche-toi, ils coulent déjà.")],
           "fromages": [("Paulo", "Alerte fromages : cinq camemberts à rapatrier. Évitez les secousses et les Bretons."), ("Gégé", "On les porte comme des œufs. Des œufs qui sentent.")],
           "oups": [("Gégé", "Mon camembert ! Il se répand !")], "repel": [("Gégé", "Ouste, l'espion ! Ici, on goûte en dernier.")],
           "item": [("Gégé", "Un de plus.")], "catch": [("Gégé", "Pris.")], "hit": [("Gégé", "Touché !")],
           "jury": [("Josette", "Voyons voir ça de près. Du nez d'abord, de la bouche ensuite.")],
           "done": [("Josette", "Cœur coulant, croûte fleurie. Gégé gagne la foire.")], "failed": [("Josette", "Trop mou. Même le chien n'en veut pas.")]})

# --- Mission 11 : course de tracteurs sur un CIRCUIT DE MOTOCROSS BOUEUX (boucle de ~300 m, deux tours, départ de front sur quatre couloirs) --------------
# Le circuit est une boucle fermée posée dans un rectangle libre (ni bâtiment, route, eau, forêt, arbre ni lieu de mission ; trouvé par tools/champ_course.py).
# Le relief (bosses, grosse bosse, ornières, flaques, virages relevés) et les bottes de paille sont construits dans le jeu (game/scripts/world/mud_track.gd)
# d'après `race.circuit` ; ici on ne décrit que l'axe et les repères, en abscisse curviligne s (m, 0 = ligne de départ) et décalage lat (m, + = intérieur).
CHAMP = {"centre": (1343.57, 2172.2), "deg": 15.0, "longueur": 150.0, "largeur": 64.0}
_cx, _cz = CHAMP["centre"]
_ux, _uz = math.cos(math.radians(CHAMP["deg"])), math.sin(math.radians(CHAMP["deg"]))
_nx, _nz = -_uz, _ux                                                                       # même convention que le moteur : normale = (-dir.z, dir.x)
# Points de contrôle (t le long du rectangle, l en travers) : ligne droite des bosses en bas, épingle relevée à droite, retour par une chicane, épingle à gauche.
_CTRL = [(-30, -21), (10, -21), (42, -20), (58, -12), (62, 2), (54, 15), (38, 21), (22, 16), (8, 9), (-8, 9), (-24, 17), (-42, 21), (-57, 14), (-62, 0), (-56, -14), (-44, -20)]
HW = 6.0                                                                                   # demi-largeur roulable (12 m : quatre tracteurs de front)
LANES = [-4.2, -1.4, 1.4, 4.2]


def _loc(t, l):
    return (_cx + _ux * t + _nx * l, _cz + _uz * t + _nz * l)


def _catmull(p0, p1, p2, p3, t):
    t2, t3 = t * t, t * t * t
    return tuple(0.5 * (2 * p1[i] + (-p0[i] + p2[i]) * t + (2 * p0[i] - 5 * p1[i] + 4 * p2[i] - p3[i]) * t2 + (-p0[i] + 3 * p1[i] - 3 * p2[i] + p3[i]) * t3) for i in range(2))


def _boucle():
    n = len(_CTRL)
    pts = [_catmull(_CTRL[i - 1], _CTRL[i], _CTRL[(i + 1) % n], _CTRL[(i + 2) % n], k / 24.0) for i in range(n) for k in range(24)]
    k0 = min(range(len(pts)), key=lambda k: math.dist(pts[k], (-18.0, -21.0)))           # ligne de départ : sur la ligne droite du bas, 12 m après la sortie d'épingle
    pts = pts[k0:] + pts[:k0]
    return [tuple(round(v, 2) for v in _loc(*q)) for q in pts]


BOUCLE = _boucle()
_CUM = [0.0]
for _i in range(1, len(BOUCLE) + 1):
    _CUM.append(_CUM[-1] + math.dist(BOUCLE[_i - 1], BOUCLE[_i % len(BOUCLE)]))
TOUR = _CUM[-1]


def pt_piste(s, lat=0.0):
    """Point (x, z) du circuit à l'abscisse s (m, bouclée) et au décalage lat (m, + = intérieur)."""
    s %= TOUR
    i = max(k for k in range(len(BOUCLE)) if _CUM[k] <= s)
    a, b = BOUCLE[i], BOUCLE[(i + 1) % len(BOUCLE)]
    seg = _CUM[i + 1] - _CUM[i]
    u = (s - _CUM[i]) / seg
    dx, dz = (b[0] - a[0]) / seg, (b[1] - a[1]) / seg
    return (a[0] + (b[0] - a[0]) * u - dz * lat, a[1] + (b[1] - a[1]) * u + dx * lat)


def s_de(t, l):
    """Abscisse du circuit la plus proche d'un point (t, l) du rectangle."""
    q = _loc(t, l)
    return min((s * 0.5 for s in range(int(TOUR * 2))), key=lambda s: math.dist(pt_piste(s), q))


def at_xy(q, label=None):
    """Lieu {poi, off} d'un point du monde, rattaché au lieu le plus proche (sans recalage : le champ est libre)."""
    pid = min((i for i in POIS if i != "colline_lanternes"), key=lambda i: math.dist(POIS[i]["position"], q))      # la colline est réservée à la mission 13
    px, pz = POIS[pid]["position"]
    out = {"poi": pid, "off": [round(q[0] - px, 1), round(q[1] - pz, 1)]}
    if label:
        out["label"] = label
    return out


def plan_piste(s_cam, lat_cam, h_cam, s_look, lat_look, h_look):
    """Plan de cinématique sur le circuit : caméra et point visé donnés en (s, lat), exprimés en décalages du lieu d'ancrage."""
    pid = TRACTEUR["poi"]
    px, pz = POIS[pid]["position"]
    c, l = pt_piste(s_cam, lat_cam), pt_piste(s_look, lat_look)
    return pid, (round(c[0] - px, 1), h_cam, round(c[1] - pz, 1)), (round(l[0] - px, 1), h_look, round(l[1] - pz, 1))


TOURS = 2
S_BOSSES = (18.0, 50.0)
S_SAUT = s_de(28.0, 19.0)
S_CHICANE = s_de(0.0, 9.0)
FLAQUES = [[8.0, 1.5, 3.4, 2.4], [round(S_CHICANE, 1), 0.0, 3.8, 2.6], [round(s_de(-33.0, 20.5), 1), 1.8, 3.2, 2.3]]
CIRCUIT = {"width": 2 * HW, "bank_h": 2.1,
           "bumps": [[S_BOSSES[0], S_BOSSES[1], 0.55, 6.5]],
           "jumps": [[round(S_SAUT, 1), 13.0, 1.0]],
           "puddles": FLAQUES,
           "gaps": [[round(TOUR - 10.0, 1), round(TOUR - 2.0, 1), -1]],          # entrée du paddock, côté extérieur, derrière la grille
           "features": [{"kind": "virage", "s": round(s_de(62.0, 2.0), 1), "side": -1}, {"kind": "bosses", "s": 30.0}, {"kind": "saut", "s": round(S_SAUT, 1)},
                        {"kind": "flaque", "s": FLAQUES[0][0], "lat": FLAQUES[0][1]}, {"kind": "chicane", "s": round(S_CHICANE, 1)}]}
TRACTEUR = at_xy(pt_piste(0.0, LANES[2]))
SPAWN_M11 = at_xy(pt_piste(TOUR - 3.5, LANES[2] + 1.4))                                # derrière la grille, à portée du tracteur (monter : 4,5 m)
_PORTES_S = [TOUR * 0.25, TOUR * 0.5, TOUR * 0.75, TOUR]
BOTTES = []
for _lap in range(TOURS):
    for _k, _s in enumerate(_PORTES_S):
        fin = _k == 3
        lab = ("Arrivée" if _lap == TOURS - 1 else "Ligne (tour %d)" % (_lap + 1)) if fin else "Tour %d · porte n°%d" % (_lap + 1, _k + 1)
        BOTTES.append(at_xy(pt_piste(_s % TOUR, 0.0), lab))
LEGS = []
_prev = 0.0
for _lap in range(TOURS):
    for _s in _PORTES_S:
        s1 = _lap * TOUR + _s
        LEGS.append([list(pt_piste(x, 0.8)) for x in [_prev + (s1 - _prev) * k / max(int((s1 - _prev) / 6.0), 1) for k in range(1, max(int((s1 - _prev) / 6.0), 1) + 1)]])
        _prev = s1
(ROOT / "qa/playtest/m11_route.json").write_text(json.dumps({"legs": [[[round(v, 1) for v in p] for p in l] for l in LEGS], "longueur_m": round(TOUR * TOURS)}) + "\n", encoding="utf-8")
RACE = {"route": [[round(x, 1), round(z, 1)] for x, z in BOUCLE], "laps": TOURS, "circuit": CIRCUIT,
        "rivals": [{"label": "Dylan (turbo à purin)", "col": "#f1c40f", "speed": 6.2, "s0": 0, "lat": LANES[1], "stall_at": 0.5, "stall": 12},
                   {"label": "Josette", "col": "#e84393", "speed": 5.7, "s0": 0, "lat": LANES[0]},
                   {"label": "M. Lepommier", "col": "#27ae60", "speed": 5.1, "s0": 0, "lat": LANES[3]}]}

add(key="m11", slug="course_de_tracteurs", title="Course de tracteurs", sub="à 8 à l'heure", hero="gege",
    summary="Le concours de tracteurs de la foire récompense la précision, pas la vitesse. Dylan a truqué le sien (turbo à purin) : il faut gagner, sur un circuit de motocross plein de boue, la course contre trois rivaux, sans écraser de poule.",
    roles=["pilote", "supporter"], spawn=SPAWN_M11,
    medals={"gold": {"mistakes": 0, "time": 0.65, "place": 1}, "silver": {"mistakes": 2, "place": 3}, "bronze": {"win": True}},
    vehicle={"kind": "tractor", "at": TRACTEUR, "yaw": cap(TRACTEUR, at_xy(pt_piste(12.0, LANES[2]))), "label": "Tracteur de la foire"},
    stages=[
        dict(goto("course", "Motocross de tracteurs dans la boue : deux tours de circuit, les portes dans l'ordre, et la ligne avant les autres", BOTTES, 240, drive=True, radius=9.0,
             log="Quatre tracteurs de front sur la ligne, un circuit de boue devant : montez dans le vôtre (E), deux tours, portes dans l'ordre. Ça glisse, les flaques freinent, et Dylan a son turbo à purin.",
             pests=[pest("Poule de Ginette", at_xy(pt_piste(TOUR - 6.0, -14.0)), speed=1.7, every=16, mx=1, col="#f4f0e6", shape="poule", touch=1.2, hit_text="Une poule écrasée ! L'Inspectrice grimace.", repel_text="La poule s'écarte, outrée.")]), race=RACE),
    ],
    intro=[(*plan_piste(-10, 12, 4.0, 0, LANES[1], 1.6), "Dylan", "Mon tracteur, il a un moteur de Ferrari. Enfin, le moteur de la tondeuse d'une Ferrari."),
           (*plan_piste(-7, -12, 3.5, 0, LANES[2], 1.8), "Gégé", "Quatre de front dans la boue, comme à la foire. On n'est pas là pour aller vite. On est là pour aller bien."),
           (*plan_piste(22, 13, 4.5, 10, 0.0, 1.5), "Inspectrice Hautefeuille", "Propreté, sourire, et zéro poule écrasée. Avec toute cette boue, je note surtout le sourire.")],
    done=[(*plan_piste(12, 13, 4.0, 0, 0.0, 1.6), "Inspectrice Hautefeuille", "Un sans-faute. Je le dirai à Dylan avec tact."), (*plan_piste(-8, -12, 4.0, 4, LANES[1], 1.8), "Dylan", "Le turbo à purin avait un défaut. Il sentait trop fort pour gagner.")],
    failed=[(*plan_piste(12, 13, 4.0, 0, 0.0, 1.6), "Dylan", "Mon tracteur a gagné. Ne me remerciez pas, je suis déjà ému."), (*plan_piste(-8, -12, 4.0, 4, LANES[1], 1.8), "Gégé", "On s'est fait battre par un turbo à purin. Ça, c'est dur.")],
    lines={"intro": [("Dylan", "Pas de vitesse, de la précision ! Moi je suis précis comme un cabri sur un trampoline."), ("Gégé", "Huit à l'heure, on a le temps de voir les poules.")],
           "course": [("Gégé", "Ça glisse comme un camembert au soleil. On lève le pied dans les flaques et on garde le sourire.")],
           "oups": [("Inspectrice Hautefeuille", "Une poule, monsieur. Une.")], "repel": [("Gégé", "Pousse-toi, la poule, c'est un concours officiel.")],
           "item": [("Gégé", "Balise validée.")], "catch": [("Gégé", "Hop.")], "hit": [("Gégé", "Hop.")],
           "done": [("Inspectrice Hautefeuille", "Un sans-faute. Je suis presque émue.")], "failed": [("Dylan", "Mon tracteur a gagné. Quelle surprise.")]})

add(key="m12", slug="inspectrice_debarque", title="L'Inspectrice débarque", sub="chut", hero="ginette",
    summary="L'Inspectrice Hautefeuille visite Frouch. Il faut lui faire visiter le village sans qu'elle voie l'alambic clandestin de Gégé ni les oies dans la cuisine du café : on cache tout, puis on la conduit à la mairie.",
    roles=["guide", "guetteur"], spawn=at("mairie", -10, 8),
    stages=[
        stealth("cacher", "Cachez l'alambic et les oies sans que l'Inspectrice vous voie",
                [{"at": at("cave_gege", 5, 8), "label": "Alambic de Gégé", "k": "item", "col": "#b87333", "act": "Alambic planqué sous une bâche."},
                 {"at": at("fete_pomme", -8, 8), "label": "Oie dans la cuisine", "k": "item", "col": "#f4f0e6", "act": "L'oie est partie bouder dans le jardin."},
                 {"at": at("comite_fetes", 12, 4), "label": "Fût de calva", "k": "item", "col": "#8b5a2b", "act": "Fût déplacé « pour le nettoyage »."},
                 {"at": at("eglise", -14, 6), "label": "Oie dans le café", "k": "item", "col": "#f4f0e6", "act": "Oie rangée derrière le comptoir."}],
                [guard("Inspectrice Hautefeuille", "mairie", [(-20, 30), (0, -10), (20, -40)], speed=1.5, rng=11, cone=80, col="#2c3e50"),
                 guard("Adjoint de l'Inspectrice", "cave_gege", [(-10, 0), (14, -6)], speed=1.2, rng=8, cone=60, col="#34495e", phase=6)],
                360, goal=at("mairie", 5, 14, "Mairie"), verb="Cacher", rate=48,
                log="Elle arrive par la rue. Cachez tout ce qui sent le calva ou la plume."),
    ],
    intro=[("mairie", (-16, 8, 18), (0, 2, 0), "Inspectrice Hautefeuille", "Je viens contrôler les conditions de conservation du calva. Entièrement par hasard."),
           ("cave_gege", (-10, 5, 12), (0, 1.5, 0), "Gégé", "Il y a un alambic dans ma cave. Qui a dit qu'il fallait le cacher ?"),
           ("fete_pomme", (12, 5, 14), (0, 1.5, 0), "Ginette", "Et il y a des oies dans la cuisine du café. Chut.")],
    done=[("mairie", (-16, 8, 18), (0, 2, 0), "Inspectrice Hautefeuille", "Tout est en ordre. C'est suspect, mais c'est en ordre."), ("cave_gege", (12, 5, 12), (0, 1.5, 0), "Gégé", "Jamais vu de cave aussi propre. Même moi, je ne la reconnais plus.")],
    failed=[("mairie", (-16, 8, 18), (0, 2, 0), "Inspectrice Hautefeuille", "Une oie. Dans la cuisine. Avec un tablier."), ("cave_gege", (12, 5, 12), (0, 1.5, 0), "Ginette", "Elle voulait juste aider.")],
    lines={"intro": [("Ginette", "L'Inspectrice arrive. Cachez l'alambic, cachez les oies, cachez Gégé."), ("Gégé", "Je suis très caché. C'est juste moi qui dépasse.")],
           "cacher": [("Paulo", "Inspectrice en approche : cône de vision large. Restez derrière les murs !")],
           "oups": [("Inspectrice Hautefeuille", "Pardon ? Qu'est-ce que c'est que ce bruit de cloche ?")], "repel": [("Ginette", "Rien à voir, madame.")],
           "item": [("Ginette", "Planqué. Ni vu ni connu.")], "catch": [("Ginette", "Voilà.")], "hit": [("Ginette", "Voilà.")],
           "done": [("Inspectrice Hautefeuille", "Tout est en ordre. C'est suspect, mais en ordre.")], "failed": [("Inspectrice Hautefeuille", "Une oie avec un tablier. Je note.")]})

add(key="m13", slug="nuit_des_lanternes", title="La nuit des lanternes", sub="douce et lumineuse", hero="ginette",
    hour={"from": 18.9, "to": 21.9, "span": 420.0},          # la mission commence au crépuscule ; la nuit tombe pendant qu'on allume les lanternes
    summary="Soirée de clôture : allumer six lanternes dans les champs, loin des maisons, monter sur la vraie colline au bout du sentier, puis lancer le feu d'artifice au rythme de la musique. Une mission calme, avec un petit mystère : qui a allumé une lanterne avant l'heure ?",
    roles=["allumeur", "artificier"], spawn=at("eglise", 0, 12), medals={"gold": {"mistakes": 0, "time": 0.85}, "silver": {"mistakes": 3}, "bronze": {"win": True}}, max_mistakes=9,
    stages=[
        collect("lanternes", "Allumez les six lanternes des champs", [
            {"at": at("colline_lanternes", 41.9, 53.6), "label": "Lanterne du sentier", "k": "item", "shape": "lanterne", "col": "#ffcf5a", "act": "Lanterne allumée. Elle était déjà tiède. Étrange."},
            {"at": at("colline_lanternes", -33.4, 39.8), "label": "Lanterne du champ de blé", "k": "item", "shape": "lanterne", "col": "#ffcf5a", "act": "Lanterne allumée. Une trace de graisse de cuisine sur le verre : quelqu'un a mangé ici."},
            {"at": at("colline_lanternes", -43.1, -29.1), "label": "Lanterne du pré", "k": "item", "shape": "lanterne", "col": "#ffcf5a", "act": "Lanterne allumée. Ça sent le calva. Évidemment."},
            {"at": at("colline_lanternes", 38.0, -56.4), "label": "Lanterne du verger", "k": "item", "shape": "lanterne", "col": "#ffcf5a", "act": "Lanterne allumée. Du jus de pomme sur la mèche : Gégé est passé par là."},
            {"at": at("colline_lanternes", 55.9, 3.9), "label": "Lanterne de la haie", "k": "item", "shape": "lanterne", "col": "#ffcf5a", "act": "Lanterne allumée. Une empreinte de bottes de mémé, très loin du village."},
            {"at": at("colline_lanternes", 0.0, 24.0), "label": "Lanterne du flanc de colline", "k": "item", "shape": "lanterne", "col": "#ffcf5a", "act": "Lanterne allumée. La coupable : Mémé Odette, qui voulait « vérifier »."}], 420, verb="Allumer",
            log="La nuit tombe. Allumez chaque lanterne et gardez l'oreille ouverte : l'une d'elles était déjà tiède."),
        goto("colline", "Montez au sommet de la colline", [at("colline_lanternes", 0, 0, "Sommet de la colline")], 120),
        rhythm("feu", "Feu d'artifice : lancez les fusées au tempo (E)", 10, 1.3, at("colline_lanternes", 0, 0), window=0.45, need_frac=0.5, verb="Lancer"),
    ],
    intro=[("eglise", (-14, 6, 18), (0, 3, 0), "Ginette", "Ce soir, on lâche les lanternes. Doucement. Joliment. Sans Gégé."),
           ("colline_lanternes", (14, 6, 16), (0, 2, 0), "Mémé Odette", "On dit toujours que c'est le dernier soir de l'été. Moi je dis que c'est le premier du suivant."),
           ("colline_lanternes", (-12, 6, 14), (0, 3, 0), "Ginette", "Quelqu'un a déjà allumé une lanterne. Je mène l'enquête, doucement.")],
    done=[("colline_lanternes", (-14, 6, 18), (0, 3, 0), "Mémé Odette", "Que c'est beau. Et je n'ai allumé qu'une seule lanterne en avance."), ("colline_lanternes", (16, 5, 14), (0, 3, 0), "Ginette", "Fin de saison. Bonne nuit, Frouch.")],
    failed=[("colline_lanternes", (-14, 6, 18), (0, 3, 0), "Ginette", "Les lanternes sont éteintes. On les rallumera demain."), ("colline_lanternes", (16, 5, 14), (0, 3, 0), "Mémé Odette", "Demain, c'est très bien aussi.")],
    lines={"intro": [("Ginette", "Ce soir, on est calmes. Pas de calva, pas de cris."), ("Gégé", "Je ne dis rien, mais je pense très fort.")],
           "lanternes": [("Ginette", "Six lanternes à allumer. Et une qui l'était déjà. Ça m'intrigue.")], "colline": [("Ginette", "Montons sur la colline. On verra toutes les lumières.")],
           "feu": [("Paulo", "Feu d'artifice dans trois, deux, un. Au rythme !")],
           "oups": [("Ginette", "Oups, pas grave.")], "repel": [("Ginette", "Pas ce soir.")], "item": [("Ginette", "Allumée.")], "catch": [("Ginette", "Voilà.")], "hit": [("Ginette", "Voilà.")],
           "done": [("Mémé Odette", "Que c'est beau. Je n'en avais allumé qu'une, promis.")], "failed": [("Ginette", "On rallumera demain.")]})

add(key="m14", slug="tir_de_slip", title="Le tir de slip", sub="discrètement", hero="kevin",
    summary="La kermesse bat son plein. Kévin a parié avec Dylan qu'il pouvait « remonter » le slip de cinq personnes sans se faire repérer. Slapstick pur : un « OUILLE ! », un petit bond, et tout le monde finit par en rire au repas du soir.",
    roles=["farceur", "guetteur"], spawn=at("place_fete", -16, 14), max_mistakes=3,
    stages=[
        stealth("tirs", "Remontez le slip de cinq personnes : approchez-les par derrière, hors de leur cône de vision (touche E)",
                # `face` : cap de base (degrés, 0 = +Z) ; chacun regarde vers le centre de la fête et balaie du regard autour.
                [{"at": at("place_fete", -8, -6), "label": "Père Bernard", "k": "npc", "col": "#7a6f55", "face": 53, "act": "Père Bernard : « OUILLE ! » (il en rira ce soir)."},
                 {"at": at("place_fete", 10, -10), "label": "Josette", "k": "npc", "col": "#a05a8c", "face": -45, "act": "Josette : « OUILLE ! » Petit bond, grand sourire."},
                 {"at": at("place_fete", 14, 6), "label": "Le gendarme", "k": "npc", "col": "#2c4a7a", "face": -113, "act": "Le gendarme : « OUILLE ! » Il fait semblant de n'avoir rien senti."},
                 {"at": at("place_fete", -14, 10), "label": "Mme Hubert", "k": "npc", "col": "#6b9a5a", "face": 126, "act": "Mme Hubert : « OUILLE ! » Elle a reconnu Kévin, elle rira plus tard."},
                 {"at": at("place_fete", 2, 14), "label": "Tonton Gégé", "k": "npc", "col": "#8b5a2b", "face": -172, "act": "Gégé : « OUILLE ! » Puis : « Bien joué, mon grand. »"}],
                [guard("Témoin n°1", "place_fete", [(-14, -2), (6, -4), (12, 12)], speed=1.3, rng=9, cone=64, col="#c0392b"),
                 guard("Témoin n°2", "place_fete", [(12, -6), (-6, 12), (-12, -8)], speed=1.1, rng=9, cone=64, col="#c0392b", phase=9)], 300, verb="Remonter le slip de", rate=50,
                victims={"range": 6.0, "cone": 80, "sweep": 100, "period": 9.0, "rate": 40, "rear": 140, "front_alert": 35,
                         "front_text": "{nom} vous voit venir : passez par derrière !"},
                log="Chaque victime surveille devant elle (cône jaune au sol) : on ne remonte un slip que par derrière."),
    ],
    intro=[("place_fete", (-14, 6, 18), (0, 2, 0), "Kévin", "Cinq slips, cinq personnes, zéro témoin. Pari tenu."),
           ("place_fete", (14, 5, 16), (0, 2, 0), "Dylan", "Je prends les paris. Mais je ne regarde pas : c'est une affaire entre adultes consentants."),
           ("place_fete", (-10, 5, 14), (0, 2, 0), "Ginette", "Et au repas du soir, tout le monde en rira. Ça, c'est la règle de Frouch.")],
    done=[("place_fete", (-14, 6, 18), (0, 2, 0), "Kévin", "Cinq sur cinq. J'ai gagné mon pari. Et mes ennuis commencent."), ("place_fete", (14, 5, 16), (0, 2, 0), "Dylan", "Impressionnant. Je ne l'avouerai jamais.")],
    failed=[("place_fete", (-14, 6, 18), (0, 2, 0), "Le gendarme", "Jeune homme, on ne tire pas sur le slip des gens. Même pour un pari."), ("place_fete", (14, 5, 16), (0, 2, 0), "Kévin", "Au moins, j'ai eu des applaudissements.")],
    lines={"intro": [("Kévin", "Cinq slips à remonter. Sans me faire repérer. Facile."), ("Ginette", "Facile, il dit.")],
           "tirs": [("Paulo", "Attention, deux témoins sur la place. Cône de vision rouge au sol.")],
           "oups": [("Gendarme", "Jeune homme, qu'est-ce que vous faites derrière ce monsieur ?")], "repel": [("Kévin", "Rien du tout.")],
           "item": [("Kévin", "Un de plus. OUILLE, c'était beau.")], "catch": [("Kévin", "Voilà.")], "hit": [("Kévin", "Voilà.")],
           "done": [("Dylan", "Cinq sur cinq. Je suis presque fier de toi.")], "failed": [("Gendarme", "Même pour un pari, on ne fait pas ça.")]})

add(key="m15", slug="splinter_tuning", title="Splinter Tuning", sub="discrétion garantie", hero="kevin",
    summary="La Cindy sortira avec celui qui aura la plus belle voiture. Dylan vient de monter un kit complet : l'équipe prépare un casse de nuit, quatre pièces à récupérer dans sa cour surveillée, puis à planquer au garage de Kévin.",
    roles=["infiltré", "guetteur", "chauffeur"], spawn=at("garage_kevin", 20, -12), max_mistakes=2, medals={"gold": {"mistakes": 0, "time": 0.7}, "silver": {"mistakes": 1}, "bronze": {"win": True}},
    stages=[
        stealth("casse", "Récupérez les quatre pièces dans la cour de Dylan et planquez-les au garage de Kévin",
                [{"at": at("cour_dylan", -6, -4), "label": "Jantes chromées", "k": "item", "shape": "jantes", "col": "#c0c7d0"},
                 {"at": at("cour_dylan", 7, -3), "label": "Aileron", "k": "item", "shape": "aileron", "col": "#e04040"},
                 {"at": at("cour_dylan", -4, 8), "label": "Pot d'échappement", "k": "item", "shape": "pot", "col": "#8a8f98"},
                 {"at": at("cour_dylan", 8, 7), "label": "Néons de caisse", "k": "item", "shape": "neons", "col": "#40e0ff"}],
                [guard("Dylan (en robe de chambre)", "cour_dylan", [(-10, 0), (10, 0)], speed=1.2, rng=10, cone=70, col="#8e44ad"),
                 guard("Le chien (a des opinions)", "cour_dylan", [(0, -9), (0, 11), (12, 6)], speed=2.6, rng=7, cone=110, col="#7f5a3a", phase=5),
                 guard("Voisin insomniaque", "cour_dylan", [(-14, 12), (14, 14)], speed=0.9, rng=9, cone=50, col="#16a085", phase=3)],
                630, deliver={"at": at("garage_kevin", 0, 14), "label": "Garage de Kévin", "what": "Pièce"}, verb="Voler", rate=62,
                log="Quatre pièces dans la cour de Dylan. Le chien a des opinions, le voisin ne dort pas."),
    ],
    intro=[("cour_dylan", (-18, 8, 22), (0, 2, 0), "Kévin", "La Cindy sortira avec celui qui aura la plus belle bagnole. Dylan a déjà monté son kit."),
           ("cour_dylan", (14, 6, 16), (0, 1.5, 0), "Gégé", "Je suis en pyjama et j'ai un seau. Je suis prêt."),
           ("garage_kevin", (-12, 6, 16), (0, 2, 0), "Ginette", "Quatre pièces. Un chien. Zéro bruit. On y va.")],
    done=[("garage_kevin", (-12, 6, 16), (0, 2, 0), "Kévin", "Mission accomplie. Ma Fusée va faire pâlir la Sapristi GT."), ("garage_kevin", (14, 5, 14), (0, 2, 0), "Dylan", "Qui a volé mes jantes ? Je veux dire : qui a bien pu s'en servir ?")],
    failed=[("cour_dylan", (-18, 8, 22), (0, 2, 0), "Dylan", "Le chien vous a vus. Moi aussi. Tout le monde m'a vu vous voir."), ("cour_dylan", (14, 6, 16), (0, 1.5, 0), "Kévin", "On a des opinions, nous aussi.")],
    lines={"intro": [("Kévin", "On entre, on prend, on sort. Quatre pièces, chacun son rôle."), ("Gégé", "Moi je garde le seau.")],
           "casse": [("Paulo", "Dylan en robe de chambre côté nord, le chien est rapide, le voisin lit son journal en regardant la fenêtre.")],
           "oups": [("Dylan", "Qui est là ? Je sens une odeur de calva !")], "repel": [("Kévin", "Chut.")],
           "item": [("Kévin", "Une pièce. Trois à aller.")], "catch": [("Kévin", "Voilà.")], "hit": [("Kévin", "Voilà.")],
           "done": [("Kévin", "Ma Fusée est prête. La Cindy, tu vas voir.")], "failed": [("Dylan", "Le chien vous a vus. Il a des opinions.")]})

add(key="m16", slug="dylan_veut_ses_pieces", title="Dylan veut ses pièces", sub="la vache de Kévin", hero="kevin",
    summary="Dylan a compris qui a vidé sa cour. Avec toute sa bande, il vient de nuit reprendre ses pièces. Kévin n'a qu'une défense : Marguerite, la vache de la ferme voisine, sur son tracteur-remorque. Vise les voleurs, lève la queue et laisse parler la nature, en rythme.",
    roles=["tireur", "guetteur"], spawn=at("garage_kevin", 6, 10), max_mistakes=5,
    stages=[
        defend("voleurs", "Repoussez les voleurs de Dylan avant qu'ils n'atteignent le garage", (at("garage_kevin", 0, 6), "Garage de Kévin"),
               [pest("Voleur de Dylan", at("garage_kevin", 39, 50), to=at("garage_kevin", 0, 6), speed=2.5, every=5, mx=4, effect="leak", total=9, col="#8e44ad",
                     leak_text="Un voleur repart avec une pièce !", repel_text="Marguerite a parlé : le voleur fuit en se bouchant le nez !")],
               need=7, time=150, max_leaks=2, verb="Lever la queue de Marguerite", reach=14.0, cow=True,
               log="Marguerite est en position sur le tracteur-remorque. Une seule touche pour lever la queue : E."),
        dict(rhythm("salve", "Salve finale : rejoignez Marguerite (balise jaune), puis E à chaque « TOP ! » de la jauge Tempo", 12, 0.7, at("garage_kevin", 0, 6), need_frac=0.55, verb="Queue ! (au TOP)",
                    log="Les voleurs ont fui chez Dylan. Dernière étape, la salve finale : rejoignez Marguerite (balise jaune)."),
             start_log="Marguerite est prête : E à chaque « TOP ! » de la jauge Tempo. Il faut 7 coups au bon moment sur 12."),
    ],
    intro=[("cour_dylan", (-18, 8, 22), (0, 2, 0), "Dylan", "Mes jantes... mon aileron... mes néons... mon pot. Tout a disparu cette nuit. Même le chien n'a rien dit."),
           ("cour_dylan", (14, 6, 16), (0, 1.5, 0), "Dylan", "Qui peut bien en vouloir à ma Sapristi GT ? Personne n'ose, dans ce village. Personne. À part..."),
           ("cour_dylan", (-6, 5, 18), (0, 1.8, 0), "Dylan", "Une odeur de calva dans ma cour. Et un seau oublié par un Gégé en pyjama. Kévin. Évidemment, Kévin.")],
    done=[("garage_kevin", (-14, 6, 16), (0, 2, 0), "Dylan", "J'abandonne. Ça sent trop fort pour continuer."), ("garage_kevin", (12, 5, 14), (0, 2, 0), "Kévin", "Marguerite, tu es la meilleure artificière du canton.")],
    failed=[("garage_kevin", (-14, 6, 16), (0, 2, 0), "Dylan", "Mes pièces ! Et merci pour le parfum de la vache."), ("garage_kevin", (12, 5, 14), (0, 2, 0), "Kévin", "Marguerite, la prochaine fois, vise.")],
    lines={"intro": [("Kévin", "Marguerite, en position. Une seule touche pour lever la queue."), ("Marguerite", "Meuh.")],
           "voleurs": [("Paulo", "Toute la bande de Dylan arrive depuis sa cour. Tirez, Marguerite !")], "salve": [("Paulo", "Les voleurs ont filé ! Dernière salve : rejoignez Marguerite, et E à chaque TOP !")],
           "oups": [("Kévin", "Oups.")], "repel": [("Marguerite", "Meuh !"), ("Dylan", "Ouille, mes narines !")], "item": [("Kévin", "Voilà.")], "catch": [("Kévin", "Voilà.")], "hit": [("Kévin", "Voilà.")],
           "done": [("Dylan", "J'abandonne. Même les pièces sentent la vache.")], "failed": [("Dylan", "Mes pièces ! Et merci pour le parfum.")]})

# Les Miss du calendrier (m18) : maillot une pièce rétro et pose de mannequin (CharacterModel.pose), accessoires (mission_generic._make_miss).
MISS_LOOKS = {'Miss Janvier': ('phoque', {'motif': 'pois', 'perles': True, 'decor': ['parasol', 'projecteur']}), 'Miss Février': ('hanche', {'bonnet': '#f6a5c0', 'decor': ['fleurs', 'projecteur']}), 'Miss Mars': ('epaule', {'motif': 'rayures', 'perles': True, 'decor': ['fond', 'projecteur']}), 'Miss Avril': ('penchee', {'lunettes': True, 'bouee': '#f7d23e', 'decor': ['caddie', 'parasol']}), 'Miss Mai': ('transat', {'lunettes': True, 'decor': ['piscine', 'transat']}), 'Miss Juin': ('assise', {'capeline': '#f5e6c4', 'perles': True, 'decor': ['etang']}), 'Miss Juillet': ('saut', {'motif': 'pois', 'bonnet': '#7fd6f5', 'decor': ['fanions', 'parasol']}), 'Miss Août': ('allongee', {'motif': 'fleurs', 'decor': ['poule', 'foin']}), 'Miss Septembre': ('hanche', {'motif': 'vache', 'lunettes': True, 'decor': ['tracteur']}), 'Miss Octobre': ('profil', {'motif': 'fleurs', 'perles': True, 'decor': ['fond', 'projecteur']}), 'Miss Novembre': ('assise', {'motif': 'rayures', 'decor': ['paravent', 'thermos']}), 'Miss Décembre': ('epaule', {'motif': 'pois', 'bonnet': 'noel', 'decor': ['sapin', 'projecteur']})}
MISS_ZONE = {"Miss Mai": 5.5, "Miss Juin": 5.5, "Miss Septembre": 5.5, "Miss Mars": 3.5, "Miss Octobre": 3.5}          # rayon libre (hors bâtiment, eau, route) qu'il faut à son décor
MISS_YAW = {'Miss Janvier': 2.0, 'Miss Février': -75.0, 'Miss Mars': 152.0, 'Miss Avril': -52.0, 'Miss Mai': -53.0, 'Miss Juin': 7.0, 'Miss Juillet': 103.0, 'Miss Août': -135.0, 'Miss Septembre': -135.0, 'Miss Octobre': 75.0, 'Miss Novembre': -94.0, 'Miss Décembre': 0.0}          # Miss tournée vers la rue la plus proche (degrés), son décor derrière elle

add(key="m18", slug="miss_patelin_2027", title="Miss Patelin 2027", sub="douze mois, douze mémés", hero="gege",
    summary="Pour financer le toit de l'église, le comité des fêtes sort son calendrier de charité : douze dames du village, une par mois, dans des poses de plage rétro. Le joueur est le photographe : il retrouve les douze Miss et prend la photo du mois. Elles mènent la danse, et l'équipe est dépassée.",
    roles=["photographe", "assistant"], spawn=at("comite_fetes", 12, 8), max_mistakes=6, medals={"gold": {"mistakes": 1, "time": 0.75}, "silver": {"mistakes": 3}, "bronze": {"win": True}},
    stages=[
        collect("calendrier", "Retrouvez les douze Miss du village et prenez la photo du mois", [
            {"at": zone(p, dx, dz, MISS_ZONE.get(l, 3.0)), "label": l, "k": "npc", "shape": "mamie", "col": c, "act": a, "pose": MISS_LOOKS[l][0], "look": MISS_LOOKS[l][1], **({"yaw": MISS_YAW[l]} if l in MISS_YAW else {})} for (p, dx, dz, l, c, a) in [
                ("comite_fetes", -6.0, -12.0, "Miss Janvier", "#c0392b", "Miss Janvier : « Pose du phoque sur la serviette. Flash ! »"),
                ("mairie", 27.3, 18.9, "Miss Février", "#d35400", "Miss Février : « Mon bonnet de bain à fleurs, il est parfait ? »"),
                ("eglise", 19.0, 43.6, "Miss Mars", "#16a085", "Miss Mars exige une retouche : « On ne voit pas assez ma fierté. »"),
                ("supermarche", 8.0, -8.0, "Miss Avril", "#8e44ad", "Miss Avril pose devant les surgelés : « Ça fait vacances. »"),
                ("place_fete", 34.0, -4.0, "Miss Mai", "#2980b9", "Miss Mai a apporté son propre transat. Et sa piscine. Flash !"),
                ("cave_gege", 38.0, 6.0, "Miss Juin", "#27ae60", "Miss Juin, au bord de l'étang : « Faites-moi un petit air de dignité. » Les oies, elles, refusent."),
                ("fete_pomme", -9.4, 4.6, "Miss Juillet", "#f39c12", "Miss Juillet saute sous les fanions. Photo floue, mais joyeuse."),
                ("poulailler_ginette", 1.8, -3.8, "Miss Août", "#e84393", "Miss Août pose avec une poule. La poule a l'air consentante."),
                ("wc_publics", 5.6, -9.1, "Miss Septembre", "#00b894", "Miss Septembre, en maillot vache, pose contre le tracteur : « Pas de commentaire. »"),
                ("college_bocage", 10.0, 8.0, "Miss Octobre", "#e17055", "Miss Octobre : « Quel est mon bon profil ? » Les deux."),
                ("stand_comite", 13.3, 26.8, "Miss Novembre", "#0984e3", "Miss Novembre apporte un thermos : « Il fait frisquet pour les maillots. »"),
                ("garage_kevin", -5.0, -13.2, "Miss Décembre", "#6c5ce7", "Miss Décembre en bonnet de Noël et maillot à pois. Flash !")]], 600, verb="Photographier", photo=True,
            pests=[pest("Photobomb de Dylan", at("cour_dylan", 0, 0), speed=2.2, every=40, mx=1, col="#8e44ad", hit_text="Dylan s'est mis dans le cadre en faisant les cornes !", repel_text="Dylan est sorti du cadre.")],
            log="Douze dames, douze mois, un seul photographe. Chacune a ses exigences."),
    ],
    intro=[("comite_fetes", (-14, 6, 18), (0, 2, 0), "Josette", "Pour le toit de l'église, on sort un calendrier. Douze dames, douze mois, un maillot à pois chacune."),
           ("comite_fetes", (12, 5, 14), (0, 2, 0), "Gégé", "Je suis le photographe. J'ai un appareil, un cadre et une mission."),
           ("comite_fetes", (-8, 5, 12), (0, 1.5, 0), "Mémé Odette", "Dans le plus grand respect de notre dignité. Et de nos maillots.")],
    done=[("eglise", (-14, 6, 18), (0, 3, 0), "Josette", "Le calendrier est prêt. Le toit de l'église est sauvé !"), ("eglise", (12, 5, 16), (0, 3, 0), "Mémé Odette", "Et dire qu'on me trouvait trop timide.")],
    failed=[("comite_fetes", (-14, 6, 18), (0, 2, 0), "Josette", "Le calendrier n'est pas fini. L'église aura un toit en 2028."), ("comite_fetes", (12, 5, 14), (0, 2, 0), "Gégé", "Les mémés avaient plus d'idées que moi.")],
    lines={"intro": [("Josette", "Douze Miss, douze mois. Les poses, c'est elles qui les choisissent."), ("Gégé", "Et moi, je n'ai rien à dire.")],
           "calendrier": [("Paulo", "Douze Miss à photographier. Je les ai repérées sur la carte, une par mois.")],
           "oups": [("Gégé", "Raté.")], "repel": [("Gégé", "Dylan, hors du cadre !")], "item": [("Gégé", "Flash !")], "catch": [("Gégé", "Flash !")], "hit": [("Gégé", "Flash !")],
           "done": [("Josette", "Le toit de l'église est sauvé. Et le calendrier, magnifique.")], "failed": [("Josette", "On fera mieux l'an prochain.")]})

add(key="m19", slug="top_a_la_vachette", title="Top à la vachette", sub="sauve qui peut", hero="gege",
    summary="Titine, énervée par l'orage, traverse le village en détruisant tout. Le maire a une idée : la ramener au pré avec le drapeau rouge de la tradition locale. Il faut aller le chercher au café de la place, puis courir pour sauver sa peau jusqu'à l'enclos d'Odette.",
    roles=["porteur du drapeau", "guetteur"], spawn=at("mairie", -8, -4), max_mistakes=6,
    stages=[
        goto("drapeau", "Récupérez le drapeau rouge au Café des Sports, sur la place", [at("commerce_18113", 0.5, 4.0, "Café des Sports")], 90, log="Titine est lâchée ! Le drapeau rouge est au café."),
        goto("course", "Brandissez le drapeau ({wave}) près de Titine pour qu'elle vous suive, et ramenez-la jusque dans l'enclos d'Odette", [at("place_fete", 0, 0, "Place"), at("supermarche", -6, 8, "Le pré"), at("enclos_odette", 0, 8, "Enclos d'Odette")], 150,
             pests=[pest("Titine", at("eglise", 6, 10), speed=6.0, every=2, mx=1, col="#6d4c41", total=1, repel=False, touch=1.8, shape="vache", lure=True, hit_text="Titine vous a rattrapé : bousculade ! Elle s'ébroue, puis repart : fuyez !")],
             log="Drapeau en main ! Titine broute près de l'église : approchez-vous et brandissez-le ({wave}). Elle fonce sur le rouge : menez-la jusque dans l'enclos d'Odette, en sprintant pour garder de l'avance."),
    ],
    intro=[("mairie", (-16, 8, 18), (0, 2, 0), "Le maire", "Mes chers administrés, Titine est sortie du pré. Elle est énervée. Elle sent l'orage."),
           ("eglise", (14, 6, 16), (0, 2, 0), "Gégé", "On doit aller chercher le drapeau rouge au café. C'est la tradition : top à la vachette !"),
           ("place_fete", (-10, 6, 14), (0, 2, 0), "Ginette", "Et après, on court. Beaucoup.")],
    done=[("enclos_odette", (-12, 5, 14), (0, 2, 0), "Mémé Odette", "Titine est rentrée au pré. Elle a mangé le drapeau. Ce n'est pas grave."), ("enclos_odette", (12, 5, 14), (0, 2, 0), "Gégé", "Je n'avais jamais couru aussi vite. Ni aussi mal.")],
    failed=[("place_fete", (-10, 6, 14), (0, 2, 0), "Le maire", "Titine a gagné. La place est à refaire. Les tables aussi."), ("place_fete", (12, 5, 14), (0, 2, 0), "Gégé", "Je crois que j'ai perdu une chaussure.")],
    lines={"intro": [("Le maire", "Titine est lâchée. Il lui faut un drapeau rouge. Au café, tout au fond du village."), ("Gégé", "C'est parti pour la course de ma vie.")],
           "drapeau": [("Paulo", "Titine détruit les terrasses. Le drapeau est au café, vite !")], "course": [("Paulo", "Elle arrive derrière vous. Agitez le drapeau, ou courez !")],
           "oups": [("Gégé", "Aïe.")], "repel": [("Gégé", "Top à la vachette !")], "item": [("Gégé", "Ouf.")], "catch": [("Gégé", "Ouf.")], "hit": [("Gégé", "Ouf.")],
           "done": [("Mémé Odette", "Titine est rentrée. Elle a mangé le drapeau. Rien de grave.")], "failed": [("Le maire", "Titine a gagné. Les tables sont à refaire.")]})

# Enquête de la Cindy (m20) : cinq étendoirs de jardin et deux témoins, sur une boucle de ~150 m autour de l'église et de la mairie (points vérifiés libres : hors bâti, hors route).
ETENDOIRS_M20 = [      # (position, étiquette, couleur de la fausse piste, indice, coupable ?, réplique si juste, réplique si faux)
    ((1424.5, 1337.7), "Étendoir de Mme Hubert", "#ff8fb1", "Une serviette rose avec un canard, six pinces, toutes d'origine, et son soutien-gorge rose bien accroché à sa place. Rien ne manque. Propriétaire : Mme Hubert.", False,
     "Innocente ! Elle n'a rien à cacher, pas même son canard.", "Mme Hubert proteste : « Moi ? J'ai un alibi : la messe de neuf heures. »"),
    ((1374.8, 1390.0), "Étendoir du père Gustave", "#e8a33c", "Des bottes pleines de boue, un œuf cassé dans la poche d'un tablier, des plumes sur la corde : il soigne ses poules. Aucun soutien-gorge, aucune pince en moins. Propriétaire : le père Gustave.", False,
     "Innocent ! Les plumes sont celles de ses poules, l'œuf est un accident.", "Le père Gustave croise les bras : « Mes poules, c'est pas un crime ! »"),
    ((1379.0, 1412.5), "Étendoir du cousin Raymond", "#8fd18f", "Linge de bébé, bretelles, pinces numérotées, et un mot : « Parti à la pêche, retour 18 h ». Alibi en béton. Propriétaire : le cousin Raymond.", False,
     "Innocent ! Il pêchait. Même s'il n'a rien pris.", "Raymond, au loin, agite sa canne : « J'étais à la pêche ! » Il avait laissé un mot."),
    ((1376.0, 1438.5), "Étendoir de Tante Simone", "#ff9ec4", "Un torchon rose pâle… passé à l'eau de Javel, c'est du blanc. Propriétaire : Tante Simone, qui jure n'avoir jamais porté de rose.", False,
     "Innocente ! Le torchon était blanc, la Cindy s'est un peu emballée.", "Tante Simone se vexe : « Du rose, moi ? Jamais ! » Le torchon était blanc."),
    ((1380.3, 1460.8), "Étendoir du voisin d'en bas", "#7fb3e8", "Une pince cassée avec des traces de dents, des miettes de tarte aux pommes sur la corde : c'est son chien, qui a aussi mangé la tarte. Le soutien-gorge rose de sa dame, lui, n'a pas quitté la corde. Propriétaire : le voisin d'en bas.", False,
     "Innocent ! Le coupable est son chien, qui se sent déjà très mal.", "Le voisin s'étonne : « Moi ? C'est le chien ! » Les traces de dents étaient petites."),
]
TANCARVILLES_M20 = [   # petits étendoirs pliants (mêmes champs) : près des maisons du centre, à quelques mètres de la boucle ; le coupable est une mamie, Mémé Odette
    ((1423.4, 1448.0), "Tancarville de Mémé Josette", "#ff9ec4", "Un petit étendoir pliant : chaussettes, mouchoirs en tissu, une serviette rose… à pois, trop petite pour être un soutien-gorge. Propriétaire : Mémé Josette.", False,
     "Innocente ! Une serviette de poupée, rien de plus.", "Josette s'indigne : « Un soutif, moi ? Ma serviette est pour la poupée ! »"),
    ((1427.6, 1467.1), "Tancarville du boulanger", "#e8a33c", "Un petit étendoir couvert de torchons farinés et d'un tablier. Des traces de doigts sucrés, mais c'est son métier. Propriétaire : le boulanger.", False,
     "Innocent ! Le sucre, c'est son travail, pas un crime.", "Le boulanger s'essuie les mains : « Moi, un voleur ? Je fais le pain ! »"),
]
ODETTE_M20 = (1545.0, 1440.0)       # à l'est du village, ~130 m de l'église : le dernier indice est le plus loin du départ
TANCARVILLE_ODETTE_M20 = [   # le petit étendoir de la coupable, en dernier dans la liste : le plus loin du départ
    (ODETTE_M20, "Tancarville de Mémé Odette", "#ff5c93", "Un petit étendoir pliant de mamie, plein de chaussettes de laine… sauf une place vide en haut : une pince seule, et un fil rose qui pend et file vers le grand étendoir. Il manque le soutien-gorge rose. Des traces de pantoufles jusque-là. Propriétaire : Mémé Odette.", True,
     "Coupable ! Mémé Odette a fait disparaître le soutien-gorge rose. Elle s'en servait pour son spectacle de mémé.", "Mémé Odette se fige, un fil rose entre les doigts : « Moi ? Qu'est-ce que vous allez imaginer ! » Le fil rose la trahit pourtant."),
]
ETENDOIR_VIDE_M20 = (1560.0, 1455.0)
FORMES_M20 = {          # chaque étendoir est plein ou porte déjà son soutif rose ; seul celui d'Odette garde une place vide (le soutif manque)
    "Étendoir de Mme Hubert": "etendoir_soutif", "Étendoir du voisin d'en bas": "etendoir_soutif", "Tancarville de Mémé Odette": "tancarville_vide"}
add(key="m20", slug="cest_pas_mon_soutif", title="C'est pas mon soutif !", sub="Les Experts de Frouch", hero="cindy",
    summary="Un soutien-gorge rose a disparu d'un étendoir du village. La Cindy décide de mener l'enquête, lunettes de soleil sur le nez, parodie assumée des séries policières. Le joueur la dirige de jardin en jardin : cinq étendoirs et trois petits tancarvilles à fouiller, deux témoins à interroger, un chien de garde à éviter, puis la révélation devant le seul étendoir où il manque le rose. Tout le village joue la comédie, et personne n'est touché ni humilié.",
    roles=["enquêtrice", "assistant"], spawn=at("eglise", 6, 10), max_mistakes=5,
    decor=[{"kind": "etendoir", "at": at_xy(ETENDOIR_VIDE_M20), "yaw": 90.0, "vide": True}],
    stages=[
        collect("indices", "Fouillez les étendoirs et les tancarvilles (examiner, puis coupable ou innocent) et interrogez les témoins", [
            {"at": at_xy(q, lab), "label": lab, "k": "item", "shape": FORMES_M20.get(lab, "etendoir"), "col": col, "act": act, "coupable": coupable, "ok": ok, "ko": ko} for q, lab, col, act, coupable, ok, ko in ETENDOIRS_M20] + [
            {"at": at_xy(q, lab), "label": lab, "k": "item", "shape": FORMES_M20.get(lab, "tancarville"), "col": col, "act": act, "coupable": coupable, "ok": ok, "ko": ko} for q, lab, col, act, coupable, ok, ko in TANCARVILLES_M20] + [
            {"at": at("cave_gege", 6, -6), "label": "Gégé (suspect n°1)", "k": "npc", "shape": "gege", "col": "#8b5a2b", "bark": "temoin_gege", "act": "Gégé parle vite, en charabia, mais le sous-titre dit tout : écoutez-le."},
            {"at": at("garage_kevin", -6, 10), "label": "Kévin (suspect n°2)", "k": "npc", "shape": "kevin", "col": "#2c3e50", "bark": "temoin_kevin", "act": "Kévin marmonne un renseignement en charabia : le sous-titre dit tout."}] + [
            {"at": at_xy(q, lab), "label": lab, "k": "item", "shape": FORMES_M20.get(lab, "tancarville"), "col": col, "act": act, "coupable": coupable, "ok": ok, "ko": ko} for q, lab, col, act, coupable, ok, ko in TANCARVILLE_ODETTE_M20], 420, verb="Fouiller", inspect=True, verdict=True,
            solve={"min": 5, "short_text": "Pas assez de preuves pour accuser : encore {n} indice(s) à examiner avant de démasquer la coupable."},
            pests=[pest("Chien de garde", at("cave_gege", 8, 14), speed=2.4, every=22, mx=1, col="#8d6e63", hit_text="Le chien de garde vous mordille le bas de jupe : la Cindy perd son sang-froid.", repel_text="Le chien renifle la loupe, puis s'en va, déçu.")],
            log="Cinq étendoirs, trois tancarvilles, deux témoins. Examinez l\u2019étendoir (E), puis tranchez : coupable ou innocent ? Réunissez au moins cinq indices avant d\u2019accuser."),
        goto("vers_odette", "Rendez-vous à l'étendoir de Mémé Odette, à l'est du village", [at_xy((1560.0, 1455.0), "L'étendoir de Mémé Odette")], 60),
        rhythm("revelation", "Révélation : lunettes au ralenti, tempo dramatique (E)", 8, 1.0, at_xy((1560.0, 1455.0)), window=0.45, need_frac=0.5, verb="Enlever les lunettes"),
    ],
    intro=[("eglise", (-16, 8, 18), (0, 3, 0), "La Cindy", "Le soutien-gorge rose a disparu d'un étendoir. Et personne qui avoue. Ça sent l'affaire."),
           ("eglise", (12, 5, 14), (0, 2, 0), "Ginette", "Cindy, ce n'est qu'un soutien-gorge."), ("eglise", (-8, 5, 12), (0, 3, 0), "La Cindy", "C'est ce qu'ils veulent nous faire croire.")],
    done=[("eglise", (-16, 8, 18), (0, 3, 0), "La Cindy", "L'affaire est classée. L'étendoir était celui de… un spectacle de mémé. Ça restera entre nous."), ("eglise", (12, 5, 14), (0, 2, 0), "Mémé Odette", "Il était à moi. Il s'est envolé. Mais chut.")],
    failed=[("eglise", (-16, 8, 18), (0, 3, 0), "La Cindy", "L'enquête est au point mort. Les lunettes me glissent du nez."), ("eglise", (12, 5, 14), (0, 2, 0), "Ginette", "La vérité est ailleurs, Cindy. Vraiment ailleurs.")],
    lines={"intro": [("La Cindy", "Un soutien-gorge rose volatilisé, des étendoirs, un village muet. J'enquête."), ("Ginette", "Elle a mis ses lunettes de soleil. C'est sérieux.")],
           "temoin_gege": [("Gégé", "Un soutif rose ? À mon âge, que des bretelles ! Gustave, c'est ses poules, pas un crime, et Raymond pêche jusqu'à dix-huit heures."), ("Gégé", "Le voisin d'en bas jure que c'est son chien, et le chien a de petites dents. Cherchez plutôt du côté des mamies, Cindy.")],
           "temoin_kevin": [("Kévin", "Moi, je répare ma Fusée. Le boulanger a les doigts sucrés par métier, Josette ne lave que la serviette de sa poupée, Simone n'a que du blanc."), ("Kévin", "Mais Mémé Odette, à l'est du village, a un petit étendoir qui sent la lavande, et un fil rose traîne jusqu'à son grand étendoir.")],
           "indices": [("La Cindy", "Fouillez chaque étendoir. Même les tout petits.")], "vers_odette": [("La Cindy", "Retournons sur les lieux du crime. Au ralenti.")], "revelation": [("Paulo", "Musique de générique. Lunettes au ralenti. Au rythme !")],
           "oups": [("La Cindy", "Hm.")], "repel": [("La Cindy", "Pas maintenant.")], "item": [("La Cindy", "Un indice. La vérité est ailleurs.")], "catch": [("La Cindy", "Intéressant.")], "hit": [("La Cindy", "Intéressant.")],
           "done": [("La Cindy", "Affaire classée. Il était à Odette. Chut.")], "failed": [("La Cindy", "L'enquête continue. Les lunettes aussi.")]})

add(key="m21", slug="kenavo_again", title="Kenavo again !", sub="le chouchen contre-attaque", hero="gege", script="mission_m21",
    summary="Les Bretons reviennent avec une maquette gonflable du Mont-Saint-Michel. Pendant la Coupe des régions, ils veulent remplacer le calva des buvettes par du chouchen. La buvette du stade a désormais deux barmans : Gégé sert du calva, un Breton sert du chouchen. Les supporters ne choisissent pas : ils boivent ce qu'on leur tend en premier. Celui qui en sert le plus gagne la saison.",
    roles=["serveur", "guetteur"], spawn=at("stade_communal", 10, 52), max_mistakes=5,
    stages=[
        defend("buvette", "Servez les supporters avant qu'ils n'aillent chez les Bretons", (at("stade_communal", 10, 58), "Buvette de Gégé"),
               [pest("Supporter", at("stade_communal", -34, 56), to=at("stade_communal", 10, 58), speed=2.0, every=4.2, mx=4, effect="leak", total=24, col="#2e86c1",
                     leak_text="Un supporter file chez les Bretons !", repel_text="Un supporter converti au calva !")],
               need=13, time=110, max_leaks=11, verb="Servir du calva", reach=3.4,
               log="Le chouchen est en face, le calva est chez vous. Servez les supporters un par un."),
    ],
    intro=[("stade_communal", (-30, 18, 80), (0, 4, 0), "Un Breton", "Kenavo, les Normands ! On remplace le calva par du chouchen, c'est vote du public."),
           ("stade_communal", (30, 10, 70), (0, 4, 0), "Gégé", "Le public ne va pas être d'accord. Je vais le convaincre."),
           ("stade_communal", (-10, 6, 70), (0, 4, 0), "Le speaker du stade", "Mesdames et messieurs, la buvette du stade ouvre ses portes. Que le meilleur breuvage gagne.")],
    done=[("stade_communal", (-30, 18, 80), (0, 4, 0), "Le speaker du stade", "Le public a voté : le calva reste la boisson officielle de la saison."), ("stade_communal", (30, 10, 70), (0, 4, 0), "Un Breton", "On reviendra. Avec des crêpes.")],
    failed=[("stade_communal", (-30, 18, 80), (0, 4, 0), "Le speaker du stade", "Le public a voté : le chouchen est la boisson officielle de la saison."), ("stade_communal", (30, 10, 70), (0, 4, 0), "Gégé", "Ça sent la crêpe. Et la défaite.")],
    lines={"intro": [("Gégé", "Le Mont-Saint-Michel gonflable à l'entrée du stade. Ils ne doutent de rien."), ("Un Breton", "Il est à nous. Il est à vous. On verra.")],
           "buvette": [("Paulo", "Deux barmans, deux fûts. Premier gobelet tendu, premier supporter converti. Courez !")],
           "pour": [("Gégé", "Plein à ras bord.")], "serve": [("Gégé", "Un calva pour le monsieur !")], "breton_serve": [("Un Breton", "Kenavo, un chouchen !")],
           "oups": [("Gégé", "Raté.")], "repel": [("Gégé", "Un calva pour le monsieur !")], "item": [("Gégé", "Voilà.")], "catch": [("Gégé", "Voilà.")], "hit": [("Gégé", "Voilà.")],
           "done": [("Le speaker du stade", "Le public a voté : le calva reste officiel.")], "failed": [("Le speaker du stade", "Le public a voté : chouchen.")]})

# --- Mission 22 : la fronde géante (le soutif de la Cindy) sur la terrasse du jardin de la mairie, en surplomb de la vallée -----------------------------------------
# On tire à la manière d'un jeu de fronde : on saisit la poche, on recule pour tendre, on vise en se décalant, on lâche ; la pastèque suit une vraie trajectoire
# et tombe ~28 m plus bas sur la rue des Fontaines, où Dylan fait des allers-retours devant le barnum de son rassemblement tuning.
_FRONDE22 = dict(at("mairie", 36.4, 23.5), label="La fronde géante")              # terrasse plate, bord du talus (sol libre de 4,5 m, 5 m de recul côté mairie)
_ETAL22 = dict(zone("mairie", 31.3, 36.5, r=1.6), label="L'étal du primeur")       # les pastèques, à côté de la fronde (hors de l'axe de tir et du recul)
_RUE22 = [at("mairie", 65.3, -28.4), at("mairie", 133.3, 62.6)]                   # rue des Fontaines, en contrebas (111 m en ligne droite)
_BARNUM22 = [dict(at("mairie", 104.4, 8.5), label="La pyramide de packs", shape="packs"),
             dict(at("mairie", 101.6, 4.0), label="Le flamant gonflable", shape="flamant"),
             dict(at("mairie", 107.2, 12.6), label="Le barbecue de Dylan", shape="barbecue")]


def fronde(sid, text, station, etal, path, targets, need, reserve, time, log=None):
    return {"id": sid, "kind": "sling", "text": text, "station": station, "etal": etal, "path": path, "targets": targets, "need": need, "reserve": reserve, "time": time,
            "label": "Voiture de Dylan", "shape": "voiture", "col": "#e74c3c", **({"intro_log": log} if log else {})}


add(key="m22", slug="pasteque_en_pique", title="Pastèque en piqué", sub="la Cindy contre-attaque", hero="cindy", script="mission_m22",
    summary="La Cindy transforme le soutien-gorge de l'enquête en poche d'une fronde géante tendue entre deux tilleuls, sur la terrasse du jardin de la mairie. Munitions : des pastèques. Cible : la voiture de Dylan, qui frime en allers-retours sur la route, trente mètres plus bas, devant le barnum de son rassemblement tuning. Aucun blessé : seul son pare-brise prend un coup de jus.",
    roles=["tireur", "chargeur"], spawn=at("mairie", 26.0, 16.0), max_mistakes=9, medals={"gold": {"mistakes": 0, "time": 0.65}, "silver": {"mistakes": 3}, "bronze": {"win": True}},
    stages=[
        collect("pasteques", "Chargez la fronde : trois pastèques de l'étal du primeur", ring(_ETAL22["poi"], 3, 1.6, "Pastèque n°{}", col="#2ecc71", cx=_ETAL22["off"][0], cz=_ETAL22["off"][1]), 90,
                deliver={"at": _FRONDE22, "label": "La fronde géante", "what": "Pastèque", "shape": "fronde"}, verb="Prendre"),
        fronde("tir", "Saisissez la poche (E), reculez pour tendre, visez, lâchez (E) : deux pastèques sur la voiture de Dylan, puis une en pleine figure quand il en descend", _FRONDE22, _ETAL22, _RUE22, _BARNUM22,
               need=3, reserve=15, time=180,
               log="Dylan frime en bas, sur la route. Reculez avec la poche pour tendre le soutif, décalez-vous pour viser, et prévoyez de l'avance : la pastèque met trois secondes à descendre."),
    ],
    intro=[("mairie", (-16, 8, 18), (0, 2, 0), "La Cindy", "Mon soutien-gorge a un excellent élastique. Il va servir à quelque chose."),
           ("mairie", (14, 6, 16), (0, 2, 0), "Paulo", "Une fronde géante, des pastèques et une voiture qui frime. Je commente."),
           ("mairie", (-10, 5, 14), (0, 2, 0), "Dylan", "Je fais juste des allers-retours. Pour mon plaisir.")],
    done=[("mairie", (-16, 8, 18), (0, 2, 0), "La Cindy", "Ça, c'est de la balistique de précision."), ("mairie", (14, 6, 16), (0, 2, 0), "Dylan", "Mon pare-brise est rose. Je ne sais pas pourquoi.")],
    failed=[("mairie", (-16, 8, 18), (0, 2, 0), "La Cindy", "On a manqué de pastèques. Ou de visée."), ("mairie", (14, 6, 16), (0, 2, 0), "Paulo", "Dylan a continué à frimer. Un triste constat.")],
    lines={"intro": [("La Cindy", "Une fronde, des pastèques, une cible. La science, c'est simple."), ("Paulo", "Je suis le commentateur et le chargeur.")],
           "pasteques": [("Paulo", "Trois pastèques à rapporter à la fronde.")], "tir": [("Paulo", "La voiture passe. Tir au repère depuis la fronde. Trois, deux, un.")],
           "oups": [("Paulo", "Raté.")], "repel": [("Paulo", "Hop.")], "item": [("Paulo", "Pastèque en main.")], "catch": [("Paulo", "Hop.")], "hit": [("Dylan", "Mon pare-brise !")],
           "done": [("La Cindy", "Pastèque en piqué : réussi.")], "failed": [("La Cindy", "Pas assez de pastèques.")]})

# --- Mission 23 : le joueur EST un sanglier ; l'aire d'autoroute des Quatre Vents (POI `aire_autoroute`, site libre au sud du village, voir gis/fiction.py) est construite par
# game/scripts/world/missions/mission_m23.gd (décor, véhicules, tables, Parigots) : le JSON ne porte que les quotas, le chrono et les médailles (en euros de dégâts).
AIRE = {"poi": "aire_autoroute", "off": [0.0, 0.0]}
add(key="m23", slug="sangliers_contre_attaquent", title="Les sangliers contre-attaquent", sub="aire de pique-nique, aire de panique", hero=None, avatar="sanglier", script="mission_m23",
    summary="Des cars de Parigots ont envahi l'aire d'autoroute des Quatre Vents, qui est à la harde de sangliers. Cette fois, c'est elle qui passe à l'offensive : le joueur EST un sanglier et doit faire le plus de dégâts en un minimum de temps, en chargeant tout. Il pique la nourriture du pique-nique, crève les pneus des voitures et fait fuir les Parigots. Chaque objet a une valeur en euros, les casses enchaînées font un combo, et les médailles dépendent des dégâts et du temps. Personne n'est blessé.",
    roles=["sanglier meneur"], spawn={"poi": "aire_autoroute", "off": [0.0, 43.0]}, max_mistakes=5,
    medals={"gold": {"score": 5200}, "silver": {"score": 3400}, "bronze": {"win": True}},
    stages=[{"id": "aire", "kind": "aire", "text": "Chargez tout : pique-nique, pneus, Parigots", "time": 120, "need_tires": 8, "need_food": 6, "need_flee": 6,
             "area": dict(AIRE, off=[0.0, 22.0]),
             "intro_log": "Courez pour charger (casse au contact), E : coup de défenses. Plus vous cassez vite, plus la prime de temps est belle."}],
    intro=[("aire_autoroute", (-34, 14, 62), (0, 1.5, 22), "Paulo", "Voici l'aire des Quatre Vents. Ici, la harde vient se reposer. Enfin, venait."),
           ("aire_autoroute", (6, 2.4, 40), (0, 1.5, 30), "Un Parisien", "Chérie, il y a un cochon ! — Un sanglier, Philippe. C'est plus rapide."),
           ("aire_autoroute", (6, 2.0, 49), (0, 1.5, 41), "Paulo", "Majestueux, patient, et profondément contrarié par un sandwich au saumon.")],
    done=[("aire_autoroute", (-34, 14, 62), (0, 1.5, 22), "Paulo", "Les cars repartent, les pneus restent. La harde a repris l'aire."), ("aire_autoroute", (6, 2.4, 40), (0, 1.5, 30), "Un Parisien", "On a oublié les chaises. Et les roues.")],
    failed=[("aire_autoroute", (-34, 14, 62), (0, 1.5, 22), "Paulo", "L'aire tient debout. Les Parigots finissent leur déjeuner."), ("aire_autoroute", (6, 2.4, 40), (0, 1.5, 30), "Une Parisienne", "Quelle ambiance conviviale. On reste déjeuner !")],
    lines={"intro": [("Paulo", "Les sangliers contre-attaquent. Dégâts maximum, temps minimum.")],
           "aire": [("Paulo", "Piquez le pique-nique, crevez les pneus, faites fuir les Parigots. Et enchaînez : le combo paie.")],
           "oups": [("Paulo", "Raté.")], "repel": [("Paulo", "Ouste.")], "item": [("Paulo", "Hop.")], "catch": [("Un Parisien", "Au secours ! Mon sandwich !")], "hit": [("Paulo", "Boum.")],
           "done": [("Paulo", "Aire dévastée. Les cars repartent sur les jantes.")], "failed": [("Une Parisienne", "On reste déjeuner. L'ambiance est conviviale.")]})

# --- m24 : le magasin plein de clients (repère local du supermarché : +Z vers la porte, rayons z = -4,5 / -1,5 / 2, caisses en x = 4,5 et 8,5, z = 5,8) ---
SUPER_FACING = POIS["supermarche"].get("facing", 0.0)


def shop(lx, lz):
    """Point du supermarché en repère local (x le long de la façade, z vers la porte), converti en lieu {poi, off} du monde (le magasin est tourné)."""
    c, sn = math.cos(SUPER_FACING), math.sin(SUPER_FACING)
    return {"poi": "supermarche", "off": [round(lx * c + lz * sn, 1), round(-lx * sn + lz * c, 1)]}


COULOIR_G = -10.6                                                       # couloir libre au bout des gondoles, côté gauche
FILE_A = [shop(4.5, 4.6), shop(3.2, 4.6), shop(2.0, 4.6), shop(0.8, 4.6)]           # file de la caisse 3 (celle du joueur) : la place 0 est au comptoir
FILE_B = [shop(8.5, 4.6), shop(8.5, 3.6), shop(8.5, 2.8)]
SORTIE_CAISSES = [shop(6.5, 4.9), shop(6.5, 7.0), shop(1.5, 7.6)]                    # on sort de la caisse par le passage entre les deux comptoirs, puis vers la porte
SORTIE_MAGASIN = shop(0.5, 14.0)                                                      # le trottoir, devant la porte automatique
VERS_CAISSE = [shop(COULOIR_G, 3.4)]


def client(label, depart, rayon, couloir_z, caisse, **kw):
    """Client honnête : va à son rayon, s'y attarde, rejoint la caisse par le couloir de gauche, fait la queue, paie, sort par les caisses puis la porte."""
    return pest(label, depart, to=SORTIE_MAGASIN, speed=1.5, every=kw.pop("every", 6.0), mx=kw.pop("mx", 3), effect="leak", col="#6f8fb5", total=kw.pop("total", 60), repel=kw.pop("repel", True),
                shape="client", role="honest", route=[rayon], via=[shop(COULOIR_G, couloir_z)] + VERS_CAISSE, queue="A" if caisse is FILE_A else "B", slots=caisse,
                counter=shop(4.5 if caisse is FILE_A else 8.5, 6.4), pay=2.6, browse=2.4, leave=SORTIE_CAISSES, first=kw.pop("first", 1.0),
                wrong_text="Ce client a payé : on n'alerte pas la gendarmerie pour un paquet de biscuits !", early_text="Il n'a encore rien pris : on n'accuse pas sur une mine.", **kw)


def voleur(label, depart, rayon, couloir_z, **kw):
    """Voleur : va à son rayon, empoche (un fromage dépasse de sa manche), puis file à la sortie par le couloir sans passer en caisse."""
    return pest(label, depart, to=SORTIE_MAGASIN, speed=1.8, every=kw.pop("every", 24.0), mx=1, effect="leak", col="#6f8fb5", total=kw.pop("total", 3), repel=True,
                shape="client", role="thief", route=[rayon], browse=3.5, leave=[shop(COULOIR_G, couloir_z), shop(COULOIR_G, 6.8), shop(-4.0, 7.7)], first=kw.pop("first", 10.0),
                loot_hint="Ce client vient d'empocher un fromage et file vers la porte sans passer en caisse : approchez-vous (moins de 3 m) et appuyez sur E !",
                leak_text="Un client est sorti sans payer : le fromage est parti dans sa manche !", repel_text="Alerte ! Le gendarme arrive : « Rangez ça, jeune homme. »", **kw)


def foule(repel):
    """La foule du magasin : trois files de clients honnêtes (deux vers la caisse 3, une vers la caisse 4). Pendant le scan, on ne leur répond pas (E sert au rythme)."""
    return [client("Client", shop(-8.5, -3.0), shop(-2.0, -3.0), -3.0, FILE_A, repel=repel, prefill={"route": 2, "queue": 1}),
            client("Cliente", shop(8.0, 0.25), shop(0.5, 0.25), 0.25, FILE_A, repel=repel, every=7.0, prefill={"route": 2, "queue": 1}),
            client("Client pressé", shop(-8.0, -6.2), shop(2.0, -6.2), -6.2, FILE_B, repel=repel, every=7.0, prefill={"route": 3, "queue": 2})]


add(key="m24", slug="ta_mere_la_caissiere", title="Ta mère la caissière", sub="Judith est à la caisse, Judith voit tout", hero="ginette",
    summary="Judith est caissière et agent de sécurité du supermarché : deux casquettes, un seul gilet. Un samedi de rush, le magasin est plein : presque tout le monde passe en caisse et paie, mais quelques clients empochent un fromage et filent vers la sortie sans payer. Judith doit scanner, puis repérer ceux qui ne passent pas à la caisse et alerter la gendarmerie : jamais un client qui a payé. Personne n'est blessé.",
    roles=["caissière", "vigie"], spawn=shop(3.0, 7.2), max_mistakes=5,
    stages=[
        rhythm("caisse", "Caisse 3 : appuyez sur E au rythme du bip pour scanner les articles", 12, 1.0, shop(4.5, 7.0), window=0.4, need_frac=0.5, verb="Scanner", log="Vous tenez la caisse 3. Appuyez sur E au rythme du bip pour scanner les articles : pas besoin d'être parfait.", pests=foule(False)),
        # Le magasin est plein : les clients honnêtes font la queue et paient ; les voleurs empochent au rayon puis filent à la porte sans passer en caisse.
        defend("vol", "Laissez payer les clients. Arrêtez seulement ceux qui sortent sans payer : approchez-vous et appuyez sur E", (shop(0.5, 14.0), "Sortie du magasin"),
               foule(True) + [voleur("Client suspect", shop(8.0, 0.25), shop(-3.0, 0.25), 0.25, first=10.0), voleur("Cliente suspecte", shop(-8.5, -3.0), shop(-4.0, -3.0), -3.0, first=22.0)],
               need=4, time=150, max_leaks=2, verb="Alerter la gendarmerie", reach=3.2,
               log="Les clients passent en caisse et paient : laissez-les tranquilles. Mais si quelqu'un glisse un fromage dans sa manche et file vers la porte sans payer, approchez-vous de lui et appuyez sur E pour alerter la gendarmerie. Une fausse alerte compte comme une erreur."),
    ],
    intro=[("supermarche", (-16, 8, 18), (0, 2, 0), "Judith", "Caisse 3, samedi de rush, une casquette de caissière et une de sécurité."),
           ("supermarche", (12, 5, 14), (0, 2, 0), "Paulo", "Une file interminable, et dedans un ou deux resquilleurs. Judith voit tout."),
           ("supermarche", (-8, 5, 12), (0, 2, 0), "Judith", "Je scanne, j'ensache, j'encaisse, j'alerte. Ça me fait quatre mains.")],
    done=[("supermarche", (-16, 8, 18), (0, 2, 0), "Judith", "Caisse 3 fermée. Rien volé, tout le monde a ri."), ("supermarche", (12, 5, 14), (0, 2, 0), "Le gendarme", "Judith, vous nous faites gagner un temps fou.")],
    failed=[("supermarche", (-16, 8, 18), (0, 2, 0), "Judith", "Trop de voleurs. Pas assez de mains."), ("supermarche", (12, 5, 14), (0, 2, 0), "Le gendarme", "On fera une enquête. Sans lunettes.")],
    lines={"intro": [("Judith", "Un samedi de rush. J'aime ça comme on aime un orage."), ("Paulo", "Judith, tout le monde paie en caisse. Sauf deux ou trois resquilleurs.")],
           "caisse": [("Judith", "Scanner, ensacher, encaisser. Tout est dans le rythme.")], "vol": [("Judith", "Celui qui file sans payer, c'est lui que j'alerte. Les autres, ils paient.")],
           "oups": [("Judith", "Raté.")], "repel": [("Gendarme", "Rangez ça, jeune homme.")], "item": [("Judith", "Voilà.")], "catch": [("Judith", "Voilà.")], "hit": [("Judith", "Voilà.")],
           "done": [("Judith", "Rien volé. Tout le monde a ri.")], "failed": [("Judith", "Trop de voleurs, pas assez de mains.")]})

CAISSE_SAVON = at("spawn_rue_sainte_foy", 470, 113.6)          # la caisse à savon de Kévin, nez vers la pente, juste devant le pousseur

add(key="m25", slug="savonnette_les_bains", title="Savonnette les Bains", sub="plouf garanti", hero="kevin",
    summary="La descente de caisses à savon de la fête du village : on pousse depuis la rampe du comité, on dévale la pente, et l'arrivée se fait dans l'eau de l'étang. Course d'arcade, drôle et sans danger : on tombe, on rit, on sèche.",
    roles=["pilote", "pousseur"], spawn=at("spawn_rue_sainte_foy", 458, 113.5), max_mistakes=5,
    decor=[{"kind": "paille", "at": {"poi": "spawn_rue_sainte_foy", "off": [446.0, 117.0]}, "half": 3.0,
            "path": [[20.0, -3.6], [38.0, -3.0], [58.0, -10.3], [78.0, -21.3], [98.0, -16.0], [116.0, -29.4], [132.0, -27.2], [148.0, -36.0]]}],     # piste balisée de bottes de paille (virages en S), la caisse rebondit sur les bottes
    vehicle={"kind": "caisse_savon", "at": CAISSE_SAVON, "yaw": cap(CAISSE_SAVON, at("spawn_rue_sainte_foy", 484, 114)), "label": "Caisse à savon de Kévin", "article": "la caisse à savon", "auto_board": True},
    stages=[
        rhythm("poussee", "Poussez la caisse de Kévin : appuyez sur E à chaque TOP de la jauge Tempo (5 bonnes poussées sur 8)", 8, 0.6, at("spawn_rue_sainte_foy", 467, 113.2), need_frac=0.6, verb="Pousser !", lead=5.0,
               wait_text="Rejoignez la caisse à savon (balise jaune) : la course commence par une poussée de départ", lead_text="Prêt ? Départ dans {n}… puis appuyez sur E à chaque TOP de la jauge Tempo", start_log="Top départ : appuyez sur E à chaque TOP pour lancer la caisse. Plus vous poussez en rythme, plus elle part vite."),
        goto("descente", "Course balisée ! Suivez la piste de bottes de paille jusqu'à l'étang des Bains en passant toutes les portes jaunes avant la fin du chrono (W : pousser avec les pieds, S : freiner, A/D : braquer)",
             [at("spawn_rue_sainte_foy", 504, 106.7, "Virage 1"), at("spawn_rue_sainte_foy", 524, 95.7, "Virage 2"), at("spawn_rue_sainte_foy", 544, 101.0, "Virage 3"), at("spawn_rue_sainte_foy", 562, 87.6, "Virage 4"), at("spawn_rue_sainte_foy", 578, 89.8, "Dernier virage"), at("spawn_rue_sainte_foy", 595, 80, "Étang des Bains")], 50, radius=4.5, drive=True,
             log="Le chrono tourne : 50 secondes pour atteindre l'étang des Bains. La pente fait le gros du travail : braquez dans les virages de la piste de paille, freinez avec S si ça part trop vite (S ne fait jamais marche arrière)."),
    ],
    intro=[("spawn_rue_sainte_foy", (-14, 6, 18), (0, 2, 0), "Josette", "Descente de caisses à savon : départ à la rampe du comité, arrivée à l'étang des Bains."),
           ("spawn_rue_sainte_foy", (12, 5, 14), (0, 2, 0), "Kévin", "Ma caisse a des roues de brouette et un volant de tracteur. Je me sens prêt."),
           ("spawn_rue_sainte_foy", (-8, 5, 12), (0, 2, 0), "Mémé Odette", "On note la vitesse, le style et l'éclaboussure.")],
    done=[("spawn_rue_sainte_foy", (-14, 6, 18), (0, 2, 0), "Josette", "Quelle éclaboussure ! Dix sur dix pour le style."), ("spawn_rue_sainte_foy", (12, 5, 14), (0, 2, 0), "Kévin", "Plouf. Je n'ai jamais été aussi propre.")],
    failed=[("spawn_rue_sainte_foy", (-14, 6, 18), (0, 2, 0), "Josette", "La caisse s'est arrêtée. À mi-pente."), ("spawn_rue_sainte_foy", (12, 5, 14), (0, 2, 0), "Kévin", "Au moins, j'ai séché sur place.")],
    lines={"intro": [("Kévin", "Caisse à savon. Je pousse, je descends, je plonge."), ("Mémé Odette", "Style, vitesse, éclaboussure. Dans cet ordre.")],
           "poussee": [("Paulo", "Poussée de départ ! Au tempo, les amis !"), ("Paulo", "Appuyez sur E à chaque TOP, puis la caisse dévale la pente jusqu'à l'étang.")], "descente": [("Paulo", "Vous dévalez la pente. Virage à gauche, puis à droite."), ("Paulo", "Cinquante secondes au chrono pour atteindre l'étang : passez les portes jaunes !")],
           "oups": [("Kévin", "Aïe.")], "repel": [("Kévin", "Pas le temps.")], "item": [("Kévin", "Voilà.")], "catch": [("Kévin", "Voilà.")], "hit": [("Kévin", "Voilà.")],
           "done": [("Josette", "Quelle éclaboussure. Dix sur dix.")], "failed": [("Josette", "La caisse s'est arrêtée à mi-pente.")]})

add(key="m26", slug="frouch_beach", title="Frouch Beach", sub="serviettes en danger", hero="gege",
    summary="L'été, des cars de Parisiens envahissent la plage du lac. Tonton Gégé estime que la plage, c'est comme la cave : ça ne se partage pas. Dès qu'un Parigot va se baigner, on pique sa serviette et on la jette à la poubelle. Tout le monde est poli, personne n'est blessé, et la plage se vide.",
    roles=["chapardeur", "guetteur"], spawn=at("etang_oies", 18, -14), max_mistakes=4,
    decor=[{"kind": "plage", "at": {"poi": "etang_oies", "off": [0.0, 0.0]}, "r": 24.0, "parasols": [[-10.0, -4.0], [5.0, -11.0], [-9.0, 13.0], [17.0, 9.0]]}],     # sable autour de la mare, parasols
    stages=[
        stealth("serviettes", "Jetez cinq serviettes à la poubelle sans vous faire voir des baigneurs",
                [{"at": at("etang_oies", dx, dz), "label": l, "k": "item", "col": c} for (dx, dz, l, c) in [(-14, -10, "Serviette rayée", "#e74c3c"), (-4, 12, "Serviette à rayures", "#f1c40f"), (10, 14, "Serviette à fleurs", "#e84393"), (14, -8, "Serviette bleue", "#3498db"), (2, -16, "Serviette en peluche", "#9b59b6")]],
                [guard("Baigneur qui revient", "etang_oies", [(-16, 6), (-2, 18), (16, 4)], speed=1.2, rng=9, cone=80, col="#2980b9"),
                 guard("Maître-nageur", "etang_oies", [(12, -20), (-8, -18)], speed=1.0, rng=11, cone=70, col="#e67e22", phase=5),
                 guard("Parisienne à lunettes", "etang_oies", [(9, 3), (12, 12)], speed=0.9, rng=8, cone=60, col="#c0392b", phase=3)], 300,
                deliver={"at": at("etang_oies", 24, 12), "label": "La poubelle", "what": "Serviette"}, verb="Piquer", rate=52,
                log="Dès qu'un baigneur file à l'eau, la serviette est à vous. Évitez ceux qui reviennent."),
    ],
    intro=[("etang_oies", (-14, 6, 20), (0, 2, 0), "Gégé", "La plage, c'est comme la cave : ça ne se partage pas."),
           ("etang_oies", (14, 5, 16), (0, 2, 0), "Un Parisien", "Chérie, mets de la crème, le soleil est fort."),
           ("etang_oies", (-8, 5, 14), (0, 2, 0), "Gégé", "Quand ils vont à l'eau, on vide la plage.")],
    done=[("etang_oies", (-14, 6, 20), (0, 2, 0), "Un Parisien", "Où est ma serviette ? Bon, tant pis, je rentre."), ("etang_oies", (14, 5, 16), (0, 2, 0), "Gégé", "Plage vide. Tout le monde est poli.")],
    failed=[("etang_oies", (-14, 6, 20), (0, 2, 0), "Le maître-nageur", "Monsieur, on ne vole pas les serviettes. Même poliment."), ("etang_oies", (14, 5, 16), (0, 2, 0), "Gégé", "Je reviens avec une meilleure méthode.")],
    lines={"intro": [("Gégé", "La plage, c'est une cave sans toit. Je défends mon territoire."), ("Un Parisien", "Je vais piquer une tête. Mes affaires ne risquent rien.")],
           "serviettes": [("Paulo", "Cinq serviettes, trois surveillants. Cônes de vision rouges au sol.")],
           "oups": [("Le maître-nageur", "Hé, monsieur !")], "repel": [("Gégé", "Je range.")], "item": [("Gégé", "Une de moins.")], "catch": [("Gégé", "Voilà.")], "hit": [("Gégé", "Voilà.")],
           "done": [("Un Parisien", "Où est ma serviette ? Tant pis, je rentre.")], "failed": [("Le maître-nageur", "Monsieur, on ne vole pas les serviettes.")]})

add(key="m27", slug="dj_musette", title="DJ Musette", sub="on mixe, on esquive", hero="paulo",
    summary="C'est la fête régionale : trois cents personnes sur la place, une scène, des guirlandes, et Paulo aux platines. Il est DJ officiel et artificier. Toutes les mamies ont des doléances et le suivent dans la foule : il doit passer sa musique en rythme tout en les évitant, avant de lancer le feu d'artifice.",
    roles=["DJ", "artificier"], spawn=at("place_fete", 0, 8), max_mistakes=6,
    stages=[
        rhythm("mix", "Mixez au tempo (E) et évitez les mamies qui vous suivent", 24, 0.75, at("place_fete", 0, 0), need_frac=0.6, verb="Mixer",
               pests=[pest("Mamie aux doléances", at("place_fete", -25, 14), speed=1.7, every=6, mx=3, col="#c39bd3", repel=False, touch=1.5,
                           hit_text="Une mamie vous parle de ses lunettes pendant le mix !")],
               log="Les mamies arrivent : « c'est trop fort », « mets Dalida », « où sont mes lunettes ? »."),
        rhythm("feu", "Feu d'artifice : lancez les fusées sur le temps fort (E)", 10, 1.0, at("place_fete", 0, 0), window=0.4, need_frac=0.5, verb="Lancer"),
    ],
    intro=[("place_fete", (-14, 6, 18), (0, 2, 0), "Paulo", "Trois cents personnes, une scène, un DJ. Et vingt mamies qui ont des choses à me dire."),
           ("place_fete", (12, 5, 14), (0, 2, 0), "Mémé Odette", "Mets Dalida, mon petit."), ("place_fete", (-8, 5, 12), (0, 2, 0), "Mémé Josette", "Mon petit-fils veut du rap. Et où sont mes lunettes ?")],
    done=[("place_fete", (-14, 6, 18), (0, 2, 0), "Paulo", "Feu d'artifice parfait. La foule applaudit. Les mamies aussi."), ("place_fete", (12, 5, 14), (0, 2, 0), "Mémé Odette", "Un peu fort, mais bien.")],
    failed=[("place_fete", (-14, 6, 18), (0, 2, 0), "Paulo", "Panne de tempo. Les fusées ont été tirées dans le désordre."), ("place_fete", (12, 5, 14), (0, 2, 0), "Mémé Josette", "C'était trop fort, mon petit.")],
    lines={"intro": [("Paulo", "Je suis le DJ, l'artificier et la cible des mamies."), ("Mémé Odette", "Mets Dalida.")],
           "mix": [("Paulo", "Il faut mixer au tempo et esquiver les mamies. Facile.")], "feu": [("Paulo", "Feu d'artifice dans dix temps. Prêt ?")],
           "oups": [("Mémé Josette", "Mon petit, où sont mes lunettes ?")], "repel": [("Paulo", "Voilà.")], "item": [("Paulo", "Voilà.")], "catch": [("Paulo", "Voilà.")], "hit": [("Paulo", "Voilà.")],
           "done": [("Mémé Odette", "Un peu fort, mais bien.")], "failed": [("Mémé Josette", "C'était trop fort, mon petit.")]})

add(key="m28", slug="kikinoa_clash", title="Kikinoa Clash", sub="le quinoa, c'est pas la vie", hero="gege",
    summary="Un convoi de food-trucks parisiens se pose sur la place du marché pour initier le village au quinoa. Alerte générale ! Les Bretons, remontés depuis la mission 21, viennent prêter main-forte : Bretons et Normands font front commun. On gêne, on dévie, on convertit à la galette. Aucune violence.",
    roles=["défenseur", "chef de galettes"], spawn=at("place_fete", 0, 8), max_mistakes=6,
    stages=[
        defend("vague1", "Première vague : repoussez les food-trucks à la galette avant qu'ils n'atteignent le marché", (at("place_fete", 0, 0), "Place du marché"),
               [pest("Food-truck Quinoa Power", at("supermarche", -7.5, 13.3), to=at("place_fete", 0, 0), speed=1.6, every=6, mx=3, effect="leak", total=10, col="#27ae60",
                     leak_text="Un food-truck est arrivé sur la place !", repel_text="Galette ! Le food-truck repart converti au sarrasin.")],
               need=8, time=120, max_leaks=3, verb="Lancer une galette", reach=3.6, log="Quinoa Power, Graines & Co, Bol Éthique : trois food-trucks. Kenavo, l'oppresseur !"),
        defend("vague2", "Seconde vague : Bretons et Normands font front commun", (at("place_fete", 0, 0), "Place du marché"),
               [pest("Food-truck Bol Éthique", at("supermarche", -16.4, 4.9), to=at("place_fete", 0, 0), speed=2.1, every=5, mx=4, effect="leak", total=12, col="#16a085",
                     leak_text="Un bol de quinoa a atteint la place !", repel_text="Galette ! Un bol éthique devient une crêpe.")],
               need=10, time=120, max_leaks=3, verb="Lancer une galette", reach=3.6),
    ],
    intro=[("place_fete", (-14, 6, 18), (0, 2, 0), "Un vendeur de quinoa", "Mangez conscient ! Sans gluten, sans calva, sans âme !"),
           ("place_fete", (12, 5, 14), (0, 2, 0), "Un Breton", "Kenavo, l'oppresseur ! Bretons et Normands, même combat !"),
           ("place_fete", (-8, 5, 12), (0, 2, 0), "Gégé", "On les convertit à la galette. Avec le sourire.")],
    done=[("place_fete", (-14, 6, 18), (0, 2, 0), "Un vendeur de quinoa", "J'ai goûté la galette. Je change de métier."), ("place_fete", (12, 5, 14), (0, 2, 0), "Un Breton", "Kenavo, Frouch ! Et merci pour le calva.")],
    failed=[("place_fete", (-14, 6, 18), (0, 2, 0), "Un vendeur de quinoa", "Dégustation de quinoa pour tout le monde !"), ("place_fete", (12, 5, 14), (0, 2, 0), "Gégé", "On se rattrapera. Avec une bonne galette.")],
    lines={"intro": [("Gégé", "Un convoi de food-trucks. Du quinoa. Place du marché."), ("Un Breton", "Kenavo, l'oppresseur !")],
           "vague1": [("Paulo", "Trois food-trucks en approche. Galettes prêtes !")], "vague2": [("Paulo", "Seconde vague, plus rapide. Tenez bon.")],
           "oups": [("Gégé", "Raté.")], "repel": [("Gégé", "Galette !")], "item": [("Gégé", "Voilà.")], "catch": [("Gégé", "Voilà.")], "hit": [("Gégé", "Voilà.")],
           "done": [("Un Breton", "Kenavo, Frouch. Merci pour le calva.")], "failed": [("Un vendeur de quinoa", "Dégustation pour tout le monde !")]})

# Mission 29 : la distillerie (Pommier & Fils) et la carrière de pierres du Bocage. Le fût part de la cour de la distillerie, traverse tout le village à pied (≈ 780 m),
# et finit dans une cave d'affinage au fond de la carrière (cuvette plate, pente de 14° sur les bords).
CAVE, CAVE_DEPOT, CAVE_FACE = None, None, None


def _cave():
    c = zone("carriere_pierres", 24, -6)
    yaw = cap(c, at("carriere_pierres", -40, 10))             # la cave regarde la rampe d'entrée
    d = {"kind": "cave", "at": c, "yaw": yaw, "titre": "CAVE D'AFFINAGE", "sous_titre": "Pommier & Fils - depuis 1987"}
    return d, at("carriere_pierres", *loc(c, yaw, 0.0, -3.4)), at("carriere_pierres", *loc(c, yaw, 0.0, -2.4))


CAVE, CAVE_DEPOT, CAVE_FACE = _cave()

add(key="m29", slug="cave_de_la_carriere", title="La cave de la carrière", sub="vieilli en profondeur", hero="gege",
    summary="L'Inspectrice contrôle la distillerie Pommier & Fils demain à l'aube. Le plus vieux fût de calva (1987) ne doit pas s'y trouver : Gégé le sort de la cour sous le nez des contrôleurs, le convoie à pied à travers le village jusqu'à la carrière de pierres du Bocage, et le cache dans la cave d'affinage, au fond. Les contrôleurs suivent le parfum.",
    roles=["convoyeur", "guetteur"], spawn=at("usine_calva", -16, 18), decor=[CAVE], max_mistakes=5,
    stages=[
        stealth("fut", "Sortez le fût de 1987 de la distillerie sans croiser les contrôleurs, puis roulez-le jusqu'à la cave de la carrière",
                [{"at": at("usine_calva", 17, 4), "label": "Fût de 1987", "k": "item", "shape": "fut", "col": "#8b5a2b", "act": "Le fût de 1987 sur l'épaule : trente litres de patience."}],
                [guard("Contrôleur Dupont", "usine_calva", [(-20, -16), (20, -16), (20, 16)], speed=1.5, rng=11, cone=75, col="#2c3e50"),
                 guard("Contrôleuse Martin", "usine_calva", [(22, 20), (-22, 20)], speed=1.3, rng=10, cone=70, col="#34495e", phase=5)],
                470, deliver={"at": CAVE_DEPOT, "label": "Cave d'affinage", "what": "Fût de 1987"}, verb="Prendre", rate=50,
                pests=[pest("Contrôleur flaireur", zone("usine_calva", -12, -14, 4.0), speed=2.6, every=60, mx=1, col="#566573", touch=1.6, first=70,
                            hit_text="Le contrôleur renifle le fût : « Ça sent la pomme, monsieur. »", repel_text="Un verre de jus de pomme : le contrôleur repart, rassuré.")],
                log="Deux contrôleurs patrouillent dans la cour. Le fût est au fond, près des alambics : cône rouge au sol, évitez-le."),
        defend("inspection", "L'Inspectrice monte à la carrière : arrêtez ses contrôleurs avant la cave", (CAVE_FACE, "Cave d'affinage"),
               [pest("Contrôleur curieux", at("carriere_pierres", -40, 12), to=CAVE_FACE, speed=1.9, every=7, mx=3, effect="leak", total=9, col="#566573",
                     leak_text="Un contrôleur a mis le nez dans la cave !", repel_text="Une tournée de jus de pomme : le contrôleur fait demi-tour.")],
               need=6, time=130, max_leaks=3, verb="Offrir un jus de pomme", reach=3.4, log="Ils ont suivi le parfum jusqu'à la carrière. Un jus de pomme chacun, et ils repartent."),
        rhythm("trinquer", "L'Inspectrice goûte : trinquez au tempo pour la rassurer (E)", 12, 0.9, CAVE_FACE, need_frac=0.55, verb="Trinquer", window=0.36),
    ],
    intro=[("usine_calva", (-20, 8, 26), (0, 3, 0), "Gégé", "Mon fût de 1987 ne doit pas dormir ici cette nuit. Il a besoin d'air frais. Et d'obscurité."),
           ("usine_calva", (18, 6, 22), (0, 2.5, 0), "Ginette", "Deux contrôleurs dans la cour. Et un troisième, plus loin, qui renifle."),
           ("carriere_pierres", (-44, 14, 20), (24, 3, -6), "Paulo", "Cave d'affinage au fond de la carrière. Sept cent quatre-vingts mètres à pied. Bonne promenade.")],
    done=[("carriere_pierres", (-44, 14, 20), (24, 3, -6), "Inspectrice Hautefeuille", "Rien dans la distillerie, rien dans la carrière. Je n'ai pourtant jamais été aussi suspicieuse."), ("carriere_pierres", (6, 8, 34), (24, 3, -6), "Gégé", "Trente-sept ans de patience. Et une bonne cave.")],
    failed=[("usine_calva", (-20, 8, 26), (0, 3, 0), "Inspectrice Hautefeuille", "Un fût de 1987, sans déclaration. Je vais devoir noter ça."), ("usine_calva", (18, 6, 22), (0, 2.5, 0), "Gégé", "Je n'étais pas là. Le fût non plus.")],
    lines={"intro": [("Gégé", "Demain à l'aube, l'Inspectrice contrôle la distillerie. Mon fût de 1987 prend l'air."), ("Ginette", "À pied. Sur sept cents mètres. En roulant un fût.")],
           "fut": [("Paulo", "Contrôleurs en patrouille dans la cour. Un fût, une brouette, et du sang-froid.")],
           "inspection": [("Paulo", "Ils ont suivi le parfum jusqu'à la carrière. Jus de pomme en réserve ?")],
           "trinquer": [("Inspectrice Hautefeuille", "Un petit verre ? Strictement pour le contrôle.")],
           "oups": [("Inspectrice Hautefeuille", "Ça sent la pomme, ici. Beaucoup.")], "repel": [("Gégé", "Un jus de pomme ? C'est la maison qui offre.")],
           "item": [("Gégé", "Il est lourd, mais il est vieux, il a le droit.")], "catch": [("Gégé", "Voilà.")], "hit": [("Gégé", "Voilà.")],
           "done": [("Inspectrice Hautefeuille", "Rien à signaler. Strictement rien. Vraiment rien.")], "failed": [("Inspectrice Hautefeuille", "Un fût sans déclaration. Je note.")]})


# Mission 30 « Assaut Poul(allié) » : le nouveau maire inaugure une usine de fast fashion (fictive : VITEFRINGUE) sur le pré de Mémé Odette ; ses oies mangent du camembert, décollent en formation
# de guerre aérienne et larguent une pluie de fientes qui fait fondre l'usine, pendant que des poules alliées donnent l'assaut au sol (elles picorent le ruban).
FAB = zone("debarquement_bretons", 28, 0, 15.0)
DECOLLAGE = at("pre_vaches", -32, 0, "Piste d'envol")
FAB_YAW = cap(FAB, DECOLLAGE)                                  # l'entrée (côté ruban) regarde la piste d'envol
RUBAN = at("debarquement_bretons", *loc(FAB, FAB_YAW, 0.0, -10.6))
ADMIRER = at("debarquement_bretons", *loc(FAB, FAB_YAW, 0.0, -17.0), "Admirer l'usine fondre")
CAP_USINE = at("debarquement_bretons", *loc(FAB, FAB_YAW, 0.0, -4.0))            # le cap du décollage : droit sur l'entrée de l'usine
ODETTE_PNJ = {"kind": "pnj", "at": at("enclos_odette", -2, 11), "yaw": 180.0, "label": "Mémé Odette", "col": "#8e44ad"}
FABRIQUE = {"kind": "fabrique", "at": FAB, "yaw": FAB_YAW, "w": 26.0, "d": 16.0, "titre": "VITEFRINGUE", "sous_titre": "La mode jetable à 2 €", "maire": "Le nouveau maire"}

add(key="m30", slug="assaut_poul_allie", title="Assaut Poul(allié)", sub="le siège des oies", hero="odette", avatar=True,
    summary="Le nouveau maire inaugure VITEFRINGUE, une usine de fast fashion, sur le pré de Mémé Odette. Les oies avalent du camembert, décollent en formation de guerre aérienne et larguent une pluie de fientes qui fait fondre l'usine, pendant que des poules alliées donnent l'assaut au sol.",
    roles=["cheffe d'escadrille", "ailière"], spawn=at("enclos_odette", -8, 8), decor=[ODETTE_PNJ, FABRIQUE], flock={"n": 8, "at": at("enclos_odette", -5, 6)}, max_mistakes=5,
    stages=[
        collect("camembert", "Mangez du camembert : les fientes en seront plus corrosives", [dict(it, shape="camembert") for it in ring("stock_fromage_2", 8, 10, "Camembert n°{}", col="#f1e3a1")], 75, verb="Picorer", need=8,
                pests=[pest("Vigile de VITEFRINGUE", at("stock_fromage_2", 30, -14), speed=2.2, every=20, mx=1, col="#566573", touch=1.5, first=6,
                            hit_text="Un vigile vous chasse du pré à coups de sac plastique !", repel_text="HONK ! Le vigile s'enfuit, son badge de travers.")],
                log="Les camemberts sont autour du stand. Un vigile rôde : un HONK (E) le fait reculer."),
        takeoff("piste", "Rejoignez la piste d'envol et décollez en formation de guerre aérienne", DECOLLAGE, CAP_USINE, time=75,
                log="Toute l'escadrille derrière vous : à la piste, puis E pour décoller. Ensuite, gauche et droite pour virer, avant et arrière pour la vitesse."),
        bombing("bombe", "Survolez l'usine et larguez les fientes (E) : une pluie de fientes la fera fondre",
                {"at": FAB, "w": 26.0, "d": 16.0, "yaw": FAB_YAW, "label": "Usine VITEFRINGUE"}, 6, 20, 150, cooldown=1.0, verb="Larguer !",
                allies=[{"label": "Poule alliée", "from": at("enclos_odette", 6, -10), "to": RUBAN, "speed": 3.8, "every": 9, "total": 4, "first": 4, "bonus": 2, "col": "#f4f0e6",
                         "arrive_text": "Une poule alliée picore le ruban : +2 !"}],
                log="Six salves de fientes. Quatre poules alliées montent à l'assaut du ruban : chacune compte pour deux impacts."),
        goto("fonte", "Posez-vous devant le maire et admirez l'usine qui fond", [ADMIRER], 60, radius=7.0),
    ],
    intro=[("enclos_odette", (-14, 8, 16), (0, 1.5, 0), "Mémé Odette", "Mes petites ! Le nouveau maire inaugure demain une usine de fripes à deux euros, sur mon pré. C'est la guerre."),
           ("debarquement_bretons", (-10, 6, 16), (28, 3, 0), "Le maire", "Chers administrés ! Une usine, c'est des emplois, des vêtements qui durent une semaine et un parking !"),
           ("stock_fromage_2", (-10, 5, 12), (0, 1, 0), "Ginette", "D'abord, le camembert. Ça donne du caractère. Et du volume.")],
    done=[("debarquement_bretons", (-14, 8, 18), (28, 2, 0), "Le maire", "Le ruban a fondu. L'usine aussi. Je ne sais plus s'il faut démissionner ou goûter."), ("enclos_odette", (14, 5, 14), (0, 1.5, 0), "Mémé Odette", "Un pré, ça ne se bétonne pas. Ça se broute.")],
    failed=[("debarquement_bretons", (-14, 8, 18), (28, 2, 0), "Le maire", "Cérémonie réussie ! Merci à nos amies les oies pour l'ambiance."), ("enclos_odette", (14, 5, 14), (0, 1.5, 0), "Mémé Odette", "On recommence demain. Avec plus de camembert.")],
    lines={"intro": [("Mémé Odette", "Mes petites ! Une usine de fripes à deux euros sur mon pré : on riposte par les airs."), ("Ginette", "Je prends les poules. Elles ont des comptes à régler avec le ruban.")],
           "camembert": [("Mémé Odette", "Une oie qui n'a pas mangé de camembert ne largue que du blanc de poule.")],
           "piste": [("Mémé Odette", "À la piste d'envol, tout le monde ! Formation en V, le bec dans le vent.")],
           "decollage": [("Mémé Odette", "Décollage ! Honk honk, mes aviatrices !")],
           "bombe": [("Paulo", "Cap sur l'usine. Les fientes sont à volonté, le vent est de face.")],
           "largage": [("Mémé Odette", "Larguez ! Qu'il pleuve du solide !")],
           "fonte": [("Le maire", "Mon usine ! Elle coule ? Mais c'est du béton écologique, garanti trois jours !")],
           "oups": [("Le maire", "Mes vigiles ! À moi !")], "repel": [("Mémé Odette", "Un honk bien placé, ma fille.")],
           "item": [("Mémé Odette", "Miam. Un de plus.")], "catch": [("Mémé Odette", "Voilà.")], "hit": [("Mémé Odette", "Voilà.")],
           "done": [("Le maire", "Le ruban a fondu. L'usine aussi."), ("Mémé Odette", "Un pré, ça ne se bétonne pas. Ça se broute.")],
           "failed": [("Le maire", "Cérémonie réussie ! Merci aux oies pour l'ambiance.")]})


# --- Sorties ------------------------------------------------------------------------------------------------------------------------------------

SPEAKER_FIX = {"Le soigneur": "Le soigneur", "Gendarme": "Gendarme", "Judith": "Judith"}


def mid(m):
    return f"{m['key']}_{m['slug']}"


def requires(m):
    """Mission qui ouvre celle-ci, dans la même saison (saison 1 : 1-9, saison 2 : 10-19, saison 3 : 20-30) ; vide pour la première d'une saison."""
    n = int(m["key"][1:])
    if n in (10, 20):
        return ""
    if n == 18:
        return "m17_picogny_fc"
    pm = next(x for x in M if int(x["key"][1:]) == n - 1)
    return mid(pm)


def step_type(kind):
    return {"collect": "collect", "stealth": "stealth", "goto": "event", "rhythm": "rhythm_battle", "defend": "sabotage_defend", "chase": "event", "shoot": "event", "sling": "event", "aire": "event", "takeoff": "event", "bombing": "event"}[kind]


# Heure du jour de chaque mission (de, à) sur ~10 min de jeu : le soleil et la nuit suivent le scénario (lampadaires, fenêtres, phares réagissent).
HOURS = {"m10": (14.0, 15.5), "m11": (15.0, 16.0), "m12": (10.0, 11.0), "m14": (16.5, 18.0), "m15": (20.3, 22.3), "m16": (22.0, 23.5),
         "m18": (14.0, 15.0), "m19": (19.0, 20.5), "m20": (9.0, 10.0), "m21": (17.0, 18.5), "m22": (18.0, 19.5), "m23": (13.0, 14.5), "m24": (14.0, 15.0),
         "m25": (15.0, 16.0), "m26": (15.0, 16.0), "m27": (20.0, 23.0), "m28": (11.0, 12.0), "m29": (10.0, 11.0), "m30": (11.0, 12.0)}


def write_mission(m):
    if m["key"] in HOURS and not m.get("hour"):
        m["hour"] = {"from": HOURS[m["key"]][0], "to": HOURS[m["key"]][1], "span": 600.0}
    stages = m["stages"]
    steps = [{"id": "intro", "type": "cutscene", "skip": "majority_vote"}]
    for s in stages:
        steps.append({"id": s["id"], "type": step_type(s["kind"]), "events": [s["kind"] + "_fait"]})
    steps.append({"id": "outro", "type": "cutscene"})
    roles = [re.sub(r"[^a-z_]", "", r.lower().replace(" ", "_").replace("é", "e").replace("è", "e")) for r in m["roles"]]
    d = {"id": mid(m), "title": m["title"], **({"hero": m["hero"]} if m.get("hero") else {}), "requires": [requires(m)] if requires(m) else [], "players": {"min": 1, "max": 4}, "summary": m["summary"], "roles": roles,
         "companions": {r: ["gege", "ginette", "radio", "kevin"][i % 4] for i, r in enumerate(roles)},
         "steps": steps, "checkpoints": [], "medals": m["medals"], "rewards": {"reputation": m["reputation"], "unlocks": []},
         "gameplay": {"spawn": m["spawn"], "stages": stages, "max_mistakes": m["max_mistakes"], **({"decor": m["decor"]} if m.get("decor") else {}), **({"vehicle": m["vehicle"]} if m.get("vehicle") else {}), **({"flock": m["flock"]} if m.get("flock") else {}), **({"hour": m["hour"]} if m.get("hour") else {}),
                      "done_text": "Mission accomplie : %s." % m["title"], "failed_text": "Mission ratée : %s." % m["title"]}}
    (ROOT / "missions" / f"{mid(m)}.json").write_text(json.dumps(d, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def best_cam(poi, pref, look):
    """Plan dégagé : le point regardé est ramené hors des bâtiments, puis on cherche (en tournant de 30° depuis la direction voulue, à plusieurs hauteurs) une caméra
    sans bâtiment ni relief entre elle et le sujet. Renvoie (décalage caméra, décalage du regard) relatifs au lieu."""
    from shapely.geometry import LineString
    px, pz = POIS[poi]["position"]
    lx, lz = px + look[0], pz + look[2]
    if not libre(lx, lz):
        for r in range(2, 30, 2):
            c = [(lx + math.cos(2 * math.pi * k / 12) * r, lz + math.sin(2 * math.pi * k / 12) * r) for k in range(12)]
            c = [q for q in c if libre(*q)]
            if c:
                lx, lz = c[0]
                break
    look_off = [round(lx - px, 1), look[1], round(lz - pz, 1)]
    gp = sol(px, pz)
    a0 = math.atan2(pref[2] - look[2], pref[0] - look[0])
    r0 = max(16.0, min(math.hypot(pref[0], pref[2]), 24.0))
    for h in (9.0, 13.0, 18.0, 26.0):
        for r in (r0, r0 + 6, r0 + 12):
            for k in range(12):
                a = a0 + (1 if k % 2 else -1) * math.radians(30) * ((k + 1) // 2)
                cx, cz = lx + math.cos(a) * r, lz + math.sin(a) * r
                if not libre(cx, cz) or sol(cx, cz) > gp + h - 2.5:
                    continue
                seg = LineString([(cx, cz), (lx, lz)])
                if any(BAT[i].intersects(seg) for i in TB.query(seg)):
                    continue
                ok = True
                for t in range(1, 20):
                    u = t / 20
                    y = gp + h + (gp + look_off[1] - gp - h) * u
                    if sol(cx + (lx - cx) * u, cz + (lz - cz) * u) > y - 1.5:
                        ok = False
                        break
                if ok:
                    return [round(cx - px, 1), h, round(cz - pz, 1)], look_off
    return list(pref), list(look)


def cine(m, when, shots, with_title=False, dur=5.0):
    out = {"schemaVersion": 1, "id": f"{m['key']}_{when}", "mission": m["key"], "when": when}
    if with_title:
        out["title"] = m["title"]
        out["subtitle"] = m["sub"][:80]
    shots_out = []
    for poi, cam, look, who, text in shots:
        cam_off, look_off = best_cam(poi, cam, look)
        shots_out.append({"dur": dur, "cam": {"at": poi, "off": cam_off}, "look": {"at": poi, "off": look_off}, "fov": 55, "caption": {"who": who, "text": text}})
    out["shots"] = shots_out
    (ROOT / "narrative/cinematics" / f"{m['key']}_{when}.json").write_text(json.dumps(out, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def write_yarn(m):
    k = m["key"]
    out = [f"// {m['title']} — dialogues de la mission {int(k[1:])} (générés par tools/gen_bonus_missions.py)."]
    for node, lines in m["lines"].items():
        title = f"{k}_{node}"
        out += [f"title: {title}", "---"]
        for i, (who, text) in enumerate(lines, 1):
            out.append(f"{who}: {text} #line:{title}_{i:02d}")
        out.append("===")
    (ROOT / "narrative/dialogues" / f"{mid(m)}.yarn").write_text("\n".join(out) + "\n", encoding="utf-8")


def write_registry():
    p = ROOT / "game/scripts/world/mission_registry.gd"
    s = p.read_text(encoding="utf-8")
    ents = ['\t"m17": {"id": "m17_picogny_fc", "script": "res://scripts/world/missions/mission_m17.gd", "on_foot": true, "title": "Le Picogny FC", "requires": "m16_dylan_veut_ses_pieces"},']
    for m in M:
        ents.append('\t"%s": {"id": "%s", "script": "res://scripts/world/missions/%s.gd", "on_foot": true%s, "title": "%s", "requires": "%s"},' % (m["key"], mid(m), m.get("script", "mission_generic"), ', "avatar": "%s"' % ("oie" if m["avatar"] is True else m["avatar"]) if m.get("avatar") else "", m["title"].replace('"', '\\"'), requires(m)))
    s = re.sub(r"const EXTRA := \{.*?\n\}\n", "const EXTRA := {\n" + "\n".join(ents) + "\n}\n", s, flags=re.S)
    p.write_text(s, encoding="utf-8")


def main():
    for m in M:
        write_mission(m)
        write_yarn(m)
        cine(m, "intro", m["intro"], with_title=True, dur=6.0)
        cine(m, "done", m["done"], dur=5.5)
        cine(m, "failed", m["failed"], dur=5.5)
    write_registry()
    (ROOT / "tools/bonus_missions.json").write_text(json.dumps([{"key": m["key"], "id": mid(m), "title": m["title"], "sub": m["sub"]} for m in M], ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(len(M), "missions générées")


if __name__ == "__main__":
    main()
