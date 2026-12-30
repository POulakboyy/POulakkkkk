class_name Vehicule extends RigidBody3D
## Onze engins, du scooter au combi : memes regles, reglages propres a chacun (TYPES). Celui qui conduit calcule la physique sur sa machine ; les autres la revoient avec un dixieme de seconde de retard. Garee, c'est l'hote qui la tient.
const TYPES := {   # raide : suspension ; roulis : ou s'applique l'appui (bas = la caisse verse) ; mu, ar : adherence, et ce qu'il en reste derriere quand on ecrase ; hors : hors de la route ; rapports : vitesses de la boite (1 : variateur)
	"voiture": {"nom": "Cabriolet", "masse": 820., "places": [Vector3(.335, .575, -.06), Vector3(-.335, .575, -.06), Vector3(.30, .575, -.80), Vector3(-.30, .575, -.80)], "plancher": .235, "vmax": 30., "pousse": 6.4, "braque": .58, "ecarte": .0, "demi": Vector3(.84, .33, 1.92), "centre": Vector3(0, .62, 0), "cam": 5.6, "moteur": "moteur_voiture", "klaxon": "klaxon_voiture", "main": .168, "porte": Vector3(-.78, .885, -.12)},
	"moto": {"rapports": 6, "nom": "Routière", "deux": true, "masse": 210., "places": [Vector3(0, .895, -.24), Vector3(0, .905, -.66)], "plancher": .285, "vmax": 34., "pousse": 8.6, "braque": .62, "ecarte": .13, "demi": Vector3(.20, .34, .86), "centre": Vector3(0, .66, .02), "cam": 4.2, "moteur": "moteur_moto", "klaxon": "klaxon_moto"},
	"bulle": {"rapports": 4, "nom": "Pot de yaourt", "masse": 340., "places": [Vector3(.235, .565, -.24), Vector3(-.235, .565, -.24)], "plancher": .325, "vmax": 22., "pousse": 5.2, "braque": .74, "ecarte": .0, "demi": Vector3(.56, .33, 1.06), "centre": Vector3(0, .60, 0), "cam": 4.4, "moteur": "moteur_moto", "klaxon": "klaxon_moto", "main": .148, "porte": Vector3(-.56, .80, -.05), "raide": .7, "roulis": .06, "cdm": .39, "hors": .66},
	"scooter": {"rapports": 1, "nom": "Scooter", "deux": true, "masse": 130., "places": [Vector3(0, .835, -.20), Vector3(0, .855, -.60)], "plancher": .275, "vmax": 23., "pousse": 7.4, "braque": .72, "ecarte": .06, "demi": Vector3(.20, .34, .80), "centre": Vector3(0, .62, 0), "cam": 3.9, "moteur": "moteur_moto", "klaxon": "klaxon_moto", "pz": .26, "hors": .6, "cabre": .6},
	"sidecar": {"rapports": 4, "nom": "Side-car", "masse": 330., "places": [Vector3(0, .895, -.24), Vector3(0, .905, -.66), Vector3(-.86, .56, -.36)], "plancher": .285, "sols": {2: .34}, "vmax": 27., "pousse": 6.8, "braque": .60, "ecarte": .13, "selle": 2, "demi": Vector3(.72, .32, .98), "centre": Vector3(-.52, .62, 0), "cam": 5.0, "moteur": "moteur_moto", "klaxon": "klaxon_moto", "roulis": .10, "cdm": .34, "hors": .85},
	"combi": {"rapports": 4, "nom": "Combi", "masse": 1250., "places": [Vector3(.36, .885, 1.10), Vector3(-.36, .885, 1.10), Vector3(.34, .885, .02), Vector3(-.34, .885, .02), Vector3(.34, .885, -1.02), Vector3(-.34, .885, -1.02)], "plancher": .505, "vmax": 25., "pousse": 4.6, "braque": .60, "ecarte": .0, "demi": Vector3(.86, .60, 2.12), "centre": Vector3(0, .98, 0), "cam": 7.4, "moteur": "moteur_voiture", "klaxon": "klaxon_voiture", "main": .185, "raide": .62, "roulis": .10, "cdm": .40},
	"jeep": {"rapports": 4, "nom": "Tout-terrain", "masse": 980., "places": [Vector3(.33, .80, -.16), Vector3(-.33, .80, -.16), Vector3(.30, .80, -1.02), Vector3(-.30, .80, -1.02)], "plancher": .505, "vmax": 28., "pousse": 6.8, "braque": .60, "ecarte": .0, "demi": Vector3(.88, .34, 1.68), "centre": Vector3(0, .78, 0), "cam": 5.9, "moteur": "moteur_voiture", "klaxon": "klaxon_voiture", "main": .175, "porte": Vector3(-.70, 1.02, -.30), "raide": .7, "roulis": .12, "cdm": .36, "hors": 1.06},
	"chopper": {"rapports": 5, "nom": "Chopper", "deux": true, "masse": 290., "places": [Vector3(0, .735, -.29), Vector3(0, .815, -.68)], "plancher": .30, "vmax": 32., "pousse": 8., "braque": .46, "ecarte": .15, "demi": Vector3(.22, .34, 1.02), "centre": Vector3(0, .64, .1), "cam": 4.7, "moteur": "moteur_moto", "klaxon": "klaxon_moto", "pz": .55, "cabre": .7},
	"muscle": {"rapports": 4, "nom": "Américaine", "masse": 1120., "places": [Vector3(.345, .585, .02), Vector3(-.345, .585, .02), Vector3(.32, .585, -.78), Vector3(-.32, .585, -.78)], "plancher": .325, "vmax": 37., "pousse": 8.8, "braque": .62, "ecarte": .0, "demi": Vector3(.96, .32, 2.16), "centre": Vector3(0, .60, 0), "cam": 6.2, "moteur": "moteur_voiture", "klaxon": "klaxon_voiture", "main": .175, "porte": Vector3(-.88, .87, -.12), "raide": .85, "ar": .62, "file": .12},
	"sportive": {"rapports": 6, "nom": "Sportive", "deux": true, "masse": 190., "places": [Vector3(0, .865, -.32), Vector3(0, .975, -.70)], "plancher": .32, "vmax": 44., "pousse": 11.5, "braque": .52, "ecarte": .12, "demi": Vector3(.20, .34, .90), "centre": Vector3(0, .66, .05), "cam": 4.2, "moteur": "moteur_moto", "klaxon": "klaxon_moto", "pz": -.10, "mu": 1.2, "hors": .5, "cabre": 1.3},
	"coin": {"rapports": 6, "nom": "Bolide", "masse": 900., "places": [Vector3(.335, .525, -.02), Vector3(-.335, .525, -.02)], "plancher": .285, "vmax": 43., "pousse": 9.6, "braque": .52, "ecarte": .0, "demi": Vector3(1.0, .28, 2.06), "centre": Vector3(0, .52, 0), "cam": 5.7, "moteur": "moteur_voiture", "klaxon": "klaxon_voiture", "main": .165, "porte": Vector3(-.90, .80, -.12), "raide": 1.5, "roulis": .22, "cdm": .24, "mu": 1.3, "hors": .45}}
const PEINTURES := ["b3392c", "1f5d57", "e6b04a", "27365c", "efe2c4", "d9789a", "1c1b1e", "6d8f4e", "e4e6ea", "eab54a", "ff5fa8", "43257a"]; const BRILLE := {8: 1., 9: 1., 11: .55}   # les quatre dernieres viennent du night shop
const RETARD := 110.
var jeu: Jeu; var genre := "voiture"; var n := 0; var T: Dictionary; var infos := {}; var occupants: Array = []; var peinture := 0
var gaz := 0.; var braque := 0.; var frein_main := false; var phares := true; var klaxon := false; var turbo := 0.; var noyee := false; var renversee := 0.; var arrivant := 0
var vue := Transform3D(); var vitesse := Vector3.ZERO; var regime := .16; var _rap := 0; var _passe := 0.; var derape := 0.; var sale := 0.
var neon: MeshInstance3D = null; var corps := Node3D.new(); var mat: ShaderMaterial; var roues: Array[Node3D] = []; var fourche: Node3D; var volant: Node3D; var ombre: MeshInstance3D; var son_m := AudioStreamPlayer3D.new(); var son_d := AudioStreamPlayer3D.new(); var son_k := AudioStreamPlayer3D.new()
var _r: Array[Dictionary] = []; var _e: Array[Dictionary] = []; var _base := INF; var _av := Vector3.ZERO; var _braq_v := 0.; var _eau := false; var _choc := 0.; var _pen := 0.; var _fum := 0.; var _cl := 0.; var _stop := 0.; var _repos := 0.
static var _mailles := {}

static func maille(genre_: String) -> Dictionary:   # {"m": {nom: ArrayMesh}, ...infos}
	if _mailles.has(genre_): return _mailles[genre_]
	var b := FileAccess.get_file_as_bytes("res://donnees/%s.bin" % genre_); var t := b.decode_s32(0); var h: Dictionary = JSON.parse_string(b.slice(4, 4 + t).get_string_from_utf8()); var r := h.duplicate(); r.m = {}
	for k: String in h.m:
		var o := 4 + t + int(h.m[k].o); var nv := int(h.m[k].nv); var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12
		a[Mesh.ARRAY_NORMAL] = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12
		a[Mesh.ARRAY_COLOR] = Decor.couleurs(b.slice(o, o + nv * 4)); o += nv * 4
		a[Mesh.ARRAY_TEX_UV] = b.slice(o, o + nv * 8).to_vector2_array(); o += nv * 8
		a[Mesh.ARRAY_TEX_UV2] = b.slice(o, o + nv * 8).to_vector2_array(); o += nv * 8
		a[Mesh.ARRAY_INDEX] = b.slice(o, o + int(h.m[k].ni) * 4).to_int32_array(); var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], Allege.niveaux(genre_, k)); r.m[k] = m
	_mailles[genre_] = r; return r

var tient := 1.; var angle := 0.; var cabre := false; var _cab := 0.; var en_air := 0.   # l'arriere accroche (1) ou file (0) ; angle de derive ; roue arriere
var deux := false; var empatte := 1.35   # un deux-roues penche et se tient en equilibre
var actif := true; var _bu := 0.; var tire := -9.; var alarme := 0.   # celle du voisin : elle crie quand on part avec
func _init(j: Jeu, g: String, num: int, coul: int) -> void:
	jeu = j; genre = g; n = num; peinture = coul; T = TYPES[g]; infos = maille(g); name = "engin%d" % num; mass = T.masse; collision_layer = 1; collision_mask = 1 | 4; can_sleep = false; continuous_cd = true; contact_monitor = true; max_contacts_reported = 4
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; deux = T.get("deux", false); center_of_mass = Vector3(0, T.get("cdm", .30), -.02); if infos.roues.size() == 3: center_of_mass += V(infos.roues[2]) * Vector3(1, 0, 1) / 3. + Vector3(0, 0, .02)
	var zs: Array = infos.roues.map(func(q: Array) -> float: return q[2]); empatte = maxf(zs.max() - zs.min(), .8) if zs.size() > 1 else 1.35; freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; linear_damp = .02; angular_damp = .6
	var pm := PhysicsMaterial.new(); pm.friction = .25; pm.bounce = .08; physics_material_override = pm
	var f := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = (T.demi as Vector3) * 2.; f.shape = x; f.position = T.centre; add_child(f)
	for p: Variant in T.places: occupants.append(0)
	corps.top_level = true; corps.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(corps)
	mat = Objets.matiere("vehicule", {}).duplicate(); peindre(mat, coul); corps.add_child(Objets.piece(infos.m.caisse, mat))
	if infos.m.has("vitre"): var v := Objets.piece(infos.m.vitre, Objets.matiere("vitre")); v.sorting_offset = .5; corps.add_child(v)
	if infos.m.has("fourche"): fourche = Node3D.new(); fourche.position = V(infos.fourche); corps.add_child(fourche); fourche.add_child(Objets.piece(infos.m.fourche, mat))
	if infos.m.has("volant"): var s := Node3D.new(); s.position = V(infos.volant); s.rotation.x = float(infos.get("incl", .42)); corps.add_child(s); volant = Node3D.new(); s.add_child(volant); volant.add_child(Objets.piece(infos.m.volant, mat))
	for q: Array in infos.roues:
		var w := Node3D.new(); w.add_child(Objets.piece(infos.m[str(q[4]) if q.size() > 4 else "roue"], mat)); roues.append(w); _r.append({"o": V(q), "r": float(q[3]) if q.size() > 3 else float(infos.rayon), "c": 0., "tour": 0., "v": 0., "sol": false, "avant": float(q[2]) > 0.})
		if fourche != null and q[2] > 0: fourche.add_child(w); w.position = V(q) - fourche.position
		else: corps.add_child(w); w.position = V(q)
	var qm := QuadMesh.new(); qm.orientation = PlaneMesh.FACE_Y; var d: Vector3 = T.demi; qm.size = Vector2(d.x + .7, d.z + .7) * 2.; var om := ShaderMaterial.new(); om.shader = load("res://objets/ombre.gdshader"); om.set_shader_parameter("demi", Vector2(d.x + (.02 if deux else .06), d.z)); om.set_shader_parameter("force", .6 if deux else .82); om.render_priority = -5
	qm.center_offset = Vector3((T.centre as Vector3).x, 0, 0); ombre = Objets.piece(qm, om); ombre.top_level = true; ombre.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(ombre)
	for s: Array in [[son_m, "m_" + genre, -8., 46.], [son_d, "crisse", -60., 40.], [son_k, T.klaxon, 2., 90.]]: var p: AudioStreamPlayer3D = s[0]; p.unit_size = 5.; p.max_distance = s[3]; p.volume_db = s[2]; p.bus = "Dehors"; p.attenuation_filter_cutoff_hz = 6000.; corps.add_child(p); p.set_meta("nom", s[1])
	body_entered.connect(_cogne)

static func peindre(m: ShaderMaterial, k: int) -> void: k = posmod(k, PEINTURES.size()); m.set_shader_parameter("peinture", Color(PEINTURES[k])); m.set_shader_parameter("chrome_", BRILLE.get(k, 0.))
static func halo_neon() -> MeshInstance3D: var q := QuadMesh.new(); q.orientation = PlaneMesh.FACE_Y; q.size = Vector2(4.4, 6.4); var o := ShaderMaterial.new(); o.shader = load("res://objets/neon.gdshader"); return Objets.piece(q, o)
func equiper(k: String, c: String) -> void:   # le klaxon et les neons suivent celui qui conduit
	son_k.stop(); son_k.stream = Son.flux("klaxon_" + k if k != "" else str(T.klaxon)); if neon == null and c != "": neon = halo_neon(); corps.add_child(neon); neon.position.y = .05; if deux: neon.scale = Vector3(.55, 1., .6)
	if neon != null: neon.visible = c != ""; if c != "": (neon.material_override as ShaderMaterial).set_shader_parameter("teinte", Color(c))
static func V(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func _ready() -> void:
	for p: AudioStreamPlayer3D in [son_m, son_d, son_k]: p.stream = Son.flux(str(p.get_meta("nom")))
func pilote() -> int: return int(occupants[0])
func a_moi() -> bool: return pilote() == Reseau.moi() or pilote() <= 0 and Reseau.maitre()   # les gens du quartier sont conduits par l'hote
func vide() -> bool: return occupants.all(func(i: int) -> bool: return i == 0)
func placer(t: Transform3D) -> void:
	freeze = false; global_transform = t; PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, t); linear_velocity = Vector3.ZERO; angular_velocity = Vector3.ZERO; vue = t; vitesse = Vector3.ZERO; _av = Vector3.ZERO; _e.clear(); _base = INF; gaz = 0.; braque = 0.; noyee = false; renversee = 0.; frein_main = false; _repos = 0.; reset_physics_interpolation()

func decaler(s: Vector3) -> void:   # la carte a glisse : elle garde son elan
	var t := Transform3D(global_basis, global_position + s); var v := linear_velocity; var w := angular_velocity; global_transform = t; PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, t); linear_velocity = v; angular_velocity = w; vue.origin += s; corps.global_position += s; ombre.global_position += s; reset_physics_interpolation()
func servir(oui: bool) -> void:   # les voitures des amis attendent hors du monde
	actif = oui; visible = oui; process_mode = PROCESS_MODE_INHERIT if oui else PROCESS_MODE_DISABLED
	if not oui: placer(Transform3D(Basis(), Vector3(n * 8., -900, 0)))

# ------------------------------------------------------------------ physique, chez celui qui conduit
func _physics_process(dt: float) -> void:
	var m := a_moi(); var bouge := pilote() != 0 or jeu.garage.engins.any(func(w: Vehicule) -> bool: return w != self and w.pilote() != 0 and w.global_position.distance_squared_to(global_position) < 30.)
	_repos = 0. if bouge or vitesse.length() > .2 or _eau and vitesse.length() > .03 else _repos + dt; var libre := m and _repos < .8
	if freeze == libre:   # garee, elle ne coute rien et ne glisse pas
		freeze = not libre; if libre: linear_velocity = vitesse; angular_velocity = Vector3.ZERO
	_choc -= dt; tire -= dt
	if not m:
		var q := _tampon(); if not q.is_empty(): global_transform = q.t; vitesse = q.v
		return
	if not libre: vitesse = Vector3.ZERO; return
	if pilote() == 0: gaz = 0.; frein_main = true; klaxon = false; braque = move_toward(braque, 0., dt)
	var w_ := Voyage.carte(global_position); _bu = _bu + dt if w_.y < -40. and jeu.voyage.monde.noye(w_ + Vector3(0, .5, 0)) else 0.
	if _bu > 0.: linear_velocity *= exp(-dt * 2.6); gaz = 0.; if _bu < dt * 1.5: Son.bruit("plouf", vue.origin, 1.2); jeu.choc(vue.origin, .6)
	if _bu > 1.4 or w_.y < -95. or Voyage.plancher(global_position) == 0. and global_position.y < -6.: _bu = 0.; jeu.garage.rapatrier(n); return
	var b := global_basis.orthonormalized(); var v := linear_velocity; var va := v.dot(b.z); var esp := get_world_3d().direct_space_state; var poids: float = mass * 9.8; var nr := _r.size(); var au_sol := 0; var norm := Vector3.ZERO; derape = 0.
	var bassin := absf(global_position.x) < 5.3 and absf(global_position.z + 11.4) < 2.7; var fond := bassin and global_position.y < -.35
	if fond and not _eau: _plonger(v)
	_eau = fond; noyee = fond
	if fond: linear_velocity *= exp(-dt * 1.7); angular_velocity *= exp(-dt * 2.4); apply_central_force(Vector3.UP * poids * .62); gaz = 0.
	var vmax: float = T.vmax * (1.45 if turbo > 0. else 1.); turbo = maxf(turbo - dt, 0.); var ang: float = braque * T.braque * lerpf(1., lerpf(.62, .22, tient), clampf(absf(va) / 15., 0., 1.)) * minf(pow(15. / maxf(absf(va), 1.), 1.15), 1.); _braq_v = lerpf(_braq_v, ang, 1. - exp(-dt * 9.))
	var vl_ := v.dot(b.x); angle = rad_to_deg(atan2(vl_, maxf(absf(va), .5))) if v.length() > 3. and va > 0. else 0.; var part := frein_main and v.length() > 4. and pilote() != 0
	if part and not deux: apply_torque(b.y * mass * braque * 1.5 * clampf(1. - absf(angle) / 40., 0., 1.))
	if part: tient = move_toward(tient, 0., dt * 5.)   # le frein a main decroche l'arriere ; les gaz l'entretiennent
	elif absf(angle) > 9. and gaz > .3: tient = move_toward(tient, float(T.get("file", .30)), dt * .9)
	else: tient = move_toward(tient, 1., dt * (1.6 if absf(angle) < 9. else .9))
	if tient < .95 and not deux and pilote() != 0: apply_torque(b.y * mass * (clampf(absf(angle) - 45., 0., 30.) * .22 * signf(angle) - angular_velocity.dot(b.y) * .35))   # au-dela de cinquante degres, on evite le tete-a-queue
	for w: Dictionary in _r:
		var haut: Vector3 = global_transform * ((w.o as Vector3) + Vector3(0, .22, 0)); var lg: float = .22 + float(w.r) + .10; var q := PhysicsRayQueryParameters3D.create(haut, haut - b.y * lg, 1); q.exclude = [get_rid()]; var h := esp.intersect_ray(q); var avant: float = w.c
		w.sol = not h.is_empty(); w.c = lg - .10 - haut.distance_to(h.position) + .10 if w.sol else 0.
		if not w.sol: continue
		var nn: Vector3 = h.normal; au_sol += 1; norm += nn; var bras: Vector3 = (h.position as Vector3) - global_position; var vp := v + angular_velocity.cross(bras - b * center_of_mass)
		var fs := maxf(poids / nr * (1. + float(T.get("raide", 1.)) * (float(w.c) - .10) / .10) + (w.c - avant) / dt * poids / nr / 9.8 * 7.5, 0.); fs = minf(fs, poids * 1.6); apply_force(b.y * fs, bras)
		var av := (b.z.rotated(b.y, _braq_v) if w.avant else b.z).slide(nn).normalized(); var la := nn.cross(av); var charge := fs; var mu: float = 1.35 * float(T.get("mu", 1.)) ; if not w.avant: mu *= lerpf(.36, 1., tient) * (float(T.get("ar", 1.)) if gaz > .7 and absf(va) > 2.5 else 1.)
		if jeu.voyage != null and jeu.voyage.zone(h.position) != "route": mu *= T.get("hors", .72); sale = minf(sale + dt * absf(va) * .0012, 1.)
		var vl := vp.dot(la); var fl := clampf(-vl * mass / nr / dt * .32, -charge * mu, charge * mu); if absf(vl) > 1.6: derape = maxf(derape, clampf((absf(vl) - 1.6) / 4., 0., 1.))
		var ff := 0.; var pousse: float = T.pousse * (1.7 if turbo > 0. else 1.)
		if pilote() == 0 or frein_main and not w.avant: var fr := .8 if gaz < .3 or pilote() == 0 else .12; ff = clampf(-vp.dot(av) * mass / nr / dt * .3, -charge * fr, charge * fr)
		elif gaz * va < -.4: ff = -signf(va) * mass / nr * 11.   # on appuie a l'oppose : c'est le frein
		elif absf(gaz) > .02: ff = gaz * pousse * mass / nr * clampf(1. - absf(va) / (vmax if gaz > 0. else 5.), 0., 1.)
		else: ff = clampf(-va * mass / nr / dt * .3, -mass / nr * .7, mass / nr * .7)
		apply_force(la * fl + av * ff, bras + b.y * float(T.get("roulis", .16)))   # applique un peu plus haut que le sol : la caisse penche sans se coucher
	if deux:   # une moto tient debout toute seule et se couche dans le virage
		var cible := Vector3.UP; if norm.length() > .1: cible = (norm.normalized() + Vector3.UP).normalized()
		var pen := clampf(va * angular_velocity.y / 9.8, -.75, .75) if pilote() != 0 else .09; _pen = lerpf(_pen, pen, 1. - exp(-dt * 6.)); cible = cible.rotated(b.z, -_pen); var e := b.y.cross(cible); var wz := angular_velocity.dot(b.z); if en_air < .12: apply_torque(b.z * (e.dot(b.z) * 900. - wz * 90.) * mass / 210.)
		var pique := asin(clampf(b.z.y, -1., 1.)) - (asin(clampf(b.z.slide(norm.normalized()).normalized().y, -1., 1.)) if norm.length() > .1 else 0.); var fort: float = T.get("cabre", .8)
		if cabre and pilote() != 0 and va > 2.5 and (au_sol > 0 or _cab > 0. and en_air < .12) and gaz >= -.1: _cab += dt; apply_torque(-b.x * mass * ((minf(.22 + _cab * .34 * fort, 1.35) - pique) * 62. - angular_velocity.dot(-b.x) * 9. + 5.2 * cos(pique)))
		else: _cab = 0.
		if pique > 1.12 and _cab > .4: _cab = 0.; jeu.garage.choque.rpc(n, v * .6 + Vector3(0, 1, 0), .5); return   # trop tire : la moto continue sans lui
		if au_sol > 0 and absf(va) > .3 and tient > .8: angular_velocity.y = lerpf(angular_velocity.y, va * tan(_braq_v) / empatte, 1. - exp(-dt * 8.))
	if au_sol > 0: _lac = atan2(b.z.x, b.z.z)
	elif en_air > .12 and not fond and _bu <= 0. and pilote() != 0: _voler(b, v, dt)
	en_air = en_air + dt if au_sol == 0 and not fond else 0.
	renversee = renversee + dt if b.y.y < .35 and v.length() < 1.2 else 0.
	vitesse = linear_velocity; _av = v

var _lac := 0.
func _voler(b: Basis, v: Vector3, dt: float) -> void:   # en l'air, l'engin suit sa courbe et retombe droit ; marche arriere (ou cabrer) : salto ; frein a main et direction : tonneau
	var pi_ := clampf(asin(clampf(v.normalized().y, -1., 1.)) * .7, -.42, .30); var vers := Basis(Vector3.UP, _lac) * Basis(Vector3.RIGHT, -pi_); var q := (vers * b.transposed()).get_rotation_quaternion(); if q.w < 0.: q = -q
	var w := q.get_axis() * minf(q.get_angle(), 1.4) * 4.2 if q.get_angle() > .01 else Vector3.ZERO
	var figure := false; if gaz < -.3 or deux and cabre: w = b.x * -6.4; figure = true
	elif frein_main and absf(braque) > .3 and not deux: w = b.z * -braque * 6.4 + b.y * w.dot(b.y); figure = true
	elif deux and absf(braque) > .3: w += b.y * braque * 1.4 - b.z * braque * 1.6
	angular_velocity = angular_velocity.lerp(w, 1. - exp(-dt * (9. if figure else 5.)))
func _cogne(o: Node) -> void:   # un vrai choc : les passagers d'une decapotable ne sont pas attaches
	if freeze or _choc > 0. or o is RigidBody3D and o.collision_layer == 4: return
	var dv := _av - linear_velocity; var d := dv.length(); if global_basis.y.y > .7 and absf(dv.dot(global_basis.y)) > d * .8: d *= .42   # retomber sur ses roues, ce n'est pas un accident
	if d < 1.4: return
	_choc = .35; jeu.garage.choque.rpc(n, _av if d > 7. else Vector3.ZERO, clampf(d / 9., .15, 1.))
func _plonger(v: Vector3) -> void: jeu.garage.plonge.rpc(n, clampf(v.length() / 6. + .6, .6, 2.)); sale = 0.

# ------------------------------------------------------------------ chez les autres
func ecrire() -> PackedByteArray:
	var b := PackedByteArray(); b.resize(36); b.encode_u32(0, Time.get_ticks_msec() & 0xFFFFFFFF); var o := Voyage.carte(global_position); var q := global_basis.get_rotation_quaternion(); b.encode_float(4, o.x); b.encode_float(8, o.y); b.encode_float(12, o.z)
	for i in 4: b.encode_half(16 + i * 2, [q.x, q.y, q.z, q.w][i])
	for i in 3: b.encode_half(24 + i * 2, vitesse[i])
	b.encode_s8(30, int(clampf(_braq_v, -1., 1.) * 120.)); b.encode_s8(31, int(clampf(gaz, -1., 1.) * 120.)); b.encode_u8(32, int(phares) | int(klaxon) << 1 | int(frein_main) << 2 | int(noyee) << 3 | int(turbo > 0.) << 4); b.encode_u8(33, int(clampf(derape, 0., 1.) * 255.)); b.encode_u8(34, int(clampf(sale, 0., 1.) * 255.)); b.encode_u8(35, mini(int(renversee * 20.), 255)); return b
func recevoir(b: PackedByteArray) -> void:
	if b.size() != 36: return
	var o := Vector3(b.decode_float(4), b.decode_float(8), b.decode_float(12)); var q := Quaternion(b.decode_half(16), b.decode_half(18), b.decode_half(20), b.decode_half(22)); var v := Vector3(b.decode_half(24), b.decode_half(26), b.decode_half(28))
	if not o.is_finite() or not v.is_finite() or o.length() > Voyage.BORD or not q.is_finite() or absf(q.length() - 1.) > .1: return
	var t := float(b.decode_u32(0)); var ici := float(Time.get_ticks_msec()); _base = ici - t if _base == INF or absf(ici - t - _base) > 1500. else minf(_base + .15, ici - t); if not _e.is_empty() and t <= _e[-1].ti: return
	_e.append({"ti": t, "t": Transform3D(Basis(q.normalized()), o), "v": v}); if _e.size() > 30: _e.pop_front()
	_braq_v = b.decode_s8(30) / 120.; gaz = b.decode_s8(31) / 120.; var f := b.decode_u8(32); phares = f & 1 != 0; klaxon = f & 2 != 0; frein_main = f & 4 != 0; noyee = f & 8 != 0; turbo = .2 if f & 16 else 0.; derape = b.decode_u8(33) / 255.; sale = b.decode_u8(34) / 255.; renversee = b.decode_u8(35) / 20.
func _tampon() -> Dictionary:
	if _e.is_empty(): return {}
	var t := float(Time.get_ticks_msec()) - _base - RETARD; while _e.size() > 2 and _e[1].ti <= t: _e.pop_front()
	var a := _e[0]; var b: Dictionary = _e[1] if _e.size() > 1 else a; var u := clampf((t - a.ti) / maxf(b.ti - a.ti, 1.), 0., 1.) if b != a else 0.; var r: Transform3D = (a.t as Transform3D).interpolate_with(b.t, u); if (a.t as Transform3D).origin.distance_to(b.t.origin) > 6.: r = b.t
	if t > b.ti: r.origin += (b.v as Vector3) * minf((t - b.ti) * .001, .15)
	r.origin -= Voyage.r
	return {"t": r, "v": (a.v as Vector3).lerp(b.v, u)}

# ------------------------------------------------------------------ ce qu'on voit et ce qu'on entend
func _process(dt: float) -> void:
	if a_moi(): vue = get_global_transform_interpolated()
	else: var q := _tampon(); vue = q.t if not q.is_empty() else global_transform
	corps.global_transform = vue; var va := vitesse.dot(vue.basis.z); var i := 0; var conduit := pilote() != 0
	for w: Dictionary in _r:
		w.v = 0. if frein_main and not w.avant else va / float(w.r); w.tour = fmod(float(w.tour) + float(w.v) * dt, TAU); var y: float = clampf(float(w.c) - .10, -.09, .07) if a_moi() else 0.; var r := roues[i]; w.y = lerpf(w.get("y", 0.), y, 1. - exp(-dt * 20.)); i += 1
		if fourche != null and w.avant: r.position = (w.o as Vector3) - fourche.position + Vector3(0, w.y, 0); r.basis = Basis(Vector3.RIGHT, w.tour)
		else: r.position = (w.o as Vector3) + Vector3(0, w.y, 0); r.basis = Basis(Vector3.UP, _braq_v if w.avant else 0.) * Basis(Vector3.RIGHT, w.tour)
	if fourche != null: fourche.basis = Basis(V(infos.get("axe", [0, .84, -.42])).normalized(), _braq_v)
	if volant != null: volant.rotation.z = -_braq_v * 3.6
	_ombre(); _boite(absf(va), dt, conduit); var tourne := conduit and not noyee and is_inside_tree()
	_boucle(son_m, tourne, -13. + 6. * regime + 4. * absf(gaz) - (5. if _passe > 0. else 0.), .52 + regime * 1.28); _boucle(son_d, derape > .05 and absf(va) + derape > .5 and not noyee, linear_to_db(clampf(derape, .02, 1.)) - 7., .9 + derape * .2); alarme = maxf(alarme - dt, 0.); _boucle(son_k, klaxon or alarme > 0. and fmod(alarme, .6) < .3, 0., 1.)
	_cl = fmod(_cl + dt, .74); var cg := 1. if conduit and absf(_braq_v) > .16 and absf(va) < 9. and _cl < .37 else 0.; if renversee > .5 or noyee or alarme > 0.: cg = 1. if _cl < .37 else 0.; mat.set_shader_parameter("cligne", Vector2(cg, cg))
	else: mat.set_shader_parameter("cligne", Vector2(cg if _braq_v > 0. else 0., cg if _braq_v < 0. else 0.))
	_stop = lerpf(_stop, 1. if conduit and (gaz * va < -.4 or frein_main) else 0., 1. - exp(-dt * 18.)); mat.set_shader_parameter("feux", 1. if phares and conduit else 0.); mat.set_shader_parameter("stop_", _stop); mat.set_shader_parameter("sale", sale)
	_fum -= dt
	if _fum < 0. and jeu.fumee != null:
		_fum = .05; var b := vue.basis; var lp: Array = infos.get("pots", [[-.19, .36, -1.02]] if deux else [[-.45, .27, -2.]]); var pot := vue * V(lp.pick_random())
		if tourne and (randf() < .12 + absf(gaz) * .5): jeu.fumee.souffler(pot, b.z * -.7 + vitesse * .3 + Vector3(0, .12, 0), .05, .9, .16)
		if turbo > 0. and tourne: jeu.fumee.souffler(pot, b.z * -2.4 + vitesse * .6, .10, .5, .5)
		if derape > .25: for k in 2: jeu.fumee.souffler(vue * (_r[-1 - k].o as Vector3) - Vector3(0, .25, 0), vitesse * .15 + Vector3(randf() - .5, .3, randf() - .5), .16, 1.3, .30 * derape)
	for k in occupants.size():   # chacun retrouve sa place, quoi qu'il se soit perdu en route
		var g := jeu.qui(int(occupants[k])) if occupants[k] != 0 else null; if g != null and (g.monture != self or g.place != k) and g.p.chute == null: g.monter(self, k)

func _ombre() -> void:
	var cam := get_viewport().get_camera_3d(); if cam == null: return
	var o := vue.origin + Vector3(0, .6, 0); var q := PhysicsRayQueryParameters3D.create(o, o - Vector3(0, 3., 0), 1); q.exclude = [get_rid()]; var h := get_world_3d().direct_space_state.intersect_ray(q); ombre.visible = not h.is_empty() and not noyee and vue.origin.distance_to(cam.global_position) < 60.
	if ombre.visible: var nn: Vector3 = h.normal; var z := vue.basis.z.slide(nn).normalized(); ombre.global_transform = Transform3D(Basis(nn.cross(z), nn, z), (h.position as Vector3) + nn * .012)
func _boite(va: float, dt: float, conduit: bool) -> void:   # le moteur monte, on passe la vitesse, il retombe ; a l'arret l'embrayage patine
	var n: int = T.get("rapports", 5); var haut := func(k: int) -> float: return float(T.vmax) * .92 * pow((k + 1.) / n, .82)
	_passe -= dt; if not conduit: _rap = 0
	if _passe <= 0. and _rap < n - 1 and va > haut.call(_rap) * .93: _rap += 1; _passe = .20
	elif _passe <= 0. and _rap > 0 and va < haut.call(_rap - 1) * (.72 if absf(gaz) > .8 else .55): _rap -= 1; _passe = .10
	var c := clampf(va / haut.call(_rap), 0., 1.); if n == 1: c = clampf(.42 * absf(gaz) + .62 * c, 0., 1.)
	if _rap == 0: c = maxf(c, .38 * absf(gaz))   # on fait patiner
	var but := 0. if not conduit else clampf(c * .84 + absf(gaz) * .12 + (derape * .25 if absf(gaz) > .4 else 0.), 0., 1.1) - (.10 if _passe > 0. else 0.); regime = lerpf(regime, maxf(but, 0.), 1. - exp(-dt * (9. if _passe > 0. or gaz != 0. else 5.)))
func _boucle(p: AudioStreamPlayer3D, joue: bool, db: float, ton: float) -> void:
	if joue and not p.playing: p.play(randf() * .3)
	elif not joue and p.playing: p.stop()
	if joue: p.volume_db = lerpf(p.volume_db, db, .25); p.pitch_scale = lerpf(p.pitch_scale, ton, .2)

# ------------------------------------------------------------------ s'installer
func siege(k: int) -> Transform3D: return vue * Transform3D(Basis(), T.places[k])
func assise_de(g: Marcheur, k: int) -> Transform3D:   # les larges s'assoient un peu plus en arriere, au fond du siege
	var s := siege(k); s.origin -= vue.basis.z * clampf(g.epais - .30, -.06, .10); return s
func a_cheval(k: int) -> bool: return T.ecarte > 0. and k < int(T.get("selle", 9))   # une jambe de chaque cote
func ecart(k: int) -> float: return T.ecarte if a_cheval(k) else 0.
func pieds(k: int, g: Marcheur) -> Transform3D: var s: Vector3 = T.places[k]; return vue * Transform3D(Basis(), Vector3(s.x, float((T.get("sols", {}) as Dictionary).get(k, T.plancher)) + (.07 if k > 0 and a_cheval(k) else 0.), s.z + (float(T.get("pz", 0.)) if k == 0 else 0.) - clampf(g.epais - .30, -.06, .10)))
func tenir(p: Perso, k: int) -> void:   # les mains du conducteur suivent le volant ou le guidon ; a l'arriere d'une moto, on s'accroche
	var b := vue.basis; var loin := 0.
	for c: String in ["G", "D"]:
		if p.tenu[c]: continue
		var s := 1. if c == "G" else -1.
		if k == 0 and volant != null:
			var w := volant.global_transform; var a := s * .95; var u := (w.basis * Vector3(sin(a), cos(a), 0)).normalized(); p._main(c, w.origin + u * float(T.get("main", .168)), (b.z * .8 + b.y * .45).normalized(), -u, .92)
		elif k == 0: var m: Array = infos.get("mains", [.315, .145, -.145]); var o := fourche.global_transform * Vector3(s * float(m[0]), m[1], m[2]); p._main(c, o + b.y * .022, (b.z - b.y * .35).normalized(), -b.y, .95)
		elif a_cheval(k): p._main(c, siege(0) * Vector3(s * .20, .16, .02), b.z, -b.x * s, .55)
		if p.buts[c] != null: var e := p.monde(p.P[p.N["bras" + c]]).distance_to(p.buts[c].pos); loin = maxf(loin, e / ((p.la + p.lb) * p.ech))
		elif k == 1 and s < 0. and T.has("porte"): p._main(c, vue * (T.porte as Vector3), (b.z - b.x * .3).normalized(), -b.y, .15)
	p.incline = clampf(p.incline + (loin - .90) * .12, -.12, .75) if loin > 0. else move_toward(p.incline, 0., .02)   # le buste avance jusqu'a ce que les bras suffisent
