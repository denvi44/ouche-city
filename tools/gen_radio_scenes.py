#!/usr/bin/env python3
"""Flashs de Radio Pommiers : une scène « radio » par mission (narrative/cinematics/mNN_radio.json), jouée après la réussite.
Paulo, l'animateur, raconte depuis son studio ce qui vient de se passer, l'indicatif passe, il annonce la suite, puis rend l'antenne.
Les plans tournent entre quelques cadrages pour varier d'une mission à l'autre. Usage : python3 tools/gen_radio_scenes.py, puis make city."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "narrative/cinematics"

# (récit de la mission, annonce de la suivante) : textes de Paulo, 170 caractères au plus.
TEXTES = {
    "m01": ("Radio Pommiers, 98.3, c'est Paulo aux platines ! Le calva de Tonton Gégé est arrivé entier à la foire. Pas une goutte de perdue.",
            "Samedi soir, tuning sur la place ! La Fusée de Kévin est en pièces et Dylan rigole déjà. Faut pas vendre la jante avant de l'avoir montée."),
    "m02": ("Résultat du tuning : la Fusée de Kévin est officiellement la voiture la plus bruyante du canton. Les vitraux de l'église confirment.",
            "Prochain rendez-vous : battle de sono contre le Clos Fleuri. Et là, mes amis, c'est votre serviteur qui pousse les potards."),
    "m03": ("Battle de sono gagnée ! Les poules du Clos Fleuri ont applaudi. Bon, elles applaudissent tout, mais ça compte.",
            "Ce soir, c'est la Saint-Jean : méchoui pour huit, grand feu, et les chiens du quartier ont déjà réservé leur place."),
    "m04": ("Méchoui servi, feu allumé, pas un gigot volé. Les chiens du quartier dorment, le ventre plein de déception.",
            "Demain à l'aube, alerte : la barrière de Mémé Odette est restée ouverte. Huit vaches normandes visitent le village."),
    "m05": ("Les huit vaches sont rentrées avant le laitier. Mémé Odette distribue du fromage. Il sent fort, mais il est bon.",
            "Demain, huit heures, ouverture du Panier de Frouch. Six articles, un cabas à roulettes et des clients pressés. Courage."),
    "m06": ("Courses faites, cabas plein, il est presque midi. Au Panier de Frouch, on parle déjà d'une plaque commémorative.",
            "Mercredi, fête de la pomme, et le jus maison de Tonton Gégé est… vif. Je n'en dis pas plus. Les toilettes non plus."),
    "m07": ("Tonton Gégé a atteint les toilettes à temps. La dignité du village est sauve. Le jus de pomme, lui, reste en observation.",
            "Vendredi, le Train des Vacances ramène les Parisiens. Et les oies de Mémé Odette ont préparé un comité d'accueil."),
    "m08": ("Les oies ont tenu la gare ! Les Parisiens ont trouvé ça élégant, ils restent. On ne sait pas encore si c'est une bonne nouvelle.",
            "Avis de tempête : des Bretons en ciré jaune approchent, armés de beurre salé. Sortez les camemberts."),
    "m09": ("Le village a tenu le siège ! Ça sent le camembert jusqu'à la mer, mais Frouch est libre. Kenavo, les amis !",
            "Prochain rendez-vous : la foire aux fromages. La fromagerie est en panne de froid et un espion breton rôde. Ça va couler."),
    "m10": ("Premier prix pour le camembert de Gégé ! Cœur coulant, croûte fleurie. L'espion breton repart avec la recette… de la tartine.",
            "Ensuite, course de tracteurs : on gagne à la précision, pas à la vitesse. Dylan, lui, a monté un turbo à purin."),
    "m11": ("Sans-faute au concours de tracteurs ! Le turbo à purin de Dylan avait un défaut : il sentait trop fort pour gagner.",
            "Attention, l'Inspectrice Hautefeuille visite Frouch. L'alambic de Gégé et les oies du café doivent devenir invisibles."),
    "m12": ("Visite terminée : l'Inspectrice trouve tout en ordre. Elle trouve ça suspect, mais en ordre. On prend.",
            "Bientôt, la nuit des lanternes : six lanternes à allumer, une colline à grimper et un feu d'artifice en musique."),
    "m13": ("Les lanternes ont brillé sur les champs. Mémé Odette en a allumé une en avance. Une seule : c'est un record de patience.",
            "Kermesse ! Kévin a parié qu'il remonterait le slip de cinq personnes sans se faire voir. Je décline toute responsabilité."),
    "m14": ("Cinq slips sur cinq : Kévin gagne son pari. Dylan est impressionné, mais il ne l'avouera jamais à l'antenne.",
            "La Cindy sortira avec celui qui a la plus belle voiture. Dylan a un kit complet… pour l'instant. Opération de nuit en vue."),
    "m15": ("Les pièces de Dylan ont changé de garage cette nuit. La Fusée brille. Dylan, lui, cherche qui a bien pu s'en servir.",
            "Dylan a compris. Il revient de nuit avec deux copains. Kévin compte sur Marguerite, la vache. Et sur sa remorque."),
    "m16": ("Dylan abandonne : ça sentait trop fort pour continuer. Marguerite est élue meilleure artificière du canton.",
            "Au stade, l'AS Frouch est menée deux à zéro par le Picogny FC. Tonton Gégé a une idée. Et un fût."),
    "m17": ("L'AS Frouch renverse le Picogny FC ! Personne ne sait pourquoi. Le fût de la buvette est vide. Pure coïncidence.",
            "Le comité des fêtes sort son calendrier de charité pour le toit de l'église. Douze dames, douze poses, un photographe."),
    "m18": ("Le calendrier Miss Patelin est prêt, le toit de l'église est sauvé. Mémé Odette fait la couverture. Et la timide.",
            "Orage sur Frouch : Titine la vache traverse le village en démolissant tout. Il faut ressortir le drapeau rouge."),
    "m19": ("Titine est rentrée au pré. Elle a mangé le drapeau. Gégé n'a jamais couru aussi vite. Ni aussi mal.",
            "Mystère au lavoir : un soutien-gorge rose sur le fil, et personne pour le réclamer. La Cindy ouvre l'enquête."),
    "m20": ("Affaire du soutif classée. Le propriétaire restera secret. Je peux juste vous dire qu'il a beaucoup voyagé.",
            "Les Bretons reviennent pour la Coupe des régions, avec un Mont-Saint-Michel gonflable et du chouchen plein la soute."),
    "m21": ("Le calva reste la boisson officielle de la saison ! Les Bretons repartent en promettant de revenir. Avec des crêpes.",
            "La Cindy a transformé le soutif de l'enquête en fronde géante. Munitions : des pastèques. Cible : devinez qui."),
    "m22": ("Pare-brise de Dylan : rose pastèque. La Cindy appelle ça de la balistique de précision. Nous, on appelle ça du sport.",
            "Des cars de touristes envahissent l'aire de repos, et la harde de sangliers a décidé de défendre son territoire."),
    "m23": ("L'aire de repos est libérée. Les sangliers ont gardé le pique-nique. Les cars sont repartis plus vite qu'ils sont venus.",
            "Samedi de rush au supermarché : Judith tient la caisse et la sécurité. Deux casquettes, un seul gilet."),
    "m24": ("Caisse 3 fermée, rien volé, tout le monde a ri. Les gendarmes veulent décorer Judith. Elle préfère une prime.",
            "Descente de caisses à savon : la rampe du comité, la rue des Fontaines… et l'arrivée dans l'étang. Prévoyez une serviette."),
    "m25": ("Savonnette les Bains : dix sur dix pour l'éclaboussure ! Kévin n'a jamais été aussi propre.",
            "L'été arrive, et les Parisiens envahissent la plage du lac. Tonton Gégé a son avis sur la question. Et sur leurs serviettes."),
    "m26": ("La plage du lac est redevenue calme. Les serviettes ont toutes disparu. Personne ne sait où, et Gégé sifflote.",
            "Fête régionale ! Trois cents personnes sur la place, et le DJ officiel, c'est… moi. Les mamies ont déjà des demandes."),
    "m27": ("Quelle soirée ! Feu d'artifice parfait, les mamies ont dansé, et Mémé Odette trouve que c'était un peu fort. Donc parfait.",
            "Alerte quinoa ! Des food-trucks parisiens débarquent place du marché. Et les Bretons viennent nous prêter main-forte."),
    "m28": ("Le quinoa a battu en retraite. Un vendeur a goûté la galette et change de métier. Merci les Bretons, kenavo !",
            "L'Inspectrice contrôle la distillerie à l'aube. Le vieux fût de 1987 de Gégé doit déménager. Discrètement."),
    "m29": ("Rien dans la distillerie, rien dans la carrière. Le fût de 1987 vieillit tranquille. Trente-sept ans de patience.",
            "Dernière nouvelle : le maire veut bâtir une usine de fringues sur le pré de Mémé Odette. Les oies ont un plan."),
    "m30": ("Le pré de Mémé Odette est sauvé ! L'usine a fondu sous les fientes. Le maire hésite entre démissionner et goûter.",
            "Voilà, Frouch, c'était la dernière de la saison. Merci d'avoir écouté Radio Pommiers. Gardez le calva au frais."),
}

INDICATIFS = [
    "♪ « Radio Pommiers… la radio qui a du jus ! »",
    "♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »",
    "♪ « Radio Pommiers… même les vaches nous écoutent ! »",
]
FINS = [
    "Restez sur la fréquence qui sent la pomme. On se retrouve après le disque !",
    "Radio Pommiers, 98.3 : la seule radio qu'on capte derrière la grange. À tout de suite !",
    "Vous êtes sur Radio Pommiers. Si vous entendez des vaches, c'est normal. Musique !",
    "Petit message pour Mémé Odette : votre tarte est prête. Et pour les autres : la musique !",
    "La météo : il pleut. Ou il va pleuvoir. Ou il a plu. On est en Normandie. Allez, un disque !",
    "C'était Paulo, sur Radio Pommiers. Ne touchez pas au bouton, il est collé de toute façon !",
]
FIN_SAISON = "Bonne nuit, Frouch. Ici Paulo, je rends l'antenne. Et je garde les disques."


def ref(at, off):
    return {"at": at, "off": off}


def paulo(side, dur, text):
    """Paulo de trois quarts, côté droit (1) ou gauche (-1) : le lecteur resserre en gros plan."""
    return {"dur": dur, "cam": ref("studio_paulo", [1.6 * side, 1.7, 3.6]), "cam_to": ref("studio_paulo", [0.9 * side, 1.6, 2.8]),
            "look": ref("studio_paulo", [0, 1.4, 0]), "fov": 50, "caption": {"who": "Paulo", "text": text}}


def insert(i, text):
    """Plan de coupe sur le matériel pendant l'indicatif : platine gauche, table de mixage, platine droite."""
    if i % 3 == 0:
        s = {"cam": ref("studio_platine", [0.3, 1.12, 0.42]), "cam_to": ref("studio_platine", [0.45, 1.0, 0.3]),
             "look": ref("studio_platine", [-0.05, 0.7, 0]), "look_to": ref("studio_platine", [0.35, 0.7, 0])}
    elif i % 3 == 1:
        s = {"cam": ref("studio_table", [0.0, 1.1, 0.55]), "cam_to": ref("studio_table", [0.0, 1.0, 0.4]),
             "look": ref("studio_table", [0, 0.68, 0]), "look_to": ref("studio_table", [0, 0.7, -0.05])}
    else:
        s = {"cam": ref("studio_platine_d", [-0.3, 1.12, 0.42]), "cam_to": ref("studio_platine_d", [-0.45, 1.0, 0.3]),
             "look": ref("studio_platine_d", [0.05, 0.7, 0]), "look_to": ref("studio_platine_d", [-0.35, 0.7, 0])}
    return {"dur": 3.0, **s, "fov": 50, "caption": {"who": "Jingle", "text": text}}


def wide(i, text):
    """Plan d'ensemble du studio pour rendre l'antenne (pas de gros plan) : de face ou depuis un coin."""
    x = [0.5, -1.4, 1.4][i % 3]
    return {"dur": 4.0, "wide": True, "cam": ref("studio_paulo", [x, 1.9, 4.6]), "cam_to": ref("studio_paulo", [x * 0.6, 1.8, 3.9]),
            "look": ref("studio_paulo", [0, 1.4, 0]), "look_to": ref("studio_paulo", [0, 1.6, 0]), "fov": 55,
            "caption": {"who": "Paulo", "text": text}}


def scene(n):
    key = "m%02d" % n
    recit, suite = TEXTES[key]
    side = 1 if n % 2 else -1
    fin = FIN_SAISON if n == 30 else FINS[(n - 1) % len(FINS)]
    return {"schemaVersion": 1, "id": f"{key}_radio", "mission": key, "when": "radio", "studio": True,
            "shots": [paulo(side, 5.0, recit), insert(n - 1, INDICATIFS[(n - 1) % len(INDICATIFS)]),
                      paulo(-side, 5.0, suite), wide(n - 1, fin)]}


def main():
    for n in range(1, 31):
        d = scene(n)
        for s in d["shots"]:
            assert len(s["caption"]["text"]) <= 170, (d["id"], s["caption"]["text"])
        (OUT / f"{d['id']}.json").write_text(json.dumps(d, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("30 scènes radio écrites dans narrative/cinematics/")


if __name__ == "__main__":
    main()
