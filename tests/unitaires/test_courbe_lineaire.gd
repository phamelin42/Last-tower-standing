extends CasDeTest
## D25 (Phil, 30/11/2026) voulait une difficulté linéaire après la manche 20. Phil l'a remplacée le
## 01/12/2026 (choix 1A du calage sur la map) : la courbe de difficulté est celle de la map,
## exponentielle. Ce fichier garde la nouvelle décision au même endroit que l'ancienne : plus de
## pente fixe ni de rampe de dégâts, une table par manche qui s'emballe, prolongée après sa dernière
## ligne par un facteur par manche (`apres_table`). Les repères chiffrés sont dans `test_calage_map`.

const MANCHES := 80

var _d: Donnees


func avant_chaque() -> void:
	_d = AidesPartie.donnees()


func _m(manche: int) -> Dictionary:
	return Planning.multiplicateurs(_d, manche, 0.0)


func test_les_pv_ne_croissent_plus_d_une_quantite_fixe_apres_la_manche_20() -> void:
	# Une droite aurait des pas égaux : ici le pas de PV grandit de manche en manche.
	var pas_precedent := 0.0
	for manche: int in range(20, 40):
		var pas := float(_m(manche + 1)["pv"]) - float(_m(manche)["pv"])
		verifier(pas > pas_precedent, "le pas de PV grandit à la manche %d" % manche)
		pas_precedent = pas


func test_apres_la_table_chaque_manche_multiplie_au_lieu_d_ajouter() -> void:
	var derniere := int((_d.difficulte["paliers"] as Array).back()["manche"])
	var apres: Dictionary = _d.difficulte["apres_table"]
	for manche: int in range(derniere + 1, MANCHES):
		var avant := _m(manche)
		var suivante := _m(manche + 1)
		verifier_proche(
			float(suivante["pv"]) / float(avant["pv"]),
			float(apres["pv"]),
			float(apres["pv"]) * 1e-9,
			"PV, manche %d" % manche
		)
		verifier_proche(
			float(suivante["degats"]) / float(avant["degats"]),
			float(apres["degats"]),
			float(apres["degats"]) * 1e-9,
			"dégâts, manche %d" % manche
		)


func test_la_courbe_croit_strictement_de_la_manche_1_a_la_80() -> void:
	var precedent: Dictionary = _m(1)
	for manche: int in range(2, MANCHES + 1):
		var m: Dictionary = _m(manche)
		verifier(float(m["pv"]) > float(precedent["pv"]), "pv croît à la manche %d" % manche)
		verifier(float(m["degats"]) > float(precedent["degats"]), "dégâts croissent %d" % manche)
		precedent = m


func test_la_courbe_est_une_donnee_validee() -> void:
	for cle: String in ["degats_subis", "par_coup", "par_seconde"]:
		for mauvaise: Variant in [-1.0, 0.0, "2", null]:
			var brut := AidesPartie.brut()
			var ligne: Dictionary = (brut["difficulte.json"]["paliers"] as Array)[3]
			ligne[cle] = mauvaise
			var messages := Donnees.valider(brut)
			verifier(not messages.is_empty(), "%s = %s accepté" % [cle, str(mauvaise)])
	for cle: String in ["pv", "degats", "vitesse", "resistance_controle"]:
		for mauvaise: Variant in [-1.0, 0.0, "2", null]:
			var brut := AidesPartie.brut()
			AidesPartie.regler(brut, "difficulte.json", ["apres_table", cle], mauvaise)
			verifier(not Donnees.valider(brut).is_empty(), "%s = %s accepté" % [cle, str(mauvaise)])
