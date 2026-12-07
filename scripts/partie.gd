extends Node
## État de la partie en cours (autoload « Partie ») : endurance de Jean-Luc, sac, équipe.

signal change

var tableau := 0
var equipe: Array = []          # identifiants des 4 compagnons, dans l'ordre de la file
var pv := {}                    # points de vie des compagnons
var pe := 26                    # points d'endurance de Jean-Luc
var pe_max := 26
var statuts := {"soif": false, "chaud": false, "ampoule": false}
var sac := {}
var evanouissements := 0
var pom_utilisees := 0
var sacs_ouverts := 0


func _ready() -> void:
	reinitialiser()


func reinitialiser() -> void:
	tableau = 0
	equipe = Donnees.ORDRE.slice(0, 4)
	pv.clear()
	for id in Donnees.ORDRE:
		pv[id] = Donnees.PERSOS[id]["pv"]
	pe = 26
	pe_max = 26
	statuts = {"soif": false, "chaud": false, "ampoule": false}
	sac = {"gourde": 2, "barre": 2, "creme": 1, "panse": 1, "sauc": 0, "pom": 3}
	evanouissements = 0
	pom_utilisees = 0
	sacs_ouverts = 0
	change.emit()


func fatiguer(n: int) -> void:
	pe = maxi(0, pe - n)
	change.emit()


## Rend de l'endurance à Jean-Luc ; la soif divise les soins par deux (règle d'origine).
func soigner(n: int) -> int:
	if statuts["soif"]:
		n = ceili(n / 2.0)
	pe = mini(pe_max, pe + n)
	change.emit()
	return n


func guerir(statut: String) -> void:
	statuts[statut] = false
	change.emit()


## Utilise un objet du sac sur Jean-Luc. Renvoie la phrase à afficher, ou "" si impossible.
func utiliser(cle: String) -> String:
	if sac.get(cle, 0) <= 0:
		return ""
	var n := 0
	match cle:
		"gourde":
			guerir("soif")
			n = soigner(12)
		"barre":
			n = soigner(8)
		"creme":
			guerir("chaud")
			n = soigner(3)
		"panse":
			guerir("ampoule")
			n = soigner(3)
		"sauc":
			n = soigner(20)
			statuts["soif"] = true
		_:
			return ""
	sac[cle] -= 1
	change.emit()
	return "Jean-Luc utilise : %s. +%d PE." % [Donnees.OBJETS[cle]["n"], n]


func ajouter(butin: Dictionary) -> String:
	var morceaux: Array = []
	for cle in butin:
		sac[cle] = sac.get(cle, 0) + butin[cle]
		morceaux.append("%s × %d" % [Donnees.OBJETS[cle]["n"], butin[cle]])
	change.emit()
	return ", ".join(morceaux)


## Jean-Luc s'est évanoui : une Pom'Pote le relève à 50 % s'il en reste.
func pom_pote() -> bool:
	evanouissements += 1
	if sac["pom"] <= 0:
		return false
	sac["pom"] -= 1
	pom_utilisees += 1
	statuts = {"soif": false, "chaud": false, "ampoule": false}
	pe = ceili(pe_max / 2.0)
	change.emit()
	return true
