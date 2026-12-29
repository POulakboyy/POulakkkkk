class_name Carnet
## Ce qu'on garde d'une soiree a l'autre : jetons, victoires, soirees passees, objets gagnes. Rien ne se perd en restant absent.
const FICHIER := "user://carnet.cfg"; const DEPART := 1000
static var d := {"jetons": DEPART, "parties": {}, "victoires": {}, "soirees": 0, "minutes": 0, "km": 0., "gros_pot": 0, "a_moi": [], "amis": {}, "record_flechettes": 0, "record_course": 0., "record_figures": 0, "record_saut": 0., "livraisons": 0, "oeufs": 6, "tomates": 0, "trempe": 0, "coups_pris": 0, "coups_donnes": 0, "triches": 0, "pris": 0, "denonces": 0, "piscine": 0, "meubles": {}, "chez_moi": [], "couleurs": {}, "achats": [], "klaxon": "", "neon": "", "dettes": {}, "defis": 0, "photos": [], "peintures": {}}
static func lire() -> void:
	var c := ConfigFile.new()
	if c.load(FICHIER) == OK: for k: String in d: d[k] = c.get_value("carnet", k, d[k])
static func ecrire() -> void:
	var c := ConfigFile.new()
	for k: String in d: c.set_value("carnet", k, d[k])
	c.save(FICHIER)
static func gagner(n: int) -> void: d.jetons = maxi(int(d.jetons) + n, 0); ecrire()
static func partie(jeu: String, gagne: bool) -> void: d.parties[jeu] = int(d.parties.get(jeu, 0)) + 1; d.victoires[jeu] = int(d.victoires.get(jeu, 0)) + int(gagne); ecrire()
static func victoires() -> int: return d.victoires.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
