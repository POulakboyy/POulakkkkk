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
| Son | Rien | 266 enregistrements CC0, placés dans l'espace, écho à l'intérieur |
| Ciel | Couture verticale dans les nuages, trou blanc sous la rambarde | Corrigés |

## Deuxième passe : jouer à plusieurs

| Sujet | Ce qui est fait |
|---|---|
| Démarche et contacts | Démarche refaite, corps qui se touchent sans se traverser, vêtements sans angles |
| Eau | Vagues à pas fixe, sillage, gerbe et jet central ; la vague reste sous la margelle et la caméra reste au sec |
| En ligne | Jusqu'à 8, sur le PC de celui qui invite, code de 8 lettres, recherche sur le réseau local, ouverture de la box par UPnP |
| Voix | Pleine jusqu'à 2 m, baisse ensuite, silence à 15 m |
| Jeux | Le Seau, dés menteurs, poker, blackjack, billard à deux, fléchettes, gobelets, pétard |
| Musique | Jukebox et enceinte à emporter, deux stations, huit morceaux, musique envoyée depuis un téléphone |
| Récompenses | Gains animés, sept chapeaux à débloquer en jouant, trois danses. Rien ne s'achète, rien n'expire |
| Réglages | Image, sons, commandes, touches et confort, propres à chaque joueur |

## Vérifié ici

- Une partie complète jouée par des touches simulées : `outils/partie.tscn`, 21 contrôles.
- Les règles des jeux de table, sur des milliers de parties : `outils/essai_jeux.gd`. Aucun blocage, aucun jeton perdu, aucune carte révélée aux autres.
- Deux jeux reliés sur la même machine : `outils/soiree.tscn`, 103 contrôles.
- Chaque jeu et chaque page de menu photographiés : `outils/album.tscn`.
- Le paquet Windows, lu par le Godot de Linux, ouvre une soirée.

## Pas encore vérifié

- **La fluidité sur une vraie carte graphique.** Aucune n'est disponible sur la machine de fabrication. Le jeu a quatre niveaux de qualité et baisse seul la définition sous 54 images par seconde.
- **Le programme Windows sur un vrai Windows.**
- **Une soirée à travers Internet**, entre deux box différentes, et avec plus de deux joueurs.
- **Un vrai micro et un vrai téléphone.**
- **Les sons et la musique à l'oreille.** Seuls les niveaux ont été contrôlés.

## Pas encore là

- Meubler son logement, les véhicules, la station-service et le night shop.
- Les invitations Steam, qui régleraient aussi les box récalcitrantes.
