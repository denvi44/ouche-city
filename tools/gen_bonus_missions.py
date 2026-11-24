#!/usr/bin/env python3
"""Génère les missions bonus 10 à 28 (sauf 17, écrite à la main) : données de mission (contrat + bloc `gameplay`), dialogues Yarn, cinématiques, entrées du registre.
Tous les lieux de jeu sont recalés ici sur un sol libre (hors bâtiment et plan d'eau) d'après les tuiles du cartographe : le décalage choisi est écrit dans le JSON.
Usage : python3 tools/gen_bonus_missions.py   (puis `make city`, et tools/gen_bonus_logos.sh pour les logos)."""
import glob
import json
import math
import re
from pathlib import Path

from shapely.geometry import Point, Polygon
from shapely.strtree import STRtree

ROOT = Path(__file__).resolve().parents[1]
POIS = {p["id"]: p for p in json.loads((ROOT / "gis/out/poi.json").read_text(encoding="utf-8"))["pois"]}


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


def collect(sid, text, items, time, deliver=None, verb="Prendre", need=None, pests=None, log=None, done_log=None):
    s = {"id": sid, "kind": "collect", "text": text, "items": items, "time": time, "verb": verb}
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


def goto(sid, text, points, time, pests=None, radius=3.6, log=None):
    s = {"id": sid, "kind": "goto", "text": text, "points": [{"at": p, "label": p.get("label", "Étape")} for p in points], "time": time, "radius": radius}
    if pests:
        s["pests"] = pests
    if log:
        s["intro_log"] = log
    return s


def stealth(sid, text, items, guards, time, goal=None, deliver=None, verb="Prendre", rate=55.0, need=None, log=None):
    s = {"id": sid, "kind": "stealth", "text": text, "items": items, "guards": guards, "time": time, "verb": verb, "alert_rate": rate}
    if goal:
        s["goal"] = {"at": goal, "label": goal.get("label", "Sortie")}
    if deliver:
        s["deliver"] = deliver
    if need:
        s["need"] = need
    if log:
        s["intro_log"] = log
    return s


def rhythm(sid, text, beats, period, at_place, window=0.32, need_frac=0.6, verb="Au rythme !", time=None, pests=None, log=None):
    s = {"id": sid, "kind": "rhythm", "text": text, "beats": beats, "period": period, "window": window, "need_frac": need_frac, "at": at_place, "verb": verb}
    if time:
        s["time"] = time
    if pests:
        s["pests"] = pests
    if log:
        s["intro_log"] = log
    return s


def defend(sid, text, target, pests, need, time, max_leaks=4, verb="Repousser", reach=None, log=None):
    s = {"id": sid, "kind": "defend", "text": text, "target": {"label": target[1], **target[0]}, "pests": pests, "need": need, "time": time, "max_leaks": max_leaks, "repel_label": verb}
    if reach:
        s["repel_reach"] = reach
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


def shoot(sid, text, path, aim, label, need, ammo, time, speed=4.5, radius=3.4, verb="Tirer", hit_text="Touché !", log=None):
    s = {"id": sid, "kind": "shoot", "text": text, "path": path, "aim": aim, "label": label, "need": need, "ammo": ammo, "time": time, "speed": speed, "radius": radius, "verb": verb, "hit_text": hit_text}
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


add(key="m10", slug="foire_aux_fromages", title="La foire aux fromages", sub="coulants, mais pas trop", hero="gege",
    summary="La foire ouvre à 14 h et la fromagerie est en panne de froid : rapatrier cinq camemberts jusqu'au stand du jury sans les laisser couler, pendant qu'un espion breton veut les « goûter pour vérifier ».",
    roles=["porteur", "guetteur"], spawn=at("stock_fromage_2", -6, 4),
    stages=[
        collect("fromages", "Rapportez les camemberts au stand du jury avant qu'ils ne coulent", ring("stock_fromage_2", 5, 12, "Camembert n°{}", col="#f1e3a1"), 340,
                deliver={"at": at("place_fete", 6, 6), "label": "Stand du jury", "what": "Camembert"}, verb="Prendre",
                pests=[pest("Espion breton", at("debarquement_bretons", -10, 5), speed=2.1, every=18, mx=1, col="#e8c820", hit_text="L'espion goûte un camembert « pour vérifier » !", repel_text="L'espion repart, vexé, avec un peu de croûte.")],
                log="Le jury ouvre dans quatre minutes. Gare à l'espion en ciré jaune."),
        goto("jury", "Présentez-vous au jury de la foire", [at("place_fete", 12, -4, "Jury de la foire")], 40),
    ],
    intro=[("stock_fromage_2", (-14, 8, 16), (0, 1.5, 0), "Gégé", "Un camembert, c'est comme un secret : plus on le secoue, plus ça se répand."),
           ("place_fete", (-12, 6, 14), (0, 2, 0), "Le speaker du stade", "La foire aux fromages ouvre dans quatre minutes. Le jury a faim."),
           ("debarquement_bretons", (-10, 5, 14), (0, 1.5, 0), "Ginette", "Regarde, là-bas, un ciré jaune. Les Bretons nous ont envoyé un espion.")],
    done=[("place_fete", (-12, 6, 14), (0, 2, 0), "Josette", "Cœur coulant, croûte fleurie : première place pour Gégé !"), ("place_fete", (14, 5, 10), (0, 2, 0), "Gégé", "Je ne le dis pas souvent, mais là, j'ai mérité ma tartine.")],
    failed=[("place_fete", (-12, 6, 14), (0, 2, 0), "Josette", "Ce jury est mou, comme les camemberts. Recommençons demain."), ("place_fete", (14, 5, 10), (0, 2, 0), "Gégé", "Un camembert ne se bouscule pas. J'aurais dû prendre la brouette.")],
    lines={"intro": [("Gégé", "Dix camemberts pour le jury, et la fromagerie qui tombe en panne de froid. Pile le bon jour."), ("Ginette", "Dépêche-toi, ils coulent déjà.")],
           "fromages": [("Kévin Radio", "Alerte fromages : cinq camemberts à rapatrier. Évitez les secousses et les Bretons."), ("Gégé", "On les porte comme des œufs. Des œufs qui sentent.")],
           "oups": [("Gégé", "Mon camembert ! Il se répand !")], "repel": [("Gégé", "Ouste, l'espion ! Ici, on goûte en dernier.")],
           "item": [("Gégé", "Un de plus.")], "catch": [("Gégé", "Pris.")], "hit": [("Gégé", "Touché !")],
           "jury": [("Josette", "Voyons voir ça de près. Du nez d'abord, de la bouche ensuite.")],
           "done": [("Josette", "Cœur coulant, croûte fleurie. Gégé gagne la foire.")], "failed": [("Josette", "Trop mou. Même le chien n'en veut pas.")]})

add(key="m11", slug="course_de_tracteurs", title="Course de tracteurs", sub="à 8 à l'heure", hero="gege",
    summary="Le concours de tracteurs de la foire récompense la précision, pas la vitesse. Dylan a truqué le sien (turbo à purin) : il faut passer le parcours d'adresse puis gagner le tire-à-corde, sans écraser de poule.",
    roles=["pilote", "supporter"], spawn=at("spawn_rue_sainte_foy", 0, 0),
    stages=[
        goto("slalom", "Parcours d'adresse : passez les balises dans l'ordre",
             [at("spawn_rue_sainte_foy", 0, -15, "Botte n°1"), at("cave_gege", 6, 10, "Botte n°2"), at("garage_kevin", -8, 12, "Botte n°3"), at("eglise", 8, 15, "Botte n°4"), at("mairie", -10, 5, "Arrivée")], 200,
             pests=[pest("Poule de Ginette", at("poulailler_ginette", 0, -30), speed=1.7, every=16, mx=1, col="#f4f0e6", touch=1.2, hit_text="Une poule écrasée ! L'Inspectrice grimace.", repel_text="La poule s'écarte, outrée.")]),
        rhythm("corde", "Tire-à-corde : tirez au rythme (E)", 14, 0.8, at("stand_comite", 0, 12), need_frac=0.55, verb="Tirer !"),
    ],
    intro=[("mairie", (-16, 8, 18), (0, 2, 0), "Dylan", "Mon tracteur, il a un moteur de Ferrari. Enfin, le moteur de la tondeuse d'une Ferrari."),
           ("eglise", (14, 6, 16), (0, 2, 0), "Gégé", "On n'est pas là pour aller vite. On est là pour aller bien."),
           ("stand_comite", (-10, 5, 12), (0, 1.5, 0), "L'Inspectrice", "Propreté, sourire, et zéro poule écrasée. Je note tout.")],
    done=[("mairie", (-16, 8, 18), (0, 2, 0), "L'Inspectrice", "Un sans-faute. Je le dirai à Dylan avec tact."), ("mairie", (12, 5, 14), (0, 2, 0), "Dylan", "Le turbo à purin avait un défaut. Il sentait trop fort pour gagner.")],
    failed=[("mairie", (-16, 8, 18), (0, 2, 0), "Dylan", "Mon tracteur a gagné. Ne me remerciez pas, je suis déjà ému."), ("mairie", (12, 5, 14), (0, 2, 0), "Gégé", "On s'est fait battre par un turbo à purin. Ça, c'est dur.")],
    lines={"intro": [("Dylan", "Pas de vitesse, de la précision ! Moi je suis précis comme un cabri sur un trampoline."), ("Gégé", "Huit à l'heure, on a le temps de voir les poules.")],
           "slalom": [("Gégé", "Bottes de paille dans l'ordre. Gauche, droite, gauche, devant le café.")], "corde": [("Kévin Radio", "Tire-à-corde ! Au rythme, les amis !")],
           "oups": [("L'Inspectrice", "Une poule, monsieur. Une.")], "repel": [("Gégé", "Pousse-toi, la poule, c'est un concours officiel.")],
           "item": [("Gégé", "Balise validée.")], "catch": [("Gégé", "Hop.")], "hit": [("Gégé", "Hop.")],
           "done": [("L'Inspectrice", "Un sans-faute. Je suis presque émue.")], "failed": [("Dylan", "Mon tracteur a gagné. Quelle surprise.")]})

add(key="m12", slug="inspectrice_debarque", title="L'Inspectrice débarque", sub="chut", hero="ginette",
    summary="L'Inspectrice Hautefeuille visite Frouch. Il faut lui faire visiter le village sans qu'elle voie l'alambic clandestin de Gégé ni les oies dans la cuisine du café : on cache tout, puis on la conduit à la mairie.",
    roles=["guide", "guetteur"], spawn=at("mairie", -10, 8),
    stages=[
        stealth("cacher", "Cachez l'alambic et les oies sans que l'Inspectrice vous voie",
                [{"at": at("cave_gege", 5, 8), "label": "Alambic de Gégé", "k": "item", "col": "#b87333", "act": "Alambic planqué sous une bâche."},
                 {"at": at("fete_pomme", -8, 8), "label": "Oie dans la cuisine", "k": "item", "col": "#f4f0e6", "act": "L'oie est partie bouder dans le jardin."},
                 {"at": at("comite_fetes", 12, 4), "label": "Fût de calva", "k": "item", "col": "#8b5a2b", "act": "Fût déplacé « pour le nettoyage »."},
                 {"at": at("eglise", -14, 6), "label": "Oie dans le café", "k": "item", "col": "#f4f0e6", "act": "Oie rangée derrière le comptoir."}],
                [guard("L'Inspectrice", "mairie", [(-20, 30), (0, -10), (20, -40)], speed=1.5, rng=11, cone=80, col="#2c3e50"),
                 guard("Adjoint de l'Inspectrice", "cave_gege", [(-10, 0), (14, -6)], speed=1.2, rng=8, cone=60, col="#34495e", phase=6)],
                300, goal=at("mairie", 5, 14, "Mairie"), verb="Cacher", rate=48,
                log="Elle arrive par la rue. Cachez tout ce qui sent le calva ou la plume."),
    ],
    intro=[("mairie", (-16, 8, 18), (0, 2, 0), "L'Inspectrice", "Je viens contrôler les conditions de conservation du calva. Entièrement par hasard."),
           ("cave_gege", (-10, 5, 12), (0, 1.5, 0), "Gégé", "Il y a un alambic dans ma cave. Qui a dit qu'il fallait le cacher ?"),
           ("fete_pomme", (12, 5, 14), (0, 1.5, 0), "Ginette", "Et il y a des oies dans la cuisine du café. Chut.")],
    done=[("mairie", (-16, 8, 18), (0, 2, 0), "L'Inspectrice", "Tout est en ordre. C'est suspect, mais c'est en ordre."), ("cave_gege", (12, 5, 12), (0, 1.5, 0), "Gégé", "Jamais vu de cave aussi propre. Même moi, je ne la reconnais plus.")],
    failed=[("mairie", (-16, 8, 18), (0, 2, 0), "L'Inspectrice", "Une oie. Dans la cuisine. Avec un tablier."), ("cave_gege", (12, 5, 12), (0, 1.5, 0), "Ginette", "Elle voulait juste aider.")],
    lines={"intro": [("Ginette", "L'Inspectrice arrive. Cachez l'alambic, cachez les oies, cachez Gégé."), ("Gégé", "Je suis très caché. C'est juste moi qui dépasse.")],
           "cacher": [("Kévin Radio", "Inspectrice en approche : cône de vision large. Restez derrière les murs !")],
           "oups": [("L'Inspectrice", "Pardon ? Qu'est-ce que c'est que ce bruit de cloche ?")], "repel": [("Ginette", "Rien à voir, madame.")],
           "item": [("Ginette", "Planqué. Ni vu ni connu.")], "catch": [("Ginette", "Voilà.")], "hit": [("Ginette", "Voilà.")],
           "done": [("L'Inspectrice", "Tout est en ordre. C'est suspect, mais en ordre.")], "failed": [("L'Inspectrice", "Une oie avec un tablier. Je note.")]})

add(key="m13", slug="nuit_des_lanternes", title="La nuit des lanternes", sub="douce et lumineuse", hero="ginette",
    summary="Soirée de clôture : allumer six lanternes autour du village, monter sur la colline, puis lancer le feu d'artifice au rythme de la musique. Une mission calme, avec un petit mystère : qui a allumé une lanterne avant l'heure ?",
    roles=["allumeur", "artificier"], spawn=at("eglise", 0, 12), medals={"gold": {"mistakes": 0, "time": 0.85}, "silver": {"mistakes": 3}, "bronze": {"win": True}}, max_mistakes=9,
    stages=[
        collect("lanternes", "Allumez les six lanternes du village", [
            {"at": at("eglise", 12, 0), "label": "Lanterne de l'église", "k": "item", "col": "#ffcf5a", "act": "Lanterne allumée. Elle était déjà tiède. Étrange."},
            {"at": at("mairie", 10, -10), "label": "Lanterne de la mairie", "k": "item", "col": "#ffcf5a", "act": "Lanterne allumée. Une trace de graisse de cuisine sur le verre."},
            {"at": at("cave_gege", -10, 4), "label": "Lanterne de la cave", "k": "item", "col": "#ffcf5a", "act": "Lanterne allumée. Ça sent le calva. Évidemment."},
            {"at": at("fete_pomme", 8, -8), "label": "Lanterne du pressoir", "k": "item", "col": "#ffcf5a", "act": "Lanterne allumée. Du jus de pomme sur la mèche : Gégé est passé."},
            {"at": at("comite_fetes", 6, 10), "label": "Lanterne du Comité", "k": "item", "col": "#ffcf5a", "act": "Lanterne allumée. Une empreinte de bottes de mémé."},
            {"at": at("stand_comite", -6, 6), "label": "Lanterne du stand", "k": "item", "col": "#ffcf5a", "act": "Lanterne allumée. La coupable : Mémé Odette, qui voulait « vérifier »."}], 420, verb="Allumer",
            log="La nuit tombe. Allumez chaque lanterne et gardez l'oreille ouverte : l'une d'elles était déjà tiède."),
        goto("colline", "Montez sur la colline du bûcher", [at("bucher", 0, 10, "Colline")], 120),
        rhythm("feu", "Feu d'artifice : lancez les fusées au tempo (E)", 10, 1.3, at("bucher", 0, 10), window=0.45, need_frac=0.5, verb="Lancer"),
    ],
    intro=[("eglise", (-14, 6, 18), (0, 3, 0), "Ginette", "Ce soir, on lâche les lanternes. Doucement. Joliment. Sans Gégé."),
           ("bucher", (14, 6, 16), (0, 2, 0), "Mémé Odette", "On dit toujours que c'est le dernier soir de l'été. Moi je dis que c'est le premier du suivant."),
           ("mairie", (-12, 6, 14), (0, 3, 0), "Ginette", "Quelqu'un a déjà allumé une lanterne. Je mène l'enquête, doucement.")],
    done=[("bucher", (-14, 6, 18), (0, 8, 0), "Mémé Odette", "Que c'est beau. Et je n'ai allumé qu'une seule lanterne en avance."), ("bucher", (16, 5, 14), (0, 8, 0), "Ginette", "Fin de saison. Bonne nuit, Frouch.")],
    failed=[("bucher", (-14, 6, 18), (0, 3, 0), "Ginette", "Les lanternes sont éteintes. On les rallumera demain."), ("bucher", (16, 5, 14), (0, 3, 0), "Mémé Odette", "Demain, c'est très bien aussi.")],
    lines={"intro": [("Ginette", "Ce soir, on est calmes. Pas de calva, pas de cris."), ("Gégé", "Je ne dis rien, mais je pense très fort.")],
           "lanternes": [("Ginette", "Six lanternes à allumer. Et une qui l'était déjà. Ça m'intrigue.")], "colline": [("Ginette", "Montons sur la colline. On verra toutes les lumières.")],
           "feu": [("Kévin Radio", "Feu d'artifice dans trois, deux, un. Au rythme !")],
           "oups": [("Ginette", "Oups, pas grave.")], "repel": [("Ginette", "Pas ce soir.")], "item": [("Ginette", "Allumée.")], "catch": [("Ginette", "Voilà.")], "hit": [("Ginette", "Voilà.")],
           "done": [("Mémé Odette", "Que c'est beau. Je n'en avais allumé qu'une, promis.")], "failed": [("Ginette", "On rallumera demain.")]})

add(key="m14", slug="tir_de_slip", title="Le tir de slip", sub="discrètement", hero="kevin",
    summary="La kermesse bat son plein. Kévin a parié avec Dylan qu'il pouvait « remonter » le slip de cinq personnes sans se faire repérer. Slapstick pur : un « OUILLE ! », un petit bond, et tout le monde finit par en rire au repas du soir.",
    roles=["farceur", "guetteur"], spawn=at("place_fete", -16, 14), max_mistakes=3,
    stages=[
        stealth("tirs", "Remontez le slip de cinq personnes sans vous faire voir (touche E par-derrière)",
                [{"at": at("place_fete", -8, -6), "label": "Père Bernard", "k": "npc", "col": "#7a6f55", "act": "Père Bernard : « OUILLE ! » (il en rira ce soir)."},
                 {"at": at("place_fete", 10, -10), "label": "Josette", "k": "npc", "col": "#a05a8c", "act": "Josette : « OUILLE ! » Petit bond, grand sourire."},
                 {"at": at("place_fete", 14, 6), "label": "Le gendarme", "k": "npc", "col": "#2c4a7a", "act": "Le gendarme : « OUILLE ! » Il fait semblant de n'avoir rien senti."},
                 {"at": at("place_fete", -14, 10), "label": "Mme Hubert", "k": "npc", "col": "#6b9a5a", "act": "Mme Hubert : « OUILLE ! » Elle a reconnu Kévin, elle rira plus tard."},
                 {"at": at("place_fete", 2, 14), "label": "Tonton Gégé", "k": "npc", "col": "#8b5a2b", "act": "Gégé : « OUILLE ! » Puis : « Bien joué, mon grand. »"}],
                [guard("Témoin n°1", "place_fete", [(-14, -2), (6, -4), (12, 12)], speed=1.3, rng=9, cone=64, col="#c0392b"),
                 guard("Témoin n°2", "place_fete", [(14, 0), (-6, 12), (-12, -8)], speed=1.1, rng=9, cone=64, col="#c0392b", phase=9)], 300, verb="Remonter le slip de", rate=50,
                log="Soyez discret : un « OUILLE ! » attire les regards. Visez ceux qui tournent le dos."),
    ],
    intro=[("place_fete", (-14, 6, 18), (0, 2, 0), "Kévin", "Cinq slips, cinq personnes, zéro témoin. Pari tenu."),
           ("place_fete", (14, 5, 16), (0, 2, 0), "Dylan", "Je prends les paris. Mais je ne regarde pas : c'est une affaire entre adultes consentants."),
           ("place_fete", (-10, 5, 14), (0, 2, 0), "Ginette", "Et au repas du soir, tout le monde en rira. Ça, c'est la règle de Frouch.")],
    done=[("place_fete", (-14, 6, 18), (0, 2, 0), "Kévin", "Cinq sur cinq. J'ai gagné mon pari. Et mes ennuis commencent."), ("place_fete", (14, 5, 16), (0, 2, 0), "Dylan", "Impressionnant. Je ne l'avouerai jamais.")],
    failed=[("place_fete", (-14, 6, 18), (0, 2, 0), "Le gendarme", "Jeune homme, on ne tire pas sur le slip des gens. Même pour un pari."), ("place_fete", (14, 5, 16), (0, 2, 0), "Kévin", "Au moins, j'ai eu des applaudissements.")],
    lines={"intro": [("Kévin", "Cinq slips à remonter. Sans me faire repérer. Facile."), ("Ginette", "Facile, il dit.")],
           "tirs": [("Kévin Radio", "Attention, deux témoins sur la place. Cône de vision rouge au sol.")],
           "oups": [("Gendarme", "Jeune homme, qu'est-ce que vous faites derrière ce monsieur ?")], "repel": [("Kévin", "Rien du tout.")],
           "item": [("Kévin", "Un de plus. OUILLE, c'était beau.")], "catch": [("Kévin", "Voilà.")], "hit": [("Kévin", "Voilà.")],
           "done": [("Dylan", "Cinq sur cinq. Je suis presque fier de toi.")], "failed": [("Gendarme", "Même pour un pari, on ne fait pas ça.")]})

add(key="m15", slug="splinter_tuning", title="Splinter Tuning", sub="discrétion garantie", hero="kevin",
    summary="La Cindy sortira avec celui qui aura la plus belle voiture. Dylan vient de monter un kit complet : l'équipe prépare un casse de nuit, quatre pièces à récupérer dans sa cour surveillée, puis à planquer au garage de Kévin.",
    roles=["infiltré", "guetteur", "chauffeur"], spawn=at("garage_kevin", 20, -12), max_mistakes=2, medals={"gold": {"mistakes": 0, "time": 0.7}, "silver": {"mistakes": 1}, "bronze": {"win": True}},
    stages=[
        stealth("casse", "Récupérez les quatre pièces dans la cour de Dylan et planquez-les au garage de Kévin",
                [{"at": at("cour_dylan", -6, -4), "label": "Jantes chromées", "k": "item", "col": "#c0c7d0"},
                 {"at": at("cour_dylan", 7, -3), "label": "Aileron", "k": "item", "col": "#e04040"},
                 {"at": at("cour_dylan", -4, 8), "label": "Pot d'échappement", "k": "item", "col": "#8a8f98"},
                 {"at": at("cour_dylan", 8, 7), "label": "Néons de caisse", "k": "item", "col": "#40e0ff"}],
                [guard("Dylan (en robe de chambre)", "cour_dylan", [(-10, 0), (10, 0)], speed=1.2, rng=10, cone=70, col="#8e44ad"),
                 guard("Le chien (a des opinions)", "cour_dylan", [(0, -9), (0, 11), (12, 6)], speed=2.6, rng=7, cone=110, col="#7f5a3a", phase=5),
                 guard("Voisin insomniaque", "cour_dylan", [(-14, 12), (14, 14)], speed=0.9, rng=9, cone=50, col="#16a085", phase=3)],
                470, deliver={"at": at("garage_kevin", 0, 14), "label": "Garage de Kévin", "what": "Pièce"}, verb="Voler", rate=62,
                log="Quatre pièces dans la cour de Dylan. Le chien a des opinions, le voisin ne dort pas."),
    ],
    intro=[("cour_dylan", (-18, 8, 22), (0, 2, 0), "Kévin", "La Cindy sortira avec celui qui aura la plus belle bagnole. Dylan a déjà monté son kit."),
           ("cour_dylan", (14, 6, 16), (0, 1.5, 0), "Gégé", "Je suis en pyjama et j'ai un seau. Je suis prêt."),
           ("garage_kevin", (-12, 6, 16), (0, 2, 0), "Ginette", "Quatre pièces. Un chien. Zéro bruit. On y va.")],
    done=[("garage_kevin", (-12, 6, 16), (0, 2, 0), "Kévin", "Mission accomplie. Ma Fusée va faire pâlir la Sapristi GT."), ("garage_kevin", (14, 5, 14), (0, 2, 0), "Dylan", "Qui a volé mes jantes ? Je veux dire : qui a bien pu s'en servir ?")],
    failed=[("cour_dylan", (-18, 8, 22), (0, 2, 0), "Dylan", "Le chien vous a vus. Moi aussi. Tout le monde m'a vu vous voir."), ("cour_dylan", (14, 6, 16), (0, 1.5, 0), "Kévin", "On a des opinions, nous aussi.")],
    lines={"intro": [("Kévin", "On entre, on prend, on sort. Quatre pièces, chacun son rôle."), ("Gégé", "Moi je garde le seau.")],
           "casse": [("Kévin Radio", "Dylan en robe de chambre côté nord, le chien est rapide, le voisin lit son journal en regardant la fenêtre.")],
           "oups": [("Dylan", "Qui est là ? Je sens une odeur de calva !")], "repel": [("Kévin", "Chut.")],
           "item": [("Kévin", "Une pièce. Trois à aller.")], "catch": [("Kévin", "Voilà.")], "hit": [("Kévin", "Voilà.")],
           "done": [("Kévin", "Ma Fusée est prête. La Cindy, tu vas voir.")], "failed": [("Dylan", "Le chien vous a vus. Il a des opinions.")]})

add(key="m16", slug="dylan_veut_ses_pieces", title="Dylan veut ses pièces", sub="la vache de Kévin", hero="kevin",
    summary="Dylan a compris qui a vidé sa cour. Avec deux copains, il vient de nuit reprendre ses pièces. Kévin n'a qu'une défense : Marguerite, la vache de la ferme voisine, sur son tracteur-remorque. Vise les voleurs, lève la queue et laisse parler la nature, en rythme.",
    roles=["tireur", "guetteur"], spawn=at("garage_kevin", 6, 10), max_mistakes=5,
    stages=[
        defend("voleurs", "Repoussez les voleurs de Dylan avant qu'ils n'atteignent le garage", (at("garage_kevin", 0, 6), "Garage de Kévin"),
               [pest("Voleur de Dylan", at("cour_dylan", -10, 8), to=at("garage_kevin", 0, 6), speed=2.5, every=7, mx=3, effect="leak", total=9, col="#8e44ad",
                     leak_text="Un voleur repart avec une pièce !", repel_text="Marguerite a parlé : le voleur fuit en se bouchant le nez !")],
               need=7, time=120, max_leaks=2, verb="Lever la queue de Marguerite", reach=14.0,
               log="Marguerite est en position sur le tracteur-remorque. Une seule touche pour lever la queue : E."),
        rhythm("salve", "Salve finale de Marguerite : levez la queue au tempo (E)", 12, 0.7, at("garage_kevin", 0, 6), need_frac=0.55, verb="Queue !"),
    ],
    intro=[("garage_kevin", (-14, 6, 16), (0, 2, 0), "Dylan", "Je viens récupérer mes pièces. Avec deux copains et un sac."),
           ("garage_kevin", (12, 5, 14), (0, 2, 0), "Kévin", "J'ai Marguerite. Elle a un tracteur, une queue et aucune retenue."),
           ("garage_kevin", (-10, 5, 12), (0, 2, 0), "Marguerite", "Meuh.")],
    done=[("garage_kevin", (-14, 6, 16), (0, 2, 0), "Dylan", "J'abandonne. Ça sent trop fort pour continuer."), ("garage_kevin", (12, 5, 14), (0, 2, 0), "Kévin", "Marguerite, tu es la meilleure artificière du canton.")],
    failed=[("garage_kevin", (-14, 6, 16), (0, 2, 0), "Dylan", "Mes pièces ! Et merci pour le parfum de la vache."), ("garage_kevin", (12, 5, 14), (0, 2, 0), "Kévin", "Marguerite, la prochaine fois, vise.")],
    lines={"intro": [("Kévin", "Marguerite, en position. Une seule touche pour lever la queue."), ("Marguerite", "Meuh.")],
           "voleurs": [("Kévin Radio", "Trois voleurs en approche depuis la cour de Dylan. Tirez, Marguerite !")], "salve": [("Kévin Radio", "Dernière salve ! Tenez le tempo !")],
           "oups": [("Kévin", "Oups.")], "repel": [("Marguerite", "Meuh !"), ("Dylan", "Ouille, mes narines !")], "item": [("Kévin", "Voilà.")], "catch": [("Kévin", "Voilà.")], "hit": [("Kévin", "Voilà.")],
           "done": [("Dylan", "J'abandonne. Même les pièces sentent la vache.")], "failed": [("Dylan", "Mes pièces ! Et merci pour le parfum.")]})

add(key="m18", slug="miss_patelin_2027", title="Miss Patelin 2027", sub="douze mois, douze mémés", hero="gege",
    summary="Pour financer le toit de l'église, le comité des fêtes sort son calendrier de charité : douze dames du village, une par mois, dans des poses de plage rétro. Le joueur est le photographe : il retrouve les douze Miss et prend la photo du mois. Elles mènent la danse, et l'équipe est dépassée.",
    roles=["photographe", "assistant"], spawn=at("comite_fetes", 12, 8), max_mistakes=6, medals={"gold": {"mistakes": 1, "time": 0.75}, "silver": {"mistakes": 3}, "bronze": {"win": True}},
    stages=[
        collect("calendrier", "Retrouvez les douze Miss du village et prenez la photo du mois", [
            {"at": at(p, dx, dz), "label": l, "k": "npc", "col": c, "act": a} for (p, dx, dz, l, c, a) in [
                ("comite_fetes", -6, -8, "Miss Janvier", "#c0392b", "Miss Janvier : « Pose du phoque sur la serviette. Flash ! »"),
                ("mairie", 10, 10, "Miss Février", "#d35400", "Miss Février : « Mon bonnet de bain à fleurs, il est parfait ? »"),
                ("eglise", -10, 8, "Miss Mars", "#16a085", "Miss Mars exige une retouche : « On ne voit pas assez ma fierté. »"),
                ("supermarche", 8, -8, "Miss Avril", "#8e44ad", "Miss Avril pose devant les surgelés : « Ça fait vacances. »"),
                ("place_fete", 12, -4, "Miss Mai", "#2980b9", "Miss Mai a apporté son propre transat. Flash !"),
                ("cave_gege", 8, 6, "Miss Juin", "#27ae60", "Miss Juin : « Faites-moi un petit air de dignité. » C'est fait."),
                ("fete_pomme", -8, 10, "Miss Juillet", "#f39c12", "Miss Juillet saute sur la serviette. Photo floue, mais joyeuse."),
                ("poulailler_ginette", 6, -8, "Miss Août", "#e84393", "Miss Août pose avec une poule. La poule a l'air consentante."),
                ("wc_publics", -8, -6, "Miss Septembre", "#00b894", "Miss Septembre pose à côté des WC : « Pas de commentaire. »"),
                ("college_bocage", 10, 8, "Miss Octobre", "#e17055", "Miss Octobre : « Quel est mon bon profil ? » Les deux."),
                ("stand_comite", -6, -8, "Miss Novembre", "#0984e3", "Miss Novembre apporte un thermos : « Il fait frisquet pour les maillots. »"),
                ("garage_kevin", -8, -8, "Miss Décembre", "#6c5ce7", "Miss Décembre en bonnet de Noël et maillot à pois. Flash !")]], 600, verb="Photographier",
            pests=[pest("Photobomb de Dylan", at("cour_dylan", 0, 0), speed=2.2, every=40, mx=1, col="#8e44ad", hit_text="Dylan s'est mis dans le cadre en faisant les cornes !", repel_text="Dylan est sorti du cadre.")],
            log="Douze dames, douze mois, un seul photographe. Chacune a ses exigences."),
    ],
    intro=[("comite_fetes", (-14, 6, 18), (0, 2, 0), "Josette", "Pour le toit de l'église, on sort un calendrier. Douze dames, douze mois, un maillot à pois chacune."),
           ("comite_fetes", (12, 5, 14), (0, 2, 0), "Gégé", "Je suis le photographe. J'ai un appareil, un cadre et une mission."),
           ("comite_fetes", (-8, 5, 12), (0, 1.5, 0), "Mémé Odette", "Dans le plus grand respect de notre dignité. Et de nos maillots.")],
    done=[("eglise", (-14, 6, 18), (0, 3, 0), "Josette", "Le calendrier est prêt. Le toit de l'église est sauvé !"), ("eglise", (12, 5, 16), (0, 3, 0), "Mémé Odette", "Et dire qu'on me trouvait trop timide.")],
    failed=[("comite_fetes", (-14, 6, 18), (0, 2, 0), "Josette", "Le calendrier n'est pas fini. L'église aura un toit en 2028."), ("comite_fetes", (12, 5, 14), (0, 2, 0), "Gégé", "Les mémés avaient plus d'idées que moi.")],
    lines={"intro": [("Josette", "Douze Miss, douze mois. Les poses, c'est elles qui les choisissent."), ("Gégé", "Et moi, je n'ai rien à dire.")],
           "calendrier": [("Kévin Radio", "Douze Miss à photographier. Je les ai repérées sur la carte, une par mois.")],
           "oups": [("Gégé", "Raté.")], "repel": [("Gégé", "Dylan, hors du cadre !")], "item": [("Gégé", "Flash !")], "catch": [("Gégé", "Flash !")], "hit": [("Gégé", "Flash !")],
           "done": [("Josette", "Le toit de l'église est sauvé. Et le calendrier, magnifique.")], "failed": [("Josette", "On fera mieux l'an prochain.")]})

add(key="m19", slug="top_a_la_vachette", title="Top à la vachette", sub="sauve qui peut", hero="gege",
    summary="Titine, énervée par l'orage, traverse le village en détruisant tout. Le maire a une idée : la ramener au pré avec le drapeau rouge de la tradition locale. Il faut aller le chercher au café de la place, puis courir pour sauver sa peau jusqu'à l'enclos d'Odette.",
    roles=["porteur du drapeau", "guetteur"], spawn=at("mairie", -8, -4), max_mistakes=6,
    stages=[
        goto("drapeau", "Récupérez le drapeau rouge au café de la place", [at("eglise", 6, 10, "Café de la place")], 90, log="Titine est lâchée ! Le drapeau rouge est au café."),
        goto("course", "Courez jusqu'à l'enclos d'Odette ! Agitez le drapeau (E) quand Titine approche", [at("place_fete", 0, 0, "Place"), at("supermarche", -6, 8, "Rue du pré"), at("enclos_odette", 0, 8, "Enclos d'Odette")], 150,
             pests=[pest("Titine", at("mairie", 10, 25), speed=3.4, every=9, mx=1, col="#6d4c41", touch=1.8, hit_text="Titine vous a bousculé : tables et chaises volent !", repel_text="Le drapeau rouge a détourné Titine, qui renâcle.")]),
    ],
    intro=[("mairie", (-16, 8, 18), (0, 2, 0), "Le maire", "Mes chers administrés, Titine est sortie du pré. Elle est énervée. Elle sent l'orage."),
           ("eglise", (14, 6, 16), (0, 2, 0), "Gégé", "On doit aller chercher le drapeau rouge au café. C'est la tradition : top à la vachette !"),
           ("place_fete", (-10, 6, 14), (0, 2, 0), "Ginette", "Et après, on court. Beaucoup.")],
    done=[("enclos_odette", (-12, 5, 14), (0, 2, 0), "Mémé Odette", "Titine est rentrée au pré. Elle a mangé le drapeau. Ce n'est pas grave."), ("enclos_odette", (12, 5, 14), (0, 2, 0), "Gégé", "Je n'avais jamais couru aussi vite. Ni aussi mal.")],
    failed=[("place_fete", (-10, 6, 14), (0, 2, 0), "Le maire", "Titine a gagné. La place est à refaire. Les tables aussi."), ("place_fete", (12, 5, 14), (0, 2, 0), "Gégé", "Je crois que j'ai perdu une chaussure.")],
    lines={"intro": [("Le maire", "Titine est lâchée. Il lui faut un drapeau rouge. Au café, tout au fond du village."), ("Gégé", "C'est parti pour la course de ma vie.")],
           "drapeau": [("Kévin Radio", "Titine détruit les terrasses. Le drapeau est au café, vite !")], "course": [("Kévin Radio", "Elle arrive derrière vous. Agitez le drapeau, ou courez !")],
           "oups": [("Gégé", "Aïe.")], "repel": [("Gégé", "Top à la vachette !")], "item": [("Gégé", "Ouf.")], "catch": [("Gégé", "Ouf.")], "hit": [("Gégé", "Ouf.")],
           "done": [("Mémé Odette", "Titine est rentrée. Elle a mangé le drapeau. Rien de grave.")], "failed": [("Le maire", "Titine a gagné. Les tables sont à refaire.")]})

add(key="m20", slug="cest_pas_mon_soutif", title="C'est pas mon soutif !", sub="Les Experts de Frouch", hero="ginette",
    summary="Un soutien-gorge rose flotte sur le fil à linge du lavoir. Personne ne le réclame. La Cindy décide de mener l'enquête, lunettes de soleil sur le nez, parodie assumée des séries policières. Le joueur la dirige ; tout le village joue la comédie, et personne n'est touché ni humilié.",
    roles=["enquêtrice", "assistant"], spawn=at("comite_fetes", 14, 10), max_mistakes=5,
    stages=[
        collect("indices", "Interrogez les habitants et examinez les indices (six au total)", [
            {"at": at("comite_fetes", -4, 6), "label": "Le fil à linge du lavoir", "k": "item", "col": "#ff8fb1", "act": "Le fil à linge. Une pince à linge manque. La vérité est ailleurs."},
            {"at": at("cave_gege", 6, -6), "label": "Gégé (suspect n°1)", "k": "npc", "col": "#8b5a2b", "act": "Gégé : « Ce n'est pas mon soutif. Je ne prête jamais rien. »"},
            {"at": at("eglise", -8, 8), "label": "Une botte de paille", "k": "item", "col": "#e8c547", "act": "Une botte de paille. « La vérité est ailleurs. » La Cindy enlève ses lunettes au ralenti."},
            {"at": at("garage_kevin", -6, 10), "label": "Kévin (suspect n°2)", "k": "npc", "col": "#2c3e50", "act": "Kévin : « J'étais en train de réparer ma Fusée. Avec un fer à repasser. »"},
            {"at": at("mairie", 8, 8), "label": "Mémé Josette", "k": "npc", "col": "#a05a8c", "act": "Josette : « J'ai vu quelque chose de rose. Et fier. »"},
            {"at": at("supermarche", -8, -4), "label": "Ticket de caisse", "k": "item", "col": "#ffffff", "act": "Un ticket de caisse : trois pinces à linge. Acheté par… une inconnue."}], 360, verb="Examiner",
            log="Zoom sur les indices, lunettes de soleil. La vérité est ailleurs."),
        goto("lavoir", "Rendez-vous à la mairie pour la révélation", [at("mairie", 0, 10, "La révélation")], 90),
        rhythm("revelation", "Révélation : lunettes au ralenti, tempo dramatique (E)", 8, 1.0, at("mairie", 0, 10), window=0.45, need_frac=0.5, verb="Enlever les lunettes"),
    ],
    intro=[("comite_fetes", (-14, 6, 18), (0, 2, 0), "La Cindy", "Un soutien-gorge rose sur le fil du lavoir. Et personne qui le réclame. Ça sent l'affaire."),
           ("comite_fetes", (12, 5, 14), (0, 2, 0), "Ginette", "Cindy, ce n'est qu'un soutien-gorge."), ("comite_fetes", (-8, 5, 12), (0, 2, 0), "La Cindy", "C'est ce qu'ils veulent nous faire croire.")],
    done=[("comite_fetes", (-14, 6, 18), (0, 2, 0), "La Cindy", "L'affaire est classée. Le soutif appartenait à… un spectacle de mémé. Ça restera entre nous."), ("comite_fetes", (12, 5, 14), (0, 2, 0), "Mémé Odette", "Il était à moi. Mais chut.")],
    failed=[("comite_fetes", (-14, 6, 18), (0, 2, 0), "La Cindy", "L'enquête est au point mort. Les lunettes me glissent du nez."), ("comite_fetes", (12, 5, 14), (0, 2, 0), "Ginette", "La vérité est ailleurs, Cindy. Vraiment ailleurs.")],
    lines={"intro": [("La Cindy", "Un soutien-gorge rose, un fil à linge, un village muet. J'enquête."), ("Ginette", "Elle a mis ses lunettes de soleil. C'est sérieux.")],
           "indices": [("La Cindy", "Interrogez tout le monde. Même les bottes de paille.")], "lavoir": [("La Cindy", "Retournons sur les lieux du crime. Au ralenti.")], "revelation": [("Kévin Radio", "Musique de générique. Lunettes au ralenti. Au rythme !")],
           "oups": [("La Cindy", "Hm.")], "repel": [("La Cindy", "Pas maintenant.")], "item": [("La Cindy", "Un indice. La vérité est ailleurs.")], "catch": [("La Cindy", "Intéressant.")], "hit": [("La Cindy", "Intéressant.")],
           "done": [("La Cindy", "Affaire classée. Il était à Odette. Chut.")], "failed": [("La Cindy", "L'enquête continue. Les lunettes aussi.")]})

add(key="m21", slug="kenavo_again", title="Kenavo again !", sub="le chouchen contre-attaque", hero="gege",
    summary="Les Bretons reviennent avec une maquette gonflable du Mont-Saint-Michel. Pendant la Coupe des régions, ils veulent remplacer le calva des buvettes par du chouchen. Celui qui sert le plus de supporters gagne : gardez la buvette de Gégé et convertissez les passants.",
    roles=["serveur", "guetteur"], spawn=at("stade_communal", 10, 52), max_mistakes=5,
    stages=[
        defend("buvette", "Servez les supporters avant qu'ils n'aillent chez les Bretons", (at("stade_communal", 10, 58), "Buvette de Gégé"),
               [pest("Supporter", at("stade_communal", -34, 56), to=at("stade_communal", 10, 58), speed=2.0, every=4.5, mx=4, effect="leak", total=24, col="#2e86c1",
                     leak_text="Un supporter file chez les Bretons !", repel_text="Un supporter converti au calva !")],
               need=16, time=150, max_leaks=8, verb="Servir du calva", reach=3.4,
               log="Le chouchen est en face, le calva est chez vous. Servez les supporters un par un."),
    ],
    intro=[("stade_communal", (-30, 18, 80), (0, 4, 0), "Un Breton", "Kenavo, les Normands ! On remplace le calva par du chouchen, c'est vote du public."),
           ("stade_communal", (30, 10, 70), (0, 4, 0), "Gégé", "Le public ne va pas être d'accord. Je vais le convaincre."),
           ("stade_communal", (-10, 6, 70), (0, 4, 0), "Le speaker du stade", "Mesdames et messieurs, la buvette du stade ouvre ses portes. Que le meilleur breuvage gagne.")],
    done=[("stade_communal", (-30, 18, 80), (0, 4, 0), "Le speaker du stade", "Le public a voté : le calva reste la boisson officielle de la saison."), ("stade_communal", (30, 10, 70), (0, 4, 0), "Un Breton", "On reviendra. Avec des crêpes.")],
    failed=[("stade_communal", (-30, 18, 80), (0, 4, 0), "Le speaker du stade", "Le public a voté : le chouchen est la boisson officielle de la saison."), ("stade_communal", (30, 10, 70), (0, 4, 0), "Gégé", "Ça sent la crêpe. Et la défaite.")],
    lines={"intro": [("Gégé", "Le Mont-Saint-Michel gonflable à l'entrée du stade. Ils ne doutent de rien."), ("Un Breton", "Il est à nous. Il est à vous. On verra.")],
           "buvette": [("Kévin Radio", "Les supporters arrivent par la gauche. Servez-les avant qu'ils n'aillent chez les Bretons.")],
           "oups": [("Gégé", "Raté.")], "repel": [("Gégé", "Un calva pour le monsieur !")], "item": [("Gégé", "Voilà.")], "catch": [("Gégé", "Voilà.")], "hit": [("Gégé", "Voilà.")],
           "done": [("Le speaker du stade", "Le public a voté : le calva reste officiel.")], "failed": [("Le speaker du stade", "Le public a voté : chouchen.")]})

add(key="m22", slug="pasteque_en_pique", title="Pastèque en piqué", sub="la Cindy contre-attaque", hero="kevin_radio",
    summary="La Cindy transforme le soutien-gorge de l'enquête en cuir d'une fronde géante accrochée entre deux tilleuls. Munitions : des pastèques. Cible : la voiture de Dylan, qui fait des allers-retours sur la route pour frimer. Aucun blessé : seul son pare-brise prend un coup de jus.",
    roles=["tireur", "chargeur"], spawn=at("mairie", -12, 6), max_mistakes=5,
    stages=[
        collect("pasteques", "Rapportez trois pastèques à la fronde géante", ring("supermarche", 3, 9, "Pastèque n°{}", col="#2ecc71"), 210,
                deliver={"at": at("mairie", 0, -22), "label": "La fronde géante", "what": "Pastèque"}, verb="Prendre"),
        shoot("tir", "Tirez sur la voiture de Dylan quand elle passe devant le repère (E)", [at("mairie", 0, 20), at("mairie", 4, -50)], at("mairie", 2, -15), "Voiture de Dylan", 3, 8, 110,
              speed=5.0, radius=4.0, verb="Lâcher la pastèque", hit_text="Splash ! Pare-brise rose : Dylan fait semblant de ne rien voir.", log="La voiture de Dylan fait des allers-retours. Lâchez la pastèque quand elle passe au repère."),
    ],
    intro=[("mairie", (-16, 8, 18), (0, 2, 0), "La Cindy", "Mon soutien-gorge a un excellent élastique. Il va servir à quelque chose."),
           ("mairie", (14, 6, 16), (0, 2, 0), "Kévin Radio", "Une fronde géante, des pastèques et une voiture qui frime. Je commente."),
           ("mairie", (-10, 5, 14), (0, 2, 0), "Dylan", "Je fais juste des allers-retours. Pour mon plaisir.")],
    done=[("mairie", (-16, 8, 18), (0, 2, 0), "La Cindy", "Ça, c'est de la balistique de précision."), ("mairie", (14, 6, 16), (0, 2, 0), "Dylan", "Mon pare-brise est rose. Je ne sais pas pourquoi.")],
    failed=[("mairie", (-16, 8, 18), (0, 2, 0), "La Cindy", "On a manqué de pastèques. Ou de visée."), ("mairie", (14, 6, 16), (0, 2, 0), "Kévin Radio", "Dylan a continué à frimer. Un triste constat.")],
    lines={"intro": [("La Cindy", "Une fronde, des pastèques, une cible. La science, c'est simple."), ("Kévin Radio", "Je suis le commentateur et le chargeur.")],
           "pasteques": [("Kévin Radio", "Trois pastèques à rapporter à la fronde.")], "tir": [("Kévin Radio", "La voiture passe. Tir au repère. Trois, deux, un.")],
           "oups": [("Kévin Radio", "Raté.")], "repel": [("Kévin Radio", "Hop.")], "item": [("Kévin Radio", "Pastèque en main.")], "catch": [("Kévin Radio", "Hop.")], "hit": [("Dylan", "Mon pare-brise !")],
           "done": [("La Cindy", "Pastèque en piqué : réussi.")], "failed": [("La Cindy", "Pas assez de pastèques.")]})

add(key="m23", slug="sangliers_contre_attaquent", title="Les sangliers contre-attaquent", sub="aire de pique-nique, aire de panique", hero="gege",
    summary="Trois cars de touristes parisiens déferlent sur l'aire de repos, qui est à la harde de sangliers. Cette fois, c'est elle qui passe à l'offensive : effrayer les touristes et abîmer leur pique-nique. Mission en inversion : le joueur est le sanglier meneur. Personne n'est blessé, on les fait hurler et perdre leur déjeuner.",
    roles=["sanglier meneur"], spawn=at("stand_comite", 20, 20), max_mistakes=5,
    stages=[
        chase("pique_nique", "Chargez les Parigots pour les faire fuir (six au total)",
              [{"at": at("stand_comite", dx, dz), "label": l, "col": c} for (dx, dz, l, c) in [(-12, -6, "Parigot au col roulé", "#7f8c8d"), (6, -12, "Parisienne au chapeau", "#e84393"), (14, 4, "Touriste photographe", "#2c3e50"), (-8, 10, "Parigot aux chaussures de ville", "#95a5a6"), (0, 0, "Parisienne au thermos", "#a569bd"), (10, -4, "Parigot au sandwich", "#5d6d7e")]],
              6, 150, speed=3.4, area=at("stand_comite", 0, 0), verb="Charger", catch_text="Un Parigot hurle et lâche son sandwich !",
              log="Vous êtes le sanglier meneur. Foncez sur les touristes : ils crient, ils courent, ils repartent."),
    ],
    intro=[("stand_comite", (-14, 6, 18), (0, 2, 0), "Un Parisien", "Quelle jolie aire de repos ! On déjeune sur l'herbe, avec nos cols roulés."),
           ("stand_comite", (12, 5, 14), (0, 1.5, 0), "Gégé", "Ici, c'est chez les sangliers. Et ils vont le faire savoir."),
           ("stand_comite", (-8, 5, 12), (0, 1.5, 0), "Une Parisienne", "Oh, un petit cochon, c'est mignon… il est gros, non ?")],
    done=[("stand_comite", (-14, 6, 18), (0, 2, 0), "Un Parisien", "On reviendra… peut-être pas. Les cars repartent."), ("stand_comite", (12, 5, 14), (0, 1.5, 0), "Gégé", "Les sangliers ont déclaré l'aire libre.")],
    failed=[("stand_comite", (-14, 6, 18), (0, 2, 0), "Une Parisienne", "Quelle ambiance conviviale. On reste déjeuner !"), ("stand_comite", (12, 5, 14), (0, 1.5, 0), "Gégé", "Les touristes ont gagné. Ce sont des durs.")],
    lines={"intro": [("Gégé", "Les sangliers contre-attaquent. Vous êtes le meneur de harde."), ("Un Parisien", "Oh, la jolie nature. Prenez une photo.")],
           "pique_nique": [("Kévin Radio", "Six touristes sur l'aire. Chargez-les un par un, ils partiront seuls.")],
           "oups": [("Gégé", "Raté.")], "repel": [("Gégé", "Hop.")], "item": [("Gégé", "Hop.")], "catch": [("Un Parisien", "Au secours ! Mon sandwich !")], "hit": [("Gégé", "Hop.")],
           "done": [("Un Parisien", "Les cars repartent. On a oublié les chaises.")], "failed": [("Une Parisienne", "On reste déjeuner. L'ambiance est conviviale.")]})

add(key="m24", slug="ta_mere_la_caissiere", title="Ta mère la caissière", sub="Judith est à la caisse, Judith voit tout", hero="ginette",
    summary="Judith est caissière et agent de sécurité du supermarché : deux casquettes, un seul gilet. Un samedi de rush, elle doit scanner, ensacher, encaisser, et alerter la gendarmerie dès qu'elle voit un vol. Les voleurs sont maladroits, mal cachés, et presque tous des habitués du village. Personne n'est blessé.",
    roles=["caissière", "vigie"], spawn=at("supermarche", 0, 8), max_mistakes=5,
    stages=[
        rhythm("caisse", "Caisse 3 : scannez les articles au rythme (E)", 16, 0.8, at("supermarche", 0, 4), need_frac=0.55, verb="Scanner", log="Samedi de rush. Un article toutes les huit secondes… non, toutes les 0,8."),
        defend("vol", "Repérez les voleurs et alertez la gendarmerie avant qu'ils ne sortent", (at("supermarche", 0, 14), "Sortie du magasin"),
               [pest("Voleur maladroit", at("supermarche", 0, -12), to=at("supermarche", 0, 14), speed=1.6, every=8, mx=3, effect="leak", total=9, col="#8e44ad",
                     leak_text="Un voleur est sorti avec un fromage dans la manche !", repel_text="Alerte ! Le gendarme arrive : « Rangez ça, jeune homme. »")],
               need=6, time=110, max_leaks=3, verb="Alerter la gendarmerie", reach=4.2),
    ],
    intro=[("supermarche", (-16, 8, 18), (0, 2, 0), "Judith", "Caisse 3, samedi de rush, une casquette de caissière et une de sécurité."),
           ("supermarche", (12, 5, 14), (0, 2, 0), "Kévin Radio", "Une file interminable, un voleur par allée. Judith voit tout."),
           ("supermarche", (-8, 5, 12), (0, 2, 0), "Judith", "Je scanne, j'ensache, j'encaisse, j'alerte. Ça me fait quatre mains.")],
    done=[("supermarche", (-16, 8, 18), (0, 2, 0), "Judith", "Caisse 3 fermée. Rien volé, tout le monde a ri."), ("supermarche", (12, 5, 14), (0, 2, 0), "Le gendarme", "Judith, vous nous faites gagner un temps fou.")],
    failed=[("supermarche", (-16, 8, 18), (0, 2, 0), "Judith", "Trop de voleurs. Pas assez de mains."), ("supermarche", (12, 5, 14), (0, 2, 0), "Le gendarme", "On fera une enquête. Sans lunettes.")],
    lines={"intro": [("Judith", "Un samedi de rush. J'aime ça comme on aime un orage."), ("Kévin Radio", "Judith, vous avez trois files et quatre voleurs.")],
           "caisse": [("Judith", "Scanner, ensacher, encaisser. Tout est dans le rythme.")], "vol": [("Judith", "Un voleur ! Un autre ! Ils sont tous mal cachés !")],
           "oups": [("Judith", "Raté.")], "repel": [("Gendarme", "Rangez ça, jeune homme.")], "item": [("Judith", "Voilà.")], "catch": [("Judith", "Voilà.")], "hit": [("Judith", "Voilà.")],
           "done": [("Judith", "Rien volé. Tout le monde a ri.")], "failed": [("Judith", "Trop de voleurs, pas assez de mains.")]})

add(key="m25", slug="savonnette_les_bains", title="Savonnette les Bains", sub="plouf garanti", hero="kevin",
    summary="La descente de caisses à savon de la fête du village : on pousse depuis la rampe du comité, on dévale la rue des Fontaines, et l'arrivée se fait dans l'eau de l'étang. Course d'arcade, drôle et sans danger : on tombe, on rit, on sèche.",
    roles=["pilote", "pousseur"], spawn=at("spawn_rue_sainte_foy", 449, 116), max_mistakes=5,
    stages=[
        rhythm("poussee", "Poussez la caisse au départ, en rythme (E)", 8, 0.6, at("spawn_rue_sainte_foy", 449, 116), need_frac=0.6, verb="Pousser !"),
        goto("descente", "Dévalez la rue des Fontaines jusqu'à l'étang",
             [at("spawn_rue_sainte_foy", 480, 110, "Virage 1"), at("spawn_rue_sainte_foy", 520, 100, "Virage 2"), at("spawn_rue_sainte_foy", 560, 88, "Dernier virage"), at("spawn_rue_sainte_foy", 595, 80, "Étang des Bains")], 90, radius=4.5),
    ],
    intro=[("spawn_rue_sainte_foy", (-14, 6, 18), (0, 2, 0), "Josette", "Descente de caisses à savon : départ à la rampe du comité, arrivée à l'étang des Bains."),
           ("spawn_rue_sainte_foy", (12, 5, 14), (0, 2, 0), "Kévin", "Ma caisse a des roues de brouette et un volant de tracteur. Je me sens prêt."),
           ("spawn_rue_sainte_foy", (-8, 5, 12), (0, 2, 0), "Mémé Odette", "On note la vitesse, le style et l'éclaboussure.")],
    done=[("spawn_rue_sainte_foy", (-14, 6, 18), (0, 2, 0), "Josette", "Quelle éclaboussure ! Dix sur dix pour le style."), ("spawn_rue_sainte_foy", (12, 5, 14), (0, 2, 0), "Kévin", "Plouf. Je n'ai jamais été aussi propre.")],
    failed=[("spawn_rue_sainte_foy", (-14, 6, 18), (0, 2, 0), "Josette", "La caisse s'est arrêtée. À mi-pente."), ("spawn_rue_sainte_foy", (12, 5, 14), (0, 2, 0), "Kévin", "Au moins, j'ai séché sur place.")],
    lines={"intro": [("Kévin", "Caisse à savon. Je pousse, je descends, je plonge."), ("Mémé Odette", "Style, vitesse, éclaboussure. Dans cet ordre.")],
           "poussee": [("Kévin Radio", "Poussée de départ ! Au tempo, les amis !")], "descente": [("Kévin Radio", "Vous dévalez la rue des Fontaines. Virage à gauche, puis à droite.")],
           "oups": [("Kévin", "Aïe.")], "repel": [("Kévin", "Pas le temps.")], "item": [("Kévin", "Voilà.")], "catch": [("Kévin", "Voilà.")], "hit": [("Kévin", "Voilà.")],
           "done": [("Josette", "Quelle éclaboussure. Dix sur dix.")], "failed": [("Josette", "La caisse s'est arrêtée à mi-pente.")]})

add(key="m26", slug="frouch_beach", title="Frouch Beach", sub="serviettes en danger", hero="gege",
    summary="L'été, des cars de Parisiens envahissent la plage du lac. Tonton Gégé estime que la plage, c'est comme la cave : ça ne se partage pas. Dès qu'un Parigot va se baigner, on pique sa serviette et on la jette à la poubelle. Tout le monde est poli, personne n'est blessé, et la plage se vide.",
    roles=["chapardeur", "guetteur"], spawn=at("etang_oies", 18, -14), max_mistakes=4,
    stages=[
        stealth("serviettes", "Jetez cinq serviettes à la poubelle sans vous faire voir des baigneurs",
                [{"at": at("etang_oies", dx, dz), "label": l, "k": "item", "col": c} for (dx, dz, l, c) in [(-14, -10, "Serviette rayée", "#e74c3c"), (-4, 12, "Serviette à rayures", "#f1c40f"), (10, 14, "Serviette à fleurs", "#e84393"), (14, -8, "Serviette bleue", "#3498db"), (2, -16, "Serviette en peluche", "#9b59b6")]],
                [guard("Baigneur qui revient", "etang_oies", [(-16, 6), (-2, 18), (16, 4)], speed=1.2, rng=9, cone=80, col="#2980b9"),
                 guard("Maître-nageur", "etang_oies", [(18, -14), (-8, -18)], speed=1.0, rng=11, cone=70, col="#e67e22", phase=5),
                 guard("Parisienne à lunettes", "etang_oies", [(0, 0), (12, 12)], speed=0.9, rng=8, cone=60, col="#c0392b", phase=3)], 300,
                deliver={"at": at("etang_oies", 24, 12), "label": "La poubelle", "what": "Serviette"}, verb="Piquer", rate=52,
                log="Dès qu'un baigneur file à l'eau, la serviette est à vous. Évitez ceux qui reviennent."),
    ],
    intro=[("etang_oies", (-14, 6, 20), (0, 2, 0), "Gégé", "La plage, c'est comme la cave : ça ne se partage pas."),
           ("etang_oies", (14, 5, 16), (0, 2, 0), "Un Parisien", "Chérie, mets de la crème, le soleil est fort."),
           ("etang_oies", (-8, 5, 14), (0, 2, 0), "Gégé", "Quand ils vont à l'eau, on vide la plage.")],
    done=[("etang_oies", (-14, 6, 20), (0, 2, 0), "Un Parisien", "Où est ma serviette ? Bon, tant pis, je rentre."), ("etang_oies", (14, 5, 16), (0, 2, 0), "Gégé", "Plage vide. Tout le monde est poli.")],
    failed=[("etang_oies", (-14, 6, 20), (0, 2, 0), "Le maître-nageur", "Monsieur, on ne vole pas les serviettes. Même poliment."), ("etang_oies", (14, 5, 16), (0, 2, 0), "Gégé", "Je reviens avec une meilleure méthode.")],
    lines={"intro": [("Gégé", "La plage, c'est une cave sans toit. Je défends mon territoire."), ("Un Parisien", "Je vais piquer une tête. Mes affaires ne risquent rien.")],
           "serviettes": [("Kévin Radio", "Cinq serviettes, trois surveillants. Cônes de vision rouges au sol.")],
           "oups": [("Le maître-nageur", "Hé, monsieur !")], "repel": [("Gégé", "Je range.")], "item": [("Gégé", "Une de moins.")], "catch": [("Gégé", "Voilà.")], "hit": [("Gégé", "Voilà.")],
           "done": [("Un Parisien", "Où est ma serviette ? Tant pis, je rentre.")], "failed": [("Le maître-nageur", "Monsieur, on ne vole pas les serviettes.")]})

add(key="m27", slug="dj_musette", title="DJ Musette", sub="on mixe, on esquive", hero="kevin_radio",
    summary="C'est la fête régionale : trois cents personnes sur la place, une scène, des guirlandes, et Kévin Radio aux platines. Il est DJ officiel et artificier. Toutes les mamies ont des doléances et le suivent dans la foule : il doit passer sa musique en rythme tout en les évitant, avant de lancer le feu d'artifice.",
    roles=["DJ", "artificier"], spawn=at("place_fete", 0, 8), max_mistakes=6,
    stages=[
        rhythm("mix", "Mixez au tempo (E) et évitez les mamies qui vous suivent", 24, 0.75, at("place_fete", 0, 0), need_frac=0.6, verb="Mixer",
               pests=[pest("Mamie aux doléances", at("place_fete", -25, 14), speed=1.7, every=6, mx=3, col="#c39bd3", repel=False, touch=1.5,
                           hit_text="Une mamie vous parle de ses lunettes pendant le mix !")],
               log="Les mamies arrivent : « c'est trop fort », « mets Dalida », « où sont mes lunettes ? »."),
        rhythm("feu", "Feu d'artifice : lancez les fusées sur le temps fort (E)", 10, 1.0, at("place_fete", 0, 0), window=0.4, need_frac=0.5, verb="Lancer"),
    ],
    intro=[("place_fete", (-14, 6, 18), (0, 2, 0), "Kévin Radio", "Trois cents personnes, une scène, un DJ. Et vingt mamies qui ont des choses à me dire."),
           ("place_fete", (12, 5, 14), (0, 2, 0), "Mémé Odette", "Mets Dalida, mon petit."), ("place_fete", (-8, 5, 12), (0, 2, 0), "Mémé Josette", "Mon petit-fils veut du rap. Et où sont mes lunettes ?")],
    done=[("place_fete", (-14, 6, 18), (0, 2, 0), "Kévin Radio", "Feu d'artifice parfait. La foule applaudit. Les mamies aussi."), ("place_fete", (12, 5, 14), (0, 2, 0), "Mémé Odette", "Un peu fort, mais bien.")],
    failed=[("place_fete", (-14, 6, 18), (0, 2, 0), "Kévin Radio", "Panne de tempo. Les fusées ont été tirées dans le désordre."), ("place_fete", (12, 5, 14), (0, 2, 0), "Mémé Josette", "C'était trop fort, mon petit.")],
    lines={"intro": [("Kévin Radio", "Je suis le DJ, l'artificier et la cible des mamies."), ("Mémé Odette", "Mets Dalida.")],
           "mix": [("Kévin Radio", "Il faut mixer au tempo et esquiver les mamies. Facile.")], "feu": [("Kévin Radio", "Feu d'artifice dans dix temps. Prêt ?")],
           "oups": [("Mémé Josette", "Mon petit, où sont mes lunettes ?")], "repel": [("Kévin Radio", "Voilà.")], "item": [("Kévin Radio", "Voilà.")], "catch": [("Kévin Radio", "Voilà.")], "hit": [("Kévin Radio", "Voilà.")],
           "done": [("Mémé Odette", "Un peu fort, mais bien.")], "failed": [("Mémé Josette", "C'était trop fort, mon petit.")]})

add(key="m28", slug="kikinoa_clash", title="Kikinoa Clash", sub="le quinoa, c'est pas la vie", hero="gege",
    summary="Un convoi de food-trucks parisiens se pose sur la place du marché pour initier le village au quinoa. Alerte générale ! Les Bretons, remontés depuis la mission 21, viennent prêter main-forte : Bretons et Normands font front commun. On gêne, on dévie, on convertit à la galette. Aucune violence.",
    roles=["défenseur", "chef de galettes"], spawn=at("place_fete", 0, 8), max_mistakes=6,
    stages=[
        defend("vague1", "Première vague : repoussez les food-trucks à la galette avant qu'ils n'atteignent le marché", (at("place_fete", 0, 0), "Place du marché"),
               [pest("Food-truck Quinoa Power", at("supermarche", 12, -10), to=at("place_fete", 0, 0), speed=1.6, every=6, mx=3, effect="leak", total=10, col="#27ae60",
                     leak_text="Un food-truck est arrivé sur la place !", repel_text="Galette ! Le food-truck repart converti au sarrasin.")],
               need=8, time=120, max_leaks=3, verb="Lancer une galette", reach=3.6, log="Quinoa Power, Graines & Co, Bol Éthique : trois food-trucks. Kenavo, l'oppresseur !"),
        defend("vague2", "Seconde vague : Bretons et Normands font front commun", (at("place_fete", 0, 0), "Place du marché"),
               [pest("Food-truck Bol Éthique", at("supermarche", 14, 10), to=at("place_fete", 0, 0), speed=2.1, every=5, mx=4, effect="leak", total=12, col="#16a085",
                     leak_text="Un bol de quinoa a atteint la place !", repel_text="Galette ! Un bol éthique devient une crêpe.")],
               need=10, time=120, max_leaks=3, verb="Lancer une galette", reach=3.6),
    ],
    intro=[("place_fete", (-14, 6, 18), (0, 2, 0), "Un vendeur de quinoa", "Mangez conscient ! Sans gluten, sans calva, sans âme !"),
           ("place_fete", (12, 5, 14), (0, 2, 0), "Un Breton", "Kenavo, l'oppresseur ! Bretons et Normands, même combat !"),
           ("place_fete", (-8, 5, 12), (0, 2, 0), "Gégé", "On les convertit à la galette. Avec le sourire.")],
    done=[("place_fete", (-14, 6, 18), (0, 2, 0), "Un vendeur de quinoa", "J'ai goûté la galette. Je change de métier."), ("place_fete", (12, 5, 14), (0, 2, 0), "Un Breton", "Kenavo, Frouch ! Et merci pour le calva.")],
    failed=[("place_fete", (-14, 6, 18), (0, 2, 0), "Un vendeur de quinoa", "Dégustation de quinoa pour tout le monde !"), ("place_fete", (12, 5, 14), (0, 2, 0), "Gégé", "On se rattrapera. Avec une bonne galette.")],
    lines={"intro": [("Gégé", "Un convoi de food-trucks. Du quinoa. Place du marché."), ("Un Breton", "Kenavo, l'oppresseur !")],
           "vague1": [("Kévin Radio", "Trois food-trucks en approche. Galettes prêtes !")], "vague2": [("Kévin Radio", "Seconde vague, plus rapide. Tenez bon.")],
           "oups": [("Gégé", "Raté.")], "repel": [("Gégé", "Galette !")], "item": [("Gégé", "Voilà.")], "catch": [("Gégé", "Voilà.")], "hit": [("Gégé", "Voilà.")],
           "done": [("Un Breton", "Kenavo, Frouch. Merci pour le calva.")], "failed": [("Un vendeur de quinoa", "Dégustation pour tout le monde !")]})

# --- Sorties ------------------------------------------------------------------------------------------------------------------------------------

SPEAKER_FIX = {"Le soigneur": "Le soigneur", "Gendarme": "Gendarme", "Judith": "Judith"}


def mid(m):
    return f"{m['key']}_{m['slug']}"


def requires(m):
    n = int(m["key"][1:])
    prev = {10: "m09_siege_des_bretons"}.get(n)
    if prev:
        return prev
    if n == 18:
        return "m17_picogny_fc"
    pm = next(x for x in M if int(x["key"][1:]) == n - 1)
    return mid(pm)


def step_type(kind):
    return {"collect": "collect", "stealth": "stealth", "goto": "event", "rhythm": "rhythm_battle", "defend": "sabotage_defend", "chase": "event", "shoot": "event"}[kind]


def write_mission(m):
    stages = m["stages"]
    steps = [{"id": "intro", "type": "cutscene", "skip": "majority_vote"}]
    for s in stages:
        steps.append({"id": s["id"], "type": step_type(s["kind"]), "events": [s["kind"] + "_fait"]})
    steps.append({"id": "outro", "type": "cutscene"})
    roles = [re.sub(r"[^a-z_]", "", r.lower().replace(" ", "_").replace("é", "e").replace("è", "e")) for r in m["roles"]]
    d = {"id": mid(m), "title": m["title"], "hero": m["hero"], "requires": [requires(m)], "players": {"min": 1, "max": 4}, "summary": m["summary"], "roles": roles,
         "companions": {r: ["gege", "ginette", "radio", "kevin"][i % 4] for i, r in enumerate(roles)},
         "steps": steps, "checkpoints": [], "medals": m["medals"], "rewards": {"reputation": m["reputation"], "unlocks": []},
         "gameplay": {"spawn": m["spawn"], "stages": stages, "max_mistakes": m["max_mistakes"],
                      "done_text": "Mission accomplie : %s." % m["title"], "failed_text": "Mission ratée : %s." % m["title"]}}
    (ROOT / "missions" / f"{mid(m)}.json").write_text(json.dumps(d, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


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
    ents = ['\t"m17": {"id": "m17_picogny_fc", "script": "res://scripts/world/missions/mission_m17.gd", "on_foot": true, "title": "Le Picogny FC", "requires": "m09_siege_des_bretons"},']
    for m in M:
        ents.append('\t"%s": {"id": "%s", "script": "res://scripts/world/missions/mission_generic.gd", "on_foot": true, "title": "%s", "requires": "%s"},' % (m["key"], mid(m), m["title"].replace('"', '\\"'), requires(m)))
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
