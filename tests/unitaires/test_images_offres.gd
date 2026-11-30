extends CasDeTest
## Chaque offre de la boutique (30 armes, 40 améliorations) a son objet dessiné sur une case : une
## icône du pack Ravenmore qui existe, une couleur de case connue, et une case composée de 128 px.
## Les listes viennent de `data/` : une offre ajoutée sans image fait échouer ce test.

const DOSSIER_CASES := "res://assets/icones/cases/"
const TAILLE_CASE: int = 128

var _donnees: Donnees = null


func avant_chaque() -> void:
	_donnees = Donnees.charger()


func _ids_offres() -> PackedStringArray:
	var ids: PackedStringArray = []
	for id: Variant in _donnees.armes:
		ids.append(String(id))
	for id: Variant in _donnees.ameliorations:
		ids.append(String(id))
	return ids


func test_la_table_compte_autant_d_entrees_que_d_armes_et_d_ameliorations() -> void:
	verifier_egal(
		ImagesOffres.ids().size(), _donnees.armes.size() + _donnees.ameliorations.size(), "entrées"
	)


func test_chaque_offre_de_data_a_une_entree_et_aucune_entree_n_est_orpheline() -> void:
	var attendus: PackedStringArray = _ids_offres()
	for id: String in attendus:
		verifier(not ImagesOffres.entree(id).is_empty(), "entrée de %s" % id)
	for id: String in ImagesOffres.ids():
		verifier(attendus.has(id), "%s n'est pas une offre de data/" % id)


func test_chaque_icone_citee_existe_et_chaque_couleur_est_connue() -> void:
	for id: String in ImagesOffres.ids():
		var e: Dictionary = ImagesOffres.entree(id)
		var chemin: String = ImagesOffres.chemin_icone(String(e["icone"]))
		verifier(FileAccess.file_exists(chemin), "%s : icône %s" % [id, chemin])
		verifier(ImagesOffres.couleurs().has(e["couleur"]), "%s : couleur %s" % [id, e["couleur"]])


func test_les_armes_prennent_la_couleur_de_leur_type_de_degats() -> void:
	var attendu: Dictionary = {
		"tranchant": "brique",
		"perçant": "azur",
		"magique": "violet",
		"siège": "brun",
		"chaos": "vert",
	}
	for id: Variant in _donnees.armes:
		var arme: Dictionary = _donnees.armes[id]
		var type_degats: String = Types.NOMS_TYPES[int(arme["type_degats"])]
		verifier(attendu.has(type_degats), "type %s connu" % type_degats)
		verifier_egal(
			ImagesOffres.entree(String(id))["couleur"], attendu.get(type_degats, ""), String(id)
		)


func test_un_bonus_de_degats_d_un_type_prend_la_couleur_de_ce_type() -> void:
	var attendu: Dictionary = {
		"tranchant": "brique",
		"perçant": "azur",
		"magique": "violet",
		"siège": "brun",
		"chaos": "vert",
	}
	var vus: int = 0
	for id: Variant in _donnees.ameliorations:
		var amelioration: Dictionary = _donnees.ameliorations[id]
		for effet: Variant in amelioration["effets"]:
			var e: Dictionary = effet
			if e["stat"] == "degats_type":
				vus += 1
				verifier_egal(
					ImagesOffres.entree(String(id))["couleur"],
					attendu.get(Types.NOMS_TYPES[int(e["type_degats"])], ""),
					String(id)
				)
			elif e["stat"] == "degats_global":
				verifier_egal(ImagesOffres.entree(String(id))["couleur"], "dore", String(id))
	verifier(vus >= 15, "un bonus par type et par rang : au moins quinze, %d vus" % vus)


func test_deux_offres_n_ont_jamais_la_meme_icone_avec_la_meme_couleur() -> void:
	var vues: Dictionary = {}
	for id: String in ImagesOffres.ids():
		var e: Dictionary = ImagesOffres.entree(id)
		var cle: String = "%s/%s" % [e["icone"], e["couleur"]]
		verifier(not vues.has(cle), "%s et %s : même case (%s)" % [id, vues.get(cle, ""), cle])
		vues[cle] = id


func test_chaque_case_composee_existe_et_fait_128_sur_128() -> void:
	for id: String in ImagesOffres.ids():
		var chemin: String = ImagesOffres.chemin_case(id)
		var img := Image.load_from_file(ProjectSettings.globalize_path(chemin))
		verifier_non_nul(img, "case de %s lisible" % id)
		if img != null:
			verifier_egal(img.get_width(), TAILLE_CASE, "largeur de %s" % id)
			verifier_egal(img.get_height(), TAILLE_CASE, "hauteur de %s" % id)


func test_le_script_regenere_toutes_les_cases_au_octet_pres() -> void:
	var sortie: String = dossier_temporaire()
	var args := PackedStringArray(
		[
			"--headless",
			"--path",
			ProjectSettings.globalize_path("res://"),
			"--script",
			"res://tools/composer_images_offres.gd",
			"--",
			"--sortie",
			sortie,
		]
	)
	var journal: Array = []
	var code: int = OS.execute(OS.get_executable_path(), args, journal, true)
	verifier_egal(code, 0, "le script réussit : %s" % str(journal))
	for id: String in ImagesOffres.ids():
		var neuf: PackedByteArray = FileAccess.get_file_as_bytes(sortie.path_join(id + ".png"))
		var versionne: PackedByteArray = FileAccess.get_file_as_bytes(
			ProjectSettings.globalize_path(ImagesOffres.chemin_case(id))
		)
		verifier(neuf.size() > 0, "%s : case regénérée non vide" % id)
		verifier(neuf == versionne, "%s : mêmes octets que la case versionnée" % id)


func test_chaque_dossier_d_icones_a_sa_licence_et_aucune_icone_versionnee_ne_dort() -> void:
	var utilisees: Dictionary = {}
	for id: String in ImagesOffres.ids():
		utilisees[ImagesOffres.chemin_icone(String(ImagesOffres.entree(id)["icone"]))] = true
	for pack: String in ["ravenmore", "ludicarts", "painterly", "dustychest"]:
		var dossier: String = "res://assets/icones/%s/" % pack
		verifier(FileAccess.file_exists(dossier + "LICENCE.md"), "%s : LICENCE.md" % pack)
		if pack == "ravenmore":
			continue
		for f: String in DirAccess.get_files_at(dossier):
			if f.ends_with(".png"):
				verifier(utilisees.has(dossier + f), "%s%s ne sert à aucune offre" % [dossier, f])


func test_chaque_type_de_degats_a_sa_teinte_et_les_familles_gardent_la_leur() -> void:
	var types: Array[String] = ["brique", "azur", "violet", "brun", "vert"]
	var teintes: Dictionary = {}
	for nom: Variant in ImagesOffres.couleurs():
		var groupe: Dictionary = ImagesOffres.couleurs()[nom]
		if types.has(String(nom)):
			verifier_non_nul(groupe["teinte"], "%s : une teinte de type" % nom)
			verifier(not teintes.has(groupe["teinte"]), "%s : teinte déjà prise" % nom)
			teintes[groupe["teinte"]] = nom
		else:
			verifier_egal(groupe["teinte"], null, "%s : une famille n'est pas teintée" % nom)
