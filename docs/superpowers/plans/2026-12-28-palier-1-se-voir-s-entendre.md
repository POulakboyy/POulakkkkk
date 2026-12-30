# Palier 1 : se voir et s'entendre — plan de réalisation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Deux amis ou plus, chacun sur son PC, se retrouvent dans la villa avec les nouveaux personnages et se parlent avec une voix qui baisse avec la distance.

**Architecture:** Un projet Godot neuf dans `jeu/`. Le réseau passe par une interface `Liaison` à deux versions, ENet pour développer et Steam pour jouer ; le reste du jeu ne sait pas laquelle tourne. L'hôte fait autorité et relaie tout. Un module Rust, `cuiseur`, calcule la lumière, et il est jugé ici sur la villa, dont on a déjà la version de référence.

**Tech Stack:** Godot 4.7.2 (GDScript, rendu Compatibility), GodotSteam GDExtension 4.24 (étiquette `v4.24-gde`), Rust 2024 avec `godot` 0.5.6 (`api-4-7`) et `rayon`, Python avec `bpy`, `scikit-image` et `numpy` pour fabriquer les modèles.

**Spec:** `docs/superpowers/specs/2026-12-28-premiere-soiree-design.md`

## Global Constraints

- Windows 10 ou 11, 64 bits. Le développement et les tests automatiques tournent aussi sous Linux.
- 8 joueurs maximum, hôte compris.
- La qualité graphique d'abord, et un jeu fluide même sur une très petite configuration : 60 images par seconde visées en « Équilibrée », même en hébergeant 8 joueurs. L'ancien objectif de 250 est abandonné.
- Le code de départ est `jeu/`, qui remplace la scène test.
- Lumière calculée à l'avance, un seul maillage et un seul matériau par personnage, aucun effet plein écran.
- Personnage habillé : 12 000 triangles au plus de près, 3 000 au plus à partir de 8 m.
- La partie hôte doit pouvoir tourner sans affichage (`--headless`).
- Textes affichés dans `jeu/commun/textes.csv`, jamais dans le code. Seul le français est livré.
- Aucune marque ni ressource sans droits. Chaque élément extérieur est inscrit dans `jeu/CREDITS.md` avec sa licence.
- `spike/` sert de référence visuelle. On en reprend les données et les idées, pas les fichiers tels quels.
- Aucune dépense sans l'accord du porteur du projet.

## Review Focus

1. **Steam n'est pas lancé** : le jeu s'ouvre quand même, on se promène seul, et « Inviter » explique quoi faire (tâche 8).
2. **Pas de micro, ou accès refusé par Windows** : on entre et on entend les autres normalement ; un pictogramme indique « sans micro » (tâche 7).
3. **Les deux amis n'ont pas la même version** : refus propre avec les deux numéros affichés, pas de plantage (tâche 5).
4. **L'hôte ferme le jeu ou perd Internet** : les invités reviennent chez eux avec un message en moins de 10 secondes (tâche 5).
5. **Coupure d'une seconde en pleine phrase** : la voix reprend en direct, sans rejouer le retard ni accumuler de décalage (tâche 7).

## Structure des fichiers

```
jeu/
  project.godot, export_presets.cfg, CREDITS.md
  principal.gd, principal.tscn     écran d'arrivée, menu Inviter/Rejoindre, assemblage
  commun/     version.gd, textes.csv
  decor/      decor.gd (charge la villa), eau.gdshader, data/
  perso/      perso.gd (corps, tenue, animation), perso.gdshader, data/<espece>.bin
  joueur/     joueur.gd (déplacement), camera.gd (épaule et première personne)
  reseau/     liaison.gd, liaison_enet.gd, liaison_steam.gd, soiree.gd, presences.gd, tampon.gd
  voix/       portee.gd (calcul pur), source_voix.gd, source_test.gd, source_steam.gd, voix.gd
  cuisson/    cuiseur.gdextension, rust/ (caisse Cargo), banc_cuisson.gd
  banc/       banc.gd (test de performance)
  fabrique/   persos.py, vagues.py, villa_lampes.py, comparer.py
  outils/     tester.sh, exporter.sh, mauvais_reseau.py
  tests/      lancer.gd, essai.gd, test_*.gd
.github/workflows/jeu.yml
```

---

### Task 1: Le projet, les tests et la version Windows

**Files:**
- Create: `jeu/project.godot`, `jeu/export_presets.cfg`, `jeu/principal.gd`, `jeu/principal.tscn`, `jeu/commun/version.gd`, `jeu/commun/textes.csv`, `jeu/CREDITS.md`, `jeu/tests/lancer.gd`, `jeu/tests/essai.gd`, `jeu/outils/tester.sh`, `jeu/outils/exporter.sh`, `.github/workflows/jeu.yml`
- Test: `jeu/tests/test_projet.gd`

**Interfaces:**
- Produces: `Version.PROTOCOLE: int`, `Version.NOM: String` ; classe `Essai extends Node` avec `egal(obtenu, attendu)`, `proche(obtenu: float, attendu: float, marge: float)`, `vrai(condition: bool, message: String)` ; `outils/tester.sh [filtre]`, code de sortie 0 si tout passe ; `outils/exporter.sh`, qui produit `sortie/PremiereSoiree-<NOM>.zip`.

- [ ] **Step 1: Écrire le test**

```gdscript
func test_textes_complets():        # chaque tr("CLE") du code existe dans textes.csv
	egal(cles_du_code().filter(func(c): return c not in cles_du_csv()), [])
func test_reglages_moteur():
	egal(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "gl_compatibility")
	egal(ProjectSettings.get_setting("display/window/vsync/vsync_mode"), DisplayServer.VSYNC_DISABLED)
```

- [ ] **Step 2: Le lancer.** `GODOT=<chemin> jeu/outils/tester.sh projet`. Attendu : échec, `textes.csv` absent.
- [ ] **Step 3: Écrire le lanceur.** `lancer.gd extends SceneTree` charge `tests/test_*.gd`, exécute chaque méthode `test_*` (avec `await`), affiche une ligne par test, sort en erreur au premier fichier illisible ou sans aucun test. Limite de 60 s par test.
- [ ] **Step 4: Écrire le reste du projet** jusqu'à ce que `tester.sh` affiche `0 échec`.
- [ ] **Step 5: Vérifier sous un vrai Windows.** `jeu.yml` se déclenche sur les changements de `jeu/**` : tests sous Linux, export, puis sur `windows-latest` lancement de l'exécutable exporté avec `--headless -- --verifie`, qui charge tout, écrit `pret` et quitte avec le code 0. Attendu : les deux tâches vertes. C'est la première fois qu'un exécutable du projet tourne sous Windows.
- [ ] **Step 6: Commit** `jeu : projet, tests et export Windows`

---

### Task 2: La villa, la nouvelle eau et le test de performance

**Files:**
- Create: `jeu/decor/decor.gd`, `jeu/decor/eau.gdshader`, `jeu/decor/data/*`, `jeu/fabrique/vagues.py`, `jeu/banc/banc.gd`
- Test: `jeu/tests/test_decor.gd`

**Interfaces:**
- Produces: `Decor.charger(nom: StringName) -> Decor` (`&"villa"`) ; `decor.arrivees: Array[Transform3D]` (8 places) ; `decor.lumiere_en(position: Vector3) -> Array[Color]` (haut, bas) ; couche de collision 1 = murs et sols ; `Banc.lancer(decor, persos) -> Dictionary` avec `{vue: {moyenne, bas_1pct, sans_eau}}`.

- [ ] **Step 1: Écrire les tests**

```gdscript
func test_huit_arrivees_libres():   # une capsule de 0,45 m x 2,1 m tient à chaque place sans toucher le décor
func test_on_ne_sort_pas():         # 200 marches au hasard de 20 s : jamais sous y = -2 ni hors de l'enceinte
func test_eau_un_seul_objet():      egal(decor.surfaces_eau(), 1)
```

- [ ] **Step 2: Les lancer.** Attendu : échec, `Decor` inconnu.
- [ ] **Step 3: Reprendre la villa** depuis `spike/game/data` et l'eau depuis `spike/essai-rond/eau.gdshader`. Les six lampes sous l'eau sont fixes : les calculer une fois dans une petite texture au lieu de la boucle du shader.
- [ ] **Step 4: Écrire le banc.** Trois vues fixes de 10 s avec 8 personnages : salon, groupe de près, piscine. Chaque vue est aussi mesurée sans l'eau. Résultat à l'écran et dans `user://banc.txt`, avec carte graphique et définition.
- [ ] **Step 5: Comparer l'image** à `spike/essai-rond/3-piscine.jpg` : même teinte, carrelage visible, aucun filet blanc. Tests verts.
- [ ] **Step 6: Commit** `jeu : villa, eau et test de performance`

---

### Task 3: Des personnages ronds, avec une carrure par animal

**Files:**
- Create: `jeu/fabrique/persos.py`, `jeu/perso/perso.gd`, `jeu/perso/perso.gdshader`, `jeu/perso/data/{humain,canard,chat,ours,lapin,cochon}.bin`
- Test: `jeu/fabrique/test_persos.py`, `jeu/tests/test_perso.gd`

**Interfaces:**
- Consumes: `decor.lumiere_en(position)`
- Produces: `class_name Perso extends Node3D` ; `Perso.new(tenue: Dictionary)` ; `habiller(tenue)` ; `static valider(tenue: Variant) -> Dictionary` (toujours une tenue utilisable) ; `static au_hasard(graine: int) -> Dictionary` ; `etat: StringName` (`&"debout"`, `&"marche"`, `&"saut"`, `&"coucou"`) ; `vitesse: float` ; `regard: Vector2` ; `bouche: float` (0 à 1) ; `animer(delta)` ; `tete() -> Vector3` ; `mesures() -> Dictionary` (`hauteur`, `epaules`, `point_bas`, `triangles`, `triangles_loin`).

- [ ] **Step 1: Écrire les tests**

```python
def test_volumes_fermes():      # corps, hauts, bas : aucune arête de bord après soudure des sommets, pour les 6 espèces
def test_bras_leve():           # bras à 150° : 99,5 % des arêtes s'étirent de moins de 2,5 fois
```
```gdscript
func test_pieds_au_sol():       # 6 espèces x 6 gabarits : proche(p.mesures().point_bas, 0.0, 0.01)
func test_ours_massif():
	vrai(ours.hauteur >= humain.hauteur * 1.15, "hauteur"); vrai(ours.epaules >= humain.epaules * 1.8, "épaules")
func test_budget():             # 100 tenues au hasard : triangles <= 12000, triangles_loin <= 3000
func test_tenue_abimee():       # null, 42, {}, {"chapeau": 9999}, {"tete": "x"} : valider() rend une tenue qui s'affiche
```

- [ ] **Step 2: Les lancer.** `python -m pytest jeu/fabrique/test_persos.py` et `tester.sh perso`. Attendu : échec.
- [ ] **Step 3: Écrire la fabrique** d'après `spike/essai-rond/persos_ronds.py`. À corriger par rapport à l'essai : l'aisselle qui s'étire bras levé (poids de peau mieux répartis entre torse et bras), 21 000 triangles à ramener à 12 000, version lointaine à ajouter, oreilles de l'ours cachées par le chapeau, taille de tête de l'ours un peu faible.
- [ ] **Step 4: Écrire `Perso`.** Marche avec transfert de poids, plus lourde et plus lente pour l'ours, dandinée pour le canard. Clignement toutes les 2 à 6 s. La bouche suit `bouche`.
- [ ] **Step 5: Regarder.** Planche des 6 espèces de face, de profil, de dos et bras levé, plus une vue proche de l'ours et du canard. Aucun trou, aucun vêtement déchiré, aucune épaule carrée. **Envoyer la planche au porteur du projet et attendre son avis avant de continuer.**
- [ ] **Step 6: Commit** `jeu : personnages arrondis et carrures par animal`

---

### Task 4: Se promener

**Files:**
- Create: `jeu/joueur/joueur.gd`, `jeu/joueur/camera.gd`
- Modify: `jeu/principal.gd`
- Test: `jeu/tests/test_joueur.gd`

**Interfaces:**
- Consumes: `Decor`, `Perso`
- Produces: `class_name Joueur extends CharacterBody3D` avec `perso: Perso`, `commande: Vector2`, `sprint: bool`, `sauter()`, `ecoute: AudioListener3D` ; `CameraJoueur` avec `premiere_personne: bool`.

- [ ] **Step 1: Écrire les tests**

```gdscript
func test_vitesses():                    # marche 1,9 m/s, course 4,2 m/s, à 5 % près
func test_ours_passe_les_portes():       # chaque espèce, gabarit le plus large, traverse les ouvertures de la villa
func test_ecoute_sur_la_tete():          # joueur immobile, caméra tournée et reculée : l'écoute reste à moins de 0,2 m de perso.tete()
func test_camera_ne_traverse_pas():      # dos au mur, la caméra se rapproche et reste dans la pièce
```

- [ ] **Step 2: Les lancer.** Attendu : échec.
- [ ] **Step 3: Écrire.** ZQSD et WASD selon la disposition du clavier, souris, molette pour passer en première personne, espace, majuscule. L'écoute est à la tête du personnage, orientée comme la caméra : c'est ce qui rend la distance de la voix juste. En première personne, le corps du joueur reste visible, sa tête non.
- [ ] **Step 4: Tests verts, puis commit** `jeu : déplacements et caméra`

---

### Task 5: Ouvrir une soirée et y entrer

**Files:**
- Create: `jeu/reseau/liaison.gd`, `jeu/reseau/liaison_enet.gd`, `jeu/reseau/soiree.gd`, `jeu/outils/mauvais_reseau.py`
- Modify: `jeu/principal.gd`, `jeu/commun/textes.csv`
- Test: `jeu/tests/test_soiree.gd`

**Interfaces:**
- Consumes: `Version.PROTOCOLE`, `Version.NOM`, `Perso.valider`
- Produces:

```gdscript
class_name Liaison extends RefCounted
signal prete(code: String)            # l'hôte est joignable
signal echec(raison: StringName)
signal rejoindre_demande(code: String)  # invitation acceptée hors du jeu
func disponible() -> bool
func heberger() -> void
func rejoindre(code: String) -> void
func quitter() -> void
func pair() -> MultiplayerPeer
func nom_local() -> String
# LiaisonEnet : code = "adresse:port", port 27015 par défaut
```
`Soiree` (autoload) : `heberger(l: Liaison)`, `rejoindre(l: Liaison, code: String)`, `quitter()`, `invites: Dictionary[int, Dictionary]` (`nom`, `tenue`), signaux `entre(id: int)`, `sorti(id: int)`, `terminee(raison: StringName, detail: String)`. Raisons : `&"version"`, `&"complet"`, `&"hote_parti"`, `&"introuvable"`, `&"steam_absent"`, `&"volontaire"`.

- [ ] **Step 1: Écrire les tests.** Ils lancent plusieurs copies `--headless` du jeu sur la même machine.

```gdscript
func test_huit_entrent_le_neuvieme_non():   # 9e : terminee(&"complet"), les 8 autres ne bougent pas
func test_version_differente():             # terminee(&"version", "0.1.0 / 0.2.0"), l'hôte continue
func test_hote_tue():                       # processus hôte tué net : terminee(&"hote_parti") en moins de 10 s
func test_code_faux():                      # terminee(&"introuvable") en moins de 10 s
func test_bonjour_abime():                  # octets au hasard, tenue invalide, nom de 5000 caractères : l'hôte tient, nom coupé à 32
func test_repartir_revenir():               # 20 entrées et sorties de suite, aucun invité fantôme
```

- [ ] **Step 2: Les lancer.** Attendu : échec.
- [ ] **Step 3: Écrire.** Version, nom et tenue s'échangent pendant l'authentification de `SceneMultiplayer`, avant toute entrée. Décodage sans objets autorisés.
- [ ] **Step 4: Écrire `mauvais_reseau.py`** : relais UDP, `--retard 80 --gigue 30 --perte 5`, sans dépendance.
- [ ] **Step 5: Tests verts, avec et sans le relais, puis commit** `jeu : ouvrir et rejoindre une soirée`

---

### Task 6: Se voir bouger

**Files:**
- Create: `jeu/reseau/presences.gd`, `jeu/reseau/tampon.gd`
- Test: `jeu/tests/test_presences.gd`

**Interfaces:**
- Consumes: `Soiree`, `Joueur`, `Perso`
- Produces: `Presences.perso_de(id: int) -> Perso` ; `Tampon.ajouter(instant: float, etat: Dictionary)`, `Tampon.lire(instant: float) -> Dictionary`.

- [ ] **Step 1: Écrire les tests**

```gdscript
func test_tampon_entre_deux():      # x=0 à t=0, x=1 à t=0,1 : lire(0.05).position.x == 0,5
func test_tampon_desordre():        # paquets arrivés 1, 3, 2 : même résultat que 1, 2, 3
func test_tampon_trou():            # plus rien depuis 0,5 s : le personnage s'arrête, il ne file pas tout droit
func test_deux_copies_mauvais_reseau():  # 80 ms, gigue 30, perte 5 % : écart de position < 0,6 m en marche, < 0,02 m à l'arrêt
func test_position_folle():         # NaN, infini, 1e9 : paquet ignoré
func test_taille_paquet():          vrai(Presences.encoder(etat).size() <= 24, "taille")
```

- [ ] **Step 2: Les lancer.** Attendu : échec.
- [ ] **Step 3: Écrire.** 20 envois par seconde, non fiables et ordonnés, relayés par l'hôte. Affichage 100 ms en arrière. Orientation, regard, état et saut sont inclus.
- [ ] **Step 4: Tests verts, puis commit** `jeu : voir les autres joueurs`

---

### Task 7: La voix de proximité

**Files:**
- Create: `jeu/voix/portee.gd`, `jeu/voix/source_voix.gd`, `jeu/voix/source_test.gd`, `jeu/voix/voix.gd`
- Modify: `jeu/principal.gd`, `jeu/commun/textes.csv`
- Test: `jeu/tests/test_voix.gd`

**Interfaces:**
- Consumes: `Presences.perso_de`, `Joueur.ecoute`, `Perso.tete`, `Perso.bouche`
- Produces:

```gdscript
class_name Portee            # aucun nœud, que du calcul
const PLEIN := 2.0; const PENTE := 1.5; const FONDU := 12.0; const MUET := 15.0
static func gain(distance: float) -> float
# distance <= 2 m : 1 ; ensuite (2 / distance)^1,5 ; entre 12 et 15 m, multiplié par (15 - distance) / 3 ; puis 0

class_name SourceVoix extends RefCounted
func demarrer() -> void
func arreter() -> void
func lire() -> PackedByteArray                 # vide s'il n'y a rien
func decoder(paquet: PackedByteArray) -> PackedVector2Array
func frequence() -> int
func etat() -> StringName                      # &"ok" ou &"sans_micro"
```
`Voix` : `micro_ouvert: bool` (faux par défaut), `parler(appuye: bool)`, `volume(id: int, v: float)` de 0 à 2, `couper(id: int, oui: bool)`. `SourceTest` envoie un son de 440 Hz, sans micro ni Steam.

- [ ] **Step 1: Écrire les tests**

```gdscript
func test_gain():
	for c in [[0.0, 1.0], [2.0, 1.0], [3.0, .544], [4.0, .354], [8.0, .125], [13.5, .029], [15.0, 0.0], [40.0, 0.0]]:
		proche(Portee.gain(c[0]), c[1], .002)
	egal(Portee.gain(NAN), 0.0)
	# et de 0 à 20 m par pas de 1 cm, le gain ne remonte jamais
func test_bar_et_canape():          # A et B au bar à 1 m, C sur le canapé à 6 m : B reçoit A à 1,0 ; C le reçoit à 0,19 (± 0,02)
func test_camera_sans_effet():      # C recule sa caméra de 3 m : gain inchangé
func test_trop_loin_rien_ne_part(): # au-delà de 15 m, l'hôte n'envoie aucun paquet de voix à ce joueur
func test_mur():                    # un mur entre les têtes : -6 dB et passe-bas à 900 Hz ; rien quand la porte est ouverte
func test_coupure():                # 1 s sans paquets puis 1 s reçue d'un coup : décalage final < 200 ms, retard jeté
func test_sans_micro():             # etat() == &"sans_micro" : on entre, on entend, pictogramme affiché
func test_paquet_abime():           # vide, 1 octet, 100 Ko, octets au hasard : ignoré ; au-delà de 4 Ko, l'hôte ne relaie pas
func test_couper():                 # personne coupée : silence immédiat, réglage gardé si elle revient
```

- [ ] **Step 2: Les lancer.** Attendu : échec.
- [ ] **Step 3: Écrire.** Un lecteur 3D par ami, placé sur sa tête, atténuation de Godot désactivée, volume réglé par `Portee.gain` à chaque image et lissé sur 50 ms. Un bus audio par ami pour le filtre du mur. Paquets toutes les 50 ms, non fiables, numérotés, relayés par l'hôte seulement aux joueurs à portée. `bouche` suit le volume de la voix. V pour parler, réglable.
- [ ] **Step 4: Tests verts, avec et sans `mauvais_reseau.py`.**
- [ ] **Step 5: Produire une écoute.** Enregistrer un clip où une voix libre de droits s'éloigne de 1 à 15 m, puis passe derrière un mur. L'envoyer au porteur du projet : la pente se règle à l'oreille, pas sur le papier.
- [ ] **Step 6: Commit** `jeu : voix de proximité`

---

### Task 8: Steam

**Préalable :** l'accès réseau à `codeberg.org`, demandé au porteur du projet au moment de commencer cette tâche.

**Files:**
- Create: `jeu/addons/godotsteam/`, `jeu/reseau/liaison_steam.gd`, `jeu/voix/source_steam.gd`, `jeu/reseau/amis.gd`
- Modify: `jeu/principal.gd`, `jeu/outils/exporter.sh`, `jeu/CREDITS.md`, `jeu/commun/textes.csv`
- Test: `jeu/tests/test_steam.gd`

**Interfaces:**
- Consumes: `Liaison`, `SourceVoix`
- Produces: `LiaisonSteam extends Liaison` (code = numéro du salon Steam) ; `SourceSteam extends SourceVoix` ; `Amis.liste() -> Array[Dictionary]` (`id`, `nom`, `en_soiree: bool`, `code: String`), `Amis.inviter(id: int)`.

- [ ] **Step 1: Écrire les tests** qui n'ont pas besoin de Steam.

```gdscript
func test_sans_steam():         # Steam fermé : le jeu démarre, disponible() == false, heberger() donne echec(&"steam_absent") et le texte dit d'ouvrir Steam
func test_meme_contrat():       # LiaisonSteam et LiaisonEnet ont les mêmes méthodes et signaux ; pareil pour les deux sources de voix
func test_zip_complet():        # le zip contient l'exe, cuiseur, godotsteam, steam_api64.dll, steam_appid.txt = 480, LISEZMOI.txt
```

- [ ] **Step 2: Les lancer.** Attendu : échec.
- [ ] **Step 3: Installer GodotSteam GDExtension 4.24** (`v4.24-gde`), version et empreinte notées dans `CREDITS.md`. Vérifier que Godot 4.7.2 le charge sous Linux et dans la tâche Windows de `jeu.yml`.
- [ ] **Step 4: Écrire `LiaisonSteam`.** `createLobby` réservé aux amis, 8 places, puis `SteamMultiplayerPeer.host_with_lobby` ; à l'arrivée `connect_to_lobby`. Deux façons d'entrer, car l'identifiant de test 480 peut gêner la première : accepter une invitation dans Steam, ou cliquer dans le jeu sur un ami déjà en soirée (`getFriendGamePlayed`). Un invité ne se lie qu'à l'hôte.
- [ ] **Step 5: Écrire `SourceSteam`** avec `startVoiceRecording`, `getAvailableVoice`, `getVoice`, `decompressVoice` et `getVoiceOptimalSampleRate` (tutoriel : https://godotsteam.com/tutorials/voice/).
- [ ] **Step 6: Tests verts, puis commit** `jeu : invitations et voix par Steam`

---

### Task 9: Le calcul de lumière

Tâche indépendante des tâches 3 à 8.

**Files:**
- Create: `jeu/cuisson/rust/Cargo.toml`, `jeu/cuisson/rust/src/{lib,scene,rayons,lumiere,debruitage}.rs`, `jeu/cuisson/cuiseur.gdextension`, `jeu/cuisson/banc_cuisson.gd`, `jeu/fabrique/villa_lampes.py`, `jeu/fabrique/comparer.py`
- Modify: `jeu/outils/exporter.sh`, `.github/workflows/jeu.yml`
- Test: `jeu/cuisson/rust/tests/lumiere.rs`, `jeu/tests/test_cuiseur.gd`

**Interfaces:**
- Produces: classe Godot `Cuiseur extends RefCounted`

```gdscript
func commencer(sommets: PackedVector3Array, normales: PackedVector3Array, uv: PackedVector2Array, couleurs: PackedColorArray, indices: PackedInt32Array, lampes: Array[Dictionary], cote: int) -> bool
# lampe : {position: Vector3, taille: Vector2, direction: Vector3, couleur: Color, force: float} ; taille nulle = ampoule
func avancement() -> float     # 0 à 1
func resultat() -> Image       # null tant que ce n'est pas fini
func annuler() -> void
```

- [ ] **Step 1: Écrire les tests Rust**

```rust
fn ampoule_suit_l_inverse_du_carre()      // 1 m puis 2 m : rapport 4, à 3 % près
fn un_objet_fait_une_ombre()              // sous une caisse : moins de 5 % de la lumière directe
fn rien_ne_passe_a_travers_un_mur()       // pièce voisine fermée : 0
fn un_mur_rouge_teinte_le_sol()           // rebond : rouge / bleu > 1,3 près du mur
fn pas_de_couture()                       // deux faces voisines dans l'atlas : écart < 2 % au bord commun
fn meme_scene_meme_resultat()             // identique avec 1 et 8 fils d'exécution
fn geometrie_abimee()                     // triangle plat, NaN, indice hors limites, aucune lampe : pas de plantage
```

- [ ] **Step 2: Les lancer.** `cargo test --release`. Attendu : échec.
- [ ] **Step 3: Écrire.** Lumière directe avec rayons d'ombre par point de l'atlas, rebonds calculés plus grossièrement puis interpolés, débruitage qui respecte les arêtes, marge de 2 points autour de chaque îlot. Calcul en arrière-plan sur tous les cœurs moins un.
- [ ] **Step 4: Test Godot.** `annuler()` rend la main en moins de 200 ms, et fermer le jeu pendant un calcul ne bloque pas.
- [ ] **Step 5: Comparer à la référence.** Calculer la villa en 1024 × 1024 avec les lampes de `spike/blender/villa.py`. Six vues, côte à côte avec la version de référence. `comparer.py` donne l'écart moyen de luminosité, visé sous 5 %. **Envoyer la planche au porteur du projet : c'est son œil qui tranche.**
- [ ] **Step 6: Ajouter le bouton « Tester la lumière »** au banc : il affiche la durée du calcul sur la machine.
- [ ] **Step 7: Tests verts, versions Linux et Windows compilées, puis commit** `jeu : calcul de lumière`

---

### Task 10: L'essai réel

**Files:**
- Create: `docs/essais/palier-1.md`

- [ ] **Step 1: Une heure automatique.** Quatre copies du jeu sur le mauvais réseau, qui marchent et parlent pendant 60 minutes. Attendu : aucune erreur, aucune déconnexion, mémoire stable à 5 % près entre la 10e et la 60e minute.
- [ ] **Step 2: Produire le zip** et la fiche `palier-1.md`, une page, en français simple :
  1. Touche B : noter les trois résultats.
  2. « Tester la lumière » : noter la durée.
  3. Inviter l'ami. Noter ce qui a marché : l'invitation Steam ou le clic dans le jeu.
  4. Parler à 1 m, 3 m, 6 m et de part et d'autre d'un mur. Trop fort, trop faible, juste ?
  5. L'hôte ferme le jeu d'un coup. L'ami voit-il un message ?
- [ ] **Step 3: Envoyer le tout au porteur du projet** et attendre les résultats.
- [ ] **Step 4: Noter les résultats et décider**, avec lui :

| Résultat | Suite |
|---|---|
| Au moins 60 dans les trois vues | Réglages gardés |
| Moins de 60 | Alléger les personnages d'abord, puis fixer la jauge de meubles, et lui en parler avant de toucher à l'ambiance |
| L'eau coûte plus de 1 ms | Version simplifiée de l’eau en « Légère » |
| Lumière en 10 s ou moins | Gardée telle quelle |
| Entre 10 et 30 s | Gardée, avec un vrai écran d'attente |
| Plus de 30 s, ou ombres tachées | Plan B de la conception |
| Impossible de se rejoindre avec l'identifiant 480 | Demander son accord pour les 100 $ |

- [ ] **Step 5: Commit** `essai du palier 1 : résultats et décisions`, puis écrire le plan du palier 2.
