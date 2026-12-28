# Audit du jeu et refonte

Point de départ : le premier essai (`spike/`). Résultat : `jeu/`.

| Sujet | Ce qui n'allait pas | Ce qui est fait |
|---|---|---|
| Déplacements | Vitesse qui change d'un coup, pieds qui glissent, aucun poids | Accélération et freinage progressifs, marche 2 m/s, course 5 m/s, arrêt en 0,4 s environ, pieds posés au sol, corps qui penche, saut, chute, nage |
| Physique | Presque rien ne réagissait | Bousculade avec corps mou puis relevé, ballons, billard complet, sortie de piscine |
| Sièges | En se levant du bar, on restait coincé entre le tabouret et le comptoir | On se relève du côté libre, avec E ou en avançant |
| Menus | Panneaux plats et police passe-partout | Le menu est la façade de la villa : plaque émaillée, interphone en laiton, étiquettes écrites à la main |
| Chargement | Dessins vectoriels | Cinq scènes calculées en lancer de rayons avec les vrais personnages du jeu ; une guirlande s'allume avec la progression |
| Lumière | Plate, ombres pauvres | Lumière rebondissante précalculée, ombres des personnages, reflets par pièce |
| Eau | Surface opaque avec un filet blanc | Fond visible, réfraction, caustiques, vagues et éclaboussures |
| Objets | Boîtes | Meubles modélisés, matières photographiées, bar, billard, table de poker et jukebox |
| Personnages | Anguleux | Courbes, fourrure, vêtements en tissu, une carrure par animal |
| Son | Rien | 36 sons et une musique, placés dans l'espace, écho à l'intérieur |
| Ciel | Couture verticale dans les nuages, trou blanc sous la rambarde | Corrigés |

## Vérifié ici

- Une partie complète jouée par des touches simulées : `outils/partie.tscn`.
- Les données du paquet Windows, lancées hors du projet avec le Godot de Linux, vont jusqu’en pleine partie.

## Pas encore vérifié

- **La fluidité sur une vraie carte graphique.** Aucune n'est disponible sur la machine de fabrication. Le jeu a quatre niveaux de qualité et baisse seul la définition sous 54 images par seconde, mais les réglages restent à confirmer sur le portable.
- **Le programme Windows sur un vrai Windows.**
- **Les sons à l'oreille.** Seuls les niveaux ont été contrôlés.

## Pas encore là

- Le jeu en ligne et la voix de proximité. Les amis présents sont joués par l'ordinateur.
- Le poker et le blackjack : la table est là, pas la partie.
- Meubler son logement, les véhicules, la station-service et le night shop.
