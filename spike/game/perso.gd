class_name Perso extends Node3D
## Un personnage = un squelette + UN maillage (corps, vetements et cosmetiques fusionnes).

enum {SKIN, TOP, BOT, SHOE, HAIR, ACC, DARK, WHITE, HAT, HAT2, GLASS, METAL, TOP2, LIP, IRIS, MUZ, PINK}
const PEAUX := ["f3cdb0", "e6b08c", "cf9468", "a86f48", "7d4c30", "573422"]
const TETES := ["tete_humain", "tete_canard", "tete_chat", "tete_ours", "tete_lapin", "tete_cochon"]
const NEZ := ["", "nez_patate", "nez_long", "nez_clown"]
## pelage : 6 couleurs par espece, puis couleur du bec / museau
const PELAGES := [[], ["f4f0e4", "f2c53d", "7a5a3c", "2f7d5b", "3b4a63", "e58fb0"], ["e08a3c", "3a3a44", "e9e2d6", "8f8a86", "6b4a34", "c9a36b"], ["6b442a", "2c2523", "efe9dd", "a9713f", "8a8f98", "c58b8f"], ["efe8dd", "b08a66", "6f665f", "2e2c33", "d8b7a0", "a7b4c4"], ["eea5a5", "f3c3b6", "7a5148", "3c3539", "d98a96", "e8cfae"]]
const MUSEAUX := ["ffffff", "f08a24", "f6eee0", "d9b48a", "fbf6ee", "e07f8a"]
## gabarit : nom, taille, largeur, tete, ventre
const GABARITS := [["Classique", 1.0, 1.0, 1.20, .05], ["Petit rond", .74, 1.16, 1.42, .55], ["Grande perche", 1.19, .82, 1.10, 0.0], ["Colosse", 1.13, 1.24, .98, .10], ["Bon vivant", .96, 1.08, 1.22, .75], ["Mini", .60, 1.06, 1.60, .20]]
const AVANCE := [0.0, .052, .024, .030, .022, .034]   # la moustache suit le museau
const CHEVEUX := ["231c19", "3b2417", "6b4023", "a3602c", "d6a85c", "8e8a86", "b8352f", "2f6f8f"]
const TISSUS := ["f0e9dc", "30333f", "c8443a", "e3a23c", "2c7a6b", "2b4f8c", "7b4a8f", "d97b9a", "5b6b3a", "8a5a3b"]
const LUNETTES := ["", "eye_rondes", "eye_soleil", "eye_aviateur", "eye_epaisses"]
const CHAPEAUX := ["", "hat_casquette", "hat_casquette_envers", "hat_bob", "hat_bonnet", "hat_cowboy", "hat_haut", "hat_couronne"]
const COUPES := ["", "hair_ras", "hair_banane", "hair_boucles", "hair_long", "hair_chignon"]
const POILS := ["", "mou_chevron", "mou_guidon", "mou_barbe"]
const HAUTS := ["top_tee", "top_hoodie", "top_jacket"]
const BAS := ["bot_pants", "bot_shorts"]
const EXTRAS := ["", "acc_casque", "acc_chaine"]
## cle -> [libelle, nombre de choix]
static var MENU := {"tete": ["Tête", 6], "gabarit": ["Gabarit", 6], "peau": ["Peau / pelage", 6], "nez": ["Nez", 4], "coupe": ["Coupe", 6], "ccheveux": ["Couleur cheveux", 8], "poils": ["Moustache / barbe", 4], "chapeau": ["Chapeau", 8], "cchapeau": ["Couleur chapeau", 10], "lunettes": ["Lunettes", 5], "haut": ["Haut", 3], "chaut": ["Couleur haut", 10], "bas": ["Bas", 2], "cbas": ["Couleur bas", 10], "cshoes": ["Chaussures", 10], "extra": ["Accessoire", 3]}
const NOMS := {"tete": ["Humain", "Canard", "Chat", "Ours", "Lapin", "Cochon"], "gabarit": ["Classique", "Petit rond", "Grande perche", "Colosse", "Bon vivant", "Mini"], "nez": ["Normal", "Patate", "Très long", "Clown"], "coupe": ["Aucune", "Ras", "Banane", "Boucles", "Long", "Chignon"], "poils": ["Rien", "Chevron", "Guidon", "Barbe"], "chapeau": ["Aucun", "Casquette", "Casquette à l'envers", "Bob", "Bonnet", "Cowboy", "Haut-de-forme", "Couronne"], "lunettes": ["Aucune", "Rondes", "Soleil", "Aviateur", "Épaisses"], "haut": ["T-shirt", "Hoodie", "Veste"], "bas": ["Pantalon", "Short"], "extra": ["Rien", "Casque audio", "Chaîne"]}

static var bones: Array; static var parts := {}; static var mat: ShaderMaterial
var look := {}; var sk := Skeleton3D.new(); var mi := MeshInstance3D.new(); var tris := 0; var taille := 1.0
var etat := "idle"; var vitesse := 0.0; var phase := randf() * TAU; var t := randf() * 20.0; var regard := Vector2.ZERO
var P := PackedVector3Array(); var C := PackedVector3Array()
# indices de pose
enum {HP, HR, SR, CR, HD, AL, FL, AR, FR, TL, SL, TR, SHR, FT}
const REST := [Vector3(.192, -.208, 0), Vector3(.16, -.19, .004), Vector3(-.192, -.208, 0), Vector3(-.16, -.19, .004), Vector3(.008, -.4, 0), Vector3(.004, -.4, -.012), Vector3(-.008, -.4, 0), Vector3(-.004, -.4, -.012)]
static var rest := PackedVector3Array()

static func charger() -> void:
	var b := FileAccess.get_file_as_bytes("res://data/persos.bin"); var n := b.decode_s32(0)
	var h: Dictionary = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8()); bones = h.bones
	for r in REST: rest.append(r.normalized())
	for k in h.parts:
		var o := 4 + n + int(h.parts[k][0]); var nv := int(h.parts[k][1]); var ni := int(h.parts[k][2]); var p := {}
		p.v = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12; p.n = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12
		p.s = b.slice(o, o + nv * 4).to_int32_array(); o += nv * 4; p.b = b.slice(o, o + nv * 16).to_int32_array(); o += nv * 16
		p.w = b.slice(o, o + nv * 16).to_float32_array(); o += nv * 16; p.ao = b.slice(o, o + nv * 4).to_float32_array(); o += nv * 4
		p.i = b.slice(o, o + ni * 4).to_int32_array(); parts[k] = p

static func hasard(r: RandomNumberGenerator) -> Dictionary:
	var l := {}
	for k in MENU: l[k] = r.randi() % int(MENU[k][1])
	if r.randf() < .35: l.chapeau = 0
	if r.randf() < .3: l.lunettes = 0
	return l

func _init(l: Dictionary) -> void:
	for b in bones: sk.add_bone(b[0])
	for i in bones.size():
		var p: int = bones[i][1]; var o := Vector3(bones[i][2][0], bones[i][2][1], bones[i][2][2])
		if p >= 0: sk.set_bone_parent(i, p); o -= Vector3(bones[p][2][0], bones[p][2][1], bones[p][2][2])
		sk.set_bone_rest(i, Transform3D(Basis(), o)); sk.set_bone_pose_position(i, o)
	add_child(sk); sk.add_child(mi); mi.skeleton = NodePath(".."); mi.skin = sk.create_skin_from_rest_transforms(); mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-1, -.2, -1), Vector3(2, 2.6, 2)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	P.resize(FT + 1); C.resize(FT + 1); _pose(0.0); C = P.duplicate(); habiller(l)

func habiller(l: Dictionary) -> void:
	look = l; var pal := PackedColorArray(); pal.resize(17); pal.fill(Color.WHITE)
	var s := Color(PEAUX[l.peau]); pal[SKIN] = s; pal[LIP] = s.lerp(Color("9c3b38"), .5); pal[HAIR] = Color(CHEVEUX[l.ccheveux]); pal[TOP] = Color(TISSUS[l.chaut]); pal[TOP2] = Color("efe9df") if l.chaut != 0 else Color("2b2d36")
	var T: int = l.tete; var G: Array = GABARITS[l.gabarit]; taille = G[1]
	if T > 0: pal[SKIN] = Color(PELAGES[T][l.peau]); pal[MUZ] = Color(MUSEAUX[T]); pal[LIP] = Color("9c3b38"); pal[HAIR] = Color(CHEVEUX[l.ccheveux])
	if l.nez == 3: pal[LIP] = Color("d8262c")
	pal[PINK] = Color("e58f93")
	sk.scale = Vector3(G[1] * G[2], G[1], G[1] * G[2]); sk.set_bone_pose_scale(4, Vector3(G[3] / (G[1] * G[2]), G[3] / G[1], G[3] / (G[1] * G[2])))
	for i in [7, 13]: sk.set_bone_pose_scale(i, Vector3.ONE * 1.16)
	for i in [10, 16]: sk.set_bone_pose_scale(i, Vector3.ONE * 1.10)
	pal[ACC] = pal[TOP].darkened(.35); pal[BOT] = Color(TISSUS[l.cbas]).darkened(.12); pal[SHOE] = Color(TISSUS[l.cshoes]); pal[DARK] = Color("18181b"); pal[WHITE] = Color("ece7de")
	pal[HAT] = Color(TISSUS[l.cchapeau]); pal[HAT2] = Color(TISSUS[(l.cchapeau + 3) % 10]); pal[GLASS] = Color("181d28"); pal[METAL] = Color("dcae55"); pal[IRIS] = Color(["4a2f1c", "3d6b8c", "4f7a4a"][l.ccheveux % 3])
	var coupe: String = COUPES[l.coupe]
	if l.chapeau > 0 and l.chapeau != 7 and coupe in ["hair_banane", "hair_boucles", "hair_chignon"]: coupe = "hair_ras"
	if l.chapeau == 7 and coupe in ["hair_banane", "hair_boucles"]: coupe = "hair_ras"
	var V := PackedVector3Array(); var N := PackedVector3Array(); var K := PackedColorArray(); var B := PackedInt32Array(); var W := PackedFloat32Array(); var I := PackedInt32Array()
	var ex: String = EXTRAS[l.extra]
	if ex == "acc_casque" and l.chapeau > 0: ex = ""
	for k in ["body", TETES[T], "brows" if T == 0 else "", NEZ[l.nez] if T == 0 else "", "shoes", HAUTS[l.haut], BAS[l.bas], coupe, CHAPEAUX[l.chapeau], LUNETTES[l.lunettes], POILS[l.poils], ex]:
		if k == "": continue
		var p: Dictionary = parts[k]; var o := V.size()
		if k.begins_with("mou") and AVANCE[T] > 0: V.append_array(Transform3D(Basis(), Vector3(0, -.004, AVANCE[T])) * (p.v as PackedVector3Array))
		elif G[4] > 0 and (k.begins_with("top") or k.begins_with("bot") or k == "acc_chaine"): V.append_array(ventre(p.v, G[4]))
		else: V.append_array(p.v)
		N.append_array(p.n); B.append_array(p.b); W.append_array(p.w)
		var sl: PackedInt32Array = p.s; var ao: PackedFloat32Array = p.ao; var c := PackedColorArray(); c.resize(sl.size())
		for i in sl.size(): var q := pal[sl[i]]; q.a = ao[i]; c[i] = q
		K.append_array(c); var ix: PackedInt32Array = p.i; var j := PackedInt32Array(); j.resize(ix.size())
		for i in ix.size(): j[i] = ix[i] + o
		I.append_array(j)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_COLOR] = K; a[Mesh.ARRAY_BONES] = B; a[Mesh.ARRAY_WEIGHTS] = W; a[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); mi.mesh = m; tris = I.size() / 3

static func ventre(v: PackedVector3Array, g: float) -> PackedVector3Array:
	var r := v.duplicate()
	for i in r.size():
		var q := r[i]
		if absf(q.x) < .24: var e := exp(-pow((q.y - 1.05) / .15, 2)) * g; q.x *= 1 + e * .38; q.z = q.z * (1 + e * .45) + (e * .055 if q.z > 0 else 0.0); r[i] = q
	return r

static func d(a: float, side: float = 0.0) -> Vector3: return Vector3(side, -cos(a), sin(a))

func _pose(dt: float) -> void:
	t += dt; var b := sin(t * 1.7); var b2 := sin(t * .63 + 1.0)
	P[HP] = Vector3(0, -.006 + .003 * b, 0); P[HR] = Vector3(0, 0, .02 * b2); P[SR] = Vector3(.012 * b, 0, -.02 * b2); P[CR] = Vector3(.01 * b, .03 * b2, -.01 * b2); P[HD] = Vector3(-.01 * b, .22 * sin(t * .41) * sin(t * .23), 0)
	P[AL] = d(.04 + .02 * b, .17); P[FL] = d(.30, .06); P[AR] = d(.04 + .02 * b, -.17); P[FR] = d(.30, -.06)
	P[TL] = d(.02, .06); P[SL] = d(-.03, .03); P[TR] = d(.0, -.06); P[SHR] = d(-.05, -.03); P[FT] = Vector3.ZERO
	match etat:
		"marche":
			var k := clampf((vitesse - 1.7) / 2.8, 0, 1); phase += dt * vitesse * lerpf(3.9, 2.5, k); var s := sin(phase); var c := cos(phase); var A := lerpf(minf(.5, vitesse * .32), .85, k)
			P[HP] = Vector3(0, -.022 - .03 * k + lerpf(.018, .045, k) * cos(phase * 2.0), 0); P[HR] = Vector3(.03 + .16 * k, .10 * s, .03 * c); P[SR] = Vector3(.02, -.08 * s, -.03 * c); P[CR] = Vector3(.02, -.12 * s, 0); P[HD] = Vector3(-.05 - .14 * k, .08 * s, 0)
			var a1 := A * s + .05; var a2 := -A * s + .05; var f1 := .10 + lerpf(.95, 1.55, k) * maxf(0, c) + .15 * k; var f2 := .10 + lerpf(.95, 1.55, k) * maxf(0, -c) + .15 * k
			P[TL] = d(a1, .03); P[SL] = d(a1 - f1, .02); P[TR] = d(a2, -.03); P[SHR] = d(a2 - f2, -.02); P[FT] = Vector3(maxf(0, -s) * .5 * maxf(0, c + .3) - .22 * maxf(0, s), maxf(0, s) * .5 * maxf(0, -c + .3) - .22 * maxf(0, -s), 0)
			var e := lerpf(.32, 1.45, k); var m := lerpf(.42, .75, k); P[AL] = d(-m * s, .16); P[FL] = d(-m * s + e, .02 - .1 * k); P[AR] = d(m * s, -.16); P[FR] = d(m * s + e, -.02 + .1 * k)
		"saut":
			P[TL] = d(.75, .05); P[SL] = d(-.45, .03); P[TR] = d(.15, -.06); P[SHR] = d(-.75, -.04); P[FT] = Vector3(.4, .5, 0); P[AL] = d(.4, .75); P[FL] = d(1.1, .35); P[AR] = d(-.3, -.75); P[FR] = d(.6, -.45)
		"assis", "tabouret", "poker":
			var h := (.585 if etat != "tabouret" else .865) / taille - .94
			P[HP] = Vector3(0, h, -.05); P[HR] = Vector3(-.06, 0, 0); P[SR] = Vector3(.06 + .012 * b, 0, 0); P[CR] = Vector3(.05 + .012 * b, .06 * b2, 0)
			var th := 1.45 if etat != "tabouret" else 1.15; P[TL] = d(th, .16); P[TR] = d(th, -.16); P[SL] = d(-.05 if etat != "tabouret" else -.35, .02); P[SHR] = d(.08 if etat != "tabouret" else -.2, -.02)
			P[AL] = d(.35, .22); P[FL] = d(1.30, -.18); P[AR] = d(.35, -.22); P[FR] = d(1.30, .18); P[HD] = Vector3(.10 + .08 * sin(t * .5), .5 * sin(t * .37) * sin(t * .19), 0)
			if etat == "poker":
				var u := fmod(t, 7.0); var g := smoothstep(0., .5, u) - smoothstep(1.3, 1.9, u)
				P[SR].x += .10; P[AR] = d(lerpf(.55, 1.05, g), -.20); P[FR] = d(lerpf(1.5, 1.38, g), .22); P[AL] = d(.55, .20); P[FL] = d(1.62, -.26); P[HD].x += .12
			elif etat == "tabouret":
				var u2 := fmod(t, 9.0); var g2 := smoothstep(0., .8, u2) - smoothstep(2.2, 3.0, u2)
				P[AR] = d(lerpf(.5, .95, g2), -.25); P[FR] = d(lerpf(1.35, 2.75, g2), .28); P[HD].x -= .22 * g2
		"danse":
			var q := t * 7.4; var s2 := sin(q * .5); var bb := absf(sin(q * .5))
			P[HP] = Vector3(.055 * s2, -.075 + .05 * bb, 0); P[HR] = Vector3(.03, .28 * s2, .11 * s2); P[SR] = Vector3(.05 * bb, -.2 * s2, -.13 * s2); P[CR] = Vector3(.04, -.22 * s2, -.10 * s2); P[HD] = Vector3(.14 * bb - .05, .12 * s2, .10 * s2)
			var w := smoothstep(-.2, .2, sin(q * .125))
			P[TL] = d(.30 + .10 * s2, .16); P[SL] = d(-.38 + .10 * s2, .02); P[TR] = d(.30 - .10 * s2, -.16); P[SHR] = d(-.38 - .10 * s2, -.02)
			P[AL] = d(.5 + .3 * s2, .42).lerp(Vector3(.62, .62 + .2 * bb, .28), w); P[FL] = d(1.8 + .3 * s2, -.2).lerp(Vector3(.05 + .4 * s2, 1, .15), w); P[AR] = d(.5 - .3 * s2, -.42).lerp(Vector3(-.62, .62 + .2 * bb, .28), w); P[FR] = d(1.8 - .3 * s2, .2).lerp(Vector3(-.05 + .4 * s2, 1, .15), w)
		"coucou":
			P[AR] = Vector3(-.75, .35, .25); P[FR] = Vector3(-.12 + .42 * sin(t * 9.0), 1, .15); P[HD] = Vector3(0, 0, .1); P[CR].z = -.06
	P[HD] += Vector3(regard.y, regard.x, 0)

func animer(dt: float) -> void:
	_pose(dt); var k := 1.0 - exp(-dt * (16.0 if etat != "saut" else 11.0))
	for i in C.size(): C[i] = C[i].lerp(P[i], k)
	sk.set_bone_pose_position(0, Vector3(0, .94, 0) + C[HP]); var qh := Quaternion.from_euler(C[HR]); sk.set_bone_pose_rotation(0, qh); sk.set_bone_pose_rotation(1, Quaternion.from_euler(C[SR])); sk.set_bone_pose_rotation(2, Quaternion.from_euler(C[CR]))
	var h := Quaternion.from_euler(C[HD] * .5); sk.set_bone_pose_rotation(3, h); sk.set_bone_pose_rotation(4, h)
	for m in 4:   # bras G, bras D, jambe G, jambe D
		var j := m * 2; var a := C[AL + j].normalized(); var f := C[AL + j + 1].normalized(); var bi := 5 + (m % 2) * 3 if m < 2 else 0
		if m == 0: bi = B_ARM_L
		elif m == 1: bi = B_ARM_R
		elif m == 2: bi = B_LEG_L
		else: bi = B_LEG_R
		var qa := Quaternion(rest[j], a); var fw := qa * rest[j + 1]; var qd := Quaternion(fw, f); var ia := qa.inverse()
		sk.set_bone_pose_rotation(bi, qa); sk.set_bone_pose_rotation(bi + 1, ia * qd * qa)
		if m >= 2: sk.set_bone_pose_rotation(bi + 2, (qd * qa).inverse() * qh.inverse() * Quaternion(Vector3.RIGHT, C[FT].x if m == 2 else C[FT].y))
# ordre des os : hips spine chest neck head | armL foreL handL thighL shinL footL | armR foreR handR thighR shinR footR
const B_ARM_L := 5; const B_LEG_L := 8; const B_ARM_R := 11; const B_LEG_R := 14
