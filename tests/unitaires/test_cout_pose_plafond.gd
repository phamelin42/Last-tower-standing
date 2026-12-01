extends CasDeTest
## Coût d'une pose d'effet quand le pool est plein (T10.14). Choisir l'effet à évincer ne doit pas
## être une recherche sur 200 effets à chaque pose : un effet refusé (le cas le plus fréquent dans
## une grosse manche) coûte presque rien, un effet qui en évince un coûte un petit multiple d'une
## pose ordinaire. Le budget se juge au rapport avec l'étalon de `MesurePas`, mesuré dans la même
## exécution (10e centile de 60 blocs) : une machine chargée ralentit les deux.

const POSES_PAR_BLOC: int = 100
## Rapports mesurés à l'étalon (T10.14, 3 séries) : refus 32 à 35, éviction 44 à 46, pose sous le
## plafond 22 à 30. Avant T10.14 (tout ce qui arrive au plafond est refusé) : refus 30 à 31, pose
## sous le plafond 19 à 21. Le gros du coût est celui de l'impact lui-même (étincelles, recherche
## des objets au sol parmi les 200 effets) ; les plafonds ci-dessous laissent une vraie marge.
const RAPPORT_REFUS_MAX: float = 60.0
const RAPPORT_EVICTION_MAX: float = 80.0
const RAPPORT_POSE_MAX: float = 50.0
## Une éviction ne coûte pas plus de deux fois et demie un refus (mesuré : 1,4) : choisir la
## victime ne parcourt pas les 200 effets (un parcours ajouterait au moins un refus de plus).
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


## 10e centile de 60 blocs de `POSES_PAR_BLOC` poses, en ms par bloc. `avant` remet le pool dans
## l'état voulu avant chaque bloc, hors du chronomètre.
func _mesurer_ms(poses: Array[Dictionary], plein: bool) -> float:
	var blocs := PackedInt32Array()
	for _b: int in 60:
		if plein:
			_remplir()
		else:
			_effets.vider()
		var debut := Time.get_ticks_usec()
		for evenement: Dictionary in poses:
			_effets.ajouter(evenement)
		blocs.append(Time.get_ticks_usec() - debut)
	return MesurePas.centile_bas_ms(blocs, 1)


func _juger(poses: Array[Dictionary], plein: bool, rapport_max: float, titre: String) -> float:
	var etalon: float = MesurePas.etalon_ms()
	var ms: float = _mesurer_ms(poses, plein)
	var rapport: float = ms / etalon
	print(
		(
			"  [mesure] %s : %.3f ms pour %d poses, étalon %.3f ms, rapport %.2f"
			% [titre, ms, POSES_PAR_BLOC, etalon, rapport]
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
	var rapport: float = _mesurer_ms(evictions, true) / _mesurer_ms(refus, true)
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
