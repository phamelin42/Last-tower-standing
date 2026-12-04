extends CasDeTest
## Vitesses des ennemis. Le retour de Phil du 25/11 (« trop lents », chaque vitesse au moins une
## fois et demie celle d'avant) est remplacé par le calage sur la map (Phil, 01/12/2026) : tous
## les ennemis marchent à la vitesse de la map (50, ramenée à nos pixels par le rapport des
## distances 1300 / 1200), le chariot d'or à 75 et le boss à 200 ; ce qui les accélère est la
## table de difficulté (+10 % par manche au début). Les valeurs viennent de `data/ennemis.json`.

const RAPPORT_DISTANCE := 1300.0 / 1200.0
const EPSILON := 0.01
## Vitesses de la map, avant le rapport des distances.
const VITESSE_ENNEMIS_MAP := 50.0
const VITESSE_CONVOI_MAP := 75.0
const VITESSE_BOSS_MAP := 200.0

var d: Donnees


func avant_chaque() -> void:
	d = Donnees.charger()


func test_toute_famille_marche_a_la_vitesse_de_la_map() -> void:
	verifier(d.familles.size() > 0, "des familles sont chargées")
	for famille: Dictionary in d.familles:
		verifier_proche(
			float(famille["vitesse"]),
			VITESSE_ENNEMIS_MAP * RAPPORT_DISTANCE,
			EPSILON,
			String(famille["id"])
		)


func test_le_convoi_et_le_boss_vont_a_la_vitesse_de_la_map() -> void:
	verifier_proche(float(d.convoi["vitesse"]), VITESSE_CONVOI_MAP * RAPPORT_DISTANCE, EPSILON)
	verifier_proche(float(d.boss["vitesse"]), VITESSE_BOSS_MAP * RAPPORT_DISTANCE, 0.1)


func test_aucun_modele_ne_porte_de_raison_de_lenteur_puisqu_aucun_n_est_plus_lent() -> void:
	var brut: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/ennemis.json")
	)
	for modele: Dictionary in brut["modeles"]:
		verifier(String(modele["raison_lenteur"]).is_empty(), String(modele["id"]))


func test_la_vitesse_monte_a_chaque_manche_de_la_table() -> void:
	for manche: int in range(1, 41):
		verifier(
			(
				float(Planning.multiplicateurs(d, manche + 1, 0.0)["vitesse"])
				> float(Planning.multiplicateurs(d, manche, 0.0)["vitesse"])
			),
			"manche %d" % manche
		)


func test_un_ennemi_avance_de_vitesse_fois_multiplicateur_par_seconde() -> void:
	for multiplicateur: float in [0.5, 1.0, 1.5, 2.0]:
		var e := Ennemis.new(d)
		var id := e.ajouter(0, Vector2(1000.0, 0.0), 100.0, 80.0, 0.0, 40.0, 1.0, 0, 0)
		for _pas: int in 20:
			e.avancer(0.05, Vector2.ZERO, 60.0, multiplicateur, 1.0)
		var parcouru := 1000.0 - e.pos[e.indice_de(id)].x
		verifier_proche(parcouru, 80.0 * multiplicateur, 0.01, "multiplicateur %s" % multiplicateur)
