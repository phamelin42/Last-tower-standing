extends CasDeTest
## Équité des types de dégâts (Phil, 30/11/2026 : « Les armes doivent être équitables »). Le DPS d'un
## type, pondéré par les armures qu'il rencontre vraiment, ne s'écarte pas de plus de 15 % de celui
## des cinq types en moyenne : ce que le joueur obtient d'une arme ne dépend pas de son type. Le
## DPS vient des armes du catalogue (une arme seule, dix ennemis immobiles, une manche de 30 s), les
## armures de la vraie composition des manches (`Planning`), et la matrice de `efficacite.json`.

const DT := 0.05
const GRAINE := 7
## Une manche dure 30 s (`partie.json`) : la fenêtre de mesure est celle d'une vague.
const DUREE_MESURE_S := 30.0
const ENNEMIS := 10
## Écart maximal d'un type à la moyenne géométrique des cinq (±15 %).
const ECART_MAX := 0.15
const GRAINES_COMPOSITION := 100
const MANCHES := 30
## Les mines et pièges ne tirent que sur un ennemi qui marche dessus : une cible immobile ne les
## mesure pas.
const KINDS_POSES: Array[String] = ["mine", "piege"]

var d: Donnees


func avant_chaque() -> void:
	delai_max = 60.0
	d = Donnees.charger()
	d.partie["tour"]["pv"] = 1.0e15


## DPS de l'arme seule, au niveau 1 et sans amélioration, contre des ennemis d'armure « aucune »
## (on divise ensuite par l'efficacité du type contre cette armure : on mesure l'arme, pas la matrice).
func _dps(id: String) -> float:
	var a := Arene.new(d, GRAINE)
	a.inventaire.ajouter(id)
	a.synchroniser()
	a.demarrer_manche(
		20, null, {"pv": 1.0, "degats": 1.0, "vitesse": 0.0, "resistance_controle": 1.0}
	)
	for k: int in ENNEMIS:
		var p := Vector2.from_angle(float(k) * 0.6283) * (150.0 + float(k % 4) * 40.0)
		a.ennemis.ajouter(0, p, 1.0e12, 0.0, 1.0, 45.0, 1.0, 1, Types.Armure.AUCUNE)
	var avant := a.vue(Types.Phase.MANCHE, 1.0, -1, false).degats_infliges
	for _i: int in int(DUREE_MESURE_S / DT):
		a.avancer(DT)
	return (a.vue(Types.Phase.MANCHE, 1.0, -1, false).degats_infliges - avant) / DUREE_MESURE_S


## Moyenne géométrique des DPS des armes de chaque type (indices de `Types.TypeDegats`).
func _dps_par_type() -> PackedFloat64Array:
	var somme_log := PackedFloat64Array()
	var nombre := PackedInt32Array()
	somme_log.resize(Types.NOMS_TYPES.size())
	nombre.resize(Types.NOMS_TYPES.size())
	for id: String in d.armes:
		var fiche: Dictionary = d.armes[id]
		if KINDS_POSES.has(str(fiche["effets"][0]["kind"])):
			continue
		var type_degats := int(fiche["type_degats"])
		# Les ennemis mesurés ont l'armure « aucune » : on retire son efficacité pour ne garder que l'arme.
		var neutre := float((d.efficacite[type_degats] as Array)[Types.Armure.AUCUNE])
		somme_log[type_degats] += log(maxf(_dps(id) / neutre, 1.0))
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


func test_le_dps_pondere_par_armure_des_cinq_types_tient_dans_quinze_pour_cent() -> void:
	var parts := _parts_d_armure()
	verifier_proche(parts[Types.Armure.BOSS], 0.0, 1.0e-9, "le boss n'est pas une armure de vague")
	var dps := _dps_par_type()
	var ponderes := PackedFloat64Array()
	var somme_log := 0.0
	for t: int in dps.size():
		ponderes.append(dps[t] * _multiplicateur(t, parts))
		somme_log += log(ponderes[t])
	var moyenne := exp(somme_log / float(ponderes.size()))
	for t: int in ponderes.size():
		var ecart := ponderes[t] / moyenne - 1.0
		print(
			(
				"  [mesure] %s : DPS %.0f, pondéré %.0f (%+.1f %% de la moyenne %.0f)"
				% [Types.NOMS_TYPES[t], dps[t], ponderes[t], ecart * 100.0, moyenne]
			)
		)
		verifier(
			absf(ecart) <= ECART_MAX,
			(
				"%s : DPS pondéré %.0f, %+.1f %% de la moyenne %.0f (limite ±%.0f %%)"
				% [Types.NOMS_TYPES[t], ponderes[t], ecart * 100.0, moyenne, ECART_MAX * 100.0]
			)
		)


## Rendre les types équitables ne rend pas la matrice plate : chaque type garde une force (une
## armure où il frappe nettement plus fort) et une faiblesse (une où il frappe moins).
func test_chaque_type_garde_une_force_et_une_faiblesse() -> void:
	for t: int in Types.NOMS_TYPES.size():
		var ligne: Array = d.efficacite[t]
		var fort := 0.0
		var faible := INF
		for a: int in Types.NOMS_ARMURES.size() - 1:
			fort = maxf(fort, float(ligne[a]))
			faible = minf(faible, float(ligne[a]))
		verifier(
			fort >= 1.25 * faible,
			(
				"%s : force %.2f, faiblesse %.2f (au moins 25 %% d'écart)"
				% [Types.NOMS_TYPES[t], fort, faible]
			)
		)
