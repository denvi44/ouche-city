#!/usr/bin/env python3
"""Doublage des répliques avec ElevenLabs : narrative/dialogues/*.yarn et narrative/cinematics/*.json -> game/assets/voix/<clé>.ogg.

  python3 tools/voix_elevenlabs.py m01              # génère les répliques manquantes de la mission 1 (consomme des crédits)
  python3 tools/voix_elevenlabs.py m01 --liste      # affiche ce qui serait généré et le nombre de caractères (gratuit)

Clés (mêmes règles que VoiceLines côté jeu) :
  - réplique de dialogue Yarn : son identifiant `#line:` (ex. m01_road_01) ;
  - légende de cinématique : `<id de la scène>_<8 premiers caractères du md5 du texte>` (ex. m01_intro_3f2a9c1b).
    Si le texte change, la clé change : l'ancienne voix n'est plus jouée (le jeu revient au marmonnement) au lieu d'être fausse.
Une voix déjà présente n'est jamais régénérée (supprimer le fichier pour la refaire).
Clé : variable ELEVENLABS_API_KEY ou ELEVENLAB_API_KEY. Outils requis : ffmpeg, sox.
"""
import hashlib, json, os, shutil, pathlib, re, subprocess, sys, tempfile, time, urllib.error, urllib.request

RACINE = pathlib.Path(__file__).resolve().parent.parent
SORTIE = RACINE / "game/assets/voix"
CLE = os.environ.get("ELEVENLABS_API_KEY") or os.environ.get("ELEVENLAB_API_KEY", "")
MODELE = "eleven_v3"
REGLAGES = {"stability": 0.0, "similarity_boost": 0.8, "style": 0.9, "use_speaker_boost": True}

# Distribution validée le 29/11/2026 (voir /mnt/project-files/voix-essais/distribution_voix.json).
VOIX = {
    "Paulo": "mhMNR2LzRYOMSrEOkk2Z",
    "Gégé": "q3K2iA3jWLcXe5EmgrZ8", "Tonton Gégé": "q3K2iA3jWLcXe5EmgrZ8",
    "Mémé Odette": "hyY6EVYWbO2g2oQ6lAP1",
    "Gendarme": "7paflozzjSCHjwWkBzH5", "Le gendarme": "7paflozzjSCHjwWkBzH5",
    "Ginette": "1T2MOlQA0Xp3hNv1dBxp",
    "Kévin": "Pu9MMuPx0BqjFaVxHf8W",
    "Dylan": "Y5gRXpOutKnKQg3SmkiA",
    "Inspectrice Hautefeuille": "62qGOOI927DEYwOVyfbC",
    # Rôles secondaires : voix toutes faites d'ElevenLabs (le charabia n'a pas besoin d'accent français).
    "Père Bernard": "pqHfZKP75CvOlQylNhV4",   # Bill, vieil homme
    "L'Inspectrice": "62qGOOI927DEYwOVyfbC",
    "Josette": "pFZP5JQG7iQjIQuC4Bku", "Mémé Josette": "pFZP5JQG7iQjIQuC4Bku",   # Lily
    "La Cindy": "FGY2WhTYpPnrIDTdsKH5",           # Laura
    "Judith": "hpp4J3VqNfWAUOO0d1Us",             # Bella
    "Le maire": "JBFqnCBsd6RMkjVDRZzb",           # George
    "Le speaker du stade": "IKne3meq5aSn9XLyUdCD",  # Charlie
    "Parisien": "cjVigY5qzO86Huf0OWal", "Un Parisien": "cjVigY5qzO86Huf0OWal",     # Eric
    "Parisienne": "EXAVITQu4vr4xnSDxMaL", "Une Parisienne": "EXAVITQu4vr4xnSDxMaL",  # Sarah
    "Breton": "N2lVS1w4EtoT3dr4eOWO", "Un Breton": "N2lVS1w4EtoT3dr4eOWO",         # Callum
    "Mme Hubert": "XrExE9yKIg1WjnnlVkGX",         # Matilda
    "Client": "bIHbv24MWmeRgasZH58o",             # Will
    "Client pressé": "SOYHLrjzK2X1ezoPC6cr",      # Harry
    "Garde-barrière": "CwhRBWXzGAHq8TQ4Fs17",     # Roger
    "Lemoine": "pNInz6obpgDQGcFmaJgB",            # Adam
    "Lebrun": "nPczCjzI2devNBz1zQrb",             # Brian
    "L'arbitre": "pNInz6obpgDQGcFmaJgB",          # Adam
    "Le soigneur": "iP95p4xoKVk53GoZ742B",        # Chris
    "Joueur du Picogny": "TX3LPaxmHKxFdv7VOQHJ",  # Liam
    "Le maître-nageur": "bIHbv24MWmeRgasZH58o",   # Will
    "Un vendeur de quinoa": "SAz9YHcvj6GT2YYXdXww",  # River
    "Marguerite": "nPczCjzI2devNBz1zQrb",         # Brian (la vache)
}
# « Vous » = le joueur local : sa voix dépend de qui il joue dans la mission.
VOIX_MISSION = {"m06": {"Vous": "Xb7hH8MSUJpSbSDYk0k2"},   # Alice, une dame qui fait ses courses
                "m07": {"Vous": "iP95p4xoKVk53GoZ742B"}}   # Chris
# Ton de base de chaque personnage (balises eleven_v3, jamais lues à voix haute).
TON = {"Paulo": "[excited]", "Gendarme": "[stern]", "Le gendarme": "[stern]", "Ginette": "[sassy]", "Dylan": "[mocking]",
       "Inspectrice Hautefeuille": "[haughty]"}
RADIO = ["highpass", "90", "lowpass", "7000", "bass", "+4", "compand", "0.02,0.2", "-60,-60,-30,-15,-10,-8,0,-5", "-3",
         "reverb", "12", "norm", "-1"]
# Ce que la synthèse lit mal : on l'écrit comme ça se dit (le sous-titre, lui, ne change pas).
DIT = [(r"17 h 42", "dix-sept heures quarante-deux"), (r"98\.3", "quatre-vingt-dix-huit trois"),
       (r"«\s*|\s*»", ""), (r"\bcahots\b", "cahos"), (r"\bcahot\b", "caho"),
       (r"Tous avec moi, on y va", "Tous... avec moi ! On y va")]


def cle_cinematique(scene: str, texte: str) -> str:
    return f"{scene}_{hashlib.md5(texte.encode('utf-8')).hexdigest()[:8]}"


def repliques(mission: str) -> list:
    out = []
    for f in sorted((RACINE / "narrative/dialogues").glob(f"{mission}_*.yarn")):
        for ligne in f.read_text(encoding="utf-8").splitlines():
            m = re.match(r"^([^/\s][^:]*):\s*(.*?)\s*#line:(\S+)", ligne)
            if m:
                out.append({"cle": m.group(3), "qui": m.group(1).strip(), "texte": m.group(2).strip()})
    for f in sorted((RACINE / "narrative/cinematics").glob(f"{mission}_*.json")):
        d = json.loads(f.read_text(encoding="utf-8"))
        for s in d.get("shots", []):
            c = s.get("caption") or {}
            if c.get("text") and c.get("who") and c["who"] != "Jingle":
                out.append({"cle": cle_cinematique(d["id"], c["text"]), "qui": c["who"], "texte": c["text"]})
    return out


def jeu(mission: str) -> dict:
    """Jeu écrit réplique par réplique (narrative/voix/<mission>_jeu.json) : émotion par bout de phrase, mêmes mots que le sous-titre."""
    f = RACINE / f"narrative/voix/{mission}_jeu.json"
    return json.loads(f.read_text(encoding="utf-8")) if f.exists() else {}


def texte_dit(r: dict, joue: dict | None = None) -> str:
    joue = joue or {}
    if r["cle"] in joue:
        t = joue[r["cle"]]
    else:
        t = f'{TON.get(r["qui"], "")} {r["texte"]}'.strip()      # pas encore de jeu écrit : un ton de base par personnage
    for a, b in DIT:
        t = re.sub(a, b, t)
    return t


def tts(voix: str, texte: str, langue: str | None = "fr") -> bytes:
    """langue=None pour le charabia : sans langue imposée, la synthèse ne cherche pas à le prononcer comme du français."""
    corps = {"text": texte, "model_id": MODELE, "voice_settings": REGLAGES}
    if langue:
        corps["language_code"] = langue
    corps = json.dumps(corps).encode()
    for essai in range(5):
        req = urllib.request.Request(f"https://api.elevenlabs.io/v1/text-to-speech/{voix}?output_format=mp3_44100_128", data=corps,
                                     headers={"xi-api-key": CLE, "Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=180) as f:
                return f.read()
        except urllib.error.HTTPError as e:
            if e.code == 429 and essai < 4:
                time.sleep(3 * (essai + 1))
                continue
            raise


def en_ogg(mp3: bytes, dest: pathlib.Path, radio: bool) -> None:
    with tempfile.TemporaryDirectory() as tmp:
        src = pathlib.Path(tmp) / "a.mp3"
        src.write_bytes(mp3)
        wav = pathlib.Path(tmp) / "a.wav"
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", src, "-ac", "1", "-ar", "44100", wav], check=True)
        if radio:
            wav2 = pathlib.Path(tmp) / "b.wav"
            subprocess.run(["sox", wav, wav2, "gain", "-12", *RADIO], check=True, stderr=subprocess.DEVNULL)
            wav = wav2
        # Volume homogène entre les voix, puis Ogg Vorbis mono (format natif de Godot).
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-af", "loudnorm=I=-18:TP=-1.5", "-ar", "44100",
                        "-c:a", "libvorbis", "-q:a", "4", dest], check=True)


def main() -> None:
    mission = sys.argv[1] if len(sys.argv) > 1 else "m01"
    liste = "--liste" in sys.argv
    SORTIE.mkdir(parents=True, exist_ok=True)
    VOIX.update(VOIX_MISSION.get(mission, {}))
    todo = [r for r in repliques(mission) if not (SORTIE / f"{r['cle']}.ogg").exists()]
    sans_voix = sorted({r["qui"] for r in todo if r["qui"] not in VOIX})
    todo = [r for r in todo if r["qui"] in VOIX]
    joue = jeu(mission)
    print(f"{len(todo)} répliques à générer, {sum(len(texte_dit(r, joue)) for r in todo)} caractères"
          + (f" ; sans voix attribuée : {', '.join(sans_voix)}" if sans_voix else ""))
    for r in todo:
        if liste:
            print(f"  {r['cle']:32} {r['qui']:24} {texte_dit(r, joue)}")
            continue
        # Même texte de cinématique déjà doublé ailleurs (même empreinte, même voix) : on recopie au lieu de payer.
        suffixe = re.search(r"_([0-9a-f]{8})$", r["cle"])
        if suffixe and r["cle"] in joue:
            pareil = [f for f in SORTIE.glob(f"*_{suffixe.group(1)}.ogg") if (RACINE / "narrative/voix" / f"{f.name[:3]}_jeu.json").exists()
                      and jeu(f.name[:3]).get(f.stem) == joue[r["cle"]]]
            if pareil:
                shutil.copyfile(pareil[0], SORTIE / f"{r['cle']}.ogg")
                print("copie", r["cle"], "<-", pareil[0].stem)
                continue
        en_ogg(tts(VOIX[r["qui"]], texte_dit(r, joue), None if r["cle"] in joue else "fr"), SORTIE / f"{r['cle']}.ogg", radio=r["qui"] == "Paulo")
        print("ok", r["cle"])


if __name__ == "__main__":
    main()
