extends CasDeTest
## Coût d'un pas de simulation avec le catalogue complet (S27). Une partie de huit joueurs avance
## huit arènes dans les 50 ms d'un pas à 20 Hz : chacune vise moins de 5 ms au 10e centile
## (`MesurePas`), même avec toutes les armes et améliorations, mille ennemis et 64 alliés. Le profil
## du 27/11/2026 a trouvé l'essentiel du coût dans le contexte de tir reconstruit pour chaque arme
## prête, à chaque pas, même sans ennemi à sa portée.

const DT := 0.05
const GRAINE := 5
## Le budget se juge au rapport entre le coût du pas et celui d'un étalon mesuré dans la même
## exécution (`_etalon_ms`) : une machine chargée ralentit l'un comme l'autre, le rapport garde son
## sens, alors qu'un plafond en millisecondes a échoué sous la charge de quatre sessions (7,05 ms
## pour 7,0). Rapports mesurés le 27/11/2026 avec 90 armes, au repos et sous cinq boucles qui
## saturent les quatre cœurs : sans ennemi 2,7 à 2,8 ; 500 ennemis 22 à 27 ; mille ennemis 36 à 42 ;
## mille ennemis et 64 alliés 38 à 42. Les plafonds valent environ 1,5 à 1,8 fois ces valeurs : une
## marge réelle, et le coût d'avant S27 (rapports de 57 sans ennemi, 70 et 76 avec mille ennemis)
## les dépasse.
const RAPPORT_SANS_ENNEMI_MAX := 5.0
const RAPPORT_500_ENNEMIS_MAX := 40.0
## Mille ennemis à portée de toutes les armes, ou mille ennemis et 64 alliés : le pire cas de la
## manche 31 (10,1 et 11,0 ms avant S27, 5,3 et 5,6 ms après). Le plan en vise 5 : voir T12.9.
const RAPPORT_EXTREME_MAX := 65.0
## Rapports mesurés le 30/11/2026 (500 ennemis, 90 armes) : 535 à 587 avant le décalage (59 à
## 66 ms), 59 à 94 après (10,4 à 10,7 ms). Le plafond tient entre les deux.
const RAPPORT_PIRE_PAS_MAX := 200.0
## Plafond en millisecondes, très large : il ne sert que si l'étalon lui-même se déréglait.
const PLAFOND_ABSOLU_MS := 20.0

var d: Donnees


func avant_chaque() -> void:
	delai_max = 60.0
	d = Donnees.charger()
	d.partie["tour"]["pv"] = 1.0e12


## Une arène qui porte tout le catalogue, avec ses ennemis immobiles (vitesse nulle) au plancher.
func _arene() -> Arene:
	var a := Arene.new(d, GRAINE)
	for id: String in d.ids_catalogue:
		a.inventaire.ajouter(id)
	a.synchroniser()
	var mult := {"pv": 1.0, "degats": 1.0, "vitesse": 0.0, "resistance_controle": 1.0}
	a.demarrer_manche(20, Composition.unique(0), mult)
	return a


## Mesure `pas` pas après un échauffement : 10e centile des blocs de quatre pas, en ms par pas, le
## rendu lisant la vue à 15 Hz environ.
func _mesurer(a: Arene, pas: int) -> float:
	for _i: int in 40:
		a.avancer(DT)
	var blocs := PackedInt32Array()
	for _b: int in pas / 4:
		var debut := Time.get_ticks_usec()
		for _i: int in 4:
			a.avancer(DT)
			if a.tick_courant() % 4 == 0:
				a.vue(Types.Phase.MANCHE, 1.0, -1, false)
		blocs.append(Time.get_ticks_usec() - debut)
	return MesurePas.centile_bas_ms(blocs, 4)


## Mesure puis juge un scénario : le pas, divisé par l'étalon de la même exécution, reste sous
## `rapport_max` ; le plafond absolu n'est qu'une alarme large.
func _juger(a: Arene, rapport_max: float, titre: String) -> void:
	var etalon := MesurePas.etalon_ms()
	var ms := _mesurer(a, 200)
	var rapport := ms / etalon
	print(
		(
			"  [mesure] %s : %.3f ms par pas (10e centile), étalon %.3f ms, rapport %.2f"
			% [titre, ms, etalon, rapport]
		)
	)
	verifier(
		rapport < rapport_max,
		"%s : rapport %.2f au pas / étalon (plafond %.2f)" % [titre, rapport, rapport_max]
	)
	verifier(
		ms < PLAFOND_ABSOLU_MS, "%s : %.3f ms par pas (alarme %s)" % [titre, ms, PLAFOND_ABSOLU_MS]
	)


## Mille ennemis immobiles et presque invulnérables autour de la tour, à portée des armes :
## avec le catalogue complet, les ennemis qui apparaissent seuls meurent avant d'être mille.
func _monter_a(a: Arene, ennemis: int) -> void:
	for n: int in ennemis:
		var distance := 150.0 + float(n % 150)
		var p := Vector2.from_angle(float(n) * 0.0188496) * distance
		a.ennemis.ajouter(0, p, 1.0e12, 0.0, 1.0, 45.0, 1.0, 1, Types.Armure.LEGERE)
	verifier(
		a.nombre_ennemis() >= ennemis, "au moins %d ennemis (%d)" % [ennemis, a.nombre_ennemis()]
	)


func test_le_catalogue_complet_sans_ennemi_reste_dans_son_budget_relatif() -> void:
	var a := _arene()
	verifier_egal(a.armes.size(), d.armes.size(), "toutes les armes sont montées")
	_juger(a, RAPPORT_SANS_ENNEMI_MAX, "%d armes, aucun ennemi" % a.armes.size())


func test_le_catalogue_complet_contre_500_ennemis_reste_dans_son_budget_relatif() -> void:
	var a := _arene()
	_monter_a(a, 500)
	_juger(
		a, RAPPORT_500_ENNEMIS_MAX, "%d armes, %d ennemis" % [a.armes.size(), a.nombre_ennemis()]
	)


## Le pire pas des 100 premiers (C1 de la revue de performance) : avant le décalage des premières
## recharges, les 90 armes tiraient ensemble au même pas. Meilleur de trois lancements, car une
## machine chargée gonfle un pas isolé.
func _pire_pas_ms(a: Arene) -> float:
	var pire := 0.0
	for _i: int in 100:
		var debut := Time.get_ticks_usec()
		a.avancer(DT)
		pire = maxf(pire, float(Time.get_ticks_usec() - debut) / 1000.0)
	return pire


func test_le_pire_pas_des_90_armes_montees_ensemble_reste_sous_son_budget_relatif() -> void:
	var etalon := MesurePas.etalon_ms()
	var meilleur := INF
	for _lancement: int in 3:
		var a := _arene()
		_monter_a(a, 500)
		meilleur = minf(meilleur, _pire_pas_ms(a))
	var rapport := meilleur / etalon
	print(
		(
			"  [mesure] pire pas des 100 premiers : %.2f ms, étalon %.3f ms, rapport %.1f"
			% [meilleur, etalon, rapport]
		)
	)
	verifier(
		rapport < RAPPORT_PIRE_PAS_MAX,
		"pire pas : rapport %.1f (plafond %.1f)" % [rapport, RAPPORT_PIRE_PAS_MAX]
	)


func test_le_catalogue_complet_contre_mille_ennemis_reste_dans_son_budget_relatif() -> void:
	var a := _arene()
	_monter_a(a, 1000)
	_juger(a, RAPPORT_EXTREME_MAX, "%d armes, %d ennemis" % [a.armes.size(), a.nombre_ennemis()])


func test_le_catalogue_complet_contre_mille_ennemis_et_64_allies_reste_dans_son_budget_relatif(
) -> void:
	var a := _arene()
	_monter_a(a, 1000)
	for _k: int in 64:
		a.allies.invoquer(0, Vector2.ZERO, 1000.0, 1.0, Types.TypeDegats.CHAOS, 0, 1, 0)
	verifier_egal(a.allies.ids.size(), 64, "64 alliés")
	_juger(
		a,
		RAPPORT_EXTREME_MAX,
		"%d armes, %d ennemis, 64 alliés" % [a.armes.size(), a.nombre_ennemis()]
	)
