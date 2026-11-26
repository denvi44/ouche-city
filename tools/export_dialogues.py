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


if __name__ == "__main__":
    main()
