class_name MutationsDonnees
extends RefCounted
## La table des mutations de `test_donnees.gd` : chaque donnée invalide, avec le fichier et le champ
## que le message de `Donnees.valider` doit nommer. Une entrée : `[nom, fichier, chemin, nouvelle
## valeur (ou SUP pour supprimer la clé), champ attendu]`.

## Valeur de mutation : supprimer la clé (StringName, donc distinct de tout texte du fichier).
const SUP := &"__supprimer__"
const PALIERS_NON_TRIES: Array = [
	{"manche": 1, "valeur": 20}, {"manche": 9, "valeur": 30}, {"manche": 6, "valeur": 40}
]
const PALIERS_DUPLIQUES: Array = [{"manche": 1, "valeur": 1.0}, {"manche": 1, "valeur": 1.5}]


static func table() -> Array[Array]:
	var table: Array[Array] = []
	table.append_array(_partie())
	table.append_array(_economie_difficulte())
	table.append_array(_efficacite_boutique())
	table.append_array(_armes())
	table.append_array(_ameliorations())
	table.append_array(_ennemis())
	return table


static func _partie() -> Array[Array]:
	var f := "partie.json"
	return [
		["partie : mana_max manquant", f, ["tour", "mana_max"], SUP, "mana_max"],
		["partie : mana_max négatif", f, ["tour", "mana_max"], -1, "mana_max"],
		["partie : mana_regen manquant", f, ["tour", "mana_regen"], SUP, "mana_regen"],
		["partie : mana_regen négatif", f, ["tour", "mana_regen"], -0.5, "mana_regen"],
		[
			"partie : plafond du siphon manquant",
			f,
			["tour", "siphon_mana_max_par_s"],
			SUP,
			"siphon_mana_max_par_s"
		],
		[
			"partie : plafond du siphon nul",
			f,
			["tour", "siphon_mana_max_par_s"],
			0,
			"siphon_mana_max_par_s"
		],
		[
			"partie : coût de la mana manquant",
			f,
			["tour", "mana_cout_par_pv"],
			SUP,
			"mana_cout_par_pv"
		],
		[
			"partie : coût de la mana sous 1",
			f,
			["tour", "mana_cout_par_pv"],
			0.5,
			"mana_cout_par_pv"
		],
		["partie : vagues manquant", f, ["vagues"], SUP, "vagues"],
		[
			"partie : part_majoritaire nulle",
			f,
			["vagues", "part_majoritaire"],
			0.0,
			"part_majoritaire"
		],
		[
			"partie : part_majoritaire > 1",
			f,
			["vagues", "part_majoritaire"],
			1.2,
			"part_majoritaire"
		],
		["partie : familles_min nul", f, ["vagues", "familles_min"], 0, "familles_min"],
		["partie : familles_max > 3", f, ["vagues", "familles_max"], 4, "familles_max"],
		["partie : familles_max < familles_min", f, ["vagues", "familles_max"], 1, "familles_max"],
		[
			"partie : hz_arene_regardee manquant",
			f,
			["reseau", "hz_arene_regardee"],
			SUP,
			"hz_arene_regardee"
		],
		["partie : hz_min_regardee nul", f, ["reseau", "hz_min_regardee"], 0, "hz_min_regardee"],
		[
			"partie : hz_min_regardee > hz_arene_regardee",
			f,
			["reseau", "hz_min_regardee"],
			9,
			"hz_min_regardee"
		],
		["partie : champ manquant", f, ["rayon_spawn"], SUP, "rayon_spawn"],
		["partie : nombre en chaîne", f, ["preparation_s"], "30", "preparation_s"],
		["partie : NaN", f, ["pas_s"], NAN, "pas_s"],
		["partie : infini", f, ["rayon_spawn"], INF, "rayon_spawn"],
		[
			"partie : moins l'infini",
			f,
			["spawn_baisse_par_manche"],
			-INF,
			"spawn_baisse_par_manche"
		],
		["partie : fraction pour un entier", f, ["manche_boss"], 31.5, "manche_boss"],
		["partie : pas nul", f, ["pas_s"], 0.0, "pas_s"],
		["partie : sous-objet manquant", f, ["tour", "pv"], SUP, "tour.pv"],
		["partie : sous-objet mal typé", f, ["tour"], [], "tour"],
		["partie : vitesses vides", f, ["vitesses_partie"], [], "vitesses_partie"],
		["partie : vitesse en chaîne", f, ["vitesses_partie", 1], "0.66", "vitesses_partie"],
		["partie : plancher > départ", f, ["spawn_plancher"], 5.0, "spawn_plancher"],
		["partie : plafond de givre > 1", f, ["givre", "plafond"], 1.2, "givre.plafond"],
		[
			"partie : budget réseau manquant",
			f,
			["reseau", "budget_octets_s"],
			SUP,
			"budget_octets_s"
		],
		["partie : budget réseau nul", f, ["reseau", "budget_octets_s"], 0, "budget_octets_s"],
		["partie : budget réseau négatif", f, ["reseau", "budget_octets_s"], -1, "budget_octets_s"],
		[
			"partie : budget réseau en chaîne",
			f,
			["reseau", "budget_octets_s"],
			"50000",
			"budget_octets_s"
		],
		[
			"partie : budget réseau fractionnaire",
			f,
			["reseau", "budget_octets_s"],
			500.5,
			"budget_octets_s"
		],
		["partie : hz_min manquant", f, ["reseau", "hz_min"], SUP, "hz_min"],
		["partie : hz_min nul", f, ["reseau", "hz_min"], 0, "hz_min"],
		["partie : hz_min en chaîne", f, ["reseau", "hz_min"], "5", "hz_min"],
		["partie : hz_min > hz_arene", f, ["reseau", "hz_min"], 16, "hz_min"],
		["partie : convoi sans manche", f, ["convoi", "manches"], [], "convoi.manches"],
		["partie : convoi manche nulle", f, ["convoi", "manches"], [0], "convoi.manches[0]"],
		["partie : convoi manche décimale", f, ["convoi", "manches"], [2.5], "convoi.manches[0]"],
		[
			"partie : convoi manches non triées",
			f,
			["convoi", "manches"],
			[25, 13],
			"convoi.manches[1]"
		],
		["partie : convoi manches absentes", f, ["convoi", "manches"], SUP, "convoi.manches"],
		["partie : groupes vides", f, ["apparition_groupes"], [], "apparition_groupes"],
		["partie : groupe de taille nulle", f, ["apparition_groupes", 0, "taille"], 0, "taille"],
		["partie : groupe sans poids", f, ["apparition_groupes", 0, "poids"], 0, "poids"],
	]


static func _economie_difficulte() -> Array[Array]:
	var e := "economie.json"
	var d := "difficulte.json"
	return [
		["économie : or en chaîne", e, ["or_depart"], "500", "or_depart"],
		[
			"économie : premier palier ≠ 1",
			e,
			["revenu_base"],
			[{"manche": 2, "valeur": 20}],
			"revenu_base"
		],
		["économie : paliers non triés", e, ["revenu_base"], PALIERS_NON_TRIES, "revenu_base"],
		["économie : manche dupliquée", e, ["prime_mult"], PALIERS_DUPLIQUES, "prime_mult"],
		["économie : valeur négative", e, ["revenu_base", 0, "valeur"], -20, "revenu_base"],
		["économie : table vide", e, ["prime_mult"], [], "prime_mult"],
		["économie : période nulle", e, ["revenu_periode_s"], 0, "revenu_periode_s"],
		["difficulté : paliers sans manche 1", d, ["paliers", 0, "manche"], 3, "paliers"],
		["difficulté : multiplicateur négatif", d, ["paliers", 0, "pv"], -1.0, "paliers"],
		[
			"difficulté : accélérations non triées",
			d,
			["accelerations"],
			[
				{"temps_s": 600, "pv": 1.1, "degats": 1.1, "vitesse": 1.1},
				{"temps_s": 300, "pv": 1.1, "degats": 1.1, "vitesse": 1.1}
			],
			"accelerations"
		],
		["difficulté : dégâts subis nuls", d, ["paliers", 0, "degats_subis"], 0, "degats_subis"],
		["difficulté : montée par coup négative", d, ["paliers", 0, "par_coup"], -1, "par_coup"],
		[
			"difficulté : par seconde en chaîne",
			d,
			["paliers", 0, "par_seconde"],
			"1",
			"par_seconde"
		],
		["difficulté : après la table négatif", d, ["apres_table", "pv"], -1.0, "apres_table.pv"],
		["difficulté : plancher > 1", d, ["resistance_plancher"], 2.0, "resistance_plancher"],
	]


static func _efficacite_boutique() -> Array[Array]:
	var e := "efficacite.json"
	var b := "boutique.json"
	var zero := {"manche": 1, "commune": 0, "peu_commune": 0, "rare": 0, "epique": 0}
	return [
		["efficacité : ligne manquante", e, ["valeurs"], [[1, 2, 1, 1, 1, 1]], "valeurs"],
		["efficacité : colonne manquante", e, ["valeurs", 0], [1, 2, 1, 1, 1], "valeurs"],
		["efficacité : malus interdit", e, ["valeurs", 0, 0], -1.0, "valeurs"],
		["efficacité : valeur en chaîne", e, ["valeurs", 0, 0], "1", "valeurs"],
		["efficacité : ligne sans accent", e, ["lignes", 1], "percant", "lignes"],
		["efficacité : colonne en majuscules", e, ["colonnes", 0], "LÉGÈRE", "colonnes"],
		[
			"efficacité : lignes en désordre",
			e,
			["lignes"],
			["perçant", "tranchant", "magique", "siège", "chaos"],
			"lignes"
		],
		["boutique : poids tous nuls", b, ["poids"], [zero], "poids"],
		["boutique : poids négatif", b, ["poids", 0, "rare"], -5, "poids"],
		["boutique : ligne d'armes vide", b, ["lignes", "armes"], 0, "lignes.armes"],
		[
			"boutique : ligne d'améliorations vide",
			b,
			["lignes", "ameliorations"],
			0,
			"lignes.ameliorations"
		],
		["boutique : lignes absentes", b, ["lignes"], SUP, "lignes"],
		["boutique : poids manquant", b, ["poids", 0, "epique"], SUP, "poids"],
		["boutique : relance négative", b, ["relance", "cout_depart"], -50, "relance.cout_depart"],
		[
			"boutique : rareté max inconnue",
			b,
			["marche_noir", "raretes_max"],
			"légendaire",
			"marche_noir.raretes_max"
		],
	]


static func _armes() -> Array[Array]:
	var f := "armes.json"
	return [
		[
			"armes : degats_par_mana_max négatif",
			"armes.json",
			[0, "degats_par_mana_max"],
			-0.1,
			"degats_par_mana_max"
		],
		[
			"armes : degats_par_mana_max en chaîne",
			"armes.json",
			[0, "degats_par_mana_max"],
			"0.5",
			"degats_par_mana_max"
		],
		["armes : rareté inconnue", f, [0, "rarete"], "mythique", "rarete"],
		["armes : rareté en majuscules", f, [0, "rarete"], "RARE", "rarete"],
		["armes : type sans accent", f, [0, "type_degats"], "percant", "type_degats"],
		["armes : type en majuscules", f, [1, "type_degats"], "SIÈGE", "type_degats"],
		["armes : ciblage inconnu", f, [0, "ciblage"], "au_hasard", "ciblage"],
		["armes : kind d'effet inconnu", f, [0, "effets", 0, "kind"], "laser", "kind"],
		["armes : kind de statut inconnu", f, [1, "statuts", 0, "kind"], "malediction", "kind"],
		["armes : id dupliqué", f, [1, "id"], "arbalete_percante", "id"],
		["armes : id vide", f, [0, "id"], "", "id"],
		["armes : portée hors paliers", f, [0, "portee"], 550, "portee"],
		["armes : portée en chaîne", f, [0, "portee"], "600", "portee"],
		["armes : rebond < 4", f, [1, "effets", 0, "cibles"], 3, "cibles"],
		["armes : rebond > 8", f, [1, "effets", 0, "cibles"], 9, "cibles"],
		[
			"armes : décroissance manquante",
			f,
			[1, "effets", 0, "decroissance"],
			SUP,
			"decroissance"
		],
		["armes : prix en chaîne", f, [0, "prix"], "300", "prix"],
		["armes : dégâts négatifs", f, [0, "degats"], -1.0, "degats"],
		["armes : recharge nulle", f, [0, "recharge"], 0.0, "recharge"],
		["armes : dégâts NaN", f, [0, "degats"], NAN, "degats"],
		["armes : effets vides", f, [0, "effets"], [], "effets"],
		["armes : élément non objet", f, [0], 7, "[0]"],
		["armes : vol de vie négatif", f, [1, "statuts", 1, "ratio"], -0.05, "ratio"],
	]


static func _ameliorations() -> Array[Array]:
	var f := "ameliorations.json"
	return [
		["améliorations : stat inconnue", f, [0, "effets", 0, "stat"], "magie_noire", "stat"],
		["améliorations : catégorie inconnue", f, [0, "effets", 0, "categorie"], "D", "categorie"],
		[
			"améliorations : type inconnu",
			f,
			[0, "effets", 0, "type_degats"],
			"tranchante",
			"type_degats"
		],
		["améliorations : rareté inconnue", f, [1, "rarete"], "unique", "rarete"],
		["améliorations : id pris par une arme", f, [0, "id"], "catapulte_de_siege", "id"],
		["améliorations : id dupliqué", f, [1, "id"], "lame_aiguisee", "id"],
		["améliorations : valeur en chaîne", f, [0, "effets", 0, "valeur"], "0.1", "valeur"],
		["améliorations : valeur infinie", f, [0, "effets", 0, "valeur"], INF, "valeur"],
		["améliorations : tous_les manquant", f, [1, "effets", 0, "tous_les"], SUP, "tous_les"],
		["améliorations : tous_les à 0", f, [1, "effets", 0, "tous_les"], 0, "tous_les"],
		["améliorations : effets vides", f, [0, "effets"], [], "effets"],
		["améliorations : catégorie absente", f, [0, "categorie"], SUP, "categorie"],
		["améliorations : catégorie inconnue d'objet", f, [0, "categorie"], "bonus", "categorie"],
		["améliorations : catégorie « arme »", f, [0, "categorie"], "arme", "categorie"],
		["améliorations : catégorie en majuscule", f, [1, "categorie"], "Revenu", "categorie"],
		["améliorations : catégorie en nombre", f, [1, "categorie"], 2, "categorie"],
	]


static func _ennemis() -> Array[Array]:
	var f := "ennemis.json"
	return [
		["ennemis : armure en majuscule", f, ["modeles", 0, "armure"], "Légère", "armure"],
		["ennemis : armure sans accent", f, ["modeles", 1, "armure"], "fortifiee", "armure"],
		["ennemis : id dupliqué", f, ["modeles", 1, "id"], "rampant", "id"],
		["ennemis : id du convoi pris", f, ["convoi", "id"], "rampant", "convoi.id"],
		["ennemis : boss sans id", f, ["boss", "id"], SUP, "boss.id"],
		[
			"ennemis : boss, dégâts par coup nuls",
			f,
			["boss", "degats_par_coup"],
			0,
			"degats_par_coup"
		],
		[
			"ennemis : boss, cadence par coup > 1",
			f,
			["boss", "cadence_par_coup"],
			1.5,
			"cadence_par"
		],
		["ennemis : boss, sans_montee en chaîne", f, ["boss", "sans_montee"], "oui", "sans_montee"],
		["ennemis : PV nuls", f, ["modeles", 0, "pv"], 0, "pv"],
		["ennemis : explose en chaîne", f, ["modeles", 0, "explose"], "non", "explose"],
		["ennemis : prime négative", f, ["modeles", 0, "prime"], -2, "prime"],
		["ennemis : portée manquante", f, ["modeles", 0, "portee_attaque"], SUP, "portee_attaque"],
		["ennemis : vitesse infinie", f, ["convoi", "vitesse"], INF, "convoi.vitesse"],
	]
