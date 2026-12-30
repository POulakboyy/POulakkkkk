# Essai : personnages arrondis, nouvelle eau, fumer (jetable)

Réponse aux retours sur la scène test : personnages trop carrés, ours pas assez massif, eau moche, pas de quoi fumer. Les images montrent le résultat visé, dans le décor de la villa.

- `persos_ronds.py` : corps, vêtements et chaussures en volumes fondus, avec une carrure par espèce (`MORPHO`). S'utilise comme `../blender/persos.py`, une fois par espèce : `M=ours OUT=dossier python persos_ronds.py` (`bpy`, `scikit-image`).
- `perso.gd.diff` : ce qui change dans `../game/perso.gd` (un fichier de personnage par espèce, hauteur des hanches lue dans le squelette).
- `vagues.py`, `eau.gdshader` : le fond de la piscine est calculé dans le shader, avec réfraction, absorption et lampes sous l'eau.
- `fumee.gdshader` : fumée du cigare et de la cigarette.

Connu et pas réglé : l'aisselle s'étire quand un bras se lève, environ 21 000 triangles par personnage habillé, coût de l'eau non mesuré sur une vraie carte graphique.
