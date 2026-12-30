class_name Invite extends Marcheur
## Le personnage d'un ami : on recoit 25 fois par seconde ou il est et ce qu'il fait, et on le rejoue avec un dixieme de seconde de retard, sans a-coups.
const TAILLE := 42; const RETARD := 110.
var id := 0; var nom := ""; var mains: Mains; var parle := 0.0; var geste := 0; var _e: Array[Dictionary] = []; var _base := INF; var _t := 0.0; var _ecart := Vector3.ZERO; var _chu := 0.0; var queue: Node3D = null; var _dernier := {}

static func decrire(j: Jeu) -> PackedByteArray:
	var q := j.joueur; var m := j.mains; var b := PackedByteArray(); b.resize(TAILLE); b.encode_u32(0, Time.get_ticks_msec() & 0xFFFFFFFF); var o := q.p.chute.centre() if q.p.chute != null else q.p.global_position; o = Voyage.carte(o); b.encode_u8(41, Voyage.k); b.encode_float(4, o.x); b.encode_float(8, o.y); b.encode_float(12, o.z); b.encode_half(16, wrapf(q.cap, -PI, PI)); var v := q.p.vitesse; b.encode_half(18, v.x); b.encode_half(20, v.y); b.encode_half(22, v.z)
	b.encode_half(24, wrapf(j.angle if j.au_billard else q.lacet, -PI, PI)); b.encode_half(26, j.tir if j.au_billard else q.tangage); var f := 0; var x := [q.p.au_sol, q.dans_eau, q.accroupir, q.courir, q.p.chute != null, m.verre != null, m.fume != null, m.cigare, m.t_boire >= 0. and m.t_boire < 1., m.t_fume >= 0. and m.t_fume < 1., j.au_billard, j.au_billard and not j.billard.bouge, false]
	for i in x.size(): if x[i]: f |= 1 << i
	b.encode_u16(28, f); b.encode_s8(30, j.sieges.find(q.siege) if q.siege != null else -1); b.encode_u8(31, clampi(int(m.niveau * 200.), 0, 200)); b.encode_u8(32, q.p.code_geste()); b.encode_u8(33, j.porte); var c := Boisson.coder(m.bois) if m.verre != null else PackedByteArray(); for i in c.size(): b[34 + i] = c[i]
	return b

func _init(i: int, d: Dictionary) -> void: super(d.animal, d.pieces, d.teintes); id = i; nom = d.nom; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func recevoir(b: PackedByteArray) -> void:
	var o := Vector3(b.decode_float(4), b.decode_float(8), b.decode_float(12)); var v := Vector3(b.decode_half(18), b.decode_half(20), b.decode_half(22)); if not o.is_finite() or not v.is_finite() or o.length() > Voyage.BORD: return
	var t := float(b.decode_u32(0)); var ici_ := float(Time.get_ticks_msec()); _base = ici_ - t if _base == INF or absf(ici_ - t - _base) > 1500. else minf(_base + .15, ici_ - t); if not _e.is_empty() and t <= _e[-1].t: return
	_e.append({"t": t, "o": o, "v": v, "cap": b.decode_half(16), "l": b.decode_half(24), "k": b.decode_half(26), "f": b.decode_u16(28), "s": b.decode_s8(30), "n": b.decode_u8(31) / 200., "g": b.decode_u8(32), "p": b.decode_u8(33), "b": b.slice(34, 41), "m": b.decode_u8(41)}); if _e.size() > 30: _e.pop_front()

func siege_hote() -> int: return _e[-1].s if not _e.is_empty() and _e[-1].m == 0 else -1   # ou il est assis chez l'hote, meme si je n'y suis pas
func baigne() -> bool: return not _e.is_empty() and int(_e[-1].f) & 2 != 0
func pousse(v: Vector3, fort := false) -> void: p.bousculer(v); Reseau.ici.bouscule.rpc_id(id, v, fort, false)   # c'est sa machine qui decide s'il tombe
func _physics_process(dt: float) -> void: if p.chute != null: _au_tapis(dt)

func _process(dt: float) -> void:
	if _e.is_empty(): super(dt); return
	_t = float(Time.get_ticks_msec()) - _base - RETARD; while _e.size() > 2 and _e[1].t <= _t: _e.pop_front()
	var a := _e[0]; var b: Dictionary = _e[1] if _e.size() > 1 else a; var u := clampf((_t - a.t) / maxf(b.t - a.t, 1.), 0., 1.) if b != a else 0.; var o: Vector3 = (a.o as Vector3).lerp(b.o, u); var v: Vector3 = (a.v as Vector3).lerp(b.v, u)
	if _t > b.t: o += v * minf((_t - b.t) * .001, .18)   # paquet perdu : il continue sur sa lancee
	if (a.o as Vector3).distance_to(b.o) > 2.5: o = b.o
	o = Voyage.ici(o); var meme: bool = b.m == Voyage.k; var f: int = b.f; var bit := func(i: int) -> bool: return f & 1 << i != 0
	var l := lerp_angle(a.l, b.l, u); var k := lerpf(a.k, b.k, u); var billard: bool = bit.call(10) and meme; if b.g != geste: geste = b.g; _geste(b.g & 31)
	# par terre : la physique est rejouee ici, puis on rejoint sa vraie place en douceur
	if bit.call(4):
		_chu = .4; if p.chute == null: p.tomber(v * .5 + Vector3(0, 1.2, 0), v.cross(Vector3.UP) * -.6)
		if p.chute != null: p.chute.calme = 0.; p.chute.duree = minf(p.chute.duree, 1.)   # c'est lui qui dit quand il se releve
	elif p.chute != null: _chu -= dt; if _chu < 0.: p.chute.calme = 1.; p.chute.duree = maxf(p.chute.duree, 1.3)
	if p.chute != null:
		var h: RigidBody3D = p.chute.corps.hanches; var e := o - h.global_position; if bit.call(4) and e.length() > .15: h.linear_velocity += e.limit_length(1.) * dt * 9.
		_ecart = global_position - o; super(dt); return
	var s: int = b.s; var jeu := Reseau.ici.jeu
	if monture != null:   # en voiture, c'est l'engin qui dit ou il est
		global_position = monture.siege(place).origin; _ecart = Vector3.ZERO; p.parole = parle; p.regard = p.global_position + Vector3(0, p.R[p.N.tete].y * p.ech + .12, 0) - (Basis(Vector3.UP, l) * Basis(Vector3.RIGHT, k)).z * 5.; _mains(b, bit); super(dt); return
	if s >= 0 and s < jeu.sieges.size() and meme:
		if siege == null or siege != jeu.sieges[s]: asseoir(jeu.sieges[s])
	elif siege != null: siege = null; p.assise = null; forme.disabled = false; _ecart = global_position - o
	_ecart = _ecart * exp(-dt * 7.) if _ecart.length() < 3. else Vector3.ZERO; var d: bool = bit.call(1) and meme; if d and not dans_eau: plouf.emit(Vector3(o.x, EAU, o.z), clampf(-v.y * .22 + .3, .3, 1.6))
	dans_eau = d; courir = bit.call(3); accroupir = bit.call(2); velocity = v; envie = v.normalized() if v.length() > .2 else Vector3.ZERO; var sol: bool = bit.call(0)
	if siege == null: global_position = o + _ecart; cap = lerp_angle(a.cap, b.cap, u)
	if sol and not p.au_sol and p.vitesse.y < -2.: p.atterrir(-p.vitesse.y); pas.emit(o, clampf(-p.vitesse.y / 8., .3, 1.))
	p.au_sol = sol or siege != null; p.vitesse = v if siege == null else Vector3.ZERO; p.accroupi = lerpf(p.accroupi, 1. if accroupir else 0., 1. - exp(-dt * 9.)) if not billard else p.accroupi; p.nage = move_toward(p.nage, (1. if v.length() > .3 else .35) if d else 0., dt * 3.); p.parole = parle
	var ba := Basis(Vector3.UP, l) * Basis(Vector3.RIGHT, k); if not billard: p.regard = p.global_position + Vector3(0, p.R[p.N.tete].y * p.ech + .12, 0) - ba.z * 5.; _cotoyer_doux(dt)
	_mains(b, bit)
	if billard:
		if queue == null: queue = Objets.queue(); jeu.add_child(queue)
		jeu.poser_billard(self, queue, l, k, bit.call(11), dt)
	elif queue != null: queue.queue_free(); queue = null; p.buts = {"G": null, "D": null}
	super(dt)
func _geste(n: int) -> void:
	if n == 0: p.geste = 0; p._rendre()
	else: p.geste = 0; p.gesticuler(n)
func _cotoyer_doux(dt: float) -> void:   # il s'efface d'epaule quand on le frole, meme s'il est mene de loin
	var gene := Vector3.ZERO
	for g: Marcheur in get_tree().get_nodes_in_group("gens"):
		if g == self or g.collision_layer == 0 or g.p.chute != null: continue
		var d := g.global_position - global_position; d.y = 0; var n := d.normalized(); var e := d.length() - rayon(n) - g.rayon(-n); if e < .22: gene -= n * smoothstep(.22, -.02, e)
	p.gene = p.gene.lerp(gene.limit_length(1.), 1. - exp(-dt * 7.))
func _mains(b: Dictionary, bit: Callable) -> void:   # on compare avec ce qu'il tient chez lui : rien ne peut rester decale
	if bit.call(5) and (mains.verre == null or b.b != Boisson.coder(mains.bois)): mains.servir(Boisson.lire(b.b))
	elif not bit.call(5) and mains.verre != null: mains.poser()
	if bit.call(6) != (mains.fume != null): mains.allumer(bit.call(7))
	if mains.verre != null and mains.t_boire < 0. and absf(mains.niveau - b.n) > .03: mains.niveau = b.n; mains._niveau()
	if bit.call(8) and not _dernier.get("boit", false): mains.boire()
	if bit.call(9) and not _dernier.get("tire", false) and mains.t_fume < 0.: mains.tirer()
	_dernier = {"boit": bit.call(8), "tire": bit.call(9)}
func _exit_tree() -> void: if queue != null: queue.queue_free(); queue = null
