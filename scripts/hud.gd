class_name Hud
extends CanvasLayer
## Interface : endurance de Jean-Luc, équipe, sac, boîte de dialogue.

signal suite
signal objet_choisi(cle: String)

var _pe_barre: ProgressBar
var _pe_texte: Label
var _statuts: Label
var _equipe: Label
var _sac_resume: Label
var _dialogue: PanelContainer
var _dialogue_texte: Label
var _sac: PanelContainer
var _sac_centre: CenterContainer
var _sac_liste: VBoxContainer
var _aide: Label


func _ready() -> void:
	layer = 10
	var racine := Control.new()
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(racine)

	# --- Jean-Luc et l'équipe (en haut à gauche)
	var bloc := _panneau(racine)
	bloc.position = Vector2(16, 16)
	var v := VBoxContainer.new()
	bloc.add_child(v)
	var titre := _label("Jean-Luc", 22)
	titre.add_theme_color_override("font_color", Color("#ffd27a"))
	v.add_child(titre)
	_pe_barre = ProgressBar.new()
	_pe_barre.custom_minimum_size = Vector2(240, 18)
	_pe_barre.show_percentage = false
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(0.15, 0.12, 0.12)
	var plein := StyleBoxFlat.new()
	plein.bg_color = Color("#f08a24")
	_pe_barre.add_theme_stylebox_override("background", fond)
	_pe_barre.add_theme_stylebox_override("fill", plein)
	v.add_child(_pe_barre)
	_pe_texte = _label("", 16)
	v.add_child(_pe_texte)
	_statuts = _label("", 15)
	_statuts.add_theme_color_override("font_color", Color("#ff9a9a"))
	v.add_child(_statuts)
	_equipe = _label("", 15)
	v.add_child(_equipe)

	# --- sac (en haut à droite)
	var bloc2 := _panneau(racine)
	bloc2.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bloc2.offset_left = -320
	bloc2.offset_right = -16
	bloc2.offset_top = 16
	var v2 := VBoxContainer.new()
	bloc2.add_child(v2)
	var t2 := _label("Tableau 1 : Sentier forestier", 18)
	t2.add_theme_color_override("font_color", Color("#bfe39a"))
	v2.add_child(t2)
	_sac_resume = _label("", 15)
	v2.add_child(_sac_resume)

	# --- aide (en bas à gauche)
	_aide = _label("ZQSD / flèches : marcher   ·   B : sac   ·   Entrée : continuer", 14)
	_aide.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_aide.offset_left = 16
	_aide.offset_top = -34
	_aide.add_theme_color_override("font_outline_color", Color.BLACK)
	_aide.add_theme_constant_override("outline_size", 6)
	racine.add_child(_aide)

	# --- boîte de dialogue (en bas)
	_dialogue = _panneau(racine)
	_dialogue.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_dialogue.offset_left = 200
	_dialogue.offset_right = -200
	_dialogue.offset_top = -190
	_dialogue.offset_bottom = -48
	_dialogue_texte = _label("", 21)
	_dialogue_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_texte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v3 := VBoxContainer.new()
	v3.add_child(_dialogue_texte)
	var fleche := _label("▶ Entrée", 14)
	fleche.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fleche.add_theme_color_override("font_color", Color("#ffd27a"))
	v3.add_child(fleche)
	_dialogue.add_child(v3)
	_dialogue.visible = false

	# --- sac ouvert (au centre)
	_sac_centre = CenterContainer.new()
	_sac_centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sac_centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(_sac_centre)
	_sac = _panneau(_sac_centre)
	_sac.custom_minimum_size = Vector2(520, 0)
	_sac_liste = VBoxContainer.new()
	_sac.add_child(_sac_liste)
	_sac.visible = false

	Partie.change.connect(rafraichir)
	rafraichir()


func _panneau(parent: Control) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.06, 0.07, 0.12, 0.82)
	s.border_color = Color(0.85, 0.85, 0.95, 0.9)
	s.set_border_width_all(2)
	s.set_corner_radius_all(8)
	s.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", s)
	parent.add_child(p)
	return p


func _label(texte: String, taille: int) -> Label:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_size_override("font_size", taille)
	return l


func rafraichir() -> void:
	_pe_barre.max_value = Partie.pe_max
	_pe_barre.value = Partie.pe
	_pe_texte.text = "Endurance : %d / %d PE   ·   Pom’Pote : %d" % [Partie.pe, Partie.pe_max, Partie.sac["pom"]]
	var maux: Array = []
	for s in Partie.statuts:
		if Partie.statuts[s]:
			maux.append(Donnees.STATUTS[s])
	_statuts.text = ", ".join(maux)
	_statuts.visible = not maux.is_empty()
	var lignes: Array = []
	for id in Partie.equipe:
		var p: Dictionary = Donnees.PERSOS[id]
		lignes.append("%s (%s)  PV %d/%d" % [p["nom"], p["role"], Partie.pv[id], p["pv"]])
	_equipe.text = "\n".join(lignes)
	var objets: Array = []
	for cle in ["gourde", "barre", "creme", "panse", "sauc"]:
		if Partie.sac[cle] > 0:
			objets.append("%s × %d" % [Donnees.OBJETS[cle]["n"], Partie.sac[cle]])
	_sac_resume.text = "\n".join(objets) if objets else "Sac vide"


# ---------- dialogue ----------

func parle() -> bool:
	return _dialogue.visible


func dire(lignes: Array) -> void:
	_dialogue.visible = true
	for l in lignes:
		_dialogue_texte.text = l
		await suite
	_dialogue.visible = false


func _unhandled_input(e: InputEvent) -> void:
	if _dialogue.visible:
		var ok: bool = e.is_action_pressed("ui_accept") or (e is InputEventMouseButton and e.pressed)
		if ok:
			get_viewport().set_input_as_handled()
			suite.emit()
	elif _sac.visible and e.is_action_pressed("ui_cancel"):
		fermer_sac()
		get_viewport().set_input_as_handled()


# ---------- sac ----------

func sac_ouvert() -> bool:
	return _sac.visible


func ouvrir_sac() -> void:
	for c in _sac_liste.get_children():
		c.queue_free()
	var titre := _label("Sac de Jean-Luc", 20)
	titre.add_theme_color_override("font_color", Color("#ffd27a"))
	_sac_liste.add_child(titre)
	var premier: Button = null
	for cle in ["gourde", "barre", "creme", "panse", "sauc", "pom"]:
		var b := Button.new()
		b.text = "%s × %d — %s" % [Donnees.OBJETS[cle]["n"], Partie.sac[cle], Donnees.OBJETS[cle]["d"]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = Partie.sac[cle] <= 0 or cle == "pom"
		if cle == "pom":
			b.tooltip_text = "Utilisée automatiquement si Jean-Luc s’évanouit"
		b.pressed.connect(func(): objet_choisi.emit(cle))
		_sac_liste.add_child(b)
		if premier == null and not b.disabled:
			premier = b
	var fermer := Button.new()
	fermer.text = "Fermer (Échap)"
	fermer.pressed.connect(fermer_sac)
	_sac_liste.add_child(fermer)
	_sac.visible = true
	(premier if premier else fermer).grab_focus()


func fermer_sac() -> void:
	_sac.visible = false
