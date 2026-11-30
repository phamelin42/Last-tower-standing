extends CasDeTest
## S13 : les noms des armes et des améliorations sont des textes visibles, donc dans `i18n/`
## (conception §8) et non dans `data/*.json`. Le catalogue se parcourt en entier.

const CSV := "res://i18n/textes_catalogue.csv"
const CSV_PROJET := "res://project.godot"

var _traduction: Translation
var _locale_avant: String = "en"


func avant_chaque() -> void:
	_locale_avant = TranslationServer.get_locale()
	_traduction = Translation.new()
	_traduction.locale = "fr"
	var textes := CsvTextes.lire(CSV)
	for cle: String in textes:
		_traduction.add_message(cle, textes[cle])
	TranslationServer.add_translation(_traduction)
	TranslationServer.set_locale("fr")


func apres_chaque() -> void:
	TranslationServer.remove_translation(_traduction)
	TranslationServer.set_locale(_locale_avant)


func _catalogue() -> Array[String]:
	var d := Donnees.charger()
	var ids: Array[String] = []
	for id: String in d.armes:
		ids.append(id)
	for id: String in d.ameliorations:
		ids.append(id)
	return ids


func test_chaque_offre_du_catalogue_a_son_nom_traduit() -> void:
	var textes := CsvTextes.lire(CSV)
	var ids := _catalogue()
	verifier(ids.size() >= 200, "tout le catalogue est parcouru (%d)" % ids.size())
	for id: String in ids:
		var cle := NomsOffres.cle(id)
		verifier(textes.has(cle), "%s : clé %s absente du CSV" % [id, cle])
		var nom := NomsOffres.nom(id)
		verifier(nom != "" and nom != cle, "%s : nom non traduit (%s)" % [id, nom])


func test_le_csv_ne_porte_que_des_noms_du_catalogue() -> void:
	var attendues: Dictionary = {}
	for id: String in _catalogue():
		attendues[NomsOffres.cle(id)] = true
	for cle: String in CsvTextes.lire(CSV):
		# Les descriptions (`DESC_`) et les unités (`UNITE_`) sont contrôlées par test_textes_i18n.
		if cle.begins_with("NOM_"):
			verifier(attendues.has(cle), "clé orpheline dans le CSV : %s" % cle)


func test_aucun_json_du_catalogue_ne_garde_de_nom_d_offre() -> void:
	for fichier: String in ["armes.json", "ameliorations.json"]:
		var liste: Variant = JSON.parse_string(
			FileAccess.get_file_as_string("res://data/" + fichier)
		)
		verifier(liste is Array, fichier)
		for fiche: Variant in liste as Array:
			verifier_faux(
				(fiche as Dictionary).has("nom"), "%s : « nom » de %s" % [fichier, fiche["id"]]
			)


func test_le_catalogue_se_charge_sans_nom_et_la_simulation_ne_lit_aucun_texte() -> void:
	var d := Donnees.charger()
	verifier(not d.armes.is_empty() and not d.ameliorations.is_empty())
	for id: String in d.armes:
		verifier_faux((d.armes[id] as Dictionary).has("nom"), id)
	for id: String in d.ameliorations:
		verifier_faux((d.ameliorations[id] as Dictionary).has("nom"), id)


func test_le_csv_est_enregistre_dans_le_projet() -> void:
	var projet := FileAccess.get_file_as_string(CSV_PROJET)
	verifier(projet.contains("res://i18n/textes_catalogue.fr.translation"), "textes_catalogue")
