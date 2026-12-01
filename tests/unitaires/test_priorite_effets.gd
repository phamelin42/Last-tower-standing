extends CasDeTest
## T10.14 : au plafond de `Effets.PLAFOND` effets, on garde les plus importants, pas les premiers
## arrivés (décision de Phil du 01/12/2026). Du plus au moins important : 1 le coup décisif (qui
## tue, ou porté au boss), 2 l'impact d'une arme rare ou tardive, 3 l'impact ordinaire, 4 le décor
## (objets au sol, traînées, marques). Un effet strictement plus important prend la place du moins
## important des effets vivants, le plus ancien à égalité ; un effet de priorité égale ou moindre
## est refusé. Les effets ne vieillissent pas ici (aucun `avancer`) : ce qui est posé reste.

const RARE: int = 1
## Rafale du test de mélange : 300 effets pour 200 places, dont 130 prioritaires.
const NB_DECISIFS: int = 60
const NB_RARES: int = 70
const NB_ORDINAIRES: int = 100
const NB_DECORS: int = 70

var _effets: Effets = null


func avant_chaque() -> void:
	_effets = Effets.new()
	_effets.catalogue = PackedStringArray(["arme_commune", "arme_rare"])
	_effets.raretes = PackedInt32Array([Types.Rarete.COMMUNE, Types.Rarete.RARE])
	arbre.root.add_child(_effets)


func apres_chaque() -> void:
	if is_instance_valid(_effets):
		if _effets.get_parent() != null:
			_effets.get_parent().remove_child(_effets)
		_effets.free()
	_effets = null


# --- Événements : chacun pose un seul effet, à une place qui lui est propre ---------------------


func _point(i: int) -> Vector2:
	return Vector2(100.0 + 10.0 * float(i), 50.0)


func _impact(i: int, en_plus: Dictionary = {}) -> Dictionary:
	var evenement := {
		"k": "impact",
		"t": 0,
		"de": Vector2.ZERO,
		"vers": _point(i),
		"type_degats": Types.TypeDegats.TRANCHANT,
		"rayon": 0.0,
	}
	evenement.merge(en_plus, true)
	return evenement


func _decisif(i: int) -> Dictionary:
	return _impact(i, {"decisif": true})


func _rare(i: int) -> Dictionary:
	return _impact(i, {"arme": RARE})


func _ordinaire(i: int) -> Dictionary:
	return _impact(i)


## Une mine posée au sol : du décor.
func _decor(i: int) -> Dictionary:
	return {
		"k": "tir",
		"t": 0,
		"de": _point(i),
		"vers": _point(i),
		"type_degats": Types.TypeDegats.MAGIQUE,
		"rayon": 150.0,
		"genre": "mine",
	}


func _depart(i: int) -> Vector2:
	return Apparence.vers_pixels(_point(i))


func _present(i: int) -> bool:
	return _effets.departs().has(_depart(i))


func _remplir(nombre: int, fabrique: Callable, debut: int = 0) -> void:
	for i: int in nombre:
		verifier(_effets.ajouter(fabrique.call(debut + i)), "effet %d posé" % (debut + i))


# --- Les données ---------------------------------------------------------------------------------


func test_les_priorites_se_lisent_dans_les_donnees_dans_l_ordre_de_la_decision() -> void:
	var fiche: Dictionary = Assets.section("effets").get("priorites", {})
	verifier_egal(PrioritesEffets.decisif(), int(fiche.get("decisif", -1)), "décisif")
	verifier_egal(PrioritesEffets.arme_rare(), int(fiche.get("arme_rare", -1)), "arme rare")
	verifier_egal(PrioritesEffets.impact(), int(fiche.get("impact", -1)), "impact ordinaire")
	verifier_egal(PrioritesEffets.decor(), int(fiche.get("decor", -1)), "décor")
	verifier_egal(PrioritesEffets.decisif(), 1, "le plus important porte 1")
	verifier_egal(PrioritesEffets.arme_rare(), 2, "puis 2")
	verifier_egal(PrioritesEffets.impact(), 3, "puis 3")
	verifier_egal(PrioritesEffets.decor(), 4, "le moins important porte 4")
	verifier(
		Types.rarete_depuis_nom(String(fiche.get("rarete_min", ""))) >= 0,
		"rarete_min nomme une rareté du jeu"
	)


# --- Le plafond ---------------------------------------------------------------------------------


func test_une_rafale_de_300_effets_melanges_garde_tous_les_prioritaires() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1014
	var fabriques: Array[Callable] = []
	fabriques.append_array(_n_fois(NB_DECISIFS, _decisif))
	fabriques.append_array(_n_fois(NB_RARES, _rare))
	fabriques.append_array(_n_fois(NB_ORDINAIRES, _ordinaire))
	fabriques.append_array(_n_fois(NB_DECORS, _decor))
	# Mélange à graine fixe (Fisher-Yates) : les prioritaires arrivent avant et après le plafond.
	for i: int in range(fabriques.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var autre: Callable = fabriques[j]
		fabriques[j] = fabriques[i]
		fabriques[i] = autre
	var pires: int = 0
	for i: int in fabriques.size():
		_effets.ajouter((fabriques[i] as Callable).call(i))
		pires = maxi(pires, _effets.nombre_vivants())
	verifier_egal(pires, Effets.PLAFOND, "jamais plus de 200 effets, 200 atteints")
	verifier_egal(_effets.nombre_vivants(), Effets.PLAFOND, "le pool est plein à la fin")
	verifier_egal(_effets.vivants_de_priorite(1), NB_DECISIFS, "tous les coups décisifs sont là")
	verifier_egal(_effets.vivants_de_priorite(2), NB_RARES, "toutes les armes rares sont là")


func _n_fois(nombre: int, fabrique: Callable) -> Array[Callable]:
	var liste: Array[Callable] = []
	for _i: int in nombre:
		liste.append(fabrique)
	return liste


func test_le_nombre_d_effets_vivants_ne_depasse_jamais_le_plafond_a_chaque_pose() -> void:
	for i: int in 3 * Effets.PLAFOND:
		var fabrique: Callable = [_ordinaire, _rare, _decisif, _decor][i % 4]
		_effets.ajouter(fabrique.call(i))
		verifier(
			_effets.nombre_vivants() <= Effets.PLAFOND,
			"pose %d : %d effets" % [i, _effets.nombre_vivants()]
		)
		verifier(_effets.taille_pool() <= 2 * Effets.PLAFOND, "pose %d : nœuds bornés" % i)


func test_un_effet_de_priorite_egale_est_refuse_au_plafond() -> void:
	for fabrique: Callable in [_decisif, _rare, _ordinaire, _decor]:
		_effets.vider()
		_remplir(Effets.PLAFOND, fabrique)
		var avant: Array[Vector2] = _effets.departs()
		verifier_faux(_effets.ajouter(fabrique.call(Effets.PLAFOND)), "le nouvel effet est refusé")
		verifier_egal(_effets.departs(), avant, "aucun effet n'a bougé, le plus ancien reste")


func test_un_effet_moins_important_est_refuse_au_plafond() -> void:
	var ordre: Array[Callable] = [_decisif, _rare, _ordinaire, _decor]
	for fort: int in ordre.size():
		for faible: int in range(fort + 1, ordre.size()):
			_effets.vider()
			_remplir(Effets.PLAFOND, ordre[fort])
			verifier_faux(
				_effets.ajouter(ordre[faible].call(Effets.PLAFOND)),
				"%d < %d : refusé" % [faible, fort]
			)
			verifier_egal(_effets.nombre_vivants(), Effets.PLAFOND, "toujours 200")
			verifier_faux(_present(Effets.PLAFOND), "le refusé n'a pas d'effet")


func test_un_effet_plus_important_remplace_le_moins_important_puis_le_plus_ancien() -> void:
	# 50 décors (les plus anciens) puis 150 ordinaires : le décor part avant l'ordinaire, même plus
	# récent, et à égalité le plus ancien part le premier.
	_remplir(50, _decor)
	_remplir(150, _ordinaire, 50)
	for k: int in 51:
		verifier(_effets.ajouter(_decisif(1000 + k)), "le décisif %d prend une place" % k)
		verifier_egal(_effets.nombre_vivants(), Effets.PLAFOND, "toujours 200")
	for i: int in 50:
		verifier_faux(_present(i), "le décor %d est parti" % i)
	verifier_faux(_present(50), "puis le plus ancien des ordinaires")
	verifier(_present(51), "le deuxième ordinaire est encore là")
	verifier(_present(199), "le dernier ordinaire aussi")
	verifier_egal(_effets.vivants_de_priorite(1), 51, "51 décisifs")


func test_chaque_priorite_remplace_chaque_priorite_moindre() -> void:
	var ordre: Array[Callable] = [_decisif, _rare, _ordinaire, _decor]
	for fort: int in ordre.size():
		for faible: int in range(fort + 1, ordre.size()):
			_effets.vider()
			_remplir(Effets.PLAFOND, ordre[faible])
			verifier(_effets.ajouter(ordre[fort].call(Effets.PLAFOND)), "%d > %d" % [fort, faible])
			verifier_faux(_present(0), "%d chasse le plus ancien des %d" % [fort, faible])
			verifier(_present(1), "le suivant reste")
			verifier(_present(Effets.PLAFOND), "le nouveau est posé")


func test_un_effet_evince_libere_son_noeud_et_ne_dessine_plus() -> void:
	_remplir(Effets.PLAFOND, _ordinaire)
	var noeuds: int = _effets.taille_pool()
	for k: int in 2 * Effets.PLAFOND:
		_effets.ajouter(_decisif(Effets.PLAFOND + k))
	verifier_egal(_effets.nombre_visibles(), _effets.nombre_vivants(), "autant de nœuds visibles")
	verifier_egal(_effets.taille_pool(), noeuds, "les nœuds évincés sont réemployés, aucun nouveau")
	_effets.vider()
	verifier_egal(_effets.nombre_visibles(), 0, "plus rien à l'écran")
	verifier_egal(_effets.vivants_de_priorite(1), 0, "les comptes retombent à zéro")


func test_un_coup_refuse_n_a_pas_de_cause_visible() -> void:
	var vus: Array[Vector2] = []
	_effets.impact_visible.connect(
		func(ou: Vector2, _rayon: float, _fort: bool) -> void: vus.append(ou)
	)
	_remplir(Effets.PLAFOND, _ordinaire)
	vus.clear()
	_effets.ajouter(_ordinaire(1000))
	verifier_egal(vus.size(), 0, "refusé : ni gel ni recul")
	_effets.ajouter(_decisif(1001))
	verifier_egal(vus.size(), 1, "accepté : l'impact est visible")
	verifier_egal(vus[0], _point(1001), "à son point")


func test_une_arme_ordinaire_ou_inconnue_n_a_pas_la_priorite_des_armes_rares() -> void:
	_remplir(Effets.PLAFOND, _ordinaire)
	verifier_faux(_effets.ajouter(_impact(1000, {"arme": 0})), "arme commune refusée")
	verifier_faux(_effets.ajouter(_impact(1001, {"arme": 99})), "arme hors catalogue refusée")
	verifier_faux(_effets.ajouter(_impact(1002, {"arme": -1})), "sans arme refusée")
	verifier(_effets.ajouter(_impact(1003, {"arme": RARE})), "arme rare acceptée")


func test_la_rarete_minimale_vient_des_donnees() -> void:
	var minimale: int = PrioritesEffets.rarete_min()
	verifier_egal(
		minimale, Types.Rarete.RARE, "rare et au-dessus (décision : « rares et tardives »)"
	)
	for rarete: int in Types.NOMS_RARETES.size():
		_effets.vider()
		_effets.raretes = PackedInt32Array([rarete])
		_effets.catalogue = PackedStringArray(["arme"])
		_remplir(Effets.PLAFOND, _ordinaire)
		var prise: bool = _effets.ajouter(_impact(1000, {"arme": 0}))
		verifier_egal(prise, rarete >= minimale, "rareté %d" % rarete)


# --- Les listes d'attente ------------------------------------------------------------------


func test_un_impact_decisif_prend_la_place_d_un_impact_ordinaire_en_attente() -> void:
	for i: int in Effets.PLAFOND:
		_effets.ajouter(_tir_de(i))
		_effets.ajouter(_impact_pour_tir(i, {}))
	verifier_egal(_effets.impacts_en_attente(), Effets.PLAFOND, "200 impacts en attente")
	_effets.ajouter(_tir_de(1000, true))
	_effets.ajouter(_impact_pour_tir(1000, {"decisif": true}))
	verifier_egal(_effets.impacts_en_attente(), Effets.PLAFOND, "toujours 200 en attente")
	_effets.ajouter(_tir_de(1001))
	_effets.ajouter(_impact_pour_tir(1001, {}))
	verifier_egal(_effets.impacts_en_attente(), Effets.PLAFOND, "l'ordinaire n'entre pas")
	var vus: Array[Vector2] = []
	_effets.impact_visible.connect(
		func(ou: Vector2, _rayon: float, _fort: bool) -> void: vus.append(ou)
	)
	for _f: int in 30:
		_effets.avancer(1.0 / 60.0)
	verifier(vus.has(_point(1000)), "l'impact décisif a été joué")
	verifier_faux(vus.has(_point(0)), "le plus ancien des ordinaires en attente a été évincé")
	verifier_faux(vus.has(_point(1001)), "l'ordinaire refusé ne l'a pas été")


func _tir_de(i: int, decisif: bool = false) -> Dictionary:
	return {
		"k": "tir",
		"t": 0,
		"de": Vector2(0.0, 300.0),
		"vers": _point(i),
		"type_degats": Types.TypeDegats.PERCANT,
		"rayon": 0.0,
		"decisif": decisif,
	}


func _impact_pour_tir(i: int, en_plus: Dictionary) -> Dictionary:
	var evenement := _tir_de(i)
	evenement["k"] = "impact"
	evenement.merge(en_plus, true)
	return evenement


func test_evincer_dans_une_liste_prend_le_plus_ancien_du_moins_important() -> void:
	var liste: Array[Dictionary] = []
	for i: int in Effets.PLAFOND:
		liste.append({"priorite": 3 if i % 2 == 0 else 4, "n": i})
	verifier(PrioritesEffets.evincer_liste(liste, 1), "un décisif prend une place")
	verifier_egal(liste.size(), Effets.PLAFOND - 1, "une place de libérée")
	verifier_egal(int(liste[0]["n"]), 0, "le plus ancien ordinaire reste, le décor part")
	verifier_egal(int(liste[1]["n"]), 2, "le premier décor (rang 1) est parti")
	verifier_faux(PrioritesEffets.evincer_liste(liste, 4), "rien n'est moindre que le décor")
	verifier_faux(PrioritesEffets.evincer_liste([], 1), "liste vide : rien à évincer")


# --- Les attaques élémentaires, qui comptent dans le même plafond -------------------------------


func _armes_a_element(donnees: Donnees, nombre: int) -> Array[String]:
	var ids: Array[String] = []
	for id: String in donnees.ids_catalogue:
		if donnees.armes.has(id) and ElementsArmes.de(id) != "" and ids.size() < nombre:
			ids.append(id)
	return ids


func _total_par_priorite() -> int:
	var total: int = 0
	for p: int in range(1, PrioritesEffets.NIVEAUX + 1):
		total += _effets.vivants_de_priorite(p)
	return total


func test_un_coup_decisif_evince_une_attaque_elementaire_et_les_comptes_restent_justes() -> void:
	var donnees: Donnees = Donnees.charger()
	var ids: Array[String] = _armes_a_element(donnees, 40)
	verifier(ids.size() >= 20, "assez d'armes à élément pour remplir le plafond")
	var vitrine := VitrineArmes.new()
	vitrine.armes = ids.duplicate()
	_effets.catalogue = donnees.ids_catalogue
	_effets.raretes = PackedInt32Array()
	var tour: int = 0
	while _effets.nombre_vivants() < Effets.PLAFOND and tour < 20:
		for id: String in ids:
			for evenement: Dictionary in vitrine.evenements_du_cycle(id):
				_effets.ajouter(evenement)
				verifier(_effets.nombre_vivants() <= Effets.PLAFOND, "jamais plus de 200")
		tour += 1
	verifier_egal(_effets.nombre_vivants(), Effets.PLAFOND, "le plafond est atteint")
	verifier_egal(_total_par_priorite(), Effets.PLAFOND, "les comptes disent 200 effets")
	var elementaires: int = _effets.elementaires().nombre_vivants()
	verifier(elementaires > 0, "des attaques élémentaires sont vivantes")
	var vus: Array[int] = [0]
	_effets.impact_visible.connect(
		func(_ou: Vector2, _rayon: float, _fort: bool) -> void: vus[0] += 1
	)
	# Les armes à élément du plus important au moins important : un coup décisif de chacune.
	for id: String in ids:
		for evenement: Dictionary in vitrine.evenements_du_cycle(id):
			evenement["decisif"] = true
			_effets.ajouter(evenement)
			verifier(_effets.nombre_vivants() <= Effets.PLAFOND, "décisif : jamais plus de 200")
	verify_comptes(elementaires)
	verifier(vus[0] > 0, "des coups décisifs ont été dessinés au plafond")
	verifier_egal(
		_effets.vivants_de_priorite(1),
		Effets.PLAFOND,
		"les coups décisifs ont chassé tous les autres"
	)
	_effets.vider()
	verifier_egal(_total_par_priorite(), 0, "vidé : les comptes retombent à zéro")
	vitrine.free()


func verify_comptes(elementaires_avant: int) -> void:
	verifier_egal(_total_par_priorite(), _effets.nombre_vivants(), "un compte par effet vivant")
	verifier(
		_effets.elementaires().nombre_vivants() <= elementaires_avant,
		"les attaques élémentaires ne font que céder la place"
	)
