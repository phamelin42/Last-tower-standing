extends CasDeTest
## D25 (Phil, 30/11/2026) : « La difficulté doit être linéaire, pas des murs. » Après la table
## (manche 20), les PV et les dégâts des ennemis croissent d'une quantité fixe par manche, sans
## palier ; les dégâts ennemis sont multipliés par `multiplicateur_degats`.

const MANCHE_TABLE := 20
const MANCHES := 80

var _d: Donnees


func avant_chaque() -> void:
	_d = AidesPartie.donnees()


func _m(manche: int) -> Dictionary:
	return Planning.multiplicateurs(_d, manche, 0.0)


func test_les_pv_croissent_d_une_quantite_fixe_apres_la_table() -> void:
	var pente: float = float((_d.difficulte["lineaire"] as Dictionary)["pv_par_manche"])
	verifier(pente > 0.0, "la pente des PV est positive")
	var base: float = float(_m(MANCHE_TABLE)["pv"])
	for manche: int in range(MANCHE_TABLE + 1, MANCHES + 1):
		var attendu: float = base + pente * float(manche - MANCHE_TABLE)
		verifier_proche(float(_m(manche)["pv"]), attendu, attendu * 1e-9, "pv manche %d" % manche)


func test_aucun_palier_les_pas_de_pv_sont_egaux_apres_la_table() -> void:
	var precedent: float = float(_m(MANCHE_TABLE)["pv"])
	var pas_attendu: float = float(_m(MANCHE_TABLE + 1)["pv"]) - precedent
	for manche: int in range(MANCHE_TABLE + 1, MANCHES + 1):
		var v: float = float(_m(manche)["pv"])
		verifier_proche(v - precedent, pas_attendu, pas_attendu * 1e-9, "pas manche %d" % manche)
		precedent = v


func test_les_degats_croissent_de_0_1_par_manche_apres_la_table() -> void:
	var mult: float = float(_d.difficulte["multiplicateur_degats"])
	var base: float = float(_m(MANCHE_TABLE)["degats"])
	for manche: int in range(MANCHE_TABLE + 1, MANCHES + 1):
		var attendu: float = base + 0.1 * mult * float(manche - MANCHE_TABLE)
		verifier_proche(float(_m(manche)["degats"]), attendu, 1e-9, "dégâts manche %d" % manche)


func test_la_courbe_est_continue_a_la_manche_20_et_croit_strictement() -> void:
	var precedent: Dictionary = _m(1)
	for manche: int in range(2, MANCHES + 1):
		var m: Dictionary = _m(manche)
		verifier(float(m["pv"]) > float(precedent["pv"]), "pv croît à la manche %d" % manche)
		verifier(float(m["degats"]) > float(precedent["degats"]), "dégâts croissent %d" % manche)
		precedent = m


func test_les_degats_ennemis_sont_triples() -> void:
	verifier_proche(float(_d.difficulte["multiplicateur_degats"]), 3.0, 1e-12)
	verifier_proche(float(_m(1)["degats"]), 0.2 * 3.0, 1e-9, "manche 1")
	verifier_proche(float(_m(MANCHE_TABLE)["degats"]), 0.417 * 3.0, 1e-9, "manche 20")


func test_les_pv_de_la_manche_20_restent_ceux_de_la_table() -> void:
	verifier_proche(float(_m(MANCHE_TABLE)["pv"]), 1.754, 1e-9)
	verifier_proche(float(_m(1)["pv"]), 1.0, 1e-9)


func test_la_courbe_est_une_donnee_validee() -> void:
	for cle: String in ["pv_par_manche", "degats_par_manche"]:
		for mauvaise: Variant in [-1.0, "2", null]:
			var brut := AidesPartie.brut()
			AidesPartie.regler(brut, "difficulte.json", ["lineaire", cle], mauvaise)
			var messages := Donnees.valider(brut)
			verifier(not messages.is_empty(), "%s = %s accepté" % [cle, str(mauvaise)])
	for mauvaise: Variant in [0.0, -1.0, "3", null]:
		var brut := AidesPartie.brut()
		AidesPartie.regler(brut, "difficulte.json", ["multiplicateur_degats"], mauvaise)
		verifier(
			not Donnees.valider(brut).is_empty(), "multiplicateur = %s accepté" % str(mauvaise)
		)
