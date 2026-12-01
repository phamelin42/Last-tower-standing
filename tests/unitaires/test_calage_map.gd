extends CasDeTest
## Calage sur la map (Phil, 01/12/2026) : l'équilibrage suit par ratio fixe celui de la map
## Warcraft 3 « Tower Survivors » (méthode et ratios : `docs/equilibrage.md`, « Calage sur la
## map »). Ces tests gardent les décisions, pas les chiffres bruts de la map : la courbe de
## difficulté exponentielle, la montée par coup et par seconde, les groupes d'apparition, le
## chariot d'or, le boss, les prix par palier, le revenu et la table d'efficacité.

const DT := 0.05
const MANCHE_BOSS := 31
const MANCHES_TABLE := 41

var _d: Donnees


func avant_chaque() -> void:
	_d = AidesPartie.donnees()


func _m(manche: int) -> Dictionary:
	return Planning.multiplicateurs(_d, manche, 0.0)


# --- Courbe de difficulté (1A) -----------------------------------------------------------------


func test_la_premiere_manche_ne_multiplie_rien() -> void:
	var m := _m(1)
	for cle: String in ["pv", "degats", "vitesse", "resistance_controle", "degats_subis"]:
		verifier_proche(float(m[cle]), 1.0, 1e-9, cle)


func test_les_pv_les_degats_et_la_vitesse_croissent_a_chaque_manche_de_la_table() -> void:
	for cle: String in ["pv", "degats", "vitesse"]:
		for manche: int in range(1, MANCHES_TABLE + 10):
			verifier(
				float(_m(manche + 1)[cle]) > float(_m(manche)[cle]),
				"%s : la manche %d ne dépasse pas la %d" % [cle, manche + 1, manche]
			)


func test_la_courbe_des_pv_est_exponentielle_pas_lineaire() -> void:
	# Le rapport d'une manche à la précédente dépasse 1,10 de la manche 5 à la 30 : une droite
	# (D25) le ferait tomber sous 1,10 avant la 20.
	for manche: int in range(5, 30):
		var rapport := float(_m(manche + 1)["pv"]) / float(_m(manche)["pv"])
		verifier(rapport > 1.10, "rapport %.3f à la manche %d" % [rapport, manche])


func test_les_pv_suivent_les_reperes_de_la_courbe() -> void:
	# Repères du calage (manches 10, 20, 30) : ×4,45 ; ×25,1 ; ×333, à 1 % près.
	var reperes := {10: 4.45, 20: 25.07, 30: 332.8}
	for manche: int in reperes:
		var attendu: float = reperes[manche]
		verifier_proche(float(_m(manche)["pv"]), attendu, attendu * 0.01, "pv %d" % manche)


func test_les_ennemis_encaissent_moins_apres_la_manche_20() -> void:
	for manche: int in range(1, 21):
		verifier_proche(float(_m(manche)["degats_subis"]), 1.0, 1e-9, "manche %d" % manche)
	for manche: int in range(21, 41):
		var avant := float(_m(manche - 1)["degats_subis"])
		verifier_proche(
			float(_m(manche)["degats_subis"]), avant * 0.9, avant * 1e-3, "m %d" % manche
		)


func test_la_resistance_au_controle_baisse_sans_passer_sous_le_plancher() -> void:
	var plancher := float(_d.difficulte["resistance_plancher"])
	for manche: int in range(1, 60):
		verifier(float(_m(manche)["resistance_controle"]) >= plancher - 1e-9, "manche %d" % manche)
	verifier_proche(float(_m(60)["resistance_controle"]), plancher, 1e-9)


func test_aucune_progression_lineaire_ni_rampe_de_degats_ne_reste_dans_les_donnees() -> void:
	verifier(not _d.difficulte.has("lineaire"), "« lineaire » (D25) est remplacée")
	verifier(not _d.difficulte.has("rampe_degats"), "« rampe_degats » (D25) est remplacée")


# --- Montée par coup, par seconde, dégâts subis ------------------------------------------------


func _ennemi_au_contact(e: Ennemis, degats: float, par_coup: float) -> int:
	var id := e.ajouter(0, Vector2(70.0, 0.0), 1.0e9, 50.0, degats, 55.0, 1.0, 1, 0)
	e.definir_croissance_par_coup(id, par_coup, 1.0)
	return id


func _coups(e: Ennemis, nombre: int) -> Array[float]:
	var coups: Array[float] = []
	var t := 0.0
	while coups.size() < nombre and t < 60.0:
		var r := e.avancer(DT, Vector2.ZERO, 60.0, 1.0, 1.0)
		var d := float(r["degats_tour"])
		if d > 0.0:
			coups.append(d)
		t += DT
	return coups


func test_un_ennemi_frappe_plus_fort_a_chaque_coup_donne_a_la_tour() -> void:
	var e := Ennemis.new(_d)
	_ennemi_au_contact(e, 10.0, 1.5)
	var coups := _coups(e, 4)
	verifier_egal(coups.size(), 4)
	for k: int in coups.size():
		verifier_proche(coups[k], 10.0 * pow(1.5, k), 1e-3 * pow(1.5, k), "coup %d" % k)


func test_sans_croissance_par_coup_les_degats_restent_les_memes() -> void:
	var e := Ennemis.new(_d)
	_ennemi_au_contact(e, 10.0, 1.0)
	for d: float in _coups(e, 4):
		verifier_proche(d, 10.0, 1e-4)


func test_les_degats_des_ennemis_croissent_chaque_seconde() -> void:
	var e := Ennemis.new(_d)
	var id := e.ajouter(0, Vector2(1300.0, 0.0), 1.0e9, 0.0, 10.0, 45.0, 1.0, 1, 0)
	e.par_seconde = 1.10
	for _k: int in 20:
		e.avancer(DT, Vector2.ZERO, 60.0, 1.0, 1.0)
	verifier_proche(e.degats[e.indice_de(id)], 11.0, 1e-3, "1 s à ×1,10")


func test_un_ennemi_qui_accelere_attaque_de_plus_en_plus_vite_sans_passer_sous_un_pas() -> void:
	var e := Ennemis.new(_d)
	var id := e.ajouter(0, Vector2(70.0, 0.0), 1.0e9, 50.0, 10.0, 55.0, 1.0, 1, 0)
	e.definir_croissance_par_coup(id, 1.0, 0.5)
	for _k: int in 600:
		e.avancer(DT, Vector2.ZERO, 60.0, 1.0, 1.0)
	var i := e.indice_de(id)
	verifier_proche(e.intervalle[i], float(_d.partie["pas_s"]), 1e-6, "délai plancher")


func test_les_degats_subis_reduisent_ce_que_les_ennemis_encaissent() -> void:
	var e := Ennemis.new(_d)
	var id := e.ajouter(
		0, Vector2(500.0, 0.0), 1000.0, 50.0, 1.0, 55.0, 1.0, 1, Types.Armure.AUCUNE
	)
	e.degats_subis = 0.25
	var reels := e.infliger(e.indice_de(id), 100.0, 0)
	verifier_proche(reels, 25.0, 1e-3)
	verifier_proche(e.pv[e.indice_de(id)], 975.0, 1e-3)


# --- Arène : groupes, chariot, boss ------------------------------------------------------------


func test_une_apparition_fait_sortir_en_moyenne_22_ennemis_sur_15() -> void:
	# Tour indestructible, graine fixe : 400 apparitions de la manche 1 (une toutes les 2 s).
	var d := AidesPartie.donnees({"partie.json": [[["tour", "pv"], 1.0e12]]})
	var a := Arene.new(d, 7)
	var mult := Planning.multiplicateurs(d, 1, 0.0)
	# Sans la montée par coup ni par seconde : la tour d'essai ne doit pas tomber.
	mult["par_coup"] = 1.0
	mult["par_seconde"] = 1.0
	a.demarrer_manche(1, Composition.unique(0), mult)
	var apparitions := 400
	var pas := roundi(float(apparitions) * float(d.partie["spawn_intervalle_depart"]) / DT)
	for _k: int in pas:
		a.avancer(DT)
	var ennemis := float(a.ennemis._suivant)
	var moyenne := ennemis / float(apparitions)
	verifier_proche(moyenne, 22.0 / 15.0, 0.15, "ennemis par apparition : %.3f" % moyenne)
	verifier(moyenne > 1.2, "plusieurs ennemis par apparition")


func test_les_groupes_d_apparition_ont_les_tailles_et_les_poids_de_la_map() -> void:
	var groupes: Array = _d.partie["apparition_groupes"]
	var total := 0.0
	var moyenne := 0.0
	for g: Dictionary in groupes:
		total += float(g["poids"])
		moyenne += float(g["poids"]) * float(g["taille"])
	verifier_proche(moyenne / total, 22.0 / 15.0, 1e-9, "taille moyenne")
	var tailles: Array[int] = []
	for g: Dictionary in groupes:
		tailles.append(int(g["taille"]))
	verifier_egal(tailles, [1, 2, 3, 4])


func test_le_plancher_d_apparition_est_celui_de_la_map() -> void:
	verifier_proche(float(_d.partie["spawn_plancher"]), 0.4, 1e-9)
	verifier_proche(float(_d.partie["spawn_baisse_par_manche"]), 0.08, 1e-9)
	verifier_proche(float(_d.partie["spawn_intervalle_depart"]), 2.0, 1e-9)


func test_le_chariot_d_or_vient_aux_manches_13_et_25_et_a_elles_seules() -> void:
	var planning := Planning.new(_d, 3)
	var convoi := _d.familles.size()
	for manche: int in range(1, 41):
		var comp := planning.tirer(manche)
		var est_convoi := comp.majoritaire() == convoi
		verifier_egal(est_convoi, manche == 13 or manche == 25, "manche %d" % manche)


func test_le_boss_ne_recoit_pas_les_multiplicateurs_de_manche() -> void:
	var a := Arene.new(_d, 5)
	a.demarrer_boss(_m(MANCHE_BOSS))
	var i := a.ennemis.indice_de(a.ennemis.ids[0])
	verifier_proche(a.ennemis.pv[i], float(_d.boss["pv"]), float(_d.boss["pv"]) * 1e-6)
	verifier_proche(a.ennemis.degats[i], float(_d.boss["degats"]), 1e-3)


func test_le_boss_frappe_plus_fort_et_plus_vite_a_chaque_coup() -> void:
	var a := Arene.new(_d, 5)
	a.demarrer_boss(_m(MANCHE_BOSS))
	var i := a.ennemis.indice_de(a.ennemis.ids[0])
	verifier_proche(a.ennemis.par_coup[i], float(_d.boss["degats_par_coup"]), 1e-6)
	verifier_proche(a.ennemis.accel_coup[i], float(_d.boss["cadence_par_coup"]), 1e-6)


# --- Économie, tour, efficacité ----------------------------------------------------------------


func test_l_economie_part_de_la_map_a_l_echelle_de_0_2() -> void:
	verifier_egal(int(_d.economie["or_depart"]), 1000)
	var e := Economie.new(_d)
	var stats := StatsTour.new()
	var periode := float(_d.economie["revenu_periode_s"])
	for manche: int in range(1, 31):
		# 50 or/s + 5 par manche, ×0,2, par versement de `periode` s.
		var attendu := (50.0 + 5.0 * float(manche - 1)) * 0.2 * periode
		verifier_egal(
			e.revenu_par_periode(manche, stats, 0.0), roundi(attendu), "manche %d" % manche
		)


func test_les_primes_ne_montent_pas_avec_la_manche() -> void:
	var e := Economie.new(_d)
	var stats := StatsTour.new()
	verifier_egal(e.prime(10, 1, stats), e.prime(10, 30, stats))


func test_la_tour_part_de_la_map_a_l_echelle_de_0_2() -> void:
	var tour: Dictionary = _d.partie["tour"]
	verifier_proche(float(tour["pv"]), 1500.0 * 0.2, 1e-9)
	verifier_proche(float(tour["armure"]), 0.0, 1e-9)
	verifier_proche(float(tour["regen"]), 0.0, 1e-9)


func test_les_armes_et_les_ameliorations_coutent_le_prix_de_leur_palier() -> void:
	var prix := {"commune": 100, "peu_commune": 400, "rare": 1000, "epique": 2000}
	for liste: Dictionary in [_d.armes, _d.ameliorations]:
		for id: String in liste:
			var offre: Dictionary = liste[id]
			var rarete: String = Types.NOMS_RARETES[int(offre["rarete"])]
			if prix.has(rarete):
				verifier_egal(int(offre["prix"]), int(prix[rarete]), id)


func test_les_raretes_de_fin_de_partie_coutent_plus_que_l_epique() -> void:
	for liste: Dictionary in [_d.armes, _d.ameliorations]:
		for id: String in liste:
			var offre: Dictionary = liste[id]
			var rarete: String = Types.NOMS_RARETES[int(offre["rarete"])]
			if rarete == "ancestrale" or rarete == "souveraine":
				verifier(int(offre["prix"]) > 2000, "%s : %d" % [id, int(offre["prix"])])


func test_la_relance_coute_le_prix_de_la_map_a_l_echelle() -> void:
	var relance: Dictionary = _d.boutique["relance"]
	verifier_egal(int(relance["cout_depart"]), 50)
	verifier_egal(int(relance["increment"]), 10)


func test_la_table_d_efficacite_est_celle_de_la_map() -> void:
	# Normal ×2 contre moyenne, perçant ×2 contre légère, magique ×2 contre lourde, siège ×2
	# contre fortifiée (l'armure « héros » de la map), chaos et le reste à ×1.
	var attendu := {
		"tranchant": {"moyenne": 2.0},
		"perçant": {"légère": 2.0},
		"magique": {"lourde": 2.0},
		"siège": {"fortifiée": 2.0},
		"chaos": {},
	}
	var lignes: Array = Types.NOMS_TYPES
	var colonnes: Array = Types.NOMS_ARMURES
	for ligne: int in lignes.size():
		var nom_type: String = lignes[ligne]
		for colonne: int in colonnes.size():
			var nom_armure: String = colonnes[colonne]
			var voulu: float = (attendu[nom_type] as Dictionary).get(nom_armure, 1.0)
			verifier_proche(
				float(_d.efficacite[ligne][colonne]),
				voulu,
				1e-9,
				"%s contre %s" % [nom_type, nom_armure]
			)
