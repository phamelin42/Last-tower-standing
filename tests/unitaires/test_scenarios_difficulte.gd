extends CasDeTest
## Scénarios de difficulté (T12.11). En mode rapport (`ScenariosDifficulte.GARDE` à `false`), seule
## la validité des tirages est exigée ; l'issue attendue est imprimée. En mode
## garde, elle l'est aussi.

const MANCHE_COURTE := 4


func avant_chaque() -> void:
	super.avant_chaque()
	if OS.get_environment("SCENARIOS_COMPLETS") == "1":
		delai_max = 3000.0


func _boss(manche: int, victoire: bool = false, duree_boss: float = 0.0) -> Dictionary:
	return {"manche": manche, "victoire": victoire, "duree_boss_s": duree_boss}


func test_l_issue_distingue_victoire_boss_atteint_et_mort_avant_ou_apres_la_20() -> void:
	var d := AidesPartie.donnees()
	var boss := int(d.partie["manche_boss"])
	var limite := ScenariosDifficulte.DUREE_BOSS_MAX_S
	verifier_egal(
		ScenariosDifficulte.issue(d, _boss(boss, true, limite)), ScenariosDifficulte.VICTOIRE
	)
	verifier_egal(
		ScenariosDifficulte.issue(d, _boss(boss, true, limite + 1.0)),
		ScenariosDifficulte.BOSS_ATTEINT,
		"battu trop lentement : le boss est atteint, pas vaincu à temps"
	)
	verifier_egal(ScenariosDifficulte.issue(d, _boss(boss)), ScenariosDifficulte.BOSS_ATTEINT)
	verifier_egal(ScenariosDifficulte.issue(d, _boss(boss - 1)), ScenariosDifficulte.MORT_APRES_20)
	var tardive := ScenariosDifficulte.MANCHE_MORT_TARDIVE
	verifier_egal(ScenariosDifficulte.issue(d, _boss(tardive)), ScenariosDifficulte.MORT_APRES_20)
	verifier_egal(
		ScenariosDifficulte.issue(d, _boss(tardive - 1)), ScenariosDifficulte.MORT_AVANT_20
	)


func test_la_repartition_brute_separe_les_cinq_cas() -> void:
	var d := AidesPartie.donnees()
	var boss := int(d.partie["manche_boss"])
	var limite := ScenariosDifficulte.DUREE_BOSS_MAX_S
	verifier_egal(
		ScenariosDifficulte.devenir(d, _boss(boss, true, limite)),
		ScenariosDifficulte.VICTOIRE_RAPIDE
	)
	verifier_egal(
		ScenariosDifficulte.devenir(d, _boss(boss, true, limite + 1.0)),
		ScenariosDifficulte.VICTOIRE_LENTE
	)
	verifier_egal(ScenariosDifficulte.devenir(d, _boss(boss)), ScenariosDifficulte.BOSS_NON_BATTU)
	verifier_egal(
		ScenariosDifficulte.devenir(d, _boss(boss - 1)), ScenariosDifficulte.MORT_APRES_20
	)
	verifier_egal(ScenariosDifficulte.devenir(d, _boss(5)), ScenariosDifficulte.MORT_AVANT_20)
	for cas: String in ScenariosDifficulte.DEVENIRS:
		verifier(ScenariosDifficulte.libelle_devenir(cas) != "", "devenir %s sans libellé" % cas)


## D26 (Phil, 02/12/2026) : un tirage chanceux atteint le boss, un tirage moyen tombe après la
## manche 20, un tirage pauvre tombe (avant la 20 le plus souvent). Mesuré sur 50 graines.
func test_chaque_classe_a_ses_issues_mesurees() -> void:
	verifier_egal(
		ScenariosDifficulte.ISSUE_DE_CLASSE[QualiteTirage.CHANCEUX],
		[ScenariosDifficulte.VICTOIRE, ScenariosDifficulte.BOSS_ATTEINT]
	)
	verifier_egal(
		ScenariosDifficulte.ISSUE_DE_CLASSE[QualiteTirage.MOYEN],
		[ScenariosDifficulte.MORT_APRES_20]
	)
	verifier_egal(
		ScenariosDifficulte.ISSUE_DE_CLASSE[QualiteTirage.PAUVRE],
		[ScenariosDifficulte.MORT_AVANT_20, ScenariosDifficulte.MORT_APRES_20]
	)


func test_la_part_de_boss_atteint_sans_victoire_en_600_s_reste_sous_son_plafond() -> void:
	verifier_proche(ScenariosDifficulte.PART_BOSS_SANS_VICTOIRE_MAX, 0.10, 1e-12)
	var brut := {
		ScenariosDifficulte.VICTOIRE_RAPIDE: 24,
		ScenariosDifficulte.VICTOIRE_LENTE: 1,
		ScenariosDifficulte.BOSS_NON_BATTU: 2,
		ScenariosDifficulte.MORT_AVANT_20: 13,
		ScenariosDifficulte.MORT_APRES_20: 10,
	}
	verifier_proche(ScenariosDifficulte.part_boss_sans_victoire(brut), 3.0 / 50.0, 1e-12)
	verifier(ScenariosDifficulte.boss_sans_victoire_assez_rare(brut), "6 % est rare")
	brut[ScenariosDifficulte.BOSS_NON_BATTU] = 6
	verifier_faux(ScenariosDifficulte.boss_sans_victoire_assez_rare(brut), "14 % n'est plus rare")
	verifier_proche(ScenariosDifficulte.part_boss_sans_victoire({}), 0.0, 1e-12, "aucune partie")


func test_les_scenarios_couvrent_la_victoire_le_boss_atteint_et_les_deux_morts() -> void:
	var vus := {}
	for s: Dictionary in ScenariosDifficulte.TOUS:
		vus[s["attendu"]] = true
	for issue: String in ScenariosDifficulte.ISSUES:
		verifier(vus.has(issue), "aucun scénario n'attend « %s »" % issue)


func test_une_victoire_doit_venir_en_moins_de_600_secondes_de_boss() -> void:
	var limite := ScenariosDifficulte.DUREE_BOSS_MAX_S
	verifier_egal(limite, 600.0)
	var vite := {"victoire": true, "duree_boss_s": limite}
	var lente := {"victoire": true, "duree_boss_s": limite + 1.0}
	verifier(ScenariosDifficulte.victoire_assez_rapide(vite), "600 s pile est dans la limite")
	verifier_faux(ScenariosDifficulte.victoire_assez_rapide(lente), "601 s dépasse la limite")
	verifier_faux(
		ScenariosDifficulte.victoire_assez_rapide({"victoire": false, "duree_boss_s": 0.0})
	)


func test_la_partie_rend_le_temps_passe_face_au_boss() -> void:
	var d := AidesPartie.donnees()
	var r := SimulationEquilibrage.jouer(d, 3, StrategiesJoueur.BONNE, MANCHE_COURTE)
	verifier_egal(r["duree_boss_s"], 0.0, "le boss n'est pas atteint à la manche 4")


func test_chaque_classe_a_son_issue_attendue() -> void:
	for classe: String in QualiteTirage.CLASSES:
		verifier(ScenariosDifficulte.ISSUE_DE_CLASSE.has(classe), "classe %s sans issue" % classe)
		for issue: String in ScenariosDifficulte.ISSUE_DE_CLASSE[classe]:
			verifier(ScenariosDifficulte.ISSUES.has(issue), "issue inconnue pour %s" % classe)


func test_les_scenarios_sont_bien_formes() -> void:
	verifier(
		(not ScenariosDifficulte.TOUS.is_empty()) or ScenariosDifficulte.ATTEND_BOUTIQUE,
		"aucun scénario alors que la boutique est prête"
	)
	var graines := {}
	for s: Dictionary in ScenariosDifficulte.TOUS:
		var cle := "%s/%s" % [s["graine"], s["strategie"]]
		verifier(not graines.has(cle), "scénario en double : %s" % cle)
		graines[cle] = true
		verifier(StrategiesJoueur.TOUTES.has(str(s["strategie"])), "robot inconnu : %s" % cle)
		verifier(QualiteTirage.CLASSES.has(str(s["classe"])), "classe inconnue : %s" % cle)
		verifier(
			(ScenariosDifficulte.ISSUE_DE_CLASSE[s["classe"]] as Array).has(s["attendu"]),
			"issue de %s hors de celles de sa classe" % cle
		)


## Les trois classes sont représentées : sans elles, la difficulté ne se jauge pas.
func test_les_trois_classes_ont_au_moins_un_scenario() -> void:
	if ScenariosDifficulte.TOUS.is_empty():
		verifier(ScenariosDifficulte.ATTEND_BOUTIQUE, "aucun scénario")
		return
	for classe: String in QualiteTirage.CLASSES:
		var trouve := false
		for s: Dictionary in ScenariosDifficulte.TOUS:
			trouve = trouve or str(s["classe"]) == classe
		verifier(trouve, "aucun scénario %s" % classe)


## Une partie complète dure des minutes : la suite ne joue que le début de chaque scénario (il doit
## se dérouler sans erreur). Les parties complètes, seules à dire le tirage et l'issue, se rejouent
## par `SCENARIOS_COMPLETS=1` ou par `tools/scenarios_difficulte.gd --scenarios`.
func test_chaque_scenario_donne_son_resultat_attendu() -> void:
	verifier(
		(not ScenariosDifficulte.TOUS.is_empty()) or ScenariosDifficulte.ATTEND_BOUTIQUE,
		"aucun scénario alors que la boutique est prête"
	)
	var complet := OS.get_environment("SCENARIOS_COMPLETS") == "1"
	var d := AidesPartie.donnees()
	for s: Dictionary in ScenariosDifficulte.TOUS:
		var jeu := ScenariosDifficulte.jouer(d, s, 0 if complet else MANCHE_COURTE)
		var resultat: Dictionary = jeu["resultat"]
		verifier(int(resultat["manche"]) >= 1, "%s : la partie n'a pas démarré" % s["nom"])
		if not complet:
			continue
		print(ScenariosDifficulte.ligne(jeu), " (attendu : %s)" % s["attendu"])
		var classe: String = jeu["qualite"]["classe"]
		verifier(
			bool(jeu["tirage_conforme"]),
			"graine %d : le tirage est %s, pas %s" % [s["graine"], classe, s["classe"]]
		)
		if ScenariosDifficulte.GARDE:
			verifier(
				bool(jeu["issue_conforme"]),
				(
					"graine %d (%s) : %s au lieu de %s"
					% [s["graine"], s["classe"], jeu["issue"], s["attendu"]]
				)
			)


func test_un_scenario_rejoue_donne_le_meme_resultat() -> void:
	var d := AidesPartie.donnees()
	var s := {
		"nom": "essai",
		"graine": 3,
		"strategie": StrategiesJoueur.BONNE,
		"classe": QualiteTirage.MOYEN,
		"attendu": ScenariosDifficulte.BOSS_ATTEINT,
	}
	var un := ScenariosDifficulte.jouer(d, s, MANCHE_COURTE)
	var deux := ScenariosDifficulte.jouer(d, s, MANCHE_COURTE)
	var r1: Dictionary = un["resultat"]
	var r2: Dictionary = deux["resultat"]
	verifier_egal(un["qualite"], deux["qualite"])
	verifier_egal(r1["manche"], r2["manche"])
	verifier_egal(r1["armes"], r2["armes"])
	verifier_egal(r1["ameliorations"], r2["ameliorations"])


func test_une_partie_courte_rend_ce_que_le_joueur_porte() -> void:
	var d := AidesPartie.donnees()
	var s := {"graine": 3, "strategie": StrategiesJoueur.BONNE, "classe": "", "attendu": ""}
	var jeu := ScenariosDifficulte.jouer(d, s, MANCHE_COURTE)
	var resultat: Dictionary = jeu["resultat"]
	var armes: Dictionary = resultat["armes"]
	verifier(armes.size() > 0, "aucune arme portée")
	verifier(float(jeu["qualite"]["or_depense"]) > 0.0, "aucun or dépensé")
	verifier(float(jeu["qualite"]["or_gagne"]) > 0.0, "aucun or gagné")
