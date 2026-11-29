# 0025 — Jeu en ligne masqué pour le moment

Date : 29/11/2026 · Demandé par le propriétaire.

Le jeu sort en solo uniquement pour l'instant. `NetworkManager.ONLINE_ENABLED = false` masque « Héberger une partie », l'adresse et
« Rejoindre » à l'écran titre, et « Ouvrir la partie aux amis » dans le menu pause.

Le code réseau n'est pas supprimé : le solo lance toujours son serveur local (règle « solo = même code »), et les options de ligne de
commande `--host`, `--join=IP` et `--server` restent disponibles pour les tests. Pour rouvrir le jeu en ligne : repasser la constante à `true`.
