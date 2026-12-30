class_name Catalogue
## Tout ce qui s'achete avec les jetons gagnes en jouant : objets a poser, couleurs de la maison, accessoires d'engin. Rien d'autre que du decor et des betises : aucun avantage aux jeux.
const OBJETS := {   # nom, prix, ou ca se pose, rayon, hauteur, ce qu'on en dit, ce qu'on peut en faire
	"pouf": ["Pouf marocain", 120, "sol", .36, .31, "Très confortable. Un peu bavard.", ""],
	"lampe": ["Lampe champignon", 150, "sol", .22, .61, "Cinq humeurs, dont éteinte.", "Changer l'ambiance"],
	"cactus": ["Cactus à lunettes", 200, "sol", .26, 1.18, "Il a l'air sympa. Ne t'y fie pas.", "Lui faire un câlin"],
	"flamant": ["Flamant vexé", 250, "sol", .24, 1.84, "Danse si on le lui demande bien.", "L'inviter à danser"],
	"nain": ["Nain de jardin", 300, "sol", .24, 1.02, "Il te regarde. Toujours.", "Lui rendre son geste"],
	"canard": ["Canard géant", 600, "sol", .46, 1.10, "Un mètre de caoutchouc.", "Appuyer dessus"],
	"bonbons": ["Distributeur de bonbons", 800, "sol", .23, 1.41, "Personne n'a lu l'étiquette.", "Prendre un bonbon"],
	"poisson": ["Poisson chanteur", 900, "mur", .40, .32, "Il ne connaît qu'une chanson.", "Le faire chanter"],
	"buste": ["Buste impérial", 1500, "sol", .30, 1.42, "Marbre véritable, modestie en option.", "Saluer l'empereur"],
	"trone": ["Trône", 4000, "sol", .42, 1.60, "Pour celui qui reçoit. Ou le plus rapide.", ""]}
const COULEURS := {   # zone : nom, couleur d'origine dans la villa, choix [nom, teinte, prix]
	"murs": ["Murs du salon", Color8(95, 153, 127), [["sapin", "5f997f", 0], ["bleu nuit", "3d5f93", 300], ["bordeaux", "963f45", 300], ["moutarde", "d29a3c", 300], ["prune", "7b4d86", 300], ["rose", "e08fa2", 300]]],
	"feutre": ["Tapis de jeu", Color8(34, 142, 92), [["vert", "228e5c", 0], ["bleu roi", "2657b8", 250], ["bordeaux", "a3263a", 250], ["violet", "6a34a6", 250], ["noir", "2b2b31", 250], ["rose", "e0558c", 250]]],
	"cuir": ["Canapé", Color8(200, 137, 99), [["fauve", "c88963", 0], ["crème", "f4e3c6", 350], ["vert bouteille", "3f7a5c", 350], ["rouge", "c23a34", 350], ["bleu canard", "2f7f93", 350], ["noir", "3a3635", 350]]],
	"velours": ["Rideaux", Color8(255, 153, 153), [["rouge théâtre", "ff9999", 0], ["bleu nuit", "3a55a8", 250], ["vert", "2f8a5a", 250], ["or", "e0a63a", 250], ["violet", "7a45b0", 250], ["blanc", "efe8da", 250]]],
	"tapis": ["Tapis", Color8(223, 137, 113), [["terre cuite", "df8971", 0], ["bleu", "5f8fc0", 200], ["vert", "6fa06a", 200], ["noir", "55504e", 200], ["jaune", "e6b64e", 200], ["rose", "e98fb0", 200]]]}
const ENGINS := [   # genre, valeur, nom, prix, phrase
	["klaxon", "canard", "Klaxon canard", 200, "Coin coin."], ["klaxon", "vache", "Klaxon vache", 250, "Pour les grands espaces."], ["klaxon", "mexicain", "Klaxon mexicain", 400, "Les voisins adorent. Les voisins mentent."], ["klaxon", "camion", "Klaxon de camion", 500, "Trente-huit tonnes dans une décapotable."], ["klaxon", "sirene", "Sirène", 600, "Personne ne se pousse, mais on peut rêver."],
	["neon", "27c7ff", "Néons bleus", 700, "Sous la caisse, comme il se doit."], ["neon", "ff2e6e", "Néons roses", 700, "Sous la caisse, comme il se doit."], ["neon", "5dff4a", "Néons verts", 700, "On te verra venir."],
	["peinture", 8, "Peinture chromée", 1800, "Pour se recoiffer dedans."], ["peinture", 9, "Peinture or", 2500, "La discrétion n'est pas en stock."], ["peinture", 10, "Peinture rose bonbon", 900, "Ça va plus vite, c'est prouvé."], ["peinture", 11, "Peinture violet nuit", 900, "Change avec la lumière."]]
const PRESSE := [["oeufs", "Douze œufs", 12, 40, "Extra frais. Pour une omelette, évidemment."], ["tomates", "Huit tomates", 8, 40, "Bien mûres. Elles volent mieux."]]   # cle, nom, combien, prix, phrase
const MODELES := {   # genre : prix, phrase. Les quatre premiers sont offerts
	"voiture": [0, "Quatre places, le vent, et la capote en option."], "moto": [0, "Pour arriver avant les autres."], "bulle": [0, "Trois cent quarante kilos, clé comprise."], "scooter": [0, "Se gare n'importe où. Vraiment n'importe où."],
	"sidecar": [1200, "Un ami à côté, un ami derrière, zéro discrétion."], "combi": [1500, "Six places. Le trajet est la soirée."], "jeep": [1800, "La pelouse est une route comme une autre."], "chopper": [2200, "Les bras en l'air, tout le trajet."],
	"muscle": [2800, "Tourne surtout de l'arrière."], "sportive": [3200, "Zéro à regret en trois secondes."], "coin": [4500, "Phares escamotables. Budget aussi."]}
static func a_moi(g: String) -> bool: return MODELES.has(g) and (MODELES[g][0] == 0 or possede("modele:" + g))
static func au_choix(i: int) -> String: var g: String = MODELES.keys()[clampi(i, 0, MODELES.size() - 1)]; return g if a_moi(g) else "voiture"   # l'engin avec lequel on arrive chez les autres
const MAX := 40
static func stock(k: String) -> int: return int(Carnet.d.meubles.get(k, 0))
static func ajouter(k: String, n: int) -> void: Carnet.d.meubles[k] = maxi(stock(k) + n, 0); Carnet.ecrire()
static func possede(k: String) -> bool: return k in Carnet.d.achats
static func cle(x: Array) -> String: return "%s:%s" % [x[0], x[1]]
static func couleur_a_moi(z: String, i: int) -> bool: return i == 0 or possede("%s:%d" % [z, i])
static func payer(prix: int) -> bool:
	if int(Carnet.d.jetons) < prix: Reseau.ici.dit.emit("Il te manque %s jetons. Sers au bar, relève un défi, ou trouve un ami généreux." % Hud._nombre(prix - int(Carnet.d.jetons))); Son.bruit("clic_vide", Reseau.ici.jeu.joueur.global_position + Vector3.UP, .6); return false
	Carnet.gagner(-prix); Reseau.ici.bourse(); Son.bruit("tirelire", Reseau.ici.jeu.joueur.global_position + Vector3.UP, .8); return true

static func matiere() -> ShaderMaterial: return Objets.matiere("vehicule", {})
static func modele(k: String) -> Node3D:   # les pieces mobiles gardent leur nom
	var r := Node3D.new(); var m: Dictionary = Vehicule.maille("m_" + k).m; r.add_child(Objets.piece(m[m.keys()[0]], matiere()))
	if k == "lampe": var g := Objets.piece(m.globe, matiere().duplicate()); g.name = "globe"; r.add_child(g); g.material_override.set_shader_parameter("feux", .42)
	if k == "bonbons": var g := Objets.piece(m.globe, Objets.matiere("vitre")); g.sorting_offset = .4; r.add_child(g)
	if k == "poisson":
		r.add_child(Objets.piece(m.corps, matiere()))
		for x: Array in [["tete", Vector3(.12, 0, .075)], ["queue", Vector3(-.155, 0, .075)]]: var g := Objets.piece(m[x[0]], matiere()); g.name = x[0]; g.position = x[1]; r.add_child(g)
	return r
