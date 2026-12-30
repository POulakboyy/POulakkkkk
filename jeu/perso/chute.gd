class_name Chute extends Node3D
## Chute physique : le corps devient dix volumes relies par des articulations, puis se releve.
const PARTIES := [["hanches", "", .0, 9.], ["poitrine", "hanches", .0, 10.], ["tete", "poitrine", .0, 5.], ["brasG", "poitrine", .055, 2.], ["avantG", "brasG", .05, 1.5], ["brasD", "poitrine", .055, 2.], ["avantD", "brasD", .05, 1.5], ["cuisseG", "hanches", .075, 3.5], ["tibiaG", "cuisseG", .06, 2.5], ["cuisseD", "hanches", .075, 3.5], ["tibiaD", "cuisseD", .06, 2.5]]
const SUITE := {"brasG": "avantG", "avantG": "mainG", "brasD": "avantD", "avantD": "mainD", "cuisseG": "tibiaG", "tibiaG": "piedG", "cuisseD": "tibiaD", "tibiaD": "piedD"}
var corps := {}; var p: Perso; var duree := 0.0; var calme := 0.0

func lancer(perso: Perso, elan: Vector3, tour := Vector3.ZERO) -> void:
	p = perso; top_level = true; var me: Dictionary = p.modele.infos.mesures; var e := p.ech
	for d: Array in PARTIES:
		var n: String = d[0]; var i: int = p.N[n]; var c := RigidBody3D.new(); var f := CollisionShape3D.new(); c.collision_layer = 8; c.collision_mask = 1 | 4 | 8; c.mass = d[3]; c.linear_damp = .15; c.angular_damp = 1.6; c.continuous_cd = true
		if n in SUITE:
			var o: Vector3 = p.R[p.N[SUITE[n]]] - p.R[i]; var k := CapsuleShape3D.new(); k.radius = d[2] * e; k.height = maxf(o.length() * e, k.radius * 2.02); f.shape = k; f.position = o * e * .5; f.quaternion = Quaternion(Vector3.UP, o.normalized())
		else:
			var b := SphereShape3D.new(); b.radius = ({"hanches": float(me.v[0]) * .74, "poitrine": float(me.p[0]) * .72, "tete": float(p.modele.infos.crane[1][0]) * .92}[n]) * e; f.shape = b; f.position = {"hanches": Vector3(0, .02, .02), "poitrine": Vector3(0, .06, 0), "tete": Vector3(0, .13, 0)}[n] * e
		c.add_child(f); add_child(c); c.global_transform = Transform3D(p.global_basis.orthonormalized() * Basis(p.Q[i]), p.monde(p.P[i])); c.linear_velocity = p.vitesse + elan * (1.25 if n in ["poitrine", "tete", "brasG", "brasD"] else .8); c.angular_velocity = tour; corps[n] = c
	for d: Array in PARTIES:
		if d[1] == "": continue
		var a: RigidBody3D = corps[d[1]]; var b: RigidBody3D = corps[d[0]]; var j := ConeTwistJoint3D.new(); add_child(j); j.global_position = b.global_position
		var axe: Vector3 = (b.global_basis * (p.R[p.N[SUITE[d[0]]]] - p.R[p.N[d[0]]])).normalized() if d[0] in SUITE else b.global_basis.y; j.global_basis = Basis(Quaternion(Vector3.RIGHT, axe)); j.node_a = a.get_path(); j.node_b = b.get_path()
		j.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, {"tete": .55, "poitrine": .45}.get(d[0], .95)); j.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, .3); a.add_collision_exception_with(b)

func suivre(dt: float) -> void:   # recopie la physique sur le squelette
	duree += dt; var inv := p.global_transform.affine_inverse(); var gi := p.global_basis.orthonormalized().inverse()
	for i in p.R.size():
		var n := p.sk.get_bone_name(i)
		if corps.has(n): var c: RigidBody3D = corps[n]; p.Q[i] = (gi * c.global_basis.orthonormalized()).get_rotation_quaternion(); p.P[i] = (inv * c.global_position) / p.ech
		elif i > 0: var j := p.pere[i]; p.Q[i] = p.Q[j] * (p.Q[p.pere[i]].inverse() * p.Q[i]).slerp(Quaternion.IDENTITY, minf(dt * 6., 1.)) if n in ["dos", "cou"] or n.begins_with("main") or n.begins_with("pied") else p.Q[j]; p.P[i] = p.P[j] + p.Q[j] * (p.R[i] - p.R[j])
	calme = calme + dt if (corps.hanches as RigidBody3D).linear_velocity.length() < .35 else 0.0

func centre() -> Vector3: return (corps.hanches as RigidBody3D).global_position
func cap() -> float: var c: RigidBody3D = corps.hanches; var d := c.global_basis.y; d = d if absf(c.global_basis.z.y) > .5 else c.global_basis.z; return atan2(-d.x, -d.z) if c.global_basis.z.y > .5 else atan2(d.x, d.z)
