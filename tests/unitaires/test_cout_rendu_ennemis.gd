extends CasDeTest
## Coût, par image, du travail posé sur chacun des ennemis affichés (T10.1). Le profil du
## 30/11/2026 (700 ennemis, 90 armes) a trouvé ce travail dans `Arene2D._afficher_echantillon` :
## trois fonctions appelées pour chaque ennemi à chaque image faisaient un travail inutile quand
## l'ennemi n'a rien de particulier. Le budget se juge au rapport entre le coût et celui d'un
## étalon mesuré dans la même exécution (10e centile de 60 blocs, comme `test_cout_du_pas`) : une
## machine chargée ralentit l'un comme l'autre.

const ENNEMIS := 1000
## Plafonds : environ trois fois le pire rapport relevé dans les journaux de la CI (28 exécutions,
## du 30/11 au 01/12/2026 : marqueurs 1,97 à 2,37, réactions 3,21 à 4,61, pièges 1,28 à 1,57). Les
## anciens plafonds (3,5 et 5,2) étaient à 1,1 à 1,5 fois le pire : un pic de charge pendant la
## mesure les franchissait.
const RAPPORT_MARQUES_MAX := 8.0
const RAPPORT_REACTIONS_MAX := 14.0
const RAPPORT_PIEGES_MAX := 20.0


## Un bloc de l'étalon : le coût d'un travail fixe de même nature que le rendu (boucle GDScript,
## vecteurs, sommes), en microsecondes.
func _bloc_etalon_us() -> int:
	var somme := 0.0
	var debut := Time.get_ticks_usec()
	for i: int in ENNEMIS:
		var p := Vector2(fmod(float(i) * 0.37, 211.0), fmod(float(i) * 0.91, 197.0))
		if p.distance_squared_to(Vector2.ZERO) < 20000.0:
			somme += p.x * 0.5
	var duree := Time.get_ticks_usec() - debut
	verifier(somme > 0.0, "l'étalon a travaillé")
	return duree


## Le travail et l'étalon alternent sur 60 tours : la charge de la machine change pendant la mesure
## (un étalon pris avant, ou après, ne la suivrait pas) ; chacun est jugé à son 10e centile.
func _juger(travail: Callable, rapport_max: float, titre: String) -> void:
	var blocs := PackedInt32Array()
	var etalons := PackedInt32Array()
	for _b: int in 60:
		var debut := Time.get_ticks_usec()
		travail.call()
		blocs.append(Time.get_ticks_usec() - debut)
		etalons.append(_bloc_etalon_us())
	var ms := MesurePas.centile_bas_ms(blocs, 1)
	var etalon := MesurePas.centile_bas_ms(etalons, 1)
	var rapport := ms / etalon
	print(
		(
			"  [mesure] %s : %.3f ms pour %d ennemis, étalon %.3f ms, rapport %.2f"
			% [titre, ms, ENNEMIS, etalon, rapport]
		)
	)
	verifier(
		rapport < rapport_max, "%s : rapport %.2f (plafond %.2f)" % [titre, rapport, rapport_max]
	)


func test_un_ennemi_sans_statut_a_marqueur_ne_coute_presque_rien_aux_marques() -> void:
	var marques := MarquesStatut.new()
	var octets := PackedInt32Array(
		[0, Types.STATUT_BRULE, Types.STATUT_GELE, Types.STATUT_RALENTI, Types.STATUT_ETOURDI]
	)
	_juger(
		func() -> void:
			marques.debut()
			for i: int in ENNEMIS:
				marques.poser(Vector2(float(i), 0.0), 90.0, octets[i % octets.size()])
			marques.fin(),
		RAPPORT_MARQUES_MAX,
		"marqueurs d'état, aucun ennemi marqué"
	)
	verifier_egal(marques.nombre(), 0, "aucun marqueur posé")
	marques.free()


func test_un_ennemi_qui_ne_reagit_pas_ne_coute_presque_rien_aux_reactions() -> void:
	var reactions := ReactionsCoups.new()
	# Quelques ennemis touchés : le reste de la foule, lui, ne réagit à rien.
	var ids := PackedInt32Array()
	var positions := PackedVector2Array()
	for i: int in ENNEMIS:
		ids.append(i)
		positions.append(Vector2(float(i), 0.0))
	reactions.toucher(Vector2(10.0, 0.0), 0.0, ids, positions)
	reactions.toucher(Vector2(500.0, 0.0), 0.0, ids, positions)
	var somme := [0.0]
	_juger(
		func() -> void:
			for i: int in ENNEMIS:
				somme[0] += reactions.eclat(i) + reactions.recul(i).x,
		RAPPORT_REACTIONS_MAX,
		"réactions aux coups, foule qui ne réagit pas"
	)
	verifier(float(somme[0]) > 0.0, "les réactions ont été lues")
	verifier_egal(reactions.nombre_suivis(), 2, "deux ennemis seulement réagissent")


## Un impact fait chercher les pièges à retirer parmi les effets vivants : sans piège posé (presque
## toujours), la recherche ne doit rien coûter, même avec 150 effets en vol (profil du 30/11/2026 :
## 19 impacts par image en moyenne et jusqu'à 250 sur un pas où les 90 armes tirent ensemble).
func test_un_impact_sans_piege_pose_ne_parcourt_pas_les_effets_vivants() -> void:
	var elementaires := AttaquesElementaires.new()
	arbre.root.add_child(elementaires)
	for _k: int in 150:
		var effet: Dictionary = elementaires.nouveau("vol", "chausse_trape", 100.0)
		verifier_faux(effet.is_empty(), "un effet en vol")
	verifier_egal(elementaires.nombre_vivants(), 150, "150 effets vivants")
	_juger(
		func() -> void:
			for i: int in ENNEMIS:
				elementaires.retirer_pieges(Vector2(float(i), 0.0)),
		RAPPORT_PIEGES_MAX,
		"recherche des pièges, 150 effets vivants et aucun piège"
	)
	verifier_egal(elementaires.nombre_vivants(), 150, "aucun effet retiré")
	elementaires.free()


## Le raccourci ne doit jamais faire manquer un piège : posé, retiré, vidé puis reposé, il part
## toujours au déclenchement.
func test_le_raccourci_sans_piege_retire_toujours_un_piege_pose_ensuite() -> void:
	var elementaires := AttaquesElementaires.new()
	arbre.root.add_child(elementaires)
	var tour := Vector2(40.0, 300.0)
	var cible := Vector2(360.0, 300.0)
	for tour_de_boucle: int in 3:
		verifier(
			elementaires.piege("chausse_trape", tour, cible), "piège posé (%d)" % tour_de_boucle
		)
		verifier(
			elementaires.etats("chausse_trape").size() > 0, "pointes au sol (%d)" % tour_de_boucle
		)
		for _i: int in 60:
			elementaires.avancer(1.0 / 60.0)
		elementaires.retirer_pieges(cible)
		verifier_egal(
			elementaires.etats("chausse_trape").size(), 0, "déclenché (%d)" % tour_de_boucle
		)
		elementaires.piege("chausse_trape", tour, cible)
		elementaires.vider()
		verifier_egal(elementaires.nombre_vivants(), 0, "vidé (%d)" % tour_de_boucle)
	elementaires.free()
