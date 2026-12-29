class_name Passant extends Pote
## Quelqu'un du quartier. A pied, il suit le trottoir a l'heure commune ; en voiture, c'est l'engin qui le porte.
var trafic: Trafic; var num := 0; var d := {}; var fache := 0.; var dit := -1; var _arret := 0.; var _loin := false
func _init(t: Trafic, i: int, q: Dictionary) -> void: super(q.e, q.t, q.c); trafic = t; num = i; d = q
func _ready() -> void: super(); mains = Mains.new(self, trafic.jeu.fumee); add_child(mains); mains.auto = true; p.qualite(Reglages.niveau()); if d.has("ou"): collision_mask = 0; p.pente = Callable()
var _recale := false   # la rue s'est figee pendant que j'etais chez un ami : il reprend la ou l'horloge commune le met
func _notification(w: int) -> void: if w == NOTIFICATION_ENABLED: _recale = true
func but(plus := 0.) -> Vector3: return Trafic.point(d.s + d.sens * (Reseau.horloge() * .001 * d.v + plus), d.get("cote", 5.))
func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d(); var c := cam.global_position if cam != null else Vector3.ZERO; var l := c.distance_to(global_position); _loin = l > 70. or absf(c.x) < 8. and absf(c.z) < 5. and trafic.jeu.quartier.ouvert < .02
	if _loin and p.chute == null: p.visible = false; if monture != null: p.global_transform = monture.pieds(place, self).orthonormalized()
	if _loin and p.chute == null: return
	if not p.visible: p.visible = true; p._rendre()
	regarde = _proche(); super(dt)
func _proche() -> Marcheur:
	var m := 1e9; var r: Marcheur = trafic.jeu.joueur; for g in trafic._joueurs(): var q := g.global_position.distance_squared_to(global_position); if q < m: m = q; r = g
	return r
func _physics_process(dt: float) -> void:
	mene = Vector3.ZERO; _arret -= dt
	if d.has("ou"): global_position = d.ou; cap = d.cap; velocity = Vector3.ZERO; p.vitesse = Vector3.ZERO; p.au_sol = true; return
	if monture != null or p.chute != null or poste != null: super(dt); return
	if d.has("engin"):   # a pied, faute de voiture : il rage sur le bord de la route
		fache += dt; if fache > 3. and int(fache * 60.) % 420 == 0 and p.geste == 0 and not _loin: p.gesticuler([8, 9, 14, 4].pick_random()); Son.bruit("voix_" + p.espece, p.levres(), .8)
		var v: Vector3 = trafic.jeu.garage.engins[d.engin].global_position - global_position; v.y = 0; if v.length() > .5: cap = lerp_angle(cap, atan2(v.x, v.z), 1. - exp(-dt * 5.))
		var s := Trafic.ou_sur(global_position); var bord := Trafic.point(s, 4.4 if absf(global_position.z - Trafic.CZ) > absf(Trafic.point(s).z - Trafic.CZ) else -4.4) - global_position; bord.y = 0; if bord.length() > .5 and fache > 1.: mene = bord.normalized() * .8
		super(dt); return
	var b := but(1.2); var v := b - global_position; v.y = 0
	if _recale:
		_recale = false; if v.length() > 2.5: aller(Transform3D(Basis(Vector3.UP, atan2(v.x, v.z)), but() + Vector3(0, .05, 0))); return
	if _arret > 0.: cap = lerp_angle(cap, atan2(regarde.global_position.x - global_position.x, regarde.global_position.z - global_position.z), 1. - exp(-dt * 6.)) if regarde != null else cap; super(dt); return
	if v.length() > 9. and (_loin or v.length() > 40.): aller(Transform3D(Basis(Vector3.UP, atan2(v.x, v.z)), but() + Vector3(0, .05, 0))); return
	courir = v.length() > 5.; mene = _contourner(v.normalized()) * clampf(v.length() * .62, 0., 1.); super(dt)
