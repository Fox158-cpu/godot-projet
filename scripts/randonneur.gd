class_name Randonneur
extends CharacterBody3D
## Un membre du groupe, dessiné avec des formes simples aux couleurs du jeu d'origine.
## Le meneur est piloté au clavier (physique Jolt) ; les autres suivent sa trace.

const VITESSE := 4.6

var id := ""
var pal := {}
var pilote := false

var _corps: Node3D
var _jambes: Array[Node3D] = []
var _bras: Array[Node3D] = []
var _bulle: Label3D
var _bulle_fin := 0.0
var _phase := 0.0
var _vitesse_vue := 0.0
var _pos_prec := Vector3.ZERO
var _cap := 0.0
var _gravite: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _mats := {}


func configurer(p_id: String, p_pilote: bool) -> void:
	id = p_id
	pilote = p_pilote
	pal = Donnees.PAL[id]


func _ready() -> void:
	var forme := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.7
	forme.shape = capsule
	forme.position.y = 0.85
	add_child(forme)
	if pilote:
		collision_layer = 2      # couche « groupe », détectée par les sacs, sources, ennemis
		collision_mask = 1       # ne heurte que le décor
		floor_snap_length = 0.6
		floor_max_angle = deg_to_rad(50)
	else:
		collision_layer = 0
		collision_mask = 0
	_construire()
	_pos_prec = global_position


# ---------- déplacement ----------

func piloter(direction: Vector3, delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravite * delta
	else:
		velocity.y = -0.5
	velocity.x = direction.x * VITESSE
	velocity.z = direction.z * VITESSE
	move_and_slide()


func _process(delta: float) -> void:
	var d := global_position - _pos_prec
	d.y = 0
	var v := d.length() / maxf(delta, 0.0001)
	_vitesse_vue = lerpf(_vitesse_vue, v, clampf(delta * 10.0, 0.0, 1.0))
	if d.length() > 0.002:
		_cap = atan2(-d.x, -d.z)
	_corps.rotation.y = lerp_angle(_corps.rotation.y, _cap, clampf(delta * 10.0, 0.0, 1.0))
	_pos_prec = global_position
	# marche : jambes et bras qui balancent, léger rebond
	var amp := clampf(_vitesse_vue / VITESSE, 0.0, 1.0)
	_phase += delta * (2.0 + _vitesse_vue * 2.2)
	var s := sin(_phase) * 0.65 * amp
	_jambes[0].rotation.x = s
	_jambes[1].rotation.x = -s
	_bras[0].rotation.x = -s * 0.8
	_bras[1].rotation.x = s * 0.8
	_corps.position.y = absf(sin(_phase)) * 0.05 * amp
	if _bulle.visible and Time.get_ticks_msec() / 1000.0 > _bulle_fin:
		_bulle.visible = false


func dire(texte: String, duree := 3.4) -> void:
	_bulle.text = texte
	_bulle.visible = true
	_bulle_fin = Time.get_ticks_msec() / 1000.0 + duree


# ---------- construction du personnage ----------

func _mat(couleur: String) -> StandardMaterial3D:
	if not _mats.has(couleur):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(couleur)
		m.roughness = 0.85
		_mats[couleur] = m
	return _mats[couleur]


func _piece(maillage: Mesh, couleur: String, pos: Vector3, parent: Node3D = null, rot := Vector3.ZERO, echelle := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = maillage
	mi.material_override = _mat(couleur)
	mi.position = pos
	mi.rotation = rot
	mi.scale = echelle
	(parent if parent else _corps).add_child(mi)
	return mi


func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	return m


func _capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 12
	m.rings = 4
	return m


func _boite(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


func _cylindre(r: float, h: float, r_haut := -1.0) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r if r_haut < 0 else r_haut
	m.height = h
	m.radial_segments = 12
	return m


func _construire() -> void:
	var jl := id == "jl"
	_corps = Node3D.new()
	add_child(_corps)
	var peau: String = pal["skin"]
	var cheveux: String = pal["hair"]
	var haut: String = pal["shirt"]
	var manche: String = pal.get("sleeve", haut)

	# jambes (pivot à la hanche) ; Jean-Luc : chaussettes blanches dans les sandales
	for cote in [-1, 1]:
		var pivot := Node3D.new()
		pivot.position = Vector3(0.1 * cote, 0.82, 0)
		_corps.add_child(pivot)
		_piece(_capsule(0.085, 0.78), pal["pants"], Vector3(0, -0.36, 0), pivot)
		if jl:
			_piece(_cylindre(0.075, 0.2), pal["socks"], Vector3(0, -0.72, 0), pivot)
		_piece(_boite(0.15, 0.08, 0.26), pal["shoe"], Vector3(0, -0.8, -0.05), pivot)
		_jambes.append(pivot)

	# buste (Jean-Luc a un peu de ventre)
	_piece(_capsule(0.21 if not jl else 0.24, 0.7), haut, Vector3(0, 1.13, 0))
	if jl:
		_piece(_sphere(0.2), haut, Vector3(0, 1.03, -0.08))
		for i in 5:  # motifs de la chemise hawaïenne
			var a := i * 1.3
			_piece(_sphere(0.045), "#ffe066" if i % 2 else "#e8506a", Vector3(cos(a) * 0.2, 1.0 + i * 0.07, -0.2 + absf(sin(a)) * 0.04))

	# bras (pivot à l'épaule)
	for cote in [-1, 1]:
		var pivot := Node3D.new()
		pivot.position = Vector3(0.27 * cote, 1.4, 0)
		_corps.add_child(pivot)
		_piece(_capsule(0.065, 0.55), manche, Vector3(0, -0.26, 0), pivot)
		_piece(_sphere(0.065), peau, Vector3(0, -0.55, 0), pivot)
		_bras.append(pivot)

	# tête
	var tete := Node3D.new()
	tete.position = Vector3(0, 1.62, 0)
	_corps.add_child(tete)
	_piece(_sphere(0.165), peau, Vector3.ZERO, tete)
	var oeil: String = pal.get("eye", "#2a2a2a")
	for cote in [-1, 1]:
		_piece(_sphere(0.022), oeil, Vector3(0.06 * cote, 0.02, -0.15), tete)
	_piece(_sphere(0.03), peau, Vector3(0, -0.02, -0.165), tete)  # nez
	_cheveux(tete, cheveux)
	_barbe(tete)
	_lunettes(tete)
	_chapeau(tete)

	# sac à dos (celui de Jean-Luc est deux fois trop gros)
	if jl:
		_piece(_boite(0.46, 0.68, 0.32), pal["bag"], Vector3(0, 1.22, 0.3))
		_piece(_cylindre(0.1, 0.44), "#c9b48a", Vector3(0, 1.6, 0.3), null, Vector3(0, 0, PI / 2))  # tapis de sol
	else:
		_piece(_boite(0.34, 0.44, 0.18), pal["bag"], Vector3(0, 1.2, 0.22))
	_accessoire()

	# bulle de dialogue
	_bulle = Label3D.new()
	_bulle.position = Vector3(0, 2.25, 0)
	_bulle.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bulle.font_size = 40
	_bulle.pixel_size = 0.006
	_bulle.outline_size = 14
	_bulle.modulate = Color.WHITE
	_bulle.outline_modulate = Color(0.1, 0.08, 0.1)
	_bulle.no_depth_test = true
	_bulle.visible = false
	add_child(_bulle)


func _cheveux(tete: Node3D, c: String) -> void:
	match pal.get("style", "short"):
		"short":
			_piece(_sphere(0.175), c, Vector3(0, 0.05, 0.02), tete, Vector3.ZERO, Vector3(1, 0.75, 1))
		"curly":  # grosses boucles de Clément
			_piece(_sphere(0.18), c, Vector3(0, 0.06, 0.02), tete)
			for i in 9:
				var a := TAU * i / 9.0
				_piece(_sphere(0.085), c, Vector3(cos(a) * 0.16, 0.1 + sin(i * 2.1) * 0.03, sin(a) * 0.16 + 0.03), tete)
			_piece(_sphere(0.1), c, Vector3(0, 0.2, 0.02), tete)
		"pony":  # queue de cheval d'Élise, mèches plus claires
			_piece(_sphere(0.175), c, Vector3(0, 0.05, 0.02), tete, Vector3.ZERO, Vector3(1, 0.8, 1))
			_piece(_capsule(0.055, 0.32), pal.get("hi", c), Vector3(0, -0.06, 0.2), tete, Vector3(0.4, 0, 0))
		"bun":  # chignon de Marion
			_piece(_sphere(0.175), c, Vector3(0, 0.05, 0.02), tete, Vector3.ZERO, Vector3(1, 0.8, 1))
			_piece(_sphere(0.08), c, Vector3(0, 0.14, 0.15), tete)
		"longcurly":  # longues boucles de Margo, pointes dorées
			_piece(_sphere(0.185), c, Vector3(0, 0.05, 0.02), tete)
			for cote in [-1, 0, 1]:
				_piece(_capsule(0.07, 0.36), c, Vector3(0.12 * cote, -0.15, 0.1), tete)
				_piece(_sphere(0.07), pal.get("tip", c), Vector3(0.12 * cote, -0.33, 0.1), tete)


func _barbe(tete: Node3D) -> void:
	var b: String = pal.get("beard", "")
	if b == "":
		return
	var c: String = pal.get("beardc", pal["hair"])
	if b == "sparse":
		_piece(_sphere(0.12), c, Vector3(0, -0.08, -0.07), tete, Vector3.ZERO, Vector3(1, 0.55, 0.75))
	else:
		_piece(_sphere(0.13), c, Vector3(0, -0.09, -0.06), tete, Vector3.ZERO, Vector3(1, 0.8, 0.85))
	_piece(_sphere(0.024), "#b5524a", Vector3(0, -0.07, -0.16), tete)  # bouche


func _lunettes(tete: Node3D) -> void:
	match pal.get("glasses", ""):
		"rect":
			for cote in [-1, 1]:
				_piece(_boite(0.075, 0.045, 0.01), "#202020", Vector3(0.06 * cote, 0.02, -0.165), tete)
			_piece(_boite(0.05, 0.012, 0.01), "#202020", Vector3(0, 0.03, -0.168), tete)
		"round":
			for cote in [-1, 1]:
				_piece(_cylindre(0.042, 0.012), pal.get("lens", "#f08aa8"), Vector3(0.06 * cote, 0.02, -0.165), tete, Vector3(PI / 2, 0, 0))


func _chapeau(tete: Node3D) -> void:
	var c: String = pal.get("hatc", "#888888")
	match pal.get("hat", ""):
		"cap", "capback":
			_piece(_sphere(0.178), c, Vector3(0, 0.07, 0.01), tete, Vector3.ZERO, Vector3(1, 0.62, 1))
			var z := -0.17 if pal["hat"] == "cap" else 0.17
			_piece(_boite(0.2, 0.02, 0.14), c, Vector3(0, 0.07, z), tete)
		"beanie":
			_piece(_sphere(0.185), c, Vector3(0, 0.08, 0.01), tete, Vector3.ZERO, Vector3(1, 0.85, 1))
			_piece(_sphere(0.045), c, Vector3(0, 0.25, 0.01), tete)


func _accessoire() -> void:
	var main_d := _bras[1]
	var main_g := _bras[0]
	match pal.get("item", ""):
		"poles":  # bâtons de marche réglés au millimètre
			for m in [main_g, main_d]:
				_piece(_cylindre(0.015, 1.25), "#c0c4cc", Vector3(0, -0.95, -0.12), m, Vector3(0.25, 0, 0))
		"map":
			_piece(_boite(0.22, 0.16, 0.01), "#f4f0dc", Vector3(0, -0.6, -0.1), main_d, Vector3(-0.6, 0, 0))
		"sew":
			_piece(_cylindre(0.05, 0.07), "#e05a8a", Vector3(0, 0.12, 0.32), _corps)  # bobine sur le sac
			_piece(_cylindre(0.006, 0.12), "#e0e0e0", Vector3(0, -0.62, -0.03), main_d)
		"uke":
			_piece(_boite(0.2, 0.26, 0.06), "#c88a48", Vector3(-0.08, 1.05, -0.24), _corps, Vector3(0, 0, 0.5))
			_piece(_boite(0.035, 0.32, 0.03), "#7a5230", Vector3(0.1, 1.3, -0.24), _corps, Vector3(0, 0, 0.5))
		"mic":
			_piece(_cylindre(0.02, 0.14), "#303030", Vector3(0, -0.62, -0.04), main_d)
			_piece(_sphere(0.04), "#9a9a9a", Vector3(0, -0.53, -0.04), main_d)
