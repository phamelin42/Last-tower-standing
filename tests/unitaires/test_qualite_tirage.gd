extends CasDeTest
## Qualification d'un tirage (T12.11) : à partir de ce que le joueur a trouvé (armes et
## améliorations portées) et du bilan de sa partie, dire si le tirage était
## chanceux, moyen ou pauvre.
## Définition de Phil (27/11/2026) : « on trouve un peu toutes les bonnes armes et améliorations, il
## faut aussi trouver suffisamment d'améliorations d'income ».

var _d: Donnees


func avant_chaque() -> void:
	super.avant_chaque()
	_d = AidesPartie.donnees()


## `n` bonnes armes du catalogue, en dictionnaire id → niveau.
func _armes(n: int) -> Dictionary:
	var ids: Array = QualiteTirage.bonnes_armes(_d).keys()
	ids.sort()
	var out := {}
	for i: int in mini(n, ids.size()):
		out[ids[i]] = 1
	return out


func _ameliorations(n: int) -> Dictionary:
	var ids: Array = QualiteTirage.bonnes_ameliorations(_d).keys()
	ids.sort()
	var out := {}
	for i: int in mini(n, ids.size()):
		out[ids[i]] = 1
	return out


func _bilan(revenus: int, depense: float = 5000.0, gagne: float = 6000.0) -> Dictionary:
	return {
		"ameliorations_revenu_achetees": float(revenus),
		"or_depense": depense,
		"or_gagne_total": gagne,
	}


func test_les_bonnes_armes_sont_la_meilleure_moitie_de_chaque_rarete() -> void:
	var bonnes := QualiteTirage.bonnes_armes(_d)
	for rarete: int in Types.NOMS_RARETES.size():
		var pire_bonne := INF
		var meilleure_autre := -INF
		var total := 0
		var retenues := 0
		for id: String in _d.armes:
			if int((_d.armes[id] as Dictionary)["rarete"]) != rarete:
				continue
			total += 1
			var rendement := Equilibrage.rendement(_d.armes[id])
			if bonnes.has(id):
				retenues += 1
				pire_bonne = minf(pire_bonne, rendement)
			else:
				meilleure_autre = maxf(meilleure_autre, rendement)
		verifier_egal(retenues, total / 2, "rareté %d" % rarete)
		verifier(
			meilleure_autre <= pire_bonne + 0.0001,
			"rareté %d : une arme écartée rend plus" % rarete
		)


func test_les_bonnes_ameliorations_ne_sont_ni_du_revenu_ni_communes() -> void:
	var bonnes := QualiteTirage.bonnes_ameliorations(_d)
	verifier(bonnes.size() > 0, "aucune bonne amélioration")
	for id: String in bonnes:
		var a: Dictionary = _d.ameliorations[id]
		verifier(int(a["categorie"]) != Types.Categorie.REVENU, "%s est du revenu" % id)
		verifier(
			QualiteTirage.RARETES_BONNES.has(int(a["rarete"])), "%s : rareté %s" % [id, a["rarete"]]
		)


func test_le_tirage_decrit_ce_qui_a_ete_trouve() -> void:
	var q := QualiteTirage.qualifier(_d, _armes(4), _ameliorations(6), _bilan(30))
	verifier_egal(q["bonnes_armes"], 4)
	verifier_egal(q["bonnes_ameliorations"], 6)
	verifier_egal(q["revenus"], 30)
	verifier_egal(q["or_depense"], 5000.0)
	verifier_egal(q["or_gagne"], 6000.0)
	verifier_proche(float(q["part_bonnes_armes"]), 1.0, 0.0001)


func test_la_part_de_bonnes_armes_compte_aussi_les_mauvaises() -> void:
	var armes := _armes(2)
	var ids: Array = _d.armes.keys()
	ids.sort()
	var bonnes := QualiteTirage.bonnes_armes(_d)
	var ajoutees := 0
	for id: String in ids:
		if not bonnes.has(id) and ajoutees < 2:
			armes[id] = 1
			ajoutees += 1
	var q := QualiteTirage.qualifier(_d, armes, {}, _bilan(0))
	verifier_proche(float(q["part_bonnes_armes"]), 0.5, 0.0001)


func test_sans_rien_la_part_est_nulle_sans_division_par_zero() -> void:
	var q := QualiteTirage.qualifier(_d, {}, {}, {})
	verifier_egal(q["part_bonnes_armes"], 0.0)
	verifier_egal(q["part_bonnes_ameliorations"], 0.0)
	verifier_egal(q["revenus"], 0)
	verifier_egal(q["classe"], QualiteTirage.PAUVRE)


func test_les_trois_classes() -> void:
	var seuils: Dictionary = QualiteTirage.SEUILS
	var riche := QualiteTirage.qualifier(
		_d,
		_armes(int(seuils["chanceux_armes"])),
		_ameliorations(int(seuils["chanceux_ameliorations"])),
		_bilan(int(seuils["chanceux_revenus"]))
	)
	verifier_egal(riche["classe"], QualiteTirage.CHANCEUX)
	var moyen := QualiteTirage.qualifier(
		_d,
		_armes(int(seuils["chanceux_armes"])),
		_ameliorations(int(seuils["chanceux_ameliorations"])),
		_bilan(int(seuils["pauvre_revenus"]))
	)
	verifier_egal(moyen["classe"], QualiteTirage.MOYEN)
	var pauvre := QualiteTirage.qualifier(
		_d, _armes(int(seuils["chanceux_armes"])), {}, _bilan(int(seuils["pauvre_revenus"]) - 1)
	)
	verifier_egal(pauvre["classe"], QualiteTirage.PAUVRE)


func test_peu_de_bonnes_armes_suffit_a_faire_un_tirage_pauvre() -> void:
	var seuils: Dictionary = QualiteTirage.SEUILS
	var q := QualiteTirage.qualifier(
		_d, _armes(int(seuils["pauvre_armes"]) - 1), {}, _bilan(int(seuils["chanceux_revenus"]))
	)
	verifier_egal(q["classe"], QualiteTirage.PAUVRE)


func test_chaque_classe_a_un_libelle_lisible() -> void:
	for classe: String in QualiteTirage.CLASSES:
		verifier(QualiteTirage.libelle(classe) != "", "classe %s sans libellé" % classe)
		verifier_different(QualiteTirage.libelle(classe), classe)
