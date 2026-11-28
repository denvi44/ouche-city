#!/usr/bin/env python3
"""Exporte TOUS les dialogues du jeu pour le doublage (IA vocale) : docs/doublage/dialogues.md (lisible, par mission) et dialogues.csv (une ligne par réplique).
Sources : narrative/dialogues/*.yarn (répliques en jeu) et narrative/cinematics/*.json (légendes des cinématiques). Usage : python3 tools/export_dialogues.py"""
import csv
import glob
import json
import re
from collections import Counter, OrderedDict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs/doublage"

# Fiches de voix indicatives (à adapter) : âge, tempérament (voir STYLE_OF dans cinematic_player.gd).
VOIX = OrderedDict([
    ("Gégé", "Tonton Gégé : homme âgé (~70 ans), accent normand, exubérant, gouailleur, grand cœur ; parle fort."),
    ("Tonton Gégé", "Même voix que Gégé."),
    ("Ginette", "Ginette : femme mûre (~60 ans), précise, autoritaire et rieuse, négociatrice ; débit net."),
    ("Kévin", "Kévin : jeune homme (~25 ans), nerveux, enthousiaste, un peu maladroit."),
    ("Kévin Radio", "Kévin Radio : speaker de Radio Pommiers, voix de radio, nerveux et pétillant, ton d'animateur."),
    ("Mémé Odette", "Mémé Odette : très vieille dame, fermière, précise, pince-sans-rire, voix cassée mais ferme."),
    ("Dylan", "Dylan : rival, jeune, fanfaron, exubérant, ricaneur."),
    ("Josette", "Josette : commerçante, femme mûre, exubérante, bavarde."),
    ("La Cindy", "La Cindy : jeune femme (~25 ans), exubérante, séductrice et espiègle."),
    ("Cindy", "Même voix que La Cindy."),
    ("L'Inspectrice", "Inspectrice Hautefeuille : fonctionnaire du Label, voix posée, précise, sèche mais pas froide."),
    ("Inspectrice Hautefeuille", "Même voix que l'Inspectrice."),
    ("Mlle Bonnetot", "Mlle Bonnetot : adjointe de l'inspectrice, jeune femme (~25 ans), enthousiaste, un peu nerveuse ; c'est elle qui tamponne."),
    ("Gendarme", "Gendarme : moustache, autorité bonhomme, un peu lent."),
    ("Un Breton", "Breton : exubérant, accent breton léger (taquin)."),
    ("Breton", "Même voix que Un Breton."),
    ("Parisien", "Parisien : nerveux, citadin, un peu condescendant malgré lui."),
    ("Un Parisien", "Même voix que Parisien."),
    ("Parisienne", "Parisienne : citadine, nerveuse, polie."),
    ("Une Parisienne", "Même voix que Parisienne."),
])


def yarn_lines(path: Path):
    """[(noeud, locuteur, texte, id, onoma)] d'un fichier .yarn."""
    out, node = [], ""
    for raw in path.read_text(encoding="utf-8").splitlines():
        s = raw.strip()
        if s.startswith("title:"):
            node = s.split(":", 1)[1].strip()
            continue
        if not s or s.startswith(("//", "---", "===", "position:", "tags:", "colorID:")):
            continue
        m = re.match(r"^([^:#<>\[\]]+?):\s*(.+)$", s)
        if not m:
            continue
        who, rest = m.group(1).strip(), m.group(2)
        lid = re.search(r"#line:(\S+)", rest)
        ono = re.search(r"#onoma:([^#]+)", rest)
        text = re.sub(r"\s*#\S+(?::[^#]*)?", "", rest).strip()
        out.append((node, who, text, lid.group(1) if lid else "", ono.group(1).strip() if ono else ""))
    return out


# --- Textes du jeu hors dialogues : radio, journal de mission, consignes, champs des missions JSON, cartons de cinématique ------------------------------------
LIT = r'"((?:[^"\\\n]|\\.)*)"'
PAROLE = re.compile(r"([A-ZÉÈ][^«:\n]{1,42}?) : « (.+?) »")


def deslash(s: str) -> str:
    return s.replace('\\"', '"').replace("\\n", " / ").replace("\\\\", "\\")


def mission_de_fichier(name: str) -> str:
    m = re.search(r"mission_(m\d\d)", name)
    return m.group(1) if m else "générique"


def textes_code():
    """[(mission, type, source, texte)] extraits des scripts de mission (GDScript) : messages radio, journal, consignes (objective)."""
    rows = []
    files = sorted(glob.glob(str(ROOT / "game/scripts/world/mission_m*.gd")) + glob.glob(str(ROOT / "game/scripts/world/missions/mission_*.gd")))
    for f in files:
        src = Path(f).read_text(encoding="utf-8")
        m = mission_de_fichier(f)
        name = Path(f).name
        for mt in re.finditer(r"_radio\(\s*" + LIT + r"\s*,\s*" + LIT, src):
            rows.append((m, "message radio", name, deslash(mt.group(2))))
        for mt in re.finditer(r"(?:_log|messages\.append)\(\s*" + LIT, src):
            rows.append((m, "journal de mission", name, deslash(mt.group(1))))
        for fn in re.finditer(r"func (?:objective|_objective_text)\(\)[^\n]*\n(.*?)(?=\nfunc |\Z)", src, re.S):
            for mt in re.finditer(r"return\s+" + LIT, fn.group(1)):
                if mt.group(1).strip():
                    rows.append((m, "consigne (objectif)", name, deslash(mt.group(1))))
    return rows


CLES_TEXTE = {"summary", "text", "act", "label", "hit_text", "repel_text", "intro_log", "done_text", "failed_text", "catch_text", "title", "subtitle", "obj", "hint", "log"}


def textes_json():
    rows = []
    for f in sorted(glob.glob(str(ROOT / "missions/m*.json"))):
        d = json.load(open(f, encoding="utf-8"))
        m = Path(f).name[:3]

        def walk(o, chemin):
            if isinstance(o, dict):
                for k, v in o.items():
                    walk(v, chemin + [k])
            elif isinstance(o, list):
                for v in o:
                    walk(v, chemin)
            elif isinstance(o, str) and chemin and chemin[-1] in CLES_TEXTE and " " in o.strip() and not o.startswith("#"):
                rows.append((m, f"mission ({'/'.join(c for c in chemin if c not in ('gameplay', 'stages'))})", Path(f).name, o))
        walk(d, [])
    for f in sorted(glob.glob(str(ROOT / "narrative/cinematics/*.json"))):
        d = json.load(open(f, encoding="utf-8"))
        for k in ("title", "subtitle"):
            if d.get(k):
                rows.append((d["mission"], f"carton de cinématique ({k})", d["id"], d[k]))
    return rows


MOTS_NOM = {"de", "du", "la", "le", "l'", "père", "mère", "maire", "gendarme", "speaker", "maître-nageur", "des"}


def locuteur(brut: str) -> str:
    """Le nom au début de « Ginette s'avance », « Miss Janvier pose devant les surgelés » : on garde les mots à majuscule (et quelques mots de liaison)."""
    mots = brut.split()
    out = []
    for w in mots:
        if w[0].isupper() or (out and w.lower() in MOTS_NOM):
            out.append(w)
        else:
            break
    while out and out[-1].lower() in MOTS_NOM:
        out.pop()
    return " ".join(out) or brut


ORDRE = ["carton", "consigne", "message radio", "journal", "mission", "réplique"]


def export_textes(titres):
    rows = textes_json() + textes_code()
    vus = set()
    out = []
    for m, typ, src, txt in sorted(rows, key=lambda r: (r[0], r[1], r[2], r[3])):
        k = (m, txt)
        if k in vus:
            continue
        vus.add(k)
        if typ == "message radio":
            who = "Kévin Radio"
        else:
            who = ""
        out.append((m, typ, src, who, txt))
        for pm in PAROLE.finditer(txt):
            out.append((m, "réplique dans le texte", src, locuteur(pm.group(1).strip()), pm.group(2).strip()))
    out.sort(key=lambda r: (r[0], next((i for i, o in enumerate(ORDRE) if r[1].startswith(o)), 9), r[1], r[2]))
    md = ["# Frouch City — textes du jeu hors dialogues (pour le doublage)", "",
          "Export automatique (`tools/export_dialogues.py`) : messages radio de Kévin Radio, journal de mission, consignes, champs des missions (résumés, actions des PNJ, libellés), cartons de cinématique.",
          "Le texte entre guillemets « » et précédé d'un nom (`Miss Janvier : « … »`) est repris à part comme **réplique dans le texte** avec son locuteur (deviné d'après le nom : à vérifier ; à doubler). Le reste est du texte d'interface (journal, consigne) : à doubler seulement si vous voulez un narrateur.",
          "Les `%d` / `%s` sont des valeurs insérées par le jeu (nombres, noms) : à remplacer ou à éviter pour un doublage.", ""]
    par = {}
    for r in out:
        par.setdefault(r[0], []).append(r)
    for m in sorted(par):
        md += [f"## {m.upper() if m != 'générique' else 'Commun'} — {titres.get(m, '')}", ""]
        typ_prec = None
        for _, typ, src, who, txt in par[m]:
            if typ != typ_prec:
                md += ["", f"### {typ}", ""]
                typ_prec = typ
            md.append(f"- " + (f"**{who}** : " if who else "") + txt + f"  `{src}`")
        md.append("")
    (OUT / "textes_jeu.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    with open(OUT / "textes_jeu.csv", "w", encoding="utf-8", newline="") as fh:
        w = csv.writer(fh)
        w.writerow(["mission", "type", "source", "locuteur", "texte"])
        w.writerows(out)
    print(f"{len(out)} textes hors dialogues -> textes_jeu.md / .csv")
    return out


HEROS = {"gege": "Tonton Gégé", "kevin": "Kévin", "ginette": "Ginette", "odette": "Mémé Odette", "cindy": "La Cindy", "kevin_radio": "Kévin Radio"}

VOIX.update({
    "Vous": "Le joueur : prend la voix du HÉROS de la mission (indiquée dans l'en-tête de chaque mission).",
    "Le speaker du stade": "Speaker du stade : voix de stade, emphatique, micro un peu saturé.",
    "Le gendarme": "Même voix que Gendarme.",
    "Marguerite": "Marguerite : une vache. Pas de parole : seulement « Meuh. » (effet sonore ou voix très sobre).",
    "Le maire": "Le maire : homme mûr, solennel et dépassé, ton d'élu de village.",
    "Judith": "Judith : caissière, femme jeune ou mûre, vive, ironique, blasée avec tendresse.",
    "Le maître-nageur": "Maître-nageur : jeune homme sportif, sifflet, ton de surveillant poli mais ferme.",
    "Mémé Josette": "Mémé Josette : vieille dame, voix tremblante, enthousiaste.",
    "Un vendeur de quinoa": "Vendeur de quinoa : citadin bio, ton calme et un peu snob, qui perd ses certitudes.",
    "Père Bernard": "Père Bernard : paysan âgé, bourru, vendeur madré.",
    "Lemoine": "Adjudant Lemoine : gendarme de la gendarmerie du village, autoritaire et excédé.",
    "Lebrun": "Lebrun : commerçant ou employé du Panier de Frouch, poli, conciliant.",
    "Client pressé": "Client pressé : adulte stressé, voix agacée qui monte.",
    "Client": "Client : voix de l'autre côté d'une porte, étouffée.",
    "Mme Hubert": "Mme Hubert : dame bavarde, voix aiguë, intarissable sur sa hanche.",
    "Garde-barrière": "Garde-barrière : homme moustachu, voix qui crie pour chasser les oies.",
    "Joueur du Picogny": "Joueur du Picogny FC : sportif, voix lancée, ton de vestiaire.",
    "Le soigneur": "Soigneur : voix paisible, un peu perdue.",
    "L'arbitre": "Arbitre : voix autoritaire et sifflet, mais dépassée.",
})

PRONONCIATION = [
    ("Frouch", "Village fictif de l'Eure : prononcer « frouch » (ou comme écrit), le « ou » long, « ch » de « chat »."),
    ("Frouch City", "À dire à la française : « Frouch Cité » est une blague, « Frouch Citi » à l'anglaise ; choisir UNE prononciation et la garder."),
    ("Calva", "Calvados, eau-de-vie de pomme : « calva »."),
    ("Chouchen", "Hydromel breton : « chou-chenn »."),
    ("Bosc-Tenney", "Avenue du Bosc-Tenney : « Bosc » comme « bosque », « Tenney » à la française (« Tè-né »)."),
    ("Pommiers", "Radio Pommiers : « pomm-iers » (comme des pommiers)."),
    ("Hautefeuille", "Inspectrice Hautefeuille : « Ote-feuille », le h est muet."),
    ("Clos Fleuri", "Quartier rival : « Clo Fleuri » (le s est muet)."),
    ("Picogny", "Picogny FC (club de foot) : « Pi-co-gni »."),
    ("Odette", "Mémé Odette : « O-dette »."),
    ("Kévin", "Kévin : à la française, accent sur la dernière syllabe."),
    ("Dylan", "Dylan : à la française (« Di-lan »)."),
]

CONSIGNES = """# Frouch City — dossier de doublage complet

Ce fichier regroupe **tout le texte parlé et écrit du jeu** (cinématiques, dialogues en jeu, radio, journal, consignes, textes de mission) pour un doublage par IA vocale, avec les consignes de jeu et de production.
Il est généré automatiquement par `tools/export_dialogues.py` (ne pas l'éditer à la main : modifier les sources `narrative/` et `missions/`, puis relancer le script). Les mêmes données sont en CSV : `dialogues.csv`, `textes_jeu.csv`.

## 1. Consignes pour l'IA vocale

### Le projet
- **Frouch City** : jeu d'action-aventure en cel-shading dans un village normand (Eure) fictif. Humour « Normandie profonde » : **tendre, jamais méprisant**. Tout est fictif (personnages, commerces, marques).
- L'histoire se joue **uniquement en solo**. Fil rouge : l'inspectrice Hautefeuille évalue le village pour le Label « Village Enchanté » ; chaque mission est une épreuve involontaire.
- Langue : **français de France**, avec une couleur normande légère (pas de patois caricatural, pas d'accent forcé sauf indication). Les Bretons ont un accent breton léger et taquin.

### Interprétation
- Jouer **vivant et comique** : le texte est écrit pour l'oral, les phrases courtes sont des chutes. Ne pas lire à plat.
- Les personnages sont des **caricatures affectueuses** : exagérer l'intention (colère, panique, gourmandise), jamais la moquerie.
- Garder **la même voix** pour un personnage dans toutes les missions (voir les fiches, section 2). Les noms multiples d'un même personnage (« Gégé » / « Tonton Gégé », « Parisien » / « Un Parisien »…) = **la même voix**.
- Le joueur (« **Vous** ») prend la **voix du héros de la mission** (indiqué dans l'en-tête de chaque mission, ex. « Héros : Tonton Gégé »).
- Les répliques `Kévin Radio` sont des **annonces de radio locale** : ton d'animateur, énergie constante, légère compression radio possible en post-production.
- Les cris, rires et bruitages écrits (« HONK ! », « CLAC ! », « Meuh. ») sont des **effets** : ne pas les dire sauf si la réplique les contient dans le texte parlé. Les onomatopées notées entre crochets `[ ]` après une réplique sont des **effets sonores séparés** (affichés à l'écran), à ne pas inclure dans l'enregistrement.

### Ce qu'il faut doubler (priorités)
1. **Cinématiques** et **dialogues en jeu** : toutes les répliques, une par fichier audio.
2. **Messages radio** (type « message radio ») : voix de Kévin Radio.
3. **Répliques dans le texte** (phrases entre « » précédées d'un nom) : voix du personnage nommé.
4. Le **journal de mission**, les **consignes** et les **champs de mission** sont du texte d'interface : à ne doubler **que** pour un narrateur (optionnel, voix neutre et chaleureuse). Ils sont fournis en annexe pour référence.

### Règles de texte
- Les `%d`, `%s`, `%.1f` sont des valeurs insérées par le jeu (nombres, noms) : **ne pas les lire telles quelles**. Pour un doublage, soit ne pas doubler la ligne, soit la réécrire avec un exemple (ex. « douze bouteilles »).
- Le texte est déjà en orthographe finale : le lire tel quel. Garder les points de suspension et les points d'exclamation comme indications d'intonation.
- Un `/` dans un texte de l'annexe marque un saut de ligne.

### Production et nommage des fichiers
- Un fichier audio **par réplique**, nommé par l'**identifiant** fourni (colonne « id ») : ex. `m01_intro_01.wav`, `m01_barrage_bluff_ok_plan2.wav`, `m01_radio_03.wav`.
- Format conseillé : WAV 48 kHz mono 16 bits (ou 24 bits), sans musique ni bruit ; **niveau homogène** entre personnages ; 0,2 s de silence au début et 0,4 s à la fin.
- Durée : les cinématiques durent 3 à 8 s par plan : une réplique ne doit pas dépasser la durée du plan (voir le débit conseillé : 3 à 4 mots par seconde).
- Fournir une **seconde prise** pour les répliques de plus de 20 mots ou de ton très marqué.

## 2. Personnages et voix
"""


def export_complet(titres, par_mission, compte, textes):
    md = [CONSIGNES, "| Personnage | Répliques | Voix |", "| --- | ---: | --- |"]
    for who, n in sorted(compte.items(), key=lambda kv: -kv[1]):
        md.append(f"| {who} | {n} | {VOIX.get(who, 'voix secondaire, à définir selon le rôle')} |")
    md += ["", "## 3. Prononciation (à valider)", "", "| Mot | Prononciation |", "| --- | --- |"]
    for mot, ph in PRONONCIATION:
        md.append(f"| {mot} | {ph} |")
    md += ["", "## 4. Sommaire", ""]
    for m in sorted(par_mission):
        md.append(f"- [{m.upper()} — {titres.get(m, '')}](#{m}--{re.sub(r'[^a-z0-9]+', '-', titres.get(m, '').lower()).strip('-')})")
    md += ["", "## 5. Répliques par mission", ""]
    heros = {}
    for f in sorted(glob.glob(str(ROOT / "missions/m*.json"))):
        heros[Path(f).name[:3]] = json.load(open(f, encoding="utf-8")).get("hero", "")
    for m in sorted(par_mission):
        md += [f"### {m.upper()} — {titres.get(m, '')}", "", f"Héros (voix de « Vous ») : **{HEROS.get(heros.get(m, ''), '?')}**", ""]
        cine = par_mission[m]["cine"]
        if cine:
            md += ["#### Cinématiques", "", "| id | Moment | Locuteur | Texte |", "| --- | --- | --- | --- |"]
            for cid, when, i, who, text, ono in cine:
                md.append(f"| `{cid}_plan{i}` | {when} | **{who}** | {text.replace('|', '/')}" + (f" _[{ono}]_" if ono else "") + " |")
            md.append("")
        yarn = par_mission[m]["yarn"]
        if yarn:
            md += ["#### Dialogues en jeu", "", "| id | Scène | Locuteur | Texte |", "| --- | --- | --- | --- |"]
            for node, who, text, lid, ono in yarn:
                md.append(f"| `{lid or node}` | {node} | **{who}** | {text.replace('|', '/')}" + (f" _[{ono}]_" if ono else "") + " |")
            md.append("")
        radio = [r for r in textes if r[0] == m and r[1] == "message radio"]
        repl = [r for r in textes if r[0] == m and r[1] == "réplique dans le texte"]
        if radio or repl:
            md += ["#### Radio et répliques dans les textes de mission", "", "| id | Type | Locuteur | Texte |", "| --- | --- | --- | --- |"]
            for k, r in enumerate(radio, 1):
                md.append(f"| `{m}_radio_{k:02d}` | message radio | **Kévin Radio** | {r[4].replace('|', '/')} |")
            for k, r in enumerate(repl, 1):
                md.append(f"| `{m}_replique_{k:02d}` | réplique dans le texte | **{r[3]}** | {r[4].replace('|', '/')} |")
            md.append("")
    md += ["## 6. Annexe — textes d'interface (référence, non doublés par défaut)", "",
           "Journal de mission, consignes, résumés, actions des PNJ et cartons. `%d` / `%s` = valeurs insérées par le jeu.", ""]
    par = {}
    for r in textes:
        if r[1] not in ("message radio", "réplique dans le texte"):
            par.setdefault(r[0], []).append(r)
    for m in sorted(par):
        md += [f"### {m.upper() if m != 'générique' else 'Commun'} — {titres.get(m, '')}", ""]
        for r in par[m]:
            md.append(f"- _{r[1]}_ : {r[4]}")
        md.append("")
    (OUT / "doublage_complet.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    print("doublage_complet.md :", len(md), "lignes")


# --- Blocs de 30 secondes maximum (les IA vocales ne prennent pas de longs textes) -----------------------------------------------------------------------------
MOTS_PAR_SEC = 2.6        # débit moyen d'une diction expressive en français (≈ 155 mots/min)
PAUSE_REPLIQUE = 0.4      # silence entre deux répliques (s)
BLOC_MAX = 30.0


def duree(texte: str) -> float:
    return len(re.findall(r"\w[\w'’-]*", texte)) / MOTS_PAR_SEC + PAUSE_REPLIQUE


def lignes_voix(par_mission, textes):
    """Toutes les répliques à doubler, dans l'ordre de jeu : (mission, scène, id, locuteur, texte). Les textes à valeurs insérées (%d, %s) sont écartés."""
    out, ecartees = [], 0
    for m in sorted(par_mission):
        for cid, when, i, who, text, ono in par_mission[m]["cine"]:
            out.append((m, cid, f"{cid}_plan{i}", who, text))
        for node, who, text, lid, ono in par_mission[m]["yarn"]:
            out.append((m, node, lid or node, who, text))
        radio = [r for r in textes if r[0] == m and r[1] == "message radio"]
        repl = [r for r in textes if r[0] == m and r[1] == "réplique dans le texte"]
        for k, r in enumerate(radio, 1):
            if "%" in r[4]:
                ecartees += 1
                continue
            out.append((m, "radio", f"{m}_radio_{k:02d}", "Kévin Radio", r[4]))
        for k, r in enumerate(repl, 1):
            if "%" in r[4]:
                ecartees += 1
                continue
            out.append((m, "répliques", f"{m}_replique_{k:02d}", r[3], r[4]))
    return out, ecartees


def export_blocs(titres, lignes, ecartees):
    import shutil
    dossier = OUT / "blocs"
    if dossier.exists():
        shutil.rmtree(dossier)
    dossier.mkdir(parents=True)
    blocs = []                      # [(num_global, mission, [lignes], durée)]
    for m in sorted({l[0] for l in lignes}):
        cur, d = [], 0.0
        ls = [x for x in lignes if x[0] == m]
        scenes = []                         # scènes consécutives : une scène courte n'est jamais coupée entre deux blocs
        for l in ls:
            if scenes and scenes[-1][0] == l[1]:
                scenes[-1][1].append(l)
            else:
                scenes.append((l[1], [l]))
        for _, sl in scenes:
            ds = sum(duree(x[4]) for x in sl)
            if ds <= BLOC_MAX:
                if cur and d + ds > BLOC_MAX:
                    blocs.append((m, cur, d))
                    cur, d = [], 0.0
                cur += sl
                d += ds
            else:                           # scène plus longue que 30 s : on la coupe entre deux répliques
                for x in sl:
                    dl = duree(x[4])
                    if cur and d + dl > BLOC_MAX:
                        blocs.append((m, cur, d))
                        cur, d = [], 0.0
                    cur.append(x)
                    d += dl
        if cur:
            blocs.append((m, cur, d))
    md = ["# Frouch City — doublage en blocs de 30 secondes maximum", "",
          f"{sum(len(b[1]) for b in blocs)} répliques découpées en **{len(blocs)} blocs** de 30 s au plus (durée estimée : {MOTS_PAR_SEC} mots/s + {PAUSE_REPLIQUE} s entre répliques ; vérifier à l'écoute). Une réplique n'est jamais coupée en deux ; un bloc ne mélange jamais deux missions.",
          "Chaque bloc donne le **texte à coller** dans l'IA (locuteur : texte) et la liste des **identifiants** de fichiers audio. Les mêmes blocs sont aussi en fichiers `.txt` séparés dans `docs/doublage/blocs/` (un fichier = un bloc).",
          f"Écartées ({ecartees}) : les messages dont le texte contient une valeur insérée par le jeu (`%d`, `%s`). Voir `doublage_complet.md` pour les consignes de voix, la prononciation et les textes d'interface.", ""]
    idx = [("bloc", "mission", "duree_estimee_s", "id", "locuteur", "texte")]
    par_m = {}
    for m, cur, d in blocs:
        par_m.setdefault(m, []).append((cur, d))
    for m in sorted(par_m):
        md += [f"## {m.upper()} — {titres.get(m, '')}", ""]
        for k, (cur, d) in enumerate(par_m[m], 1):
            bid = f"{m.upper()}-{k:02d}"
            scenes = []
            for l in cur:
                if l[1] not in scenes:
                    scenes.append(l[1])
            nb_mots = sum(len(re.findall(r"\w+", l[4])) for l in cur)
            md += [f"### Bloc {bid} — ≈ {d:.0f} s, {nb_mots} mots", "", f"Scènes : {', '.join(scenes)}", "", "```text"]
            txt = []
            for l in cur:
                md.append(f"{l[3]} : {l[4]}")
                txt.append(f"{l[3]} : {l[4]}")
                idx.append((bid, m, f"{d:.1f}", l[2], l[3], l[4]))
            md += ["```", "", "Identifiants : " + ", ".join(f"`{l[2]}` ({l[3]})" for l in cur), ""]
            (dossier / f"{bid}.txt").write_text("\n".join(txt) + "\n", encoding="utf-8")
    (OUT / "doublage_blocs_30s.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    with open(OUT / "doublage_blocs_30s.csv", "w", encoding="utf-8", newline="") as fh:
        csv.writer(fh).writerows(idx)
    shutil.make_archive(str(OUT / "blocs_30s"), "zip", dossier)
    longues = [l for b in blocs for l in b[1] if duree(l[4]) > BLOC_MAX]
    print(f"{len(blocs)} blocs de 30 s max ({len(longues)} réplique(s) seule(s) > 30 s), {ecartees} écartées -> doublage_blocs_30s.md, blocs/, blocs_30s.zip")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    titres = {}
    for f in sorted(glob.glob(str(ROOT / "missions/m*.json"))):
        d = json.load(open(f, encoding="utf-8"))
        titres[Path(f).name[:3]] = d.get("title", "")
    rows = []          # mission, source, ref, locuteur, texte, onoma
    par_mission = {}
    for f in sorted(glob.glob(str(ROOT / "narrative/cinematics/*.json"))):
        d = json.load(open(f, encoding="utf-8"))
        m = d["mission"]
        cid = d["id"]
        for i, s in enumerate(d["shots"], 1):
            c = s.get("caption")
            if c:
                par_mission.setdefault(m, {"cine": [], "yarn": []})["cine"].append((cid, d.get("when", ""), i, c["who"], c["text"], s.get("onoma", "")))
                rows.append((m, "cinématique", f"{cid}_plan{i}", c["who"], c["text"], s.get("onoma", "")))
    for f in sorted(glob.glob(str(ROOT / "narrative/dialogues/*.yarn"))):
        m = Path(f).name[:3]
        for node, who, text, lid, ono in yarn_lines(Path(f)):
            par_mission.setdefault(m, {"cine": [], "yarn": []})["yarn"].append((node, who, text, lid, ono))
            rows.append((m, "en jeu", lid or node, who, text, ono))
    compte = Counter(r[3] for r in rows)
    md = ["# Frouch City — dialogues pour le doublage", "",
          "Export automatique (`tools/export_dialogues.py`) de toutes les répliques : légendes des **cinématiques** et dialogues **en jeu** (Yarn), par mission, avec le locuteur.",
          "Le fichier `dialogues.csv` contient les mêmes répliques une par ligne (colonnes : mission, source, référence, locuteur, texte, onomatopée).",
          "« Vous » = le joueur (héros de la mission). Les onomatopées (`#onoma`) sont des effets sonores/affichés, pas à doubler sauf mention.", "",
          "## Personnages et voix (indicatif)", "", "| Personnage | Répliques | Voix |", "| --- | ---: | --- |"]
    for who, n in sorted(compte.items(), key=lambda kv: -kv[1]):
        md.append(f"| {who} | {n} | {VOIX.get(who, '')} |")
    md.append("")
    for m in sorted(par_mission):
        md += [f"## {m.upper()} — {titres.get(m, '')}", ""]
        cine = par_mission[m]["cine"]
        if cine:
            md += ["### Cinématiques", ""]
            last = None
            for cid, when, i, who, text, ono in cine:
                if cid != last:
                    if last is not None:
                        md.append("")
                    md += [f"**{cid}** ({when})", ""]
                    last = cid
                md.append(f"{i}. **{who}** : {text}" + (f"  _[{ono}]_" if ono else ""))
            md.append("")
        yarn = par_mission[m]["yarn"]
        if yarn:
            md += ["### Dialogues en jeu", ""]
            last = None
            for node, who, text, lid, ono in yarn:
                if node != last:
                    if last is not None:
                        md.append("")
                    md += [f"**{node}**", ""]
                    last = node
                md.append(f"- **{who}** : {text}" + (f"  _[{ono}]_" if ono else "") + (f"  `{lid}`" if lid else ""))
            md.append("")
    (OUT / "dialogues.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    with open(OUT / "dialogues.csv", "w", encoding="utf-8", newline="") as fh:
        w = csv.writer(fh)
        w.writerow(["mission", "source", "reference", "locuteur", "texte", "onomatopee"])
        w.writerows(rows)
    print(f"{len(rows)} répliques, {len(compte)} locuteurs, {len(par_mission)} missions -> {OUT}")
    textes = export_textes(titres)
    export_complet(titres, par_mission, compte, textes)
    lignes, ecartees = lignes_voix(par_mission, textes)
    export_blocs(titres, lignes, ecartees)


if __name__ == "__main__":
    main()
