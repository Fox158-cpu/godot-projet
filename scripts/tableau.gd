extends Node3D
## Tableau 1 : le sentier forestier, en 3D.
## Le joueur guide la file (comme dans le jeu d'origine : 4 compagnons devant, Jean-Luc en dernier).
## Chaque 9 m de marche coûte 1 PE à Jean-Luc ; sacs oubliés, sources et Pom'Pote comme dans l'original.

const ECART_FILE := 1.6     # distance entre deux marcheurs de la file
const METRES_PAR_PE := 9.0
const DECALAGE_CAMERA := Vector3(0, 12.0, 8.5)   # caméra fixe inclinée, comme dans l'original

var terrain: TerrainSentier
var hud: Hud
var camera: Camera3D
var meneur: Randonneur
var suiveurs: Array[Randonneur] = []
var jean_luc: Randonneur

var _trace := PackedVector3Array()   # positions successives du meneur (la file marche dans ses pas)
var _metres := 0.0
var _bavardage := 0.0
var _verrou := true
var _ennemis: Array = []             # [Node3D, phase] pour l'animation
var _temps := 0.0


func _ready() -> void:
	_actions_clavier()
	Partie.reinitialiser()
	_environnement()
	terrain = TerrainSentier.new()
	terrain.name = "Terrain"
	add_child(terrain)
	terrain.generer(101)
	_groupe()
	_evenements()
	hud = Hud.new()
	add_child(hud)
	hud.objet_choisi.connect(_utiliser_objet)
	_musique()
	_camera()
	await get_tree().process_frame
	var tableau: Dictionary = Donnees.TABLEAUX[0]
	var texte: Array = Donnees.INTRO.duplicate()
	texte.append_array(tableau["intro"])
	texte.append("Cap à l’est, vers la colonne de lumière. Fouillez les sacs oubliés et buvez aux sources.")
	await hud.dire(texte)
	_verrou = false


# ---------- mise en place ----------

func _actions_clavier() -> void:
	var touches := {
		"haut": [KEY_Z, KEY_W, KEY_UP], "bas": [KEY_S, KEY_DOWN],
		"gauche": [KEY_Q, KEY_A, KEY_LEFT], "droite": [KEY_D, KEY_RIGHT], "sac": [KEY_B, KEY_I],
	}
	for action in touches:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.25)
		for k in touches[action]:
			var ev := InputEventKey.new()
			ev.keycode = k
			InputMap.action_add_event(action, ev)
	var axes := {"gauche": [JOY_AXIS_LEFT_X, -1.0], "droite": [JOY_AXIS_LEFT_X, 1.0], "haut": [JOY_AXIS_LEFT_Y, -1.0], "bas": [JOY_AXIS_LEFT_Y, 1.0]}
	for action in axes:
		var j := InputEventJoypadMotion.new()
		j.axis = axes[action][0]
		j.axis_value = axes[action][1]
		InputMap.action_add_event(action, j)


func _environnement() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var ciel := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color("#5d93d6")
	mat.sky_horizon_color = Color("#c9e0f0")
	mat.ground_horizon_color = Color("#9fbf9a")
	mat.ground_bottom_color = Color("#3c5a34")
	ciel.sky_material = mat
	env.sky = ciel
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color("#bcd6e0")
	env.fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-52, -35, 0)
	soleil.light_energy = 0.8
	soleil.light_color = Color("#fff3dc")
	soleil.shadow_enabled = true
	soleil.directional_shadow_max_distance = 60.0
	add_child(soleil)


func _groupe() -> void:
	var ids: Array = Partie.equipe.duplicate()
	ids.append("jl")
	for k in ids.size():
		var r := Randonneur.new()
		r.configurer(ids[k], k == 0)
		r.name = ids[k]
		add_child(r)
		if k == 0:
			meneur = r
		else:
			suiveurs.append(r)
	jean_luc = suiveurs[suiveurs.size() - 1]
	# la file attend en ligne derrière le meneur, côté ouest
	var d := terrain.depart
	for k in 40:
		var x := d.x - 8.0 + k * 0.2
		_trace.append(terrain.au_sol(x, d.z))
	meneur.global_position = terrain.au_sol(d.x, d.z) + Vector3(0, 0.1, 0)
	_placer_suiveurs()


func _camera() -> void:
	camera = Camera3D.new()
	camera.fov = 48
	camera.far = 260
	add_child(camera)
	_suivre_camera(1.0)


func _musique() -> void:
	var flux: AudioStream = load("res://audio/t1.mp3")
	if flux is AudioStreamMP3:
		(flux as AudioStreamMP3).loop = true
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = -8
	add_child(lecteur)
	lecteur.play()


# ---------- événements du tableau ----------

func _evenements() -> void:
	for l in terrain.lieux:
		var n := _sac_oublie() if l["type"] == "C" else _source()
		n.position = l["pos"]
		add_child(n)
		_zone(n, 1.6, _sur_lieu.bind(l["type"], n))
	for m in terrain.monstres:
		var groupe: Array = Donnees.TABLEAUX[0]["rencontres"][m["type"]]
		var n := Node3D.new()
		n.position = m["pos"]
		add_child(n)
		for k in groupe.size():
			var b := _ennemi(groupe[k])
			b.position = Vector3((k - (groupe.size() - 1) / 2.0) * 1.3, 0, 0)
			n.add_child(b)
			_ennemis.append([b, randf() * TAU])
		_zone(n, 2.0, _sur_ennemis.bind(groupe, n))
	var tr := _treant()
	tr.position = terrain.boss
	tr.rotation.y = -PI / 2
	add_child(tr)
	_zone(tr, 2.6, _sur_boss.bind(tr))
	var sortie := _colonne_lumiere()
	sortie.position = terrain.sortie
	add_child(sortie)
	_zone(sortie, 2.0, _sur_sortie)


func _zone(parent: Node3D, rayon: float, rappel: Callable) -> void:
	var z := Area3D.new()
	z.collision_layer = 0
	z.collision_mask = 2
	var f := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = rayon
	f.shape = s
	f.position.y = 1.0
	z.add_child(f)
	parent.add_child(z)
	z.body_entered.connect(func(corps: Node3D):
		if corps == meneur and is_instance_valid(z) and z.monitoring:
			z.set_deferred("monitoring", false)
			rappel.call())


func _sur_lieu(type: String, noeud: Node3D) -> void:
	_verrou = true
	if type == "C":
		var butins: Array = Donnees.TABLEAUX[0]["butin"]
		var texte := Partie.ajouter(butins[Partie.sacs_ouverts % butins.size()])
		Partie.sacs_ouverts += 1
		noeud.queue_free()
		await hud.dire(["Un sac oublié par un autre randonneur ! Dedans : %s." % texte])
	else:
		Partie.guerir("soif")
		Partie.guerir("chaud")
		var n := Partie.soigner(10)
		for id in Partie.equipe:
			Partie.pv[id] = Donnees.PERSOS[id]["pv"]
		Partie.change.emit()
		noeud.get_node("Eau").visible = false
		jean_luc.dire("Aaaah, ça fait du bien !")
		await hud.dire(["Une source bien fraîche ! Jean-Luc y plonge la tête : +%d PE, plus de soif ni de coup de chaud. Le groupe récupère tous ses PV." % n])
	_verrou = false


func _sur_ennemis(groupe: Array, noeud: Node3D) -> void:
	_verrou = true
	var noms: Array = groupe.map(func(k): return Donnees.ENNEMIS[k]["n"])
	await hud.dire([
		"%s barre%s le sentier !" % [" et ".join(noms), "nt" if noms.size() > 1 else ""],
		"(Les combats en temps réel arrivent à l’étape 2.) Clément repère une sente discrète : le groupe contourne les ennemis sur la pointe des pieds.",
	])
	_retirer(noeud)
	_verrou = false


func _sur_boss(noeud: Node3D) -> void:
	_verrou = true
	var b: Dictionary = Donnees.TABLEAUX[0]["boss"]
	await hud.dire([
		"%s se dresse devant la sortie de la forêt ! (%d PV)" % [b["n"], b["pv"]],
		"Jean-Luc : « Il a l’air de mauvaise humeur, ce sapin. »",
		"(Le combat de boss arrive à l’étape 2.) Pour l’instant, le Tréant grommelle et s’écarte du chemin.",
	])
	var t := create_tween()
	t.tween_property(noeud, "position", noeud.position + Vector3(0, 0, 4.0), 1.2)
	_verrou = false


func _sur_sortie() -> void:
	_verrou = true
	await hud.dire([
		"Tableau franchi ! Jean-Luc arrive au bout de la forêt avec %d PE sur %d." % [Partie.pe, Partie.pe_max],
		"Évanouissements : %d. Pom’Pote utilisées : %d. Sacs fouillés : %d." % [Partie.evanouissements, Partie.pom_utilisees, Partie.sacs_ouverts],
		"Fin du prototype de l’étape 1. Entrée pour rejouer.",
	])
	get_tree().reload_current_scene()


func _retirer(noeud: Node3D) -> void:
	_ennemis = _ennemis.filter(func(e): return is_instance_valid(e[0]) and not noeud.is_ancestor_of(e[0]))
	var t := create_tween()
	t.tween_property(noeud, "scale", Vector3(0.01, 0.01, 0.01), 0.4)
	t.tween_callback(noeud.queue_free)


func _utiliser_objet(cle: String) -> void:
	var texte := Partie.utiliser(cle)
	hud.fermer_sac()
	if texte != "":
		_verrou = true
		await hud.dire([texte])
		_verrou = false


# ---------- boucle ----------

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("sac") and not _verrou and not hud.parle():
		if hud.sac_ouvert():
			hud.fermer_sac()
		else:
			hud.ouvrir_sac()


func _physics_process(delta: float) -> void:
	var dir := Vector3.ZERO
	if not _verrou and not hud.sac_ouvert():
		var v := Input.get_vector("gauche", "droite", "haut", "bas")
		dir = Vector3(v.x, 0, v.y)
	var avant := meneur.global_position
	meneur.piloter(dir, delta)
	var pas := Vector2(meneur.global_position.x - avant.x, meneur.global_position.z - avant.z).length()
	if pas > 0.0:
		_avancer(pas)


func _avancer(pas: float) -> void:
	var p := meneur.global_position
	if _trace.is_empty() or _trace[_trace.size() - 1].distance_to(p) > 0.2:
		_trace.append(p)
		if _trace.size() > 600:
			_trace = _trace.slice(_trace.size() - 400)
	# endurance : 1 PE tous les 9 m (2 fois plus vite avec une ampoule)
	_metres += pas * (2.0 if Partie.statuts["ampoule"] else 1.0)
	if _metres >= METRES_PAR_PE:
		_metres -= METRES_PAR_PE
		Partie.fatiguer(1)
		if Partie.pe == 0:
			_evanouissement()
	_bavardage += pas
	if _bavardage > 28.0:
		_bavardage = randf_range(0.0, 8.0)
		var fatigue := Partie.pe <= Partie.pe_max * 0.35
		jean_luc.dire((Donnees.BAVARDAGE_FATIGUE if fatigue else Donnees.BAVARDAGE).pick_random())


func _evanouissement() -> void:
	_verrou = true
	if Partie.pom_pote():
		await hud.dire([
			"Jean-Luc s’effondre dans les fougères. Plus une goutte d’endurance.",
			"Le groupe lui glisse une Pom’Pote entre les lèvres. Jean-Luc repart, vaguement vexé. (%d PE)" % Partie.pe,
		])
		_verrou = false
	else:
		await hud.dire([
			"Jean-Luc est dans les pommes et il n’y a plus une seule Pom’Pote. Le groupe le redescend sur un brancard de bâtons de marche.",
			"Le sommet attendra. Entrée pour réessayer.",
		])
		get_tree().reload_current_scene()


func _process(delta: float) -> void:
	_temps += delta
	_placer_suiveurs()
	_suivre_camera(delta)
	for e in _ennemis:
		if is_instance_valid(e[0]):
			var n: Node3D = e[0]
			n.position.y = 0.25 + sin(_temps * 3.0 + e[1]) * 0.2
			n.rotation.y = sin(_temps * 1.3 + e[1]) * 0.6


## Chaque suiveur se place sur la trace du meneur, à k × 1,6 m derrière lui.
func _placer_suiveurs() -> void:
	for k in suiveurs.size():
		var reste := ECART_FILE * (k + 1)
		var pos := meneur.global_position
		var i := _trace.size() - 1
		while i >= 0:
			var seg := pos.distance_to(_trace[i])
			if seg >= reste:
				pos = pos.lerp(_trace[i], reste / seg)
				reste = 0.0
				break
			reste -= seg
			pos = _trace[i]
			i -= 1
		var s := suiveurs[k]
		s.global_position = s.global_position.lerp(Vector3(pos.x, terrain.hauteur(pos.x, pos.z), pos.z), 0.35)


func _suivre_camera(delta: float) -> void:
	var cible := meneur.global_position + DECALAGE_CAMERA
	camera.global_position = camera.global_position.lerp(cible, clampf(delta * 4.0, 0.0, 1.0))
	camera.look_at(camera.global_position - DECALAGE_CAMERA + Vector3(0, 1.0, 0), Vector3.UP)
	terrain.regler_transparence((meneur.global_position - camera.global_position).dot(-camera.global_transform.basis.z))


# ---------- décor des événements ----------

func _mat(c: Color, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emission
	return m


func _mesh(maillage: Mesh, c: Color, pos: Vector3, parent: Node3D, echelle := Vector3.ONE, emission := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = maillage
	mi.material_override = _mat(c, emission)
	mi.position = pos
	mi.scale = echelle
	parent.add_child(mi)
	return mi


func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2
	return m


func _boite(v: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = v
	return m


func _sac_oublie() -> Node3D:
	var n := Node3D.new()
	_mesh(_boite(Vector3(0.6, 0.7, 0.4)), Color("#b04a3a"), Vector3(0, 0.35, 0), n)
	_mesh(_boite(Vector3(0.62, 0.18, 0.42)), Color("#7a2f24"), Vector3(0, 0.72, 0), n)
	_mesh(_sphere(0.08), Color("#ffe066"), Vector3(0, 1.2, 0), n, Vector3.ONE, 3.0)  # étincelle
	return n


func _source() -> Node3D:
	var n := Node3D.new()
	for k in 7:
		var a := TAU * k / 7.0
		_mesh(_sphere(0.35), Color("#8a8a88"), Vector3(cos(a) * 1.2, 0.1, sin(a) * 1.2), n, Vector3(1, 0.6, 1))
	var eau := CylinderMesh.new()
	eau.top_radius = 1.05
	eau.bottom_radius = 1.05
	eau.height = 0.08
	var mi := _mesh(eau, Color("#5ec8f0"), Vector3(0, 0.12, 0), n, Vector3.ONE, 0.6)
	mi.name = "Eau"
	return n


func _ennemi(type: String) -> Node3D:
	var n := Node3D.new()
	match type:
		"vrombe":  # moustique géant violet aux ailes claires
			_mesh(_sphere(0.28), Color("#4a3566"), Vector3(0, 0.9, 0), n)
			_mesh(_sphere(0.18), Color("#2a1e3c"), Vector3(0, 1.0, -0.3), n)
			_mesh(_sphere(0.05), Color("#ff3b3b"), Vector3(0.08, 1.05, -0.45), n, Vector3.ONE, 2.0)
			_mesh(_sphere(0.05), Color("#ff3b3b"), Vector3(-0.08, 1.05, -0.45), n, Vector3.ONE, 2.0)
			_mesh(_boite(Vector3(0.02, 0.02, 0.4)), Color("#d8d0e8"), Vector3(0, 0.95, -0.6), n)
			_mesh(_sphere(0.25), Color("#bfe8ff"), Vector3(0.35, 1.15, 0), n, Vector3(1.4, 0.15, 0.7))
			_mesh(_sphere(0.25), Color("#bfe8ff"), Vector3(-0.35, 1.15, 0), n, Vector3(1.4, 0.15, 0.7))
		"racine":  # racine noueuse avec une bouche hurlante
			for k in 4:
				var a := TAU * k / 4.0
				var c := CylinderMesh.new()
				c.top_radius = 0.05
				c.bottom_radius = 0.12
				c.height = 0.6
				var mi := _mesh(c, Color("#6a4a2a"), Vector3(cos(a) * 0.3, 0.2, sin(a) * 0.3), n)
				mi.rotation = Vector3(sin(a) * 0.9, 0, -cos(a) * 0.9)
			_mesh(_sphere(0.35), Color("#7a5530"), Vector3(0, 0.75, 0), n, Vector3(1, 1.3, 1))
			_mesh(_sphere(0.1), Color("#1a0e08"), Vector3(0, 0.72, -0.3), n, Vector3(1.2, 1.5, 0.5))
			_mesh(_sphere(0.05), Color("#ffd040"), Vector3(0.12, 0.95, -0.3), n, Vector3.ONE, 2.0)
			_mesh(_sphere(0.05), Color("#ffd040"), Vector3(-0.12, 0.95, -0.3), n, Vector3.ONE, 2.0)
	return n


func _treant() -> Node3D:
	var n := Node3D.new()
	var tronc := CylinderMesh.new()
	tronc.top_radius = 0.6
	tronc.bottom_radius = 0.9
	tronc.height = 3.6
	_mesh(tronc, Color("#5a3e28"), Vector3(0, 1.8, 0), n)
	_mesh(_sphere(2.0), Color("#3e6e30"), Vector3(0, 4.4, 0), n, Vector3(1.2, 0.9, 1.2))
	_mesh(_sphere(0.16), Color("#ffe066"), Vector3(0.3, 2.6, -0.7), n, Vector3.ONE, 2.5)
	_mesh(_sphere(0.16), Color("#ffe066"), Vector3(-0.3, 2.6, -0.7), n, Vector3.ONE, 2.5)
	_mesh(_boite(Vector3(0.7, 0.12, 0.1)), Color("#1a0e08"), Vector3(0, 2.0, -0.82), n)  # moue grincheuse
	for cote in [-1, 1]:
		var bras := CylinderMesh.new()
		bras.top_radius = 0.1
		bras.bottom_radius = 0.25
		bras.height = 2.2
		var mi := _mesh(bras, Color("#5a3e28"), Vector3(cote * 1.4, 2.6, 0), n)
		mi.rotation.z = cote * -0.9
	return n


func _colonne_lumiere() -> Node3D:
	var n := Node3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.3
	c.bottom_radius = 1.3
	c.height = 40.0
	var mi := MeshInstance3D.new()
	mi.mesh = c
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.95, 0.7, 0.35)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position.y = 20.0
	n.add_child(mi)
	var lum := OmniLight3D.new()
	lum.light_color = Color("#fff0b0")
	lum.light_energy = 2.0
	lum.omni_range = 10.0
	lum.position.y = 2.0
	n.add_child(lum)
	return n
