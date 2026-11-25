"""Cherche le champ de la course de tracteurs (mission 11) : un rectangle libre (ni bâtiment, route, eau, forêt, arbre ni lieu de mission), plat, dans les tuiles construites.
Le résultat est reporté à la main dans CHAMP de tools/gen_bonus_missions.py.   python3 tools/champ_course.py
"""
import sys, math, json, glob
sys.path.insert(0, "/Users/vincentdenise/Projets/ouche-city/tools")
import gen_bonus_missions as G
from shapely.geometry import Point, Polygon, LineString, box
from shapely.strtree import STRtree
from shapely import affinity
ROOT = G.ROOT
foret, arbres = [], []
for f in sorted(glob.glob(str(ROOT / "gis/out/tiles/*.json"))):
    t = json.load(open(f))
    for v in t["vegetation"]:
        if v["kind"] in ("forest", "orchard"):
            p = Polygon(v["polygon"]); foret.append(p if p.is_valid else p.buffer(0))
    arbres += [Point(a[0], a[1]) for a in t.get("trees", [])]
autres = []
for pid, po in G.POIS.items():
    if po.get("track"):
        autres.append(LineString(po["track"]).buffer(25))
    elif po.get("radius") and po["position"] and pid != "spawn_rue_sainte_foy":
        autres.append(Point(po["position"]).buffer(float(po["radius"]) + 12))
TF = STRtree(foret); TA = STRtree(arbres); TO = STRtree(autres)
from shapely.ops import unary_union
_tuiles = []
for f in sorted(glob.glob(str(ROOT / "gis/out/tiles/*.json"))):
    t = json.load(open(f)); ox, oz = t["origin"]; _tuiles.append(box(ox, oz, ox + t["size"], oz + t["size"]))
COUVERTURE = unary_union(_tuiles).buffer(-12)         # emprise des tuiles construites (hors tuiles : plus de sol, le tracteur tomberait)
MAX_ARBRES = 0          # arbres tolérés dans le rectangle : ils sont retirés au chargement (couloir de course)
def libre_rect(cx, cz, ux, uz, L, W):
    a = math.atan2(uz, ux)
    r = affinity.rotate(box(-L/2, -W/2, L/2, W/2), a, origin=(0, 0), use_radians=True)
    r = affinity.translate(r, cx, cz)
    if not COUVERTURE.contains(r):
        return None
    for T, geoms in ((G.TB, G.BAT), (G.TE, G.EAU), (G.TR, G.ROUTES), (TF, foret), (TO, autres)):
        if any(geoms[i].intersects(r) for i in T.query(r)):
            return None
    n_arbres = sum(1 for i in TA.query(r) if r.contains(arbres[i]))
    if n_arbres > MAX_ARBRES:
        return None
    return r
def champ(px, pz, L=340, W=42, rayon=700):
    best = None
    for rr in range(0, rayon, 25):
        for k in range(24 if rr else 1):
            cx = px + math.cos(2*math.pi*k/24) * rr; cz = pz + math.sin(2*math.pi*k/24) * rr
            for deg in range(0, 180, 15):
                ux, uz = math.cos(math.radians(deg)), math.sin(math.radians(deg))
                if libre_rect(cx, cz, ux, uz, L, W) is None: continue
                hs = [G.sol(cx + ux*t + (-uz)*s, cz + uz*t + ux*s) for t in range(-int(L/2), int(L/2)+1, 20) for s in (-W/2, 0, W/2)]
                if max(hs) - min(hs) > 6.0: continue
                return (cx, cz, deg, round(max(hs)-min(hs), 1), rr)
    return None
px, pz = G.POIS["spawn_rue_sainte_foy"]["position"]
print(champ(px, pz, L=260, W=30, rayon=1000))
