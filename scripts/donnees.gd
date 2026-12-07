extends Node
## Données du jeu reprises telles quelles de Final Randonnée 10 (index.html).
## Chargé automatiquement (autoload « Donnees »).

const ORDRE := ["baptiste", "elise", "marion", "clement", "flo", "margot"]

const JL_LOOK := "Casquette grise, lunettes rectangulaires, barbe courte poivre et sel, chemise hawaïenne, chaussettes dans les sandales. Sac deux fois trop gros."

## Personnages jouables : stats et compétences (les effets seront codés à l'étape 2, combats).
const PERSOS := {
	"baptiste": {"nom": "Baptiste", "role": "Sportif", "atk": 7, "spd": 9, "pv": 34, "pm": 12,
		"look": "Casquette bleue à l’envers, cheveux bruns, yeux bleus, barbe de trois jours, débardeur vert. Ne transpire jamais.",
		"competences": [{"n": "Porter le sac", "c": 5, "d": "3 tours : Jean-Luc encaisse 2 fois moins"}, {"n": "Coup d’épaule", "c": 6, "d": "Gros dégâts sur un ennemi"}]},
	"elise": {"nom": "Élise", "role": "Guide", "atk": 4, "spd": 11, "pv": 24, "pm": 16,
		"look": "Cheveux blond foncé attachés, polaire turquoise, carte IGN toujours à la main.",
		"competences": [{"n": "Massage de mollets", "c": 4, "d": "Jean-Luc +10 PE"}, {"n": "Lecture de carte", "c": 4, "d": "Esquive le prochain coup ennemi"}]},
	"marion": {"nom": "Marion", "role": "Couturière", "atk": 4, "spd": 10, "pv": 26, "pm": 16,
		"look": "Cheveux blond foncé tirés en chignon, veste rouge, bobine de fil sur le sac et aiguille en main. Recoud tout, même le moral.",
		"competences": [{"n": "Raccommodage", "c": 8, "d": "Jean-Luc +16 PE, soigne tous ses maux"}, {"n": "Point serré", "c": 5, "d": "Dégâts, et l’ennemi cousu sur place passe son tour"}]},
	"clement": {"nom": "Clément", "role": "Éclaireur", "atk": 6, "spd": 12, "pv": 30, "pm": 12,
		"look": "Grosses boucles brunes, barbe clairsemée, yeux bleus, bâtons de marche réglés au millimètre.",
		"competences": [{"n": "Double bâton", "c": 4, "d": "Frappe deux fois le même ennemi"}, {"n": "Raccourci", "c": 6, "d": "Contourne un petit combat (sans XP)"}]},
	"flo": {"nom": "Flo", "role": "Barde", "atk": 3, "spd": 13, "pv": 22, "pm": 18,
		"look": "Bonnet vert sur boucles noires, barbe noire, ukulélé en bandoulière. Connaît toutes les chansons.",
		"competences": [{"n": "Chanson de marche", "c": 5, "d": "3 tours : Jean-Luc +4 PE par tour"}, {"n": "Blague nulle", "c": 4, "d": "Chaque ennemi a 2 chances sur 3 de passer son tour"}]},
	"margot": {"nom": "Margo", "role": "Chanteuse", "atk": 5, "spd": 10, "pv": 26, "pm": 14,
		"look": "Longs cheveux bouclés châtains aux pointes dorées, lunettes rondes rosées, micro à la main. Chante même dans les montées.",
		"competences": [{"n": "Berceuse", "c": 4, "d": "Soigne tous ses maux, +6 PE"}, {"n": "Note suraiguë", "c": 6, "d": "Dégâts sur tous les ennemis"}]},
}

## Palette des personnages (couleurs du jeu d'origine).
const PAL := {
	"baptiste": {"skin": "#f8d9bd", "hair": "#6a4428", "style": "short", "hat": "capback", "hatc": "#2a6fd6", "eye": "#2f7fe0", "beard": "sparse", "shirt": "#2fa36b", "sleeve": "#f8d9bd", "pants": "#2b2b3a", "bag": "#7a4fd0", "shoe": "#3a3a3a"},
	"elise": {"skin": "#f6d0ac", "hair": "#a07a48", "hi": "#d6b474", "style": "pony", "shirt": "#2aa39a", "pants": "#33406b", "bag": "#f0c030", "shoe": "#4a2f1c", "item": "map"},
	"marion": {"skin": "#f2c79b", "hair": "#94703f", "style": "bun", "shirt": "#d6453d", "pants": "#3b4a6b", "bag": "#e0902a", "shoe": "#4a2f1c", "item": "sew"},
	"clement": {"skin": "#eebf95", "hair": "#5a3a20", "style": "curly", "beard": "sparse", "eye": "#2f7fe0", "shirt": "#3465c4", "pants": "#7a6a44", "bag": "#5a6a5a", "shoe": "#3a2a1c", "item": "poles"},
	"flo": {"skin": "#f4c9a4", "hair": "#1c1820", "style": "short", "hat": "beanie", "hatc": "#3c9a4a", "beard": "full", "shirt": "#f0c030", "pants": "#4a3a6a", "bag": "#2aa39a", "shoe": "#3a3a3a", "item": "uke"},
	"margot": {"skin": "#f0c6a2", "hair": "#7a4a2a", "tip": "#c08a50", "glasses": "round", "lens": "#f08aa8", "style": "longcurly", "shirt": "#8e5bd9", "pants": "#5a4632", "bag": "#e25a8a", "shoe": "#4a2f1c", "item": "mic"},
	"jl": {"skin": "#f4c9a4", "hair": "#6e5a4a", "style": "short", "hat": "cap", "hatc": "#8f949c", "beard": "full", "beardc": "#9a8a7a", "glasses": "rect", "shirt": "#f08a24", "pants": "#6b7a3a", "bag": "#3a6a8a", "shoe": "#7a5230", "socks": "#f4f0e6"},
}

const ENNEMIS := {
	"vrombe": {"n": "Vrombelame", "pv": 8, "xp": 4, "spd": 11, "atk": [{"n": "Piqûre-lame", "d": [1, 2]}, {"n": "Vrombissement strident", "d": [2, 3]}]},
	"racine": {"n": "Racine Hurlante", "pv": 14, "xp": 6, "spd": 7, "atk": [{"n": "Croche-racine", "d": [2, 3]}, {"n": "Cri déchirant", "d": [2, 4]}]},
	"guepe": {"n": "Guêpe Cuirassée", "pv": 11, "xp": 6, "spd": 11, "atk": [{"n": "Dard cuirassé", "d": [2, 3]}, {"n": "Charge en piqué", "d": [3, 4]}]},
	"marmotte": {"n": "Marmotte-Garou", "pv": 18, "xp": 8, "spd": 10, "atk": [{"n": "Coup de griffes", "d": [2, 3]}, {"n": "Vol de gourde", "d": [2, 3], "st": "soif", "p": 0.6}]},
	"roulroc": {"n": "Roulroc", "pv": 20, "xp": 10, "spd": 7, "atk": [{"n": "Roulé-boulé", "d": [3, 4], "st": "ampoule", "p": 0.4}, {"n": "Éclat de roche", "d": [3, 5]}]},
	"bouc": {"n": "Bouc Infernal", "pv": 24, "xp": 12, "spd": 8, "atk": [{"n": "Coup de cornes", "d": [3, 5]}, {"n": "Ruade enflammée", "d": [4, 5], "st": "chaud", "p": 0.4}]},
	"sylphe": {"n": "Sylphe des Bourrasques", "pv": 20, "xp": 12, "spd": 11, "atk": [{"n": "Rafale cinglante", "d": [3, 5], "st": "soif", "p": 0.4}, {"n": "Tourbillon", "d": [3, 4]}]},
	"corbeau": {"n": "Corbeau Funeste", "pv": 18, "xp": 11, "spd": 10, "atk": [{"n": "Coup de bec", "d": [3, 4]}, {"n": "Croassement moqueur", "d": [3, 5]}]},
	"spectre": {"n": "Spectre des Névés", "pv": 28, "xp": 14, "spd": 8, "atk": [{"n": "Étreinte glacée", "d": [4, 5], "st": "ampoule", "p": 0.4}, {"n": "Stalactite", "d": [4, 6]}]},
	"brume": {"n": "Brume Vorace", "pv": 24, "xp": 14, "spd": 8, "atk": [{"n": "Morsure de brume", "d": [3, 5]}, {"n": "Souffle opaque", "d": [4, 5]}]},
}

const TABLEAUX := [
	{"nom": "Sentier forestier", "theme": "foret",
		"rencontres": {"m": ["vrombe", "vrombe"], "n": ["racine", "vrombe"]},
		"boss": {"n": "Tréant Grincheux", "spd": 10, "pv": 45, "xp": 20, "atk": [{"n": "Racine sournoise", "d": [3, 4]}, {"n": "Branche basse", "d": [2, 4]}, {"n": "Croche-pied", "d": [3, 4]}]},
		"butin": [{"gourde": 1}, {"barre": 1}, {"barre": 1, "gourde": 1}, {"panse": 1}],
		"intro": ["Tableau 1 : le sentier forestier. Le chemin serpente de clairière en clairière sous les grands arbres.", "Jean-Luc : « Ah, l’odeur de la forêt ! … C’est encore loin, le sommet ? »"]},
	{"nom": "Alpage", "theme": "alpage",
		"rencontres": {"m": ["guepe", "guepe"], "n": ["marmotte", "guepe"]},
		"boss": {"n": "Hélios, Soleil de Plomb", "spd": 10, "pv": 65, "xp": 28, "atk": [{"n": "Rayon cuisant", "d": [3, 5], "st": "chaud", "p": 0.5}, {"n": "Air sec", "d": [3, 4], "st": "soif", "p": 0.5}, {"n": "Pas un coin d’ombre", "d": [3, 5]}]},
		"butin": [{"creme": 1, "barre": 1}, {"gourde": 1}, {"pom": 1}, {"gourde": 1, "barre": 1}],
		"intro": ["Tableau 2 : l’alpage. Des prés, quelques sapins, un torrent à franchir, et pas beaucoup d’ombre.", "Jean-Luc : « Quel panorama ! … Quelqu’un a vu ma casquette ? Ah, elle est sur ma tête. »"]},
	{"nom": "Pierrier", "theme": "pierrier",
		"rencontres": {"m": ["roulroc", "roulroc"], "n": ["bouc", "roulroc"]},
		"boss": {"n": "Golem du Pierrier", "spd": 9, "pv": 85, "xp": 36, "atk": [{"n": "Caillou qui roule", "d": [4, 6], "st": "ampoule", "p": 0.5}, {"n": "Éboulis instable", "d": [4, 6]}, {"n": "Gravier dans la sandale", "d": [3, 5], "st": "ampoule", "p": 0.6}]},
		"butin": [{"pom": 1}, {"panse": 1, "barre": 1}, {"gourde": 1}, {"creme": 1, "gourde": 1}],
		"intro": ["Tableau 3 : le pierrier. Chaque pas en avant en fait glisser un demi en arrière.", "Jean-Luc : « On dirait la Lune. En moins plat. »"]},
	{"nom": "Crête", "theme": "crete",
		"rencontres": {"m": ["corbeau", "sylphe"], "n": ["sylphe", "sylphe", "corbeau"]},
		"boss": {"n": "Panneau Maudit", "spd": 12, "pv": 100, "xp": 44, "atk": [{"n": "« Sommet : 5 min »", "d": [5, 7]}, {"n": "Vent de face", "d": [4, 6], "st": "soif", "p": 0.5}, {"n": "Faux plat interminable", "d": [5, 6]}]},
		"butin": [{"sauc": 1}, {"gourde": 1, "creme": 1}, {"pom": 1}, {"barre": 2}],
		"intro": ["Tableau 4 : la crête. Du vide des deux côtés, et un panneau qui annonce « Sommet : 5 min ».", "Jean-Luc : « Cinq minutes ! Je vous l’avais dit, c’est une balade. »"]},
	{"nom": "Arête sommitale", "theme": "sommet",
		"rencontres": {"m": ["spectre", "brume"], "n": ["brume", "spectre", "brume"]},
		"boss": {"n": "Titan des Cimes", "spd": 10, "pv": 130, "xp": 0, "atk": [{"n": "Mur final", "d": [6, 8]}, {"n": "Air raréfié", "d": [5, 7], "st": "soif", "p": 0.4}, {"n": "Névé glissant", "d": [5, 6], "st": "ampoule", "p": 0.4}, {"n": "Réverbération", "d": [4, 6], "st": "chaud", "p": 0.5}]},
		"butin": [{"pom": 1}, {"gourde": 1, "barre": 1}, {"sauc": 1}, {"gourde": 1}],
		"intro": ["Dernier tableau : l’arête sommitale. La croix est quelque part là-haut, derrière la neige.", "Jean-Luc : « … On ne pourrait pas dire qu’on y est allés ? »"]},
]

const STATUTS := {"soif": "Soif", "chaud": "Coup de chaud", "ampoule": "Ampoule"}

const OBJETS := {
	"gourde": {"n": "Gourde", "d": "+12 PE, soigne Soif"},
	"barre": {"n": "Barre de céréales", "d": "+8 PE"},
	"creme": {"n": "Crème solaire", "d": "Soigne Coup de chaud, +3 PE"},
	"panse": {"n": "Pansement", "d": "Soigne Ampoule, +3 PE"},
	"sauc": {"n": "Saucisson", "d": "+20 PE mais donne Soif"},
	"pom": {"n": "Pom’Pote", "d": "Remet Jean-Luc sur pied (50 % PE)"},
}

const BAVARDAGE := ["C’est encore loin ?", "On fait une petite pause ?", "Vous avez vu ce panorama ?", "J’ai un caillou dans la sandale.", "Je l’avais dit : ça monte.", "Qui a pris le saucisson ?", "Elle est pas belle, la vie ?", "On est sûrs que c’est par là ?"]
const BAVARDAGE_FATIGUE := ["Je… je gère.", "Partez devant, je vous rattrape.", "C’est mes mollets qui parlent, pas moi.", "Deux minutes. Juste deux minutes."]

const INTRO := [
	"Parking du col, 8 h 00. Le ciel est clair, les sacs sont prêts.",
	"Jean-Luc : « Quelle belle journée pour une rando ! Le sommet, c’est par là ? »",
	"Jean-Luc adore la randonnée. La randonnée l’aime un peu moins : il a 26 points d’endurance (PE). En tout.",
	"Tout ce que la montagne compte de moustiques, de cailloux et de faux plats en veut à ses mollets. À ses compagnons de le protéger.",
	"Et s’il tombe dans les pommes… il reste la Pom’Pote.",
]
