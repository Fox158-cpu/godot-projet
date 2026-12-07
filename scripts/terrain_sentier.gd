class_name TerrainSentier
extends Node3D
## Génère le tableau 1 : un relief tiré du bruit FastNoiseLite (intégré à Godot),
## un sentier qui relie des clairières d'ouest en est (même logique que genMap
## dans le jeu d'origine), la forêt autour, et les emplacements des événements.

const L := 241           # points de relief d'ouest en est (1 point par mètre)
const P := 81            # points du nord au sud

var hauteurs := PackedFloat32Array()
var depart := Vector3.ZERO
var sortie := Vector3.ZERO
var boss := Vector3.ZERO
var lieux: Array = []      # [{type: "C"/"F", pos: Vector3}]  sacs oubliés et sources
var monstres: Array = []   # [{type: "m"/"n", pos: Vector3}]
var sentier := PackedVector3Array()   # points du sentier principal, d'ouest en est

var _brut := PackedFloat32Array()
var _ecart := PackedFloat32Array()   # distance au bord du sentier (négatif = sur le sentier)
var _ref := PackedFloat32Array()     # hauteur du sentier le plus proche
var _genre := PackedByteArray()      # 0 forêt, 1 sentier, 2 clairière
var _rng := RandomNumberGenerator.new()
var _mats_vegetation: Array[ShaderMaterial] = []
const SHADER_VEGETATION := preload("res://scripts/vegetation.gdshader")


## Appelé à chaque image : profondeur du groupe vue de la caméra (pour le « trou » dans les arbres).
func regler_transparence(profondeur: float) -> void:
	for m in _mats_vegetation:
		m.set_shader_parameter("profondeur_joueur", profondeur)


func generer(graine: int) -> void:
	_rng.seed = graine
	_relief_brut(graine)
	var trace := _tracer()
	_creuser(trace)
	_maillage_et_collision()
	_foret(graine)
	_bordures()


func hauteur(x: float, z: float) -> float:
	x = clampf(x, 0.0, L - 1.001)
	z = clampf(z, 0.0, P - 1.001)
	var i := int(x)
	var j := int(z)
	var fx := x - i
	var fz := z - j
	var a := lerpf(hauteurs[j * L + i], hauteurs[j * L + i + 1], fx)
	var b := lerpf(hauteurs[(j + 1) * L + i], hauteurs[(j + 1) * L + i + 1], fx)
	return lerpf(a, b, fz)


func au_sol(x: float, z: float) -> Vector3:
	return Vector3(x, hauteur(x, z), z)


# ---------- relief ----------

func _relief_brut(graine: int) -> void:
	var bruit := FastNoiseLite.new()
	bruit.seed = graine
	bruit.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	bruit.frequency = 0.022
	bruit.fractal_type = FastNoiseLite.FRACTAL_FBM
	bruit.fractal_octaves = 4
	var detail := FastNoiseLite.new()
	detail.seed = graine + 7
	detail.frequency = 0.12
	_brut.resize(L * P)
	for j in P:
		for i in L:
			var bord := maxf(0.0, 10.0 - minf(j, P - 1 - j)) * 0.45  # les flancs remontent au nord et au sud
			_brut[j * L + i] = bruit.get_noise_2d(i, j) * 6.0 + detail.get_noise_2d(i, j) * 0.6 + i * 0.07 + bord


func _brut_a(x: float, z: float) -> float:
	var i := clampi(int(round(x)), 0, L - 1)
	var j := clampi(int(round(z)), 0, P - 1)
	return _brut[j * L + i]


## Construit la liste des points du sentier : [x, z, demi-largeur, hauteur].
func _tracer() -> Array:
	var noeuds: Array[Vector2] = []
	var n := 6
	for k in n:
		noeuds.append(Vector2(12 + round(k * (L - 1 - 44) / float(n - 1)), _rng.randi_range(20, P - 21)))
	var fin := Vector2(L - 1 - 10, noeuds[n - 1].y)
	var ctrl: Array[Vector2] = [noeuds[0] - Vector2(6, 0)]
	ctrl.append_array(noeuds)
	ctrl.append(fin)
	ctrl.append(fin + Vector2(6, 0))

	# sentier principal (Catmull-Rom, un point tous les 50 cm)
	var chemin: Array[Vector2] = []
	for s in range(1, ctrl.size() - 2):
		var p0 := ctrl[s - 1]
		var p1 := ctrl[s]
		var p2 := ctrl[s + 1]
		var p3 := ctrl[s + 2]
		var pas := int(ceil(p1.distance_to(p2) / 0.5))
		for t in pas:
			var u := t / float(pas)
			chemin.append(0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u * u + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u * u * u))
	chemin.append(fin)

	# hauteur du sentier lissée (moyenne glissante) pour une pente régulière
	var h_brut: Array[float] = []
	for p in chemin:
		h_brut.append(_brut_a(p.x, p.y))
	var h_lisse: Array[float] = []
	var fen := 24
	for k in chemin.size():
		var somme := 0.0
		var nb := 0
		for d in range(-fen, fen + 1):
			var q := clampi(k + d, 0, chemin.size() - 1)
			somme += h_brut[q]
			nb += 1
		h_lisse.append(somme / nb)
	var h_sentier := func(v: Vector2) -> float:
		var meilleur := 0
		var dmin := INF
		for k in range(0, chemin.size(), 4):
			var dd := chemin[k].distance_squared_to(v)
			if dd < dmin:
				dmin = dd
				meilleur = k
		return h_lisse[meilleur]

	var trace: Array = []
	for k in chemin.size():
		trace.append([chemin[k].x, chemin[k].y, 1.5, h_lisse[k]])
	# clairières
	for v in noeuds:
		trace.append([v.x, v.y, 5.5, h_sentier.call(v)])
	# impasses : sac oublié ou source, comme dans le jeu d'origine (C, F, C, C, F)
	var genres := ["C", "F", "C", "C", "F"]
	for k in range(1, n):
		var v := noeuds[k]
		var sens := 1.0 if v.y < P / 2.0 else -1.0
		var bout := Vector2(v.x + _rng.randf_range(-3, 3), v.y + sens * 9.0)
		var hv: float = h_sentier.call(v)
		for t in 18:
			var q := v.lerp(bout, t / 17.0)
			trace.append([q.x, q.y, 1.3, hv])
		trace.append([bout.x, bout.y, 2.8, hv])
		lieux.append({"type": genres[k - 1], "pos": Vector3(bout.x, hv, bout.y)})
		lieux[lieux.size() - 1]["clairiere"] = Vector3(v.x, hv, v.y)
	# ennemis au milieu des tronçons (k ≥ 1), alternés comme dans genMap
	for k in range(1, n - 1):
		var milieu := (noeuds[k] + noeuds[k + 1]) / 2.0
		var proche := chemin[0]
		for c in chemin:
			if c.distance_squared_to(milieu) < proche.distance_squared_to(milieu):
				proche = c
		monstres.append({"type": "n" if k % 2 else "m", "pos": Vector3(proche.x, 0, proche.y)})
	var b := chemin[chemin.size() - 1 - 28]
	boss = Vector3(b.x, 0, b.y)
	sortie = Vector3(fin.x, h_lisse[h_lisse.size() - 1], fin.y)
	depart = Vector3(noeuds[0].x, 0, noeuds[0].y)
	for k in range(0, chemin.size(), 4):
		sentier.append(Vector3(chemin[k].x, h_lisse[k], chemin[k].y))
	return trace


func _creuser(trace: Array) -> void:
	_ecart.resize(L * P)
	_ref.resize(L * P)
	_genre.resize(L * P)
	_ecart.fill(1000.0)
	for pt in trace:
		var x: float = pt[0]
		var z: float = pt[1]
		var w: float = pt[2]
		var r := int(ceil(w + 6.0))
		for j in range(maxi(0, int(z) - r), mini(P, int(z) + r + 2)):
			for i in range(maxi(0, int(x) - r), mini(L, int(x) + r + 2)):
				var e := Vector2(i - x, j - z).length() - w
				var idx := j * L + i
				if e < _ecart[idx]:
					_ecart[idx] = e
					_ref[idx] = pt[3]
					_genre[idx] = 1 if w < 2.0 else 2
	hauteurs.resize(L * P)
	for idx in L * P:
		var e := _ecart[idx]
		if e <= 0.0:
			hauteurs[idx] = _ref[idx]
		elif e < 6.0:
			hauteurs[idx] = lerpf(_ref[idx], _brut[idx], smoothstep(0.0, 6.0, e))
		else:
			hauteurs[idx] = _brut[idx]
			_genre[idx] = 0
	for liste in [lieux, monstres]:
		for e in liste:
			var p: Vector3 = e["pos"]
			p.y = hauteur(p.x, p.z)
			e["pos"] = p
	boss.y = hauteur(boss.x, boss.z)
	depart.y = hauteur(depart.x, depart.z)


func _couleur(idx: int, i: int, j: int) -> Color:
	var herbe := Color("#4c7436").lerp(Color("#6e9446"), 0.5 + 0.5 * sin(i * 0.31 + j * 0.17) * cos(j * 0.23))
	var e := _ecart[idx]
	if e <= 0.4:
		if _genre[idx] == 1:
			return Color("#8a6e4b").lerp(Color("#9c8058"), randf())
		return Color("#7fa356").lerp(Color("#8fb062"), randf())
	if e < 2.0:
		var bord := Color("#7a6a44") if _genre[idx] == 1 else Color("#6e9a4c")
		return bord.lerp(herbe, (e - 0.4) / 1.6)
	return herbe.darkened(0.12) if e > 8.0 else herbe


func _maillage_et_collision() -> void:
	seed(4242)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var couleurs := PackedColorArray()
	couleurs.resize(L * P)
	for j in P:
		for i in L:
			couleurs[j * L + i] = _couleur(j * L + i, i, j)
	for j in P - 1:
		for i in L - 1:
			for c in [[i, j], [i + 1, j], [i, j + 1], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var idx: int = c[1] * L + c[0]
				st.set_color(couleurs[idx])
				st.add_vertex(Vector3(c[0], hauteurs[idx], c[1]))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mi.material_override = mat
	mi.name = "Relief"
	add_child(mi)

	var sol := StaticBody3D.new()
	sol.name = "Sol"
	var forme := CollisionShape3D.new()
	var hm := HeightMapShape3D.new()
	hm.map_width = L
	hm.map_depth = P
	hm.map_data = hauteurs
	forme.shape = hm
	sol.position = Vector3((L - 1) / 2.0, 0, (P - 1) / 2.0)
	sol.add_child(forme)
	add_child(sol)


# ---------- forêt ----------

func _foret(graine: int) -> void:
	var densite := FastNoiseLite.new()
	densite.seed = graine + 3
	densite.frequency = 0.05
	var arbres: Array = []   # [pos, échelle, sapin?, teinte]
	var buissons: Array = []
	var pas := 2.7
	var z := 1.5
	while z < P - 1.5:
		var x := 1.5
		while x < L - 1.5:
			var px := x + _rng.randf_range(-1.0, 1.0)
			var pz := z + _rng.randf_range(-1.0, 1.0)
			var idx := clampi(int(pz), 0, P - 1) * L + clampi(int(px), 0, L - 1)
			var e := _ecart[idx]
			if e > 4.0 and densite.get_noise_2d(px, pz) > -0.45:
				arbres.append([au_sol(px, pz), _rng.randf_range(0.8, 1.35), densite.get_noise_2d(px * 0.5 + 99, pz * 0.5) > 0.0, _rng.randf_range(-0.08, 0.08)])
			elif e > 0.8 and e < 4.5 and _rng.randf() < 0.55:
				buissons.append([au_sol(px, pz), _rng.randf_range(0.5, 1.0)])
			x += pas
		z += pas

	var tronc := CylinderMesh.new()
	tronc.top_radius = 0.16
	tronc.bottom_radius = 0.26
	tronc.height = 3.0
	tronc.radial_segments = 7
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.6
	cone.height = 4.2
	cone.radial_segments = 8
	var boule := SphereMesh.new()
	boule.radius = 1.7
	boule.height = 3.0
	boule.radial_segments = 10
	boule.rings = 6

	var mm_tronc := _multimesh(tronc, arbres.size(), false)
	var sapins: Array = arbres.filter(func(a): return a[2])
	var feuillus: Array = arbres.filter(func(a): return not a[2])
	var mm_cone := _multimesh(cone, sapins.size() * 2, true)
	var mm_boule := _multimesh(boule, feuillus.size(), true)
	var corps := StaticBody3D.new()
	corps.name = "Troncs"
	add_child(corps)
	for k in arbres.size():
		var a: Array = arbres[k]
		var p: Vector3 = a[0]
		var s: float = a[1]
		mm_tronc.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(s, s, s)), p + Vector3(0, 1.5 * s, 0)))
		var forme := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.32 * s
		cyl.height = 3.0
		forme.shape = cyl
		forme.position = p + Vector3(0, 1.4, 0)
		corps.add_child(forme)
	for k in sapins.size():
		var a: Array = sapins[k]
		var p: Vector3 = a[0]
		var s: float = a[1]
		var teinte := Color("#2f5a34").lightened(0.1 + a[3])
		mm_cone.multimesh.set_instance_transform(2 * k, Transform3D(Basis.from_scale(Vector3(s, s, s)), p + Vector3(0, 3.4 * s, 0)))
		mm_cone.multimesh.set_instance_color(2 * k, teinte)
		mm_cone.multimesh.set_instance_transform(2 * k + 1, Transform3D(Basis.from_scale(Vector3(s * 0.7, s * 0.7, s * 0.7)), p + Vector3(0, 5.2 * s, 0)))
		mm_cone.multimesh.set_instance_color(2 * k + 1, teinte.lightened(0.08))
	for k in feuillus.size():
		var a: Array = feuillus[k]
		var p: Vector3 = a[0]
		var s: float = a[1]
		mm_boule.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(s, s, s)), p + Vector3(0, 4.0 * s, 0)))
		mm_boule.multimesh.set_instance_color(k, Color("#4f8a3a").lightened(0.05 + a[3]))
	mm_tronc.material_override = _mat_vegetation(Color("#5a3e28"), false)

	var bosquet := SphereMesh.new()
	bosquet.radius = 0.55
	bosquet.height = 0.8
	bosquet.radial_segments = 8
	bosquet.rings = 4
	var mm_b := _multimesh(bosquet, buissons.size(), true)
	for k in buissons.size():
		var b: Array = buissons[k]
		var s: float = b[1]
		mm_b.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(s * 1.3, s, s * 1.3)), b[0] + Vector3(0, 0.2 * s, 0)))
		mm_b.multimesh.set_instance_color(k, Color("#3f7a34").lightened(_rng.randf_range(0.0, 0.18)))


func _multimesh(m: Mesh, n: int, couleurs: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = couleurs
	mm.mesh = m
	mm.instance_count = n
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if couleurs:
		mmi.material_override = _mat_vegetation(Color.WHITE, true)
	add_child(mmi)
	return mmi


func _mat_vegetation(c: Color, par_instance: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_VEGETATION
	m.set_shader_parameter("teinte", c)
	m.set_shader_parameter("couleur_instance", par_instance)
	_mats_vegetation.append(m)
	return m


func _bordures() -> void:
	var corps := StaticBody3D.new()
	corps.name = "Bordures"
	add_child(corps)
	for b in [[Vector3(-0.5, 10, P / 2.0), Vector3(1, 60, P)], [Vector3(L - 0.5, 10, P / 2.0), Vector3(1, 60, P)],
			[Vector3(L / 2.0, 10, -0.5), Vector3(L, 60, 1)], [Vector3(L / 2.0, 10, P - 0.5), Vector3(L, 60, 1)]]:
		var forme := CollisionShape3D.new()
		var boite := BoxShape3D.new()
		boite.size = b[1]
		forme.shape = boite
		forme.position = b[0]
		corps.add_child(forme)
