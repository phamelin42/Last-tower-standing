extends CasDeTest
## Coût d'une pose d'effet quand le pool est plein (T10.14). Choisir l'effet à évincer ne doit pas
## être une recherche sur 200 effets à chaque pose : un effet refusé (le cas le plus fréquent dans
## une grosse manche) coûte presque rien, un effet qui en évince un coûte un petit multiple d'une
## pose ordinaire. Le budget se juge au rapport avec l'étalon de `MesurePas`, intercalé avec les
## poses (10e centile de 100 blocs de chacun) : une machine chargée ralentit les deux.

const POSES_PAR_BLOC: int = 20
## Blocs de 20 poses (environ 1 ms), comme l'étalon intercalé : un bloc de 100 poses (5 à 7 ms)
## était coupé par les autres processus (rapports de 72 à 147 sous 12 boucles actives sur 4 cœurs).
## Rapports mesurés à l'étalon intercalé, 8 passages (4 au calme, 4 sous 12 boucles actives sur
## 4 cœurs, sans écart) : refus 6,19 à 6,38 ; éviction 8,44 à 8,89 ; pose sous le plafond 3,28 à
## 4,66. Avant T10.14, en blocs de 100 : refus 30, pose 19 à 21 ; après : 31 et 22. Le
## gros du coût est celui de l'impact lui-même (étincelles, recherche des objets au sol parmi les
## 200 effets). Chaque plafond vaut environ trois fois le pire rapport lu.
const RAPPORT_REFUS_MAX: float = 19.0
const RAPPORT_EVICTION_MAX: float = 27.0
const RAPPORT_POSE_MAX: float = 14.0
## Éviction sur refus, mesuré 1,27 à 1,43 : choisir la victime ne parcourt pas les 200 effets (un
## parcours ajouterait au moins un refus de plus). Le rapport ne dépend pas de la machine.
const EVICTION_SUR_REFUS_MAX: float = 2.5

var _effets: Effets = null


func avant_chaque() -> void:
	_effets = Effets.new()
	arbre.root.add_child(_effets)


func apres_chaque() -> void:
	if is_instance_valid(_effets):
		if _effets.get_parent() != null:
			_effets.get_parent().remove_child(_effets)
		_effets.free()
	_effets = null


func _impact(i: int, decisif: bool) -> Dictionary:
	return {
		"k": "impact",
		"t": 0,
		"de": Vector2.ZERO,
		"vers": Vector2(100.0 + 10.0 * float(i), 50.0),
		"type_degats": Types.TypeDegats.TRANCHANT,
		"rayon": 0.0,
		"decisif": decisif,
	}


func _evenements(debut: int, nombre: int, decisif: bool) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for i: int in nombre:
		liste.append(_impact(debut + i, decisif))
	return liste


func _remplir() -> void:
	_effets.vider()
	for evenement: Dictionary in _evenements(0, Effets.PLAFOND, false):
		_effets.ajouter(evenement)


## Les blocs de `POSES_PAR_BLOC` poses alternent sur 60 tours avec un bloc de l'étalon de
## `MesurePas` : la charge de la machine change pendant la mesure, et un étalon pris avant ne la
## suivrait pas. `avant` remet le pool dans l'état voulu, hors du chronomètre. Rend le 10e
## centile des poses et celui des étalons, en ms par bloc.
func _mesurer(poses: Array[Dictionary], plein: bool) -> Array[float]:
	var blocs := PackedInt32Array()
	var etalons := PackedInt32Array()
	for _b: int in 100:
		if plein:
			_remplir()
		else:
			_effets.vider()
		var debut := Time.get_ticks_usec()
		for evenement: Dictionary in poses:
			_effets.ajouter(evenement)
		blocs.append(Time.get_ticks_usec() - debut)
		etalons.append(MesurePas.bloc_etalon_us())
	return [MesurePas.centile_bas_ms(blocs, 1), MesurePas.centile_bas_ms(etalons, 1)]


func _juger(poses: Array[Dictionary], plein: bool, rapport_max: float, titre: String) -> float:
	var mesure: Array[float] = _mesurer(poses, plein)
	var rapport: float = mesure[0] / mesure[1]
	print(
		(
			"  [mesure] %s : %.3f ms pour %d poses, étalon %.3f ms, rapport %.2f"
			% [titre, mesure[0], POSES_PAR_BLOC, mesure[1], rapport]
		)
	)
	verifier(
		rapport < rapport_max, "%s : rapport %.2f (plafond %.2f)" % [titre, rapport, rapport_max]
	)
	return rapport


func test_un_effet_refuse_au_plafond_ne_coute_presque_rien() -> void:
	_juger(
		_evenements(1000, POSES_PAR_BLOC, false),
		true,
		RAPPORT_REFUS_MAX,
		"pose refusée, 200 effets ordinaires"
	)
	verifier_egal(_effets.nombre_vivants(), Effets.PLAFOND, "le pool est resté plein")


func test_un_effet_decisif_qui_en_evince_un_reste_dans_un_petit_multiple_d_une_pose() -> void:
	var evictions: Array[Dictionary] = _evenements(1000, POSES_PAR_BLOC, true)
	_juger(evictions, true, RAPPORT_EVICTION_MAX, "pose qui évince, 200 effets ordinaires")
	verifier_egal(_effets.nombre_vivants(), Effets.PLAFOND, "le pool est resté plein")
	var refus: Array[Dictionary] = _evenements(1000, POSES_PAR_BLOC, false)
	# Les deux mesures se suivent, au même 10e centile : leur rapport ne dépend pas de la machine.
	var rapport: float = _mesurer(evictions, true)[0] / _mesurer(refus, true)[0]
	print("  [mesure] éviction sur refus : %.2f" % rapport)
	verifier(
		rapport < EVICTION_SUR_REFUS_MAX,
		"l'éviction coûte %.2f refus (plafond %.1f)" % [rapport, EVICTION_SUR_REFUS_MAX]
	)


func test_une_pose_sous_le_plafond_sert_de_reference() -> void:
	_juger(
		_evenements(1000, POSES_PAR_BLOC, false),
		false,
		RAPPORT_POSE_MAX,
		"pose sous le plafond, pool vide"
	)
	verifier_egal(_effets.nombre_vivants(), POSES_PAR_BLOC, "toutes posées")
