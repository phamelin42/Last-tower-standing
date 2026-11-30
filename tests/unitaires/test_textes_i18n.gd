extends CasDeTest
## S13 (suite) : tous les textes visibles du jeu vivent dans `i18n/`, aucun dans `data/*.json` :
## descriptions des offres, noms des unités alliées, des familles d'ennemis, du convoi et du boss,
## noms et textes des défis. Chaque catalogue se parcourt en entier, sans clé orpheline.

const CSV_CATALOGUE := "res://i18n/textes_catalogue.csv"
const CSV_DEFIS := "res://i18n/textes_defis.csv"
const CSV_ENNEMIS := "res://i18n/textes_ennemis.csv"
const REGLE_CLE := "^[A-Z0-9_]+$"
## Champs de `data/` qui ne se lisent jamais à l'écran : crédits d'un skin, justification d'un
## réglage, expression de la condition d'un défi.
const CHAMPS_NON_VISIBLES: Array[String] = ["licence", "source", "raison_lenteur", "condition"]
const CHAMPS_VISIBLES: Array[String] = ["nom", "noms", "description", "texte"]

var _d: Donnees
var _traduction: Translation
var _locale_avant: String = "en"


func avant_chaque() -> void:
	_d = Donnees.charger()
	_locale_avant = TranslationServer.get_locale()
	_traduction = Translation.new()
	_traduction.locale = "fr"
	for chemin: String in [CSV_CATALOGUE, CSV_DEFIS, CSV_ENNEMIS]:
		var textes := CsvTextes.lire(chemin)
		for cle: String in textes:
			_traduction.add_message(cle, textes[cle])
	TranslationServer.add_translation(_traduction)
	TranslationServer.set_locale("fr")


func apres_chaque() -> void:
	TranslationServer.remove_translation(_traduction)
	TranslationServer.set_locale(_locale_avant)


func _cles_attendues() -> Dictionary:
	var cles: Dictionary = {}
	for id: String in _d.armes:
		cles[NomsOffres.cle(id)] = true
		cles[NomsOffres.cle_description(id)] = true
	for id: String in _d.ameliorations:
		cles[NomsOffres.cle(id)] = true
		cles[NomsOffres.cle_description(id)] = true
	for id: String in _d.unites:
		cles[NomsOffres.cle_unite(id)] = true
	for id: String in _d.defis:
		cles[TextesDefis.cle_nom(id)] = true
		cles[TextesDefis.cle_texte(id)] = true
	for famille: Dictionary in _d.familles:
		cles[NomsEnnemis.cle_famille(String(famille["id"]))] = true
	cles[NomsEnnemis.cle_convoi(String(_d.convoi["id"]))] = true
	cles[NomsEnnemis.cle_boss(String(_d.boss["id"]))] = true
	return cles


func _cles_des_csv() -> Dictionary:
	var cles: Dictionary = {}
	for chemin: String in [CSV_CATALOGUE, CSV_DEFIS, CSV_ENNEMIS]:
		for cle: String in CsvTextes.lire(chemin):
			cles[cle] = chemin
	return cles


func test_chaque_texte_du_catalogue_est_dans_le_csv_et_traduit() -> void:
	var presentes := _cles_des_csv()
	var attendues := _cles_attendues()
	verifier(attendues.size() >= 500, "tout est parcouru (%d clés)" % attendues.size())
	for cle: String in attendues:
		verifier(presentes.has(cle), "clé absente des CSV : %s" % cle)
		var texte := TranslationServer.translate(cle)
		verifier(texte != "" and texte != cle, "texte non traduit : %s" % cle)


func test_aucune_cle_orpheline_dans_les_csv() -> void:
	var attendues := _cles_attendues()
	for cle: String in _cles_des_csv():
		verifier(attendues.has(cle), "clé orpheline : %s" % cle)


func test_les_noms_visibles_sont_uniques_par_famille_de_texte() -> void:
	for groupe: Array in [
		[_d.defis.keys(), "défis", TextesDefis.nom],
		[
			_d.familles.map(func(f: Dictionary) -> String: return String(f["id"])),
			"familles",
			NomsEnnemis.famille
		],
	]:
		var vus: Dictionary = {}
		for id: Variant in groupe[0] as Array:
			var nom: String = (groupe[2] as Callable).call(String(id))
			verifier_faux(vus.has(nom), "%s : nom en double « %s »" % [groupe[1], nom])
			vus[nom] = true


func _champs_visibles(valeur: Variant, chemin: String, trouves: Array[String]) -> void:
	if valeur is Dictionary:
		for cle: Variant in valeur:
			var sous := "%s/%s" % [chemin, cle]
			var contenu: Variant = (valeur as Dictionary)[cle]
			if String(cle) in CHAMPS_VISIBLES:
				# Une clé de traduction (majuscules) est permise : c'est déjà de l'i18n.
				var est_cle := (
					contenu is String
					and RegEx.create_from_string(REGLE_CLE).search(contenu) != null
				)
				if not est_cle:
					trouves.append(sous)
			elif String(cle) not in CHAMPS_NON_VISIBLES:
				_champs_visibles(contenu, sous, trouves)
	elif valeur is Array:
		for i: int in (valeur as Array).size():
			_champs_visibles((valeur as Array)[i], chemin, trouves)


func test_aucun_texte_visible_ne_reste_dans_les_json_de_data() -> void:
	var fichiers := DirAccess.get_files_at("res://data")
	verifier(fichiers.size() >= 10, "les JSON de data/ sont parcourus")
	for fichier: String in fichiers:
		if not fichier.ends_with(".json"):
			continue
		var json := JSON.new()
		verifier_egal(
			json.parse(FileAccess.get_file_as_string("res://data/" + fichier)), OK, fichier
		)
		var trouves: Array[String] = []
		_champs_visibles(json.data, fichier, trouves)
		verifier(
			trouves.is_empty(),
			"texte visible resté dans data : %s" % ", ".join(trouves.slice(0, 3))
		)


func test_les_csv_sont_enregistres_dans_le_projet() -> void:
	var projet := FileAccess.get_file_as_string("res://project.godot")
	for nom: String in ["textes_catalogue", "textes_defis", "textes_ennemis"]:
		verifier(projet.contains("res://i18n/%s.fr.translation" % nom), nom)
