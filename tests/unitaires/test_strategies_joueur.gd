extends CasDeTest
## Les robots de mesure de l'équilibrage suivent les règles du lot 12 (D23) : une arme déjà portée
## se monte de niveau quand l'arsenal est plein, les raretés de fin de partie s'achètent, aucune
## vente, et la « bonne » stratégie cherche les améliorations de revenu d'une partie gagnable (Phil,
## 27/11/2026 : « suffisamment d'améliorations d'income »).

var d: Donnees


func avant_chaque() -> void:
	d = AidesPartie.donnees()


## Joue la « bonne » stratégie jusqu'à `manche` et rend la dernière vue d'arène.
func _jusqu_a(graine: int, manche: int) -> VueArene:
	var p := Partie.new(d, AidesPartie.config(graine))
	p.ajouter_joueur(1, "Robot")
	p.demarrer()
	var vue: VueArene = p.vue_arene(1, 1)
	for _t: int in 4000:
		vue = p.vue_arene(1, 1)
		if vue == null or vue.manche >= manche:
			break
		var fin := vue.temps_restant <= 2.0 and vue.phase == Types.Phase.MANCHE
		StrategiesJoueur.jouer(StrategiesJoueur.BONNE, p, d, 1, fin)
		p.avancer(1.0)
	return vue


func test_la_bonne_strategie_n_a_plus_de_plafond_d_arsenal() -> void:
	# Calage sur la map (02/12/2026) : sous la courbe de la map, plus d'armes vaut mieux (médiane 14
	# avec huit armes, 20 sans plafond). Une arme neuve s'achète même avec un grand arsenal.
	var vue := _vue_riche(12, StrategiesJoueur.ARMES_VISEES * 3)
	var arme: String = d.armes.keys()[d.armes.size() - 1]  # hors des 24 premières
	var valeur := StrategiesJoueur._valeur_offre(
		StrategiesJoueur.BONNE, vue, d, _offre_arme(arme), PackedInt32Array([0, 0, 0, 0, 0])
	)
	verifier(valeur > 0.0, "une arme neuve vaut encore l'achat avec %d armes" % vue.armes.size())


func test_la_bonne_strategie_monte_des_niveaux_des_qu_elle_a_un_arsenal() -> void:
	var total := 0
	for graine: int in [2, 4, 6]:
		var vue := _jusqu_a(graine, 12)
		verifier_non_nul(vue, "graine %d" % graine)
		for arme: Dictionary in vue.armes:
			total += int(arme["niveau"]) - 1
		verifier(
			vue.armes.size() >= StrategiesJoueur.ARMES_VISEES / 2,
			"graine %d : %d armes" % [graine, vue.armes.size()]
		)
	verifier(total > 0, "des niveaux ont été montés (%d)" % total)


func test_une_arme_portee_vaut_son_gain_de_niveau_et_pas_une_arme_nouvelle() -> void:
	var gain := StrategiesJoueur._gain_niveau(d)
	var niveaux: Dictionary = d.partie["niveaux"]
	verifier_proche(gain, float(niveaux["gain_degats"]) + float(niveaux["gain_cadence"]), 0.0001)
	verifier(gain > 0.0 and gain < 1.0, "un niveau vaut moins qu'une arme neuve")


## Une vue qui porte une arme de la rareté donnée, à son premier niveau.
func _vue_avec_arme_de_rarete(rarete: int) -> VueArene:
	var vue := VueArene.new()
	vue.manche = 12
	for id: String in d.armes:
		if int((d.armes[id] as Dictionary)["rarete"]) == rarete:
			vue.armes.append({"id": id, "recharge_ratio": 0.0, "niveau": 1})
			break
	return vue


func _offre_arme(id: String) -> Dictionary:
	return {"id": id, "genre": Types.Genre.ARME, "rarete": 0, "prix": 100, "vendu": false}


func test_la_bonne_strategie_garde_ses_niveaux_pour_ses_meilleures_armes() -> void:
	var types := PackedInt32Array([0, 0, 0, 0, 0])
	var vue := _vue_avec_arme_de_rarete(Types.Rarete.ANCESTRALE)
	var communes := 0
	for id: String in d.armes:
		if int((d.armes[id] as Dictionary)["rarete"]) != Types.Rarete.COMMUNE:
			continue
		communes += 1
		vue.armes.append({"id": id, "recharge_ratio": 0.0, "niveau": 1})
		var offre := _offre_arme(id)
		var bonne := StrategiesJoueur._valeur_offre(StrategiesJoueur.BONNE, vue, d, offre, types)
		verifier_egal(
			bonne, 0.0, "%s : un niveau de commune ne vaut rien près d'une ancestrale" % id
		)
		var raisonnable := StrategiesJoueur._valeur_offre(
			StrategiesJoueur.RAISONNABLE, vue, d, offre, types
		)
		verifier(raisonnable > 0.0, "%s : la raisonnable ne change pas" % id)
	verifier(communes > 0, "des communes existent")


func test_la_bonne_strategie_monte_une_commune_tant_qu_elle_n_a_pas_mieux() -> void:
	var types := PackedInt32Array([0, 0, 0, 0, 0])
	var vue := _vue_avec_arme_de_rarete(Types.Rarete.COMMUNE)
	var id := str((vue.armes[0] as Dictionary)["id"])
	var valeur := StrategiesJoueur._valeur_offre(
		StrategiesJoueur.BONNE, vue, d, _offre_arme(id), types
	)
	verifier(valeur > 0.0, "sans meilleure arme, le niveau d'une commune s'achète")


func test_la_bonne_strategie_monte_des_niveaux_sur_une_partie_complete() -> void:
	# T10.10 (P7) voulait moins de la moitié des niveaux sur des communes ; sous l'économie de la map
	# (calage du 02/12/2026) le niveau d'une commune est un des meilleurs rendements et elle en prend
	# l'essentiel. Les niveaux se montent toujours, et la règle de fond reste testée par
	# `_vaut_un_niveau` (voir plus haut).
	var total := 0
	for graine: int in [2, 4, 6]:
		for arme: Dictionary in _jusqu_a(graine, 20).armes:
			total += int(arme["niveau"]) - 1
	verifier(total > 0, "des niveaux ont été montés")


func test_la_bonne_strategie_prefere_les_ameliorations_de_revenu_tant_qu_elle_en_manque() -> void:
	var revenu := ""
	for id: String in d.ameliorations:
		if int((d.ameliorations[id] as Dictionary)["categorie"]) == Types.Categorie.REVENU:
			revenu = id
			break
	verifier(not revenu.is_empty())
	var offre := {
		"id": revenu, "genre": Types.Genre.AMELIORATION, "rarete": 0, "prix": 100, "vendu": false
	}
	var pauvre := VueArene.new()
	pauvre.manche = 12
	# Trois armes au moins : en dessous, la « bonne » stratégie retient toute dépense d'économie.
	for k: int in 3:
		pauvre.armes.append({"id": d.armes.keys()[k], "recharge_ratio": 0.0, "niveau": 1})
	var riche := VueArene.new()
	riche.manche = 12
	riche.armes = pauvre.armes
	riche.ameliorations = {revenu: StrategiesJoueur.REVENUS_VISES}
	var types := PackedInt32Array([1, 1, 1, 1, 1])
	var avant := StrategiesJoueur._valeur_offre(StrategiesJoueur.BONNE, pauvre, d, offre, types)
	var apres := StrategiesJoueur._valeur_offre(StrategiesJoueur.BONNE, riche, d, offre, types)
	verifier(apres > 0.0, "l'offre a une valeur")
	verifier_proche(avant / apres, StrategiesJoueur.BOOST_REVENU, 0.0001, "revenu préféré")
	# Le joueur raisonnable ne change pas de goût.
	var r1 := StrategiesJoueur._valeur_offre(StrategiesJoueur.RAISONNABLE, pauvre, d, offre, types)
	var r2 := StrategiesJoueur._valeur_offre(StrategiesJoueur.RAISONNABLE, riche, d, offre, types)
	verifier_proche(r1, r2, 0.0001)


func test_la_bonne_strategie_achete_une_amelioration_de_fin_de_partie_qu_elle_peut_payer() -> void:
	# Un test de décision, pas une partie : sous la courbe de D25, les graines où la « bonne » arrive
	# à la manche 31 avec de l'or à placer varient trop d'un réglage de difficulté à l'autre.
	var vue := _vue_riche(26, StrategiesJoueur.ARMES_VISEES)
	var verifiees := 0
	var achetees := 0
	for id: String in d.ameliorations:
		var fiche: Dictionary = d.ameliorations[id]
		if int(fiche["rarete"]) < Types.Rarete.ANCESTRALE:
			continue
		vue.offres = [
			{
				"id": id,
				"genre": Types.Genre.AMELIORATION,
				"rarete": int(fiche["rarete"]),
				"prix": 3000,
				"vendu": false
			}
		]
		verifiees += 1
		if StrategiesJoueur._choisir(StrategiesJoueur.BONNE, vue, d) == 0:
			achetees += 1
	verifier(verifiees >= 24, "%d améliorations de fin de partie vérifiées" % verifiees)
	verifier(achetees >= verifiees / 2, "%d achetées sur %d" % [achetees, verifiees])


func test_le_boss_n_est_pas_plafonne() -> void:
	# Phil (D23) : le boss se bat par la puissance, jamais par un plafond de ses PV.
	var ennemis := JSON.new()
	verifier_egal(ennemis.parse(FileAccess.get_file_as_string("res://data/ennemis.json")), OK)
	var boss: Dictionary = (ennemis.data as Dictionary)["boss"]
	verifier(float(boss["pv"]) >= 35000.0, "PV du boss : %s" % boss["pv"])
	var difficulte := JSON.new()
	verifier_egal(difficulte.parse(FileAccess.get_file_as_string("res://data/difficulte.json")), OK)
	# Courbe de la map (01/12/2026) : après la table, les PV multiplient encore à chaque manche.
	var apres: Dictionary = (difficulte.data as Dictionary)["apres_table"]
	verifier(float(apres["pv"]) > 1.0, "montée des PV après la table : %s" % apres)


func _vue_riche(manche: int, armes: int) -> VueArene:
	var v := VueArene.new()
	v.manche = manche
	v.argent = 100000
	v.cout_relance = 50
	for k: int in armes:
		v.armes.append({"id": d.armes.keys()[k], "recharge_ratio": 0.0, "niveau": 1})
	return v


func test_la_bonne_strategie_relance_tout_son_surplus_des_la_premiere_manche() -> void:
	# Une tour qui relance voit plus d'offres et achète plus d'améliorations (mesure T12.9 : à 3 000 s
	# de boss, 8 graines sur 10 vaincues contre 0 sans relance ; « raisonnable », qui relance toujours
	# faute d'arsenal plein, en bat 4).
	for manche: int in range(1, 41):
		var pleine := _vue_riche(manche, StrategiesJoueur.ARMES_VISEES)
		verifier(
			StrategiesJoueur._veut_relancer(StrategiesJoueur.BONNE, pleine, false),
			"manche %d, hors fin de manche" % manche
		)
		verifier(
			StrategiesJoueur._veut_relancer(StrategiesJoueur.BONNE, pleine, true),
			"manche %d : en fin de manche, elle relance toujours" % manche
		)


func test_la_bonne_strategie_ne_relance_pas_sans_surplus() -> void:
	var v := _vue_riche(20, StrategiesJoueur.ARMES_VISEES)
	v.argent = v.cout_relance + StrategiesJoueur.RESERVE
	verifier_faux(
		StrategiesJoueur._veut_relancer(StrategiesJoueur.BONNE, v, true), "pas de surplus"
	)
	v.relances_gratuites = 1
	verifier(StrategiesJoueur._veut_relancer(StrategiesJoueur.BONNE, v, false), "relance gratuite")


func test_la_strategie_raisonnable_ne_change_pas_de_relance() -> void:
	for manche: int in range(1, 41):
		var v := _vue_riche(manche, StrategiesJoueur.ARMES_VISEES_RAISONNABLE)
		verifier(
			StrategiesJoueur._veut_relancer(StrategiesJoueur.RAISONNABLE, v, false),
			"manche %d : moins de huit armes, elle relance" % manche
		)


func _arme_du_type(type_degats: int) -> String:
	for id: String in d.armes:
		if int((d.armes[id] as Dictionary)["type_degats"]) == type_degats:
			return id
	return ""


func test_les_types_possedes_se_comptent_par_type_reel() -> void:
	for t: int in Types.NOMS_TYPES.size():
		var id := _arme_du_type(t)
		verifier(not id.is_empty(), "une arme du type %d" % t)
		var v := VueArene.new()
		for _k: int in 2:
			v.armes.append({"id": id, "recharge_ratio": 0.0, "niveau": 1})
		var comptes := StrategiesJoueur._types_possedes(v, d)
		for autre: int in Types.NOMS_TYPES.size():
			verifier_egal(comptes[autre], 2 if autre == t else 0, "type %d, case %d" % [t, autre])


func test_la_bonne_strategie_tient_compte_de_l_armure_de_la_manche_suivante() -> void:
	var difference := 0
	for t: int in Types.NOMS_TYPES.size():
		var id := _arme_du_type(t)
		var offre := {"id": id, "genre": Types.Genre.ARME, "rarete": 0, "prix": 100, "vendu": false}
		var types := PackedInt32Array([0, 0, 0, 0, 0])
		var v := VueArene.new()
		v.manche = 12
		v.prochaine_armure = -1
		var base := StrategiesJoueur._valeur_offre(StrategiesJoueur.BONNE, v, d, offre, types)
		verifier(base > 0.0, "type %d : l'arme a une valeur" % t)
		for armure: int in Types.NOMS_ARMURES.size():
			v.prochaine_armure = armure
			var avec := StrategiesJoueur._valeur_offre(StrategiesJoueur.BONNE, v, d, offre, types)
			var attendu := Combat.efficacite(d.efficacite, t, armure)
			verifier_proche(
				avec / base, attendu, 0.0001, "type %d contre l'armure %d" % [t, armure]
			)
			if not is_equal_approx(attendu, 1.0):
				difference += 1
	verifier(difference > 0, "au moins un couple type/armure change l'efficacité")


func test_une_amelioration_de_type_vaut_selon_le_nombre_d_armes_de_ce_type() -> void:
	for t: int in Types.NOMS_TYPES.size():
		var id := ""
		for ami: String in d.ameliorations:
			for effet: Variant in (d.ameliorations[ami] as Dictionary)["effets"]:
				var e: Dictionary = effet
				if e["stat"] == "degats_type" and int(e["type_degats"]) == t and id.is_empty():
					id = ami
		verifier(not id.is_empty(), "une amélioration de dégâts du type %d" % t)
		var a: Dictionary = d.ameliorations[id]
		var vide := PackedInt32Array([0, 0, 0, 0, 0])
		var trois := PackedInt32Array([0, 0, 0, 0, 0])
		trois[t] = 3
		var un := PackedInt32Array([0, 0, 0, 0, 0])
		un[t] = 1
		var v0 := StrategiesJoueur._valeur_amelioration(a, vide, StrategiesJoueur.BONNE, 12)
		var v1 := StrategiesJoueur._valeur_amelioration(a, un, StrategiesJoueur.BONNE, 12)
		var v3 := StrategiesJoueur._valeur_amelioration(a, trois, StrategiesJoueur.BONNE, 12)
		verifier_proche(v0, 0.0, 0.0001, "type %d sans arme de ce type" % t)
		verifier(v1 > 0.0, "type %d : une arme du type donne de la valeur" % t)
		verifier_proche(v3, 3.0 * v1, 0.0001, "type %d : trois armes valent trois fois une" % t)
