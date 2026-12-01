extends CasDeTest
## Arène sous charge : plus de 1 000 ennemis au plancher d'apparition, durée moyenne d'un pas.

const DT := 0.05
const GRAINE := 5
## Budget au rapport entre le pas (10e centile, voir `MesurePas`) et l'étalon de la même exécution.
## Rapports relevés dans les journaux de la CI du 27/11/2026 (4 exécutions, étalon de 0,11 à
## 0,22 ms) : attaquants au contact 3,3 à 4,0, ennemis en marche 2,9 à 3,2, ennemis immobiles
## 2,8 à 3,1, quarante armes 3,4 à 4,2. Les plafonds valent environ trois fois le pire : une marge
## réelle, là où 2,5 ms en laissait de 3 à 7. Le catalogue complet a les siens, `test_cout_du_pas`.
const RAPPORT_ATTAQUANTS_MAX := 12.0
const RAPPORT_MARCHE_MAX := 10.0
const RAPPORT_IMMOBILES_MAX := 10.0
const RAPPORT_QUARANTE_ARMES_MAX := 13.0
## Plafond en millisecondes, très large : il ne sert que si l'étalon lui-même se déréglait.
const PLAFOND_ABSOLU_MS := 20.0

var d: Donnees


func avant_chaque() -> void:
	d = Donnees.charger()
	d.partie["tour"]["pv"] = 1e9  # la tour tient : l'arène ne finit pas avant la mesure


func _mult(vitesse: float) -> Dictionary:
	# PV élevés : les armes équipées (plus fortes depuis le calage) ne vident pas l arène avant la mesure.
	return {"pv": 1.0e5, "degats": 1.0, "vitesse": vitesse, "resistance_controle": 1.0}


func _equiper(a: Arene) -> void:
	for id: String in ["de_pipe", "orbe_de_brume", "moulinet_de_cuivre", "mine_de_forge"]:
		a.inventaire.ajouter(id)
	a.synchroniser()


## Fait monter l'arène à plus de `seuil` ennemis, puis mesure `pas` pas : coût d'un pas en ms.
func _mesurer(a: Arene, seuil: int, pas: int) -> float:
	var garde := 0
	while a.nombre_ennemis() < seuil and garde < 6000:
		a.avancer(DT)
		garde += 1
	verifier(a.nombre_ennemis() >= seuil, "au moins %d ennemis (%d)" % [seuil, a.nombre_ennemis()])
	# Blocs de quatre pas : chacun contient exactement une lecture de la vue. Le budget se juge au
	# 10e centile des blocs (voir `MesurePas`), pas à la moyenne qui suit la charge de la machine.
	var blocs := PackedInt32Array()
	for _b: int in pas / 4:
		var debut := Time.get_ticks_usec()
		for _i: int in 4:
			a.avancer(DT)
			if a.tick_courant() % 4 == 0:
				a.vue(Types.Phase.MANCHE, 1.0, -1, false)  # le rendu lit la vue à 15 Hz environ
		blocs.append(Time.get_ticks_usec() - debut)
	var rapide := MesurePas.centile_bas_ms(blocs, 4)
	print("  [mesure] %d ennemis, %.3f ms par pas (10e centile)" % [a.nombre_ennemis(), rapide])
	return rapide


## Juge un pas mesuré : son rapport à l'étalon reste sous `rapport_max`, et l'alarme absolue large.
func _juger(ms: float, etalon: float, rapport_max: float, titre: String) -> void:
	var rapport := ms / etalon
	print("  [mesure] %s : rapport %.2f à l'étalon de %.3f ms" % [titre, rapport, etalon])
	verifier(
		rapport < rapport_max,
		"%s : %.3f ms par pas, rapport %.2f (plafond %.1f)" % [titre, ms, rapport, rapport_max]
	)
	verifier(
		ms < PLAFOND_ABSOLU_MS, "%s : %.3f ms par pas (alarme %s)" % [titre, ms, PLAFOND_ABSOLU_MS]
	)


func test_mille_ennemis_immobiles_au_plancher_reste_dans_son_budget_relatif() -> void:
	var a := Arene.new(d, GRAINE)
	_equiper(a)
	a.demarrer_manche(40, Composition.unique(0), _mult(0.0))
	var etalon := MesurePas.etalon_ms()
	_juger(_mesurer(a, 1000, 200), etalon, RAPPORT_IMMOBILES_MAX, "mille ennemis immobiles")


func test_mille_ennemis_en_marche_reste_dans_son_budget_relatif() -> void:
	var a := Arene.new(d, GRAINE)
	_equiper(a)
	a.demarrer_manche(40, Composition.unique(0), _mult(0.05))
	var etalon := MesurePas.etalon_ms()
	_juger(_mesurer(a, 1000, 200), etalon, RAPPORT_MARCHE_MAX, "mille ennemis en marche")


func test_aucune_fuite_de_tableaux_apres_de_longues_manches() -> void:
	var a := Arene.new(d, GRAINE)
	_equiper(a)
	a.demarrer_manche(40, Composition.unique(0), _mult(3.0))
	for _i: int in 6000:
		a.avancer(DT)
	var n := a.ennemis.taille
	verifier_egal(a.ennemis.ids.size(), n, "aucun mort oublié dans les tableaux après la purge")
	verifier_egal(a.ennemis.pv.size(), n, "tous les tableaux ont la même longueur")
	verifier(a.nombre_ennemis() < 1500, "les armes et la tour tuent : le nombre se stabilise")


func test_mille_attaquants_au_corps_a_corps_avec_epines_reste_dans_son_budget_relatif() -> void:
	var a := Arene.new(d, GRAINE)
	_equiper(a)
	a.inventaire.ameliorations["couronne_d_epines"] = 1
	a.inventaire.ameliorations["meurtrieres_biaisees"] = 5
	a.synchroniser()
	for k: int in 1200:
		var angle := TAU * float(k) / 1200.0
		var p := Vector2.from_angle(angle) * 100.0
		a.ennemis.ajouter(0, p, 1e7, 0.0, 5.0, 40.0, 4.0, 1, Types.Armure.AUCUNE)
	var etalon := MesurePas.etalon_ms()
	var durees := PackedInt32Array()
	for _i: int in 200:
		var debut := Time.get_ticks_usec()
		a.avancer(DT)
		durees.append(Time.get_ticks_usec() - debut)
	var ms := MesurePas.centile_bas_ms(durees)
	_juger(ms, etalon, RAPPORT_ATTAQUANTS_MAX, "1200 attaquants au contact")
	verifier(not a.est_detruite(), "la tour tient")


func test_quarante_armes_contre_mille_ennemis_reste_dans_son_budget_relatif() -> void:
	var a := Arene.new(d, GRAINE)
	var ids: Array = d.armes.keys()
	# Chaque arme du catalogue, puis des doublons jusqu'à quarante.
	for i: int in maxi(ids.size(), 40):
		a.inventaire.ajouter(str(ids[i % ids.size()]))
		if a.inventaire.armes.size() >= maxi(ids.size(), 40):
			break
	a.synchroniser()
	verifier(a.inventaire.armes.size() >= 40, "au moins quarante armes équipées")
	a.demarrer_manche(40, Composition.unique(0), _mult(0.0))
	var etalon := MesurePas.etalon_ms()
	var ms := _mesurer(a, 1000, 200)
	_juger(ms, etalon, RAPPORT_QUARANTE_ARMES_MAX, "%d armes" % a.inventaire.armes.size())
