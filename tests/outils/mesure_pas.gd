class_name MesurePas
extends RefCounted
## Coût d'un pas de simulation, robuste à la charge de la machine (S16). Une machine occupée
## (tests des autres sessions, CI sur peu de cœurs) ralentit presque tous les pas d'un même
## processus, mais jamais tous : le 10e centile des mesures donne le coût du code, alors que la
## médiane ou la moyenne suivent la charge. Une vraie régression ralentit chaque mesure, le
## 10e centile compris : le budget garde son sens.

## Somme que l'étalon accumule : la lire ici garde la boucle de mesure d'être jugée sans effet.
static var _lest_etalon: float = 0.0


## Durée du 10e centile des `durees_us` (microsecondes), en ms par pas : chaque mesure couvre
## `pas_par_mesure` pas consécutifs. 0,0 sans mesure.
static func centile_bas_ms(durees_us: PackedInt32Array, pas_par_mesure: int = 1) -> float:
	if durees_us.is_empty() or pas_par_mesure < 1:
		return 0.0
	var triees := durees_us.duplicate()
	triees.sort()
	return float(triees[triees.size() / 10]) / 1000.0 / float(pas_par_mesure)


## Le coût d'un travail fixe, de même nature que la simulation (boucle GDScript sur des vecteurs,
## comparaisons et sommes), au 10e centile de 60 blocs, en ms. Un budget se juge au rapport entre
## le coût mesuré et cet étalon, relevé dans la même exécution : une machine chargée ou un coeur
## plus lent ralentit les deux, alors qu'un plafond en millisecondes échoue sous la charge ou ne
## protège rien sur une machine rapide (S16 ; CI : étalon de 0,11 à 0,22 ms selon le coureur).
static func etalon_ms() -> float:
	var blocs := PackedInt32Array()
	for _b: int in 60:
		blocs.append(bloc_etalon_us())
	return centile_bas_ms(blocs, 1)


## Un bloc de l'étalon (quatre passes de mille vecteurs), en microsecondes. Un test dont la mesure
## dure plusieurs secondes en intercale un après chaque unité de travail : la charge de la machine
## change pendant la mesure, et un étalon relevé avant elle ne la suivrait pas (diagnostic du
## 01/12/2026 : `test_boutique` mesurait 528 à 556 ms sous charge pour un budget de 250 ms).
static func bloc_etalon_us() -> int:
	var positions := PackedVector2Array()
	for i: int in 1000:
		positions.append(Vector2(fmod(float(i) * 0.37, 211.0), fmod(float(i) * 0.91, 197.0)))
	var somme := 0.0
	var debut := Time.get_ticks_usec()
	for _p: int in 4:
		for i: int in 1000:
			var d2 := positions[i].distance_squared_to(Vector2.ZERO)
			if d2 < 20000.0:
				somme += d2 * 0.5
	var duree := Time.get_ticks_usec() - debut
	_lest_etalon = somme
	return duree
