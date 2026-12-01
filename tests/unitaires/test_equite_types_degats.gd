extends CasDeTest
## Équité des types de dégâts. Le calage sur la map (Phil, 01/12/2026) remplace la décision du
## 30/11 (#191, « Les armes doivent être équitables », ±15 % obtenus en retouchant la matrice) : la
## matrice est celle de la map et les armes en viennent, donc les écarts sont ceux de la map (le
## siège de la map frappe plus fort que les autres types). Ce test ne fige plus ±15 % : il mesure
## le DPS d'un type, pondéré par les armures qu'il rencontre vraiment, et garde un écart grossier
## (de ×0,4 à ×2,5 de la moyenne géométrique) pour attraper une régression franche. La matrice
## elle-même est gardée par `test_calage_map`.
## Le DPS vient des 90 armes du catalogue (mines, pièges et zones posées compris), une arme seule
## contre un flot d'ennemis qui marchent vers la tour, sous trois densités ; les armures viennent
## de la vraie composition des manches (`Planning`) et la matrice de `efficacite.json`.
## Des ennemis immobiles faussaient la mesure : les armes qui percent ou qui posent ne servent
## qu'à des cibles qui bougent, et le perçant y paraissait 35 % plus faible qu'en marche.

const DT := 0.05
const GRAINE := 7
const DUREE_MESURE_S := 40.0
## Rapport admis d'un type à la moyenne géométrique des cinq.
const RAPPORT_MIN := 0.4
const RAPPORT_MAX := 2.5
const GRAINES_COMPOSITION := 100
const MANCHES := 30
const DISTANCE_APPARITION := 1300.0
## Les trois flots : nombre d'ennemis, secondes entre deux apparitions, vitesse de marche.
const FLOTS: Array[Array] = [[12, 1.5, 100.0], [30, 0.6, 70.0], [6, 3.0, 100.0]]

var d: Donnees


func avant_chaque() -> void:
	delai_max = 120.0
	d = Donnees.charger()
	d.partie["tour"]["pv"] = 1.0e15


## DPS de l'arme seule, au niveau 1 et sans amélioration, contre un flot d'ennemis d'armure
## « aucune » qui marchent vers la tour ; on divise ensuite par l'efficacité du type contre cette
## armure pour ne garder que l'arme.
func _dps(id: String, flot: Array) -> float:
	var nombre: int = flot[0]
	var intervalle: float = flot[1]
	var vitesse: float = flot[2]
	var a := Arene.new(d, GRAINE)
	a.inventaire.ajouter(id)
	a.synchroniser()
	a.demarrer_manche(
		20, null, {"pv": 1.0, "degats": 1.0, "vitesse": 1.0, "resistance_controle": 1.0}
	)
	var avant := a.vue(Types.Phase.MANCHE, 1.0, -1, false).degats_infliges
	var apparus := 0
	var prochain := 0.0
	var temps := 0.0
	while temps < DUREE_MESURE_S:
		if apparus < nombre and temps >= prochain:
			var p := Vector2.from_angle(float(apparus) * 0.5236 + 0.3) * DISTANCE_APPARITION
			a.ennemis.ajouter(0, p, 1.0e12, vitesse, 0.0, 45.0, 1.0, 1, Types.Armure.AUCUNE)
			apparus += 1
			prochain += intervalle
		a.avancer(DT)
		temps += DT
	return (a.vue(Types.Phase.MANCHE, 1.0, -1, false).degats_infliges - avant) / DUREE_MESURE_S


## Moyenne géométrique des DPS des armes de chaque type (indices de `Types.TypeDegats`).
func _dps_par_type(flot: Array) -> PackedFloat64Array:
	var somme_log := PackedFloat64Array()
	var nombre := PackedInt32Array()
	somme_log.resize(Types.NOMS_TYPES.size())
	nombre.resize(Types.NOMS_TYPES.size())
	for id: String in d.armes:
		var type_degats := int((d.armes[id] as Dictionary)["type_degats"])
		var neutre := float((d.efficacite[type_degats] as Array)[Types.Armure.AUCUNE])
		somme_log[type_degats] += log(maxf(_dps(id, flot) / neutre, 1.0))
		nombre[type_degats] += 1
	var resultat := PackedFloat64Array()
	for t: int in somme_log.size():
		resultat.append(exp(somme_log[t] / float(maxi(nombre[t], 1))))
	return resultat


## Part de chaque armure (colonnes de `efficacite.json` hors boss, de somme 1) dans les PV qui
## apparaissent, chaque manche pesant autant : les familles viennent de `Planning`, avec le poids
## de leur composition et leurs PV. Le convoi n'a pas d'armure à ranger.
func _parts_d_armure() -> PackedFloat64Array:
	var nb_familles := d.familles.size()
	var parts := PackedFloat64Array()
	parts.resize(Types.NOMS_ARMURES.size())
	var manches := 0
	for graine: int in range(1, GRAINES_COMPOSITION + 1):
		var planning := Planning.new(d, graine)
		for manche: int in range(1, MANCHES + 1):
			var composition := planning.tirer(manche)
			var pv := PackedFloat64Array()
			pv.resize(parts.size())
			var total := 0.0
			for i: int in composition.familles.size():
				if composition.familles[i] >= nb_familles:
					continue
				var famille: Dictionary = d.familles[composition.familles[i]]
				var charge := float(composition.poids[i]) * float(famille["pv"])
				pv[int(famille["armure"])] += charge
				total += charge
			if total <= 0.0:
				continue
			manches += 1
			for a: int in parts.size():
				parts[a] += pv[a] / total
	for a: int in parts.size():
		parts[a] /= float(maxi(manches, 1))
	return parts


## Multiplicateur moyen d'un type : sa ligne de la matrice, pondérée par la part de chaque armure.
func _multiplicateur(type_degats: int, parts: PackedFloat64Array) -> float:
	var ligne: Array = d.efficacite[type_degats]
	var somme := 0.0
	for a: int in parts.size():
		somme += float(ligne[a]) * parts[a]
	return somme


func test_le_dps_pondere_par_armure_des_cinq_types_reste_dans_un_ecart_grossier() -> void:
	var parts := _parts_d_armure()
	verifier_proche(parts[Types.Armure.BOSS], 0.0, 1.0e-9, "le boss n'est pas une armure de vague")
	for flot: Array in FLOTS:
		var dps := _dps_par_type(flot)
		var ponderes := PackedFloat64Array()
		var somme_log := 0.0
		for t: int in dps.size():
			ponderes.append(dps[t] * _multiplicateur(t, parts))
			somme_log += log(ponderes[t])
		var moyenne := exp(somme_log / float(ponderes.size()))
		var titre := "%d ennemis, un toutes les %.1f s" % [int(flot[0]), float(flot[1])]
		for t: int in ponderes.size():
			var ecart := ponderes[t] / moyenne - 1.0
			print(
				(
					"  [mesure] %s, %s : DPS %.0f, pondéré %.0f (%+.1f %% de %.0f)"
					% [titre, Types.NOMS_TYPES[t], dps[t], ponderes[t], ecart * 100.0, moyenne]
				)
			)
			verifier(
				ecart + 1.0 >= RAPPORT_MIN and ecart + 1.0 <= RAPPORT_MAX,
				(
					"%s, %s : %+.1f %% de la moyenne (de ×%.1f à ×%.1f admis)"
					% [titre, Types.NOMS_TYPES[t], ecart * 100.0, RAPPORT_MIN, RAPPORT_MAX]
				)
			)


## La matrice est celle de la map : chaque type n'a qu'une armure qu'il frappe à ×2 (tranchant
## contre moyenne, perçant contre légère, magique contre lourde, siège contre fortifiée), le chaos
## n'en a aucune, et rien ne frappe à moins de ×1.
func test_la_matrice_a_une_seule_force_par_type_et_aucune_faiblesse() -> void:
	for t: int in Types.NOMS_TYPES.size():
		var ligne: Array = d.efficacite[t]
		var forces := 0
		for a: int in Types.NOMS_ARMURES.size():
			verifier(float(ligne[a]) >= 1.0, "%s : jamais sous ×1" % Types.NOMS_TYPES[t])
			if float(ligne[a]) > 1.0:
				forces += 1
		verifier_egal(forces, 0 if Types.NOMS_TYPES[t] == "chaos" else 1, Types.NOMS_TYPES[t])
