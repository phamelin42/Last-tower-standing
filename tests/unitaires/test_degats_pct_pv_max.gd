extends CasDeTest
## D24 : une amélioration de fin de partie ajoute à chaque coup un pourcentage des PV max de la
## cible. Cumulable jusqu'à un plafond (`partie.json`, `ameliorations.pct_pv_max_plafond`), bien
## plus bas contre le boss (`pct_pv_max_boss_ratio`). Sans la stat, un coup ne change pas.

const DT := 0.05
const PV_MAX := 1.0e6
const COUP := 1.0
const VALEURS: Array[float] = [0.0005, 0.002, 0.01, 0.03]

var d: Donnees
var e: Ennemis


func avant_chaque() -> void:
	d = AidesPartie.donnees()
	e = Ennemis.new(d)


func _plafond() -> float:
	return float((d.partie["ameliorations"] as Dictionary)["pct_pv_max_plafond"])


func _ratio_boss() -> float:
	return float((d.partie["ameliorations"] as Dictionary)["pct_pv_max_boss_ratio"])


func _def() -> Dictionary:
	return {
		"id": "arme_de_test",
		"nom": "Arme de test",
		"description": "Pour les tests.",
		"rarete": 0,
		"prix": 1,
		"type_degats": Types.TypeDegats.CHAOS,
		"degats": COUP,
		"recharge": 1.0,
		"portee": 600,
		"ciblage": Types.Ciblage.PLUS_PROCHE,
		"effets": [{"kind": "cible_unique"}],
		"statuts": [],
	}


## PV perdus par un ennemi de `armure` à PV_MAX sous un coup de la tour qui porte `valeur`.
func _perdu(valeur: float, armure: int = Types.Armure.AUCUNE) -> float:
	e = Ennemis.new(d)
	var id := e.ajouter(0, Vector2(300, 0), PV_MAX, 0.0, 0.0, 40.0, 1.0, 1, armure)
	var stats := StatsTour.new()
	stats.degats_pct_pv_max = valeur
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	Tir.avancer_arme(
		ArmeEquipee.new(_def()), DT, stats, e, Vector2.ZERO, d, rng, 1.0, Tir.Bilan.new()
	)
	return PV_MAX - e.pv[e.indice_de(id)]


func test_un_coup_ajoute_le_pourcentage_des_pv_max_de_la_cible() -> void:
	var base := _perdu(0.0)
	verifier(base > 0.0, "le coup de base touche (%s)" % base)
	for valeur: float in VALEURS:
		var attendu := minf(valeur, _plafond()) * PV_MAX
		verifier_proche(
			_perdu(valeur) - base, attendu, attendu * 0.001 + 0.01, "valeur %s" % valeur
		)


func test_sans_la_stat_un_coup_ne_change_pas() -> void:
	verifier_egal(_perdu(0.0), _perdu(0.0))
	verifier(_perdu(0.0) < 10.0 * COUP, "un coup de 1 reste un coup de 1")


func test_le_cumul_s_arrete_au_plafond_pour_tous_les_exemplaires() -> void:
	var base := _perdu(0.0)
	for copies: int in range(1, 41):
		var valeur := 0.004 * float(copies)
		var gain := (_perdu(valeur) - base) / PV_MAX
		verifier(
			gain <= _plafond() + 0.000001,
			"%d exemplaires : %s au-dessus du plafond" % [copies, gain]
		)
		verifier_proche(gain, minf(valeur, _plafond()), 0.000001, "%d exemplaires" % copies)


func test_le_boss_n_encaisse_que_le_ratio_du_plafond() -> void:
	verifier(_ratio_boss() > 0.0 and _ratio_boss() <= 0.02, "ratio boss : %s" % _ratio_boss())
	var base := _perdu(0.0, Types.Armure.BOSS)
	for valeur: float in VALEURS:
		var attendu := minf(valeur, _plafond()) * _ratio_boss() * PV_MAX
		var gain := _perdu(valeur, Types.Armure.BOSS) - base
		verifier_proche(gain, attendu, attendu * 0.001 + 0.01, "boss, valeur %s" % valeur)
		verifier(gain < minf(valeur, _plafond()) * PV_MAX, "le boss prend moins que la horde")


func test_un_ennemi_tue_par_le_pourcentage_donne_sa_prime_et_compte_une_elimination() -> void:
	d.partie["ameliorations"]["pct_pv_max_plafond"] = 1.0
	var a := Arene.new(d, 99)
	a.demarrer_manche(
		1,
		Composition.unique(0),
		{"pv": 1.0, "degats": 1.0, "vitesse": 0.0, "resistance_controle": 1.0}
	)
	d.ameliorations["essai_pct"] = {
		"id": "essai_pct",
		"nom": "essai_pct",
		"description": "essai_pct",
		"rarete": Types.Rarete.COMMUNE,
		"prix": 1,
		"categorie": Types.Categorie.AMELIORATION,
		"famille": "degats_global",
		"effets": [{"stat": "degats_pct_pv_max", "valeur": 1.0}],
	}
	a.inventaire.ajouter("essai_pct")
	var arme := ""
	for id: String in d.armes:
		if (d.armes[id] as Dictionary)["effets"][0]["kind"] == "cible_unique":
			arme = id
			break
	verifier(not arme.is_empty())
	a.inventaire.ajouter(arme)
	a.synchroniser()
	var id_ennemi := a.ennemis.ajouter(
		0, Vector2(200, 0), 1.0e9, 0.0, 0.0, 40.0, 1.0, 7, Types.Armure.AUCUNE
	)
	var avant := a.economie.or_gagne_primes
	for _k: int in 200:
		a.avancer(DT)
		if a.ennemis.indice_de(id_ennemi) < 0:
			break
	verifier_egal(a.ennemis.indice_de(id_ennemi), -1, "l'ennemi de 10⁹ PV tombe en un coup")
	verifier(a.economie.or_gagne_primes > avant, "sa prime est versée")
