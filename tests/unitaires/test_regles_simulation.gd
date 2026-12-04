extends CasDeTest
## Les cinq règles de la simulation relevées en écrivant les descriptions des offres (suivi S8) :
## ce que la joueuse obtient réellement du givre, des épines, des morts par poison ou brûlure, du
## et de l'aura. Le revenu acheté a ses tests dans `test_economie.gd`.

const DT := 0.05
const GRAINE := 99
const PV := 1000.0

var d: Donnees


func avant_chaque() -> void:
	d = AidesPartie.donnees_de_banc()


func _avancer(a: Arene, pas: int) -> void:
	for _i: int in pas:
		a.avancer(DT)


func _vue(a: Arene) -> VueArene:
	return a.vue(Types.Phase.MANCHE, 10.0, -1, false)


func _avec_amelioration(a: Arene, id: String, nombre: int) -> void:
	a.inventaire.ameliorations[id] = nombre
	a.synchroniser()


## Un ennemi immobile (vitesse 0), sans prime.
func _ennemi(a: Arene, position: Vector2, pv: float, portee: float, degats: float) -> int:
	return a.ennemis.ajouter(0, position, pv, 0.0, degats, portee, 0.01, 0, 4)


# --- 1. Givre : un gel après `cumuls_max` coups (spec §5.4) -----------------------------------


func test_le_givre_ralentit_a_chaque_coup_puis_gele_au_dernier_cumul() -> void:
	var a := Arene.new(d, GRAINE)
	var id := _ennemi(a, Vector2(900, 0), PV, 30.0, 0.0)
	var i := a.ennemis.indice_de(id)
	var cumuls_max := int(d.partie["givre"]["cumuls_max"])
	verifier(cumuls_max >= 2, "contrôle : plusieurs coups sont nécessaires")
	for coup: int in range(1, cumuls_max):
		a.ennemis.givrer(i, 1.0)
		verifier_egal(a.ennemis.givre_cumuls[i], coup, "un cran par coup (coup %d)" % coup)
		verifier_faux(a.ennemis.gel[i] > 0.0, "pas de gel avant le dernier cumul (coup %d)" % coup)
	a.ennemis.givrer(i, 1.0)
	verifier(a.ennemis.gel[i] > 0.0, "le coup qui atteint %d cumuls gèle" % cumuls_max)
	verifier_egal(a.ennemis.givre_cumuls[i], 0, "le gel remet les cumuls à zéro")


func test_le_plafond_du_givre_est_atteignable_avant_le_gel() -> void:
	var givre: Dictionary = d.partie["givre"]
	# Le dernier cumul gèle et remet le compteur à zéro : le ralentissement le plus fort qu'on
	# subit est celui de `cumuls_max − 1` coups. Un plafond au-dessus ne servirait jamais.
	var maximum := (int(givre["cumuls_max"]) - 1) * float(givre["ralentissement_par_cumul"])
	verifier(
		maximum >= float(givre["plafond"]) - 0.0001,
		"plafond %s hors d'atteinte (max %s)" % [givre["plafond"], maximum]
	)


# --- 2. Épines : le boss est au corps à corps (Phil, 27/11/2026) ------------------------------


func test_le_boss_subit_les_epines_comme_un_ennemi_au_corps_a_corps() -> void:
	var a := Arene.new(d, GRAINE)
	_avec_amelioration(a, "couronne_d_epines", 1)
	var mult := {"pv": 1.0, "degats": 1.0, "vitesse": 0.0, "resistance_controle": 1.0}
	a.demarrer_boss(mult)
	var boss := a.ennemis.indice_de(a.ennemis.ids[0])
	a.ennemis.pos[boss] = Vector2(100, 0)
	var avant := float(a.ennemis.pv[boss])
	_avancer(a, 4)
	verifier(a.ennemis.pv[boss] < avant, "le boss attaque au contact : les épines le blessent")
	verifier(_vue(a).tour_pv < a.tour_pv_max(), "contrôle : la tour a bien été attaquée")


# --- 3. Morts par poison ou brûlure : pas de soin à la mort -----------------------------------


func test_un_ennemi_tue_par_poison_ou_brulure_ne_soigne_pas_la_tour() -> void:
	for statut: String in ["poison", "brulure"]:
		var a := Arene.new(d, GRAINE)
		_avec_amelioration(a, "calice_des_vaincus", 1)
		a.pv = 500.0
		var id := _ennemi(a, Vector2(1300, 0), 100.0, 30.0, 0.0)
		var i := a.ennemis.indice_de(id)
		if statut == "poison":
			a.ennemis.empoisonner(i, 100.0, 0.5)
		else:
			a.ennemis.bruler(i, 1.0, 100.0, 0.5)
		_avancer(a, 20)
		verifier_egal(a.nombre_ennemis(), 0, "%s : l'ennemi est mort" % statut)
		verifier_proche(_vue(a).tour_pv, 500.0, 0.0001, "%s : aucun soin à la mort" % statut)


func test_un_ennemi_tue_par_un_coup_soigne_la_tour() -> void:
	var a := Arene.new(d, GRAINE)
	_avec_amelioration(a, "calice_des_vaincus", 1)
	a.inventaire.ajouter("etincelle_runique")
	a.synchroniser()
	a.pv = 500.0
	_ennemi(a, Vector2(300, 0), 1.0, 30.0, 0.0)
	_avancer(a, 4)
	verifier_egal(a.nombre_ennemis(), 0, "contrôle : l'ennemi est mort du coup")
	var soin := float(d.ameliorations["calice_des_vaincus"]["effets"][0]["valeur"])
	verifier_proche(_vue(a).tour_pv, 500.0 + soin, 0.0001, "la mort au coup rend le soin du calice")


# --- 5. Aura : son rayon et sa période, pas la portée ni la recharge de l'arme ---------------


func test_l_aura_suit_son_rayon_et_sa_periode_pas_la_portee_ni_la_recharge() -> void:
	var def := {
		"id": "aura_test",
		"nom": "Aura",
		"description": "Pour les tests.",
		"rarete": 0,
		"prix": 1,
		"type_degats": Types.TypeDegats.CHAOS,
		"degats": 10.0,
		"recharge": 100.0,
		"portee": 50.0,
		"ciblage": Types.Ciblage.PLUS_PROCHE,
		"effets": [{"kind": "aura", "rayon": 280.0, "periode": 0.5}],
		"statuts": [],
	}
	var a := Arene.new(d, GRAINE)
	a.armes.append(ArmeEquipee.new(def))
	var dans_le_rayon := _ennemi(a, Vector2(250, 0), PV, 30.0, 0.0)
	var hors_du_rayon := _ennemi(a, Vector2(0, 320), PV, 30.0, 0.0)
	_avancer(a, 20)
	var i := a.ennemis.indice_de(dans_le_rayon)
	var j := a.ennemis.indice_de(hors_du_rayon)
	# Une seconde de jeu, période de 0,5 s : un coup au premier pas, un autre une demi-seconde après.
	verifier_proche(a.ennemis.pv[i], PV - 20.0, 0.01, "deux frappes malgré une recharge de 100 s")
	verifier_proche(a.ennemis.pv[j], PV, 0.0001, "hors du rayon, hors de portée : intact")
