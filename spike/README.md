# Villa : scène test (jetable)

But : mesurer sur un petit PC portable ce que donne une villa éclairée à l'avance, avec 8 personnages habillés. Ce n'est pas le jeu, il n'y a ni réseau ni mini-jeux.

- `game/` : projet Godot 4.7 (rendu Compatibility). Ouvrir le dossier dans Godot, ou exporter avec le modèle « Windows ». Touche B : test de performance.
- `blender/` : génération du décor, de la lumière et des personnages (module Python `bpy` 5.3, `oidn`). Tous les scripts lisent et écrivent dans le dossier de la variable `OUT`.
  1. `villa.py preview a b c d` : aperçus
  2. `bake_prep.py`, puis `bake.py color|emit|grid|cube` et `bake.py light 40` (environ 10 min sur 4 cœurs)
  3. `export_villa.py`, `sky.py`, `persos.py`, `compose.py`, puis copier les fichiers produits dans `game/data/` (l'atlas y est converti en `atlas.webp`)

Vérifications automatiques, après `--` en ligne de commande : `--play` (session jouée, avec `--fixed-fps 60`), `--shots` (captures), `--bench` (test de performance).
