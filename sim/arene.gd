class_name Arene
extends RefCounted
## L'arène d'un joueur : une tour, ses armes, sa boutique, son or et les ennemis qui la
## assiègent. `Partie` la pilote (manches, boss) et lit sa `VueArene`.
##
## Ordre d'un pas (`avancer`), qui fait la reproductibilité : le hasard d'une arène vient d'un seul
## `RandomNumberGenerator`, consommé toujours dans cet ordre.
##   1. revenu (versement périodique) ;
##   2. apparitions (un tirage d'angle par ennemi) ;
##   3. régénération de la tour, puis ennemis et statuts (`Ennemis.avancer` fait avancer les
##      statuts de chaque ennemi avant de le déplacer et de le faire attaquer), puis dégâts à la
##      tour (esquive tirée par attaque) et épines ;
##   4. armes, dans l'ordre d'équipement (critiques, éclaboussures et statuts tirés ici) ;
##   5. purge des morts : primes, bonus d'éliminations, évènements de mort ;
##   6. défaite : évaluée en dernier, donc une tour à 0 PV est détruite même si son dernier
##      ennemi (le boss) est tombé au même pas. La défaite l'emporte sur la victoire.

signal tour_detruite

## Évènements gardés entre deux lectures de la vue : au-delà, les nouveaux sont ignorés, pour
## qu'une arène que personne ne lit ne grossisse pas sans fin.
const EVENEMENTS_MAX := 2000
## Apparitions par pas au plus : un `dt` démesuré ne doit pas figer la simulation.
const APPARITIONS_MAX_PAR_PAS := 1000
## Tolérance sur le cumulateur : 40 pas de 0,05 s n'additionnent pas exactement 2,0 s.
const EPSILON_TEMPS := 1e-9
## Sous ce reste, la part « à distance » des dégâts subis n'est que du bruit d'arrondi.
const EPSILON_DEGATS := 1e-6
## Largeur (secondes) de la moyenne glissante des dégâts par seconde.
const FENETRE_DPS_S := 10.0
## Côté de la carte de densité, en cases.
const DENSITE_COTE := 16
## Plafond de `epines_reduction` : au plus la moitié des coups de corps à corps est retirée.
const REDUCTION_CAC_MAX := 0.5
## Part du coup reçu que posent le poison et la brûlure des épines et de la riposte, répartie sur
## leur durée (la valeur de la statistique).
const STATUT_RIPOSTE_RATIO := 0.5
## Part de dégâts que `reduction_tant_que_mana` ne dépasse jamais : une réserve de mana ne rend
## pas la tour intouchable.
const REDUCTION_MANA_MAX := 0.75
const STATUTS_RIPOSTE: Array[String] = ["poison", "brulure", "givre", "etourdissement"]

## Points de vie de la tour, entre 0 et le maximum.
var pv: float = 0.0
## Mana de la tour, entre 0 et `mana_max()` : elle absorbe les coups avant les PV.
var mana: float = 0.0
var ennemis: Ennemis
## Zones posées et bombes : elles disparaissent avec la manche et la tour.
var poses: Poses
## Alliés invoqués : ils disparaissent avec la manche et la tour.
var allies: Allies
## Compteurs de la partie (défis) : lus par `Partie.bilan_joueur`, jamais par la simulation.
var bilan_partie: BilanPartie = BilanPartie.new()
var economie: Economie
var inventaire: Inventaire
var boutique: Boutique
var armes: Array[ArmeEquipee] = []

var _donnees: Donnees
var _rng: RandomNumberGenerator
var _stats: StatsTour
var _tick: int = 0
var _temps: float = 0.0
var _manche: int = 0
var _manche_max: int = 0
var _composition: Composition = null
## Tire la famille de chaque apparition : graine de la composition, donc la même suite chez tous les
## joueurs ; à part de `_rng` (positions) pour ne pas décaler leur suite.
var _rng_familles := RandomNumberGenerator.new()
var _mult_pv: float = 1.0
var _mult_degats: float = 1.0
var _mult_vitesse: float = 1.0
## Croissance par coup des ennemis de la manche (`difficulte.json` `par_coup`).
var _par_coup: float = 1.0
var _resistance: float = 1.0
var _boss_en_cours: bool = false
var _boss_id: int = -1
var _boss_mort: bool = false
var _cumul_apparition: float = 0.0
var _relances_utilisees: int = 0
var _pv_max_connu: float = 0.0
var _mana_max_connu: float = 0.0
var _eliminations: int = 0
var _degats_infliges: float = 0.0
## `partie.json` `niveaux` (D23) : gains de dégâts et de cadence par niveau, plafond de cadence.
var _gain_degats_niveau: float = 0.0
var _gain_cadence_niveau: float = 0.0
var _cadence_max: float = INF
var _detruite: bool = false
## La résurrection ne joue qu'une fois par partie.
var _ressuscitee: bool = false
## Temps écoulé depuis le dernier soin périodique.
var _soin_cumul: float = 0.0
## Dégâts infligés par pas, pour `dps` : seuls les pas où la tour a infligé quelque chose y sont
## notés (instant du pas, dégâts), les plus anciens en tête.
var _histo_temps: PackedFloat64Array = PackedFloat64Array()
var _histo_degats: PackedFloat64Array = PackedFloat64Array()
var _evenements: Array[Dictionary] = []
var _rayon_spawn: float
var _rayon_tour: float
var _armure_tour: float
## Part des dégâts bruts qui atteint toujours la tour : 1 − `partie.json` `reduction_degats_max`.
var _part_minimale_subie: float
var _esquive_k: float
var _intervalle_depart: float
var _baisse_par_manche: float
var _plancher: float
## Tailles d'apparition (`partie.json` `apparition_groupes`) et leurs poids.
var _tailles_groupe: PackedInt32Array = PackedInt32Array()
var _poids_groupe: PackedFloat32Array = PackedFloat32Array()
var _poids_groupe_total: float = 0.0


func _init(donnees: Donnees, graine: int) -> void:
	_donnees = donnees
	_rng = RandomNumberGenerator.new()
	_rng.seed = graine
	var partie: Dictionary = donnees.partie
	var tour: Dictionary = partie["tour"]
	_rayon_spawn = float(partie["rayon_spawn"])
	_rayon_tour = float(tour["rayon"])
	_armure_tour = float(tour["armure"])
	_part_minimale_subie = 1.0 - float(partie["reduction_degats_max"])
	_esquive_k = float(partie["esquive_k"])
	var niveaux: Dictionary = partie["niveaux"]
	_gain_degats_niveau = float(niveaux["gain_degats"])
	_gain_cadence_niveau = float(niveaux["gain_cadence"])
	_cadence_max = float(niveaux["cadence_max"])
	_intervalle_depart = float(partie["spawn_intervalle_depart"])
	_baisse_par_manche = float(partie["spawn_baisse_par_manche"])
	_plancher = float(partie["spawn_plancher"])
	for groupe: Dictionary in partie["apparition_groupes"]:
		_tailles_groupe.append(int(groupe["taille"]))
		_poids_groupe.append(float(groupe["poids"]))
		_poids_groupe_total += float(groupe["poids"])
	ennemis = Ennemis.new(donnees)
	poses = Poses.new(donnees)
	allies = Allies.new(donnees)
	economie = Economie.new(donnees)
	inventaire = Inventaire.new(donnees)
	boutique = Boutique.new(donnees, _rng)
	boutique.tirer(1)
	_stats = _stats_de_la_tour()
	_pv_max_connu = _pv_max()
	pv = _pv_max_connu
	_mana_max_connu = mana_max()
	mana = _mana_max_connu


# --- Manches -----------------------------------------------------------------------------------


## `composition` : les familles de la manche et leurs poids (`Composition.unique(familles.size())`
## pour le convoi) ; une composition sans famille ne fait rien apparaître. `mult` : {pv, degats,
## vitesse, resistance_controle}, lu une fois pour la manche.
func demarrer_manche(numero: int, composition: Composition, mult: Dictionary) -> void:
	if _detruite:
		return
	if _manche >= 1:
		bilan_partie.fin_de_manche()
	_manche = maxi(numero, 0)
	_manche_max = maxi(_manche_max, _manche)
	if _manche == 1:
		bilan_partie.debut_de_la_premiere_manche(mana_max())
	_composition = composition
	poses.vider()
	allies.vider()
	if composition != null:
		_rng_familles.seed = composition.graine
	_lire_mult(mult)
	_soin_debut_de_manche()
	_boss_en_cours = false
	# Sans fin : le boss tombé ne doit pas redonner la victoire à chaque pas.
	_boss_mort = false
	_cumul_apparition = 0.0
	_relances_utilisees = 0
	boutique.nouvelle_manche(_manche, _relances_gratuites())


## Le boss remplace les apparitions normales : il arrive seul, les ennemis déjà là restent.
func demarrer_boss(mult: Dictionary) -> void:
	if _detruite:
		return
	if _manche >= 1:
		bilan_partie.fin_de_manche()
	_manche = maxi(_manche, int(_donnees.partie["manche_boss"]))
	_manche_max = maxi(_manche_max, _manche)
	poses.vider()
	allies.vider()
	_lire_mult(mult)
	_soin_debut_de_manche()
	_boss_en_cours = true
	_composition = null
	_cumul_apparition = 0.0
	var b: Dictionary = _donnees.boss
	# `sans_montee` : le boss de la map garde ses chiffres, la montée de manche ne le touche pas.
	var sans_montee := bool(b.get("sans_montee", false))
	_boss_id = ennemis.ajouter(
		_donnees.familles.size() + 1,
		_point_d_apparition(),
		float(b["pv"]) * (1.0 if sans_montee else _mult_pv),
		float(b["vitesse"]) * (1.0 if sans_montee else _mult_vitesse),
		float(b["degats"]) * (1.0 if sans_montee else _mult_degats),
		float(b["portee_attaque"]),
		float(b["cadence_attaque"]),
		int(b.get("prime", 0)),
		Types.Armure.BOSS
	)
	ennemis.definir_croissance_par_coup(
		_boss_id, float(b.get("degats_par_coup", 1.0)), float(b.get("cadence_par_coup", 1.0))
	)
	var classe_boss: String = b["classe_portee"]
	ennemis.definir_contact(
		_boss_id, classe_boss == Types.NOMS_CLASSES_PORTEE[Types.ClassePortee.CORPS_A_CORPS]
	)


func _lire_mult(mult: Dictionary) -> void:
	_mult_pv = _facteur(mult, "pv")
	_mult_degats = _facteur(mult, "degats")
	_mult_vitesse = _facteur(mult, "vitesse")
	_resistance = _facteur(mult, "resistance_controle")
	_par_coup = _facteur(mult, "par_coup")
	ennemis.degats_subis = _facteur(mult, "degats_subis")
	ennemis.par_seconde = _facteur(mult, "par_seconde")


## Un multiplicateur absent, négatif ou non fini vaut 1 : il ne casse pas la manche.
static func _facteur(mult: Dictionary, cle: String) -> float:
	var v: Variant = mult.get(cle, 1.0)
	if not (v is float or v is int):
		return 1.0
	var f := float(v)
	return f if is_finite(f) and f >= 0.0 else 1.0


# --- Pas de simulation -------------------------------------------------------------------------


func avancer(dt: float) -> void:
	if _detruite or not dt > 0.0 or not is_finite(dt):
		return
	_tick += 1
	_temps += dt
	var degats_avant := _degats_infliges
	var eliminations_avant := _eliminations
	economie.avancer(dt, _manche, _stats, _temps)
	_faire_apparaitre(dt)
	_pas_tour_et_ennemis(dt)
	_pas_aura_mixte(dt)
	_pas_armes(dt)
	_pas_poses(dt)
	_pas_allies(dt)
	_noter_degats(_degats_infliges - degats_avant)
	_purger()
	_pv_borne()
	bilan_partie.pas(
		maxf(pv, 0.0), _pv_max(), economie.argent, armes.size(), _eliminations - eliminations_avant
	)
	if pv <= 0.0 and _stats.resurrection > 0 and not _ressuscitee:
		# Une seule fois par partie : relevée à ce pourcentage (borné à 100) du maximum de PV.
		_ressuscitee = true
		pv = _pv_max() * float(clampi(_stats.resurrection, 1, 100)) / 100.0
	if pv <= 0.0:
		pv = 0.0
		_detruite = true
		poses.vider()
		allies.vider()
		tour_detruite.emit()


func _noter_degats(degats: float) -> void:
	if degats > 0.0:
		_histo_temps.append(_temps)
		_histo_degats.append(degats)
	var limite := _temps - FENETRE_DPS_S
	var perimes := 0
	while perimes < _histo_temps.size() and _histo_temps[perimes] <= limite:
		perimes += 1
	if perimes > 0:
		_histo_temps = _histo_temps.slice(perimes)
		_histo_degats = _histo_degats.slice(perimes)


## PV maximum de la tour au moment de l'appel (lu par la vue globale).
func tour_pv_max() -> float:
	return _pv_max()


## Dégâts infligés par seconde sur les `FENETRE_DPS_S` dernières secondes, épines comprises ;
## avant la fin de la première fenêtre, on divise par le temps écoulé.
func dps() -> float:
	if not _temps > 0.0:
		return 0.0
	var limite := _temps - FENETRE_DPS_S
	var somme := 0.0
	for i: int in _histo_temps.size():
		if _histo_temps[i] > limite:
			somme += _histo_degats[i]
	return somme / minf(_temps, FENETRE_DPS_S)


## Nombre d'ennemis vivants par case, `DENSITE_COTE` × `DENSITE_COTE` cases ligne par ligne, sur
## le carré de côté 2 × rayon d'apparition centré sur la tour ; une case sature à 255.
func carte_densite() -> PackedByteArray:
	var carte := PackedByteArray()
	carte.resize(DENSITE_COTE * DENSITE_COTE)
	var pas_case := 2.0 * _rayon_spawn / float(DENSITE_COTE)
	var maxi_case := DENSITE_COTE - 1
	for i: int in ennemis.pos.size():
		if ennemis.mort[i] != 0:
			continue
		var p := ennemis.pos[i]
		var cx := clampi(floori((p.x + _rayon_spawn) / pas_case), 0, maxi_case)
		var cy := clampi(floori((p.y + _rayon_spawn) / pas_case), 0, maxi_case)
		var k := cy * DENSITE_COTE + cx
		if carte[k] < 255:
			carte[k] += 1
	return carte


func _faire_apparaitre(dt: float) -> void:
	if _boss_en_cours or _manche < 1 or _composition == null or _composition.majoritaire() < 0:
		return
	_cumul_apparition += dt
	var intervalle := maxf(_plancher, _intervalle_depart - _baisse_par_manche * (_manche - 1))
	var n := 0
	while _cumul_apparition + EPSILON_TEMPS >= intervalle:
		_cumul_apparition = maxf(_cumul_apparition - intervalle, 0.0)
		_apparaitre()
		n += 1
		if n >= APPARITIONS_MAX_PAR_PAS:
			_cumul_apparition = 0.0
			break


## Taille du groupe de la prochaine apparition, tirée par poids (`apparition_groupes`).
func _taille_groupe() -> int:
	var tirage := _rng_familles.randf() * _poids_groupe_total
	for k: int in _tailles_groupe.size():
		tirage -= _poids_groupe[k]
		if tirage < 0.0:
			return _tailles_groupe[k]
	return _tailles_groupe[_tailles_groupe.size() - 1]


func _apparaitre() -> void:
	var position := _point_d_apparition()
	var famille := _composition.tirer(_rng_familles)
	if famille >= _donnees.familles.size():
		# Convoi : il marche vers la tour sans jamais attaquer, sa prime est élevée et les PV de
		# manche ne le touchent pas (le chariot d'or de la map). Toujours seul.
		var c: Dictionary = _donnees.convoi
		ennemis.ajouter(
			_donnees.familles.size(),
			position,
			float(c["pv"]),
			float(c["vitesse"]) * _mult_vitesse,
			0.0,
			0.0,
			0.0,
			int(c["prime"]),
			Types.Armure.AUCUNE
		)
		return
	var f: Dictionary = _donnees.familles[famille]
	# Un groupe sort d'un seul point, de la même famille (la map : 1 à 4 ennemis par apparition).
	for _k: int in _taille_groupe():
		var id := ennemis.ajouter(
			famille,
			position,
			float(f["pv"]) * _mult_pv,
			float(f["vitesse"]) * _mult_vitesse,
			float(f["degats"]) * _mult_degats,
			float(f["portee_attaque"]),
			float(f["cadence_attaque"]),
			int(f["prime"]),
			int(f["armure"]),
			bool(f["explose"])
		)
		ennemis.definir_contact(id, int(f["classe_portee"]) == Types.ClassePortee.CORPS_A_CORPS)
		ennemis.definir_croissance_par_coup(id, _par_coup, 1.0)


func _point_d_apparition() -> Vector2:
	return Vector2.from_angle(_rng.randf() * TAU) * _rayon_spawn


func _pas_tour_et_ennemis(dt: float) -> void:
	var regen := _stats.regen_totale(_temps)
	if regen > 0.0:
		_soigner(regen * dt)
	_soin_periodique(dt)
	mana = minf(mana + _mana_regen() * dt, mana_max())
	var resultat := ennemis.avancer(dt, Vector2.ZERO, _rayon_tour, 1.0, 1.0)
	# Le siphon croît avec la foule (un débit par ennemi) : sans plafond, 1 200 ennemis rendaient des
	# milliers de mana par seconde et la tour restait à 100 % (Phil, 27/11/2026).
	mana_gagnee(minf(float(resultat["siphon_mana"]), _siphon_mana_max_par_s() * dt))
	_soigner(float(resultat["siphon_vie"]))
	var total: float = resultat["degats_tour"]
	if not total > 0.0:
		return
	var attaquants: PackedInt32Array = resultat["attaquants_cac"]
	var chance := Combat.chance_esquive(_stats.esquive, _esquive_k)
	var passe := 1.0 - minf(_stats.epines_reduction, REDUCTION_CAC_MAX)
	var ratio_epines := _stats.ratio_epines(_temps)
	var subis := 0.0
	var total_cac := 0.0
	var soin_epines := 0.0
	# Au corps à corps, chaque attaque est esquivée ou non (et ne déclenche les épines que si elle
	# touche). `Ennemis.avancer` ne rend que la somme des attaques à distance : elles forment un
	# seul tirage par pas.
	for i: int in attaquants:
		var coup: float = ennemis.degats_effectifs(i)
		total_cac += coup
		if _esquive(chance):
			continue
		subis += coup * passe
		soin_epines += _renvoyer(i, coup, ratio_epines)
		_poser_statuts(i, coup)
	var a_distance := total - total_cac
	if a_distance > EPSILON_DEGATS and not _esquive(chance):
		subis += a_distance
	var apres_armure := Combat.degats_subis(subis, _armure_tour + _stats.armure_totale(_temps))
	if mana > 0.0:
		apres_armure *= 1.0 - clampf(_stats.reduction_tant_que_mana, 0.0, REDUCTION_MANA_MAX)
	# Plancher unique, après toutes les couches : quelle que soit la construction, une part au moins
	# des dégâts bruts du pas atteint la tour (`reduction_degats_max`). Sans lui, esquive, épines,
	# armure et mana se multiplient jusqu'à l'invulnérabilité.
	apres_armure = maxf(apres_armure, total * _part_minimale_subie)
	# Ordre : esquive, réduction des épines, armure, mana, PV. `mana_cout_par_pv` points de mana
	# absorbent un point de dégât.
	var cout := _mana_cout_par_pv()
	var absorbe := minf(mana / cout, apres_armure)
	if absorbe > 0.0:
		if mana - absorbe * cout <= 0.0:
			bilan_partie.chute_bouclier()
			_etourdir_a_la_chute_du_bouclier()
		mana -= absorbe * cout
		_ajouter_evenement(
			{
				"k": "absorption",
				"t": _tick,
				"de": Vector2.ZERO,
				"vers": Vector2.ZERO,
				"type_degats": Types.TypeDegats.TRANCHANT,
				"rayon": 0.0
			}
		)
	if apres_armure - absorbe > 0.0:
		bilan_partie.perte_pv()
	pv -= apres_armure - absorbe
	_soigner(soin_epines)


## `mana_rupture_etourdit` : le bouclier qui tombe à 0 sous un coup étourdit les ennemis du rayon.
## Appelée une fois par chute : tant que la mana reste à 0, plus aucun coup ne l'absorbe.
func _etourdir_a_la_chute_du_bouclier() -> void:
	var rupture: Dictionary = _stats.mana_rupture_etourdit
	var duree := float(rupture["duree"])
	if not duree > 0.0:
		return
	for i: int in ennemis.dans_rayon(Vector2.ZERO, float(rupture["rayon"])):
		ennemis.etourdir(i, duree, _resistance)


## `aura_mixte` : tant qu'un ennemi est dans le rayon, chacun subit `poison` dégâts de chaos par
## seconde et la tour regagne `regen` PV par seconde (une fois, quel que soit leur nombre).
func _pas_aura_mixte(dt: float) -> void:
	var aura: Dictionary = _stats.aura_mixte
	var rayon := float(aura["rayon"])
	if not rayon > 0.0:
		return
	var touches := ennemis.dans_rayon(Vector2.ZERO, rayon)
	if touches.is_empty():
		return
	var degats := float(aura["poison"]) * dt
	if degats > 0.0:
		for i: int in touches:
			_degats_infliges += ennemis.infliger(i, degats, Types.TypeDegats.CHAOS)
	_soigner(float(aura["regen"]) * dt)


## Les statistiques de l'inventaire, avec le revenu qu'achètent des PV maximum : l'or par période
## de `revenu_contre_pv` s'ajoute au revenu fixe.
func _stats_de_la_tour() -> StatsTour:
	var s := inventaire.stats()
	s.revenu_fixe += int(s.revenu_contre_pv["or"])
	return s


## Les épines frappent l'attaquant `i` de `ratio` fois son coup, plus `epines_premier_coup` la
## première fois ; rend les PV que `epines_soin` en tire.
func _renvoyer(i: int, coup: float, ratio: float) -> float:
	var total := ratio
	var premier := ennemis.renvoye[i] == 0
	if premier:
		total += _stats.epines_premier_coup
	if not total > 0.0:
		return 0.0
	ennemis.renvoye[i] = 1
	var renvoyes := ennemis.infliger(i, total * coup, Types.TypeDegats.CHAOS)
	_degats_infliges += renvoyes
	bilan_partie.epines(renvoyes)
	return renvoyes * _stats.epines_soin


## Poison, brûlure, givre et étourdissement que les épines et la riposte posent sur l'attaquant
## qui a touché : la valeur de la statistique est la durée en secondes (le givre se cumule d'un
## cran par coup).
func _poser_statuts(i: int, coup: float) -> void:
	if _stats.epines_statut.is_empty() and _stats.riposte_statut.is_empty():
		return
	for statut: String in STATUTS_RIPOSTE:
		var duree := (
			float(_stats.epines_statut.get(statut, 0.0))
			+ float(_stats.riposte_statut.get(statut, 0.0))
		)
		if not duree > 0.0:
			continue
		match statut:
			"poison":
				ennemis.empoisonner(i, coup * STATUT_RIPOSTE_RATIO, duree)
			"brulure":
				ennemis.bruler(i, STATUT_RIPOSTE_RATIO, coup, duree)
			"givre":
				ennemis.givrer(i, _resistance)
			"etourdissement":
				ennemis.etourdir(i, duree, _resistance)


## `soin_periodique` : `ratio × PV maximum` tous les `tous_les` secondes de partie.
func _soin_periodique(dt: float) -> void:
	var tous_les := float(_stats.soin_periodique["tous_les"])
	var ratio := float(_stats.soin_periodique["ratio"])
	if not tous_les > 0.0 or not ratio > 0.0:
		return
	_soin_cumul += dt
	while _soin_cumul + EPSILON_TEMPS >= tous_les:
		_soin_cumul = maxf(_soin_cumul - tous_les, 0.0)
		_soigner(ratio * _pv_max())


## `soin_pv_manquants` : au début de chaque manche, ce ratio des PV manquants.
func _soin_debut_de_manche() -> void:
	var ratio := clampf(_stats.soin_pv_manquants, 0.0, 1.0)
	if ratio > 0.0 and pv < _pv_max():
		_soigner((_pv_max() - pv) * ratio)


## Le hasard n'est consommé que si une chance existe : sans esquive, la suite des tirages ne
## change pas.
func _esquive(chance: float) -> bool:
	return chance > 0.0 and _rng.randf() < chance


## Rend des points de vie à la tour (régénération, soins, vol de vie, siphon) jusqu'au maximum ;
## ce qu'elle gagne vraiment compte dans le bilan.
func _soigner(montant: float) -> void:
	var avant := pv
	pv = minf(pv + montant, _pv_max())
	bilan_partie.soin(pv - avant)


func _pas_armes(dt: float) -> void:
	if armes.is_empty():
		return
	var bilan := Tir.Bilan.new()
	var lecture := Tir.Lecture.new()
	lecture.pv_max_tour = _pv_max()
	lecture.temps_s = _temps
	lecture.mana_active = mana > 0.0
	lecture.niveaux = inventaire.niveaux
	lecture.gain_degats = _gain_degats_niveau
	lecture.ameliorations_par_stat = inventaire.comptes_stats()
	if _stats.a_des_degats_dynamiques():
		lecture.communes = Tir.communes_par_type(inventaire.niveaux, _donnees)
	lecture.poses = poses
	lecture.allies = allies
	for arme: ArmeEquipee in armes:
		Tir.avancer_arme(
			arme, dt, _stats, ennemis, Vector2.ZERO, _donnees, _rng, _resistance, bilan, lecture
		)
	_degats_infliges += bilan.degats
	_soigner(bilan.soin)
	mana_gagnee(bilan.mana)
	for e: Dictionary in bilan.evenements:
		e["t"] = _tick
		_ajouter_evenement(e)


## Les impulsions des zones et l'explosion des bombes, sur les ennemis de l'arène.
func _pas_poses(dt: float) -> void:
	if poses.zones.is_empty() and poses.bombes.is_empty():
		return
	var bilan := poses.avancer(dt, ennemis, _stats, Vector2.ZERO, _donnees, _resistance)
	_degats_infliges += bilan.degats
	_soigner(bilan.soin)
	mana_gagnee(bilan.mana)
	for e: Dictionary in bilan.evenements:
		e["t"] = _tick
		_ajouter_evenement(e)


## Les alliés invoqués marchent, attaquent et s'éteignent ; ce qu'ils infligent compte comme les
## dégâts des armes.
func _pas_allies(dt: float) -> void:
	if allies.ids.is_empty():
		return
	var bilan := allies.avancer(dt, ennemis, Vector2.ZERO)
	_degats_infliges += bilan.degats
	for e: Dictionary in bilan.evenements:
		e["t"] = _tick
		_ajouter_evenement(e)


## Un objet ou une prime ne se compte qu'une fois par ennemi, quelle que soit la cause de la
## mort : tout passe par la purge.
func _purger() -> void:
	for r: Dictionary in ennemis.purger():
		var p: Vector2 = r["pos"]
		# Mort par explosion (un Tonneau au contact) : ni prime ni élimination, seulement
		# l'événement qui fait disparaître l'ennemi à l'écran.
		if not bool(r["sans_prime"]):
			_eliminations += 1
			economie.gagner_prime(economie.prime(int(r["prime"]), _manche, _stats))
			economie.gagner_prime(economie.enregistrer_elimination(_stats))
			if int(r["id"]) == _boss_id:
				_boss_mort = true
		# Au-delà du plafond d'événements, le dictionnaire serait jeté : on ne le construit pas (mille
		# Tonneaux qui explosent ensemble en construisaient mille par pas).
		if _evenements.size() < EVENEMENTS_MAX:
			_evenements.append(
				{
					"k": "mort",
					"t": _tick,
					"de": p,
					"vers": p,
					"type_degats": Types.TypeDegats.CHAOS,
					"rayon": 0.0
				}
			)


func _ajouter_evenement(e: Dictionary) -> void:
	if _evenements.size() < EVENEMENTS_MAX:
		_evenements.append(e)


func _pv_borne() -> void:
	pv = clampf(pv, -INF, _pv_max())


# --- Intentions du joueur ----------------------------------------------------------------------


func acheter(index: int) -> int:
	if _detruite:
		return Types.Resultat.ARENE_MORTE
	var id_offre := ""
	if index >= 0 and index < boutique.offres.size():
		id_offre = str(boutique.offres[index]["id"])
	var resultat := boutique.acheter(index, economie, inventaire)
	if resultat == Types.Resultat.OK:
		_compter_achat(id_offre)
		synchroniser()
	return resultat


## Une arme ou une amélioration obtenue (achat ou marché noir) : le bilan la compte.
func _compter_achat(id: String) -> void:
	if _donnees.armes.has(id):
		bilan_partie.achat_arme(_donnees.armes[id])
	elif _donnees.ameliorations.has(id):
		bilan_partie.achat_amelioration(_donnees.ameliorations[id])


## Les compteurs de la partie de cette arène, or compris (l'économie les tient).
func bilan() -> Dictionary:
	var d := bilan_partie.a_dict()
	d["or_gagne_total"] = float(economie.or_gagne_total)
	d["or_gagne_primes"] = float(economie.or_gagne_primes)
	d["or_depense"] = float(economie.or_depense)
	d["eliminations"] = float(_eliminations)
	d["manche_atteinte"] = float(_manche_max)
	return d


func relancer() -> int:
	if _detruite:
		return Types.Resultat.ARENE_MORTE
	var libres := _relances_gratuites()
	var retour := boutique.relancer(economie, libres)
	if int(retour[0]) == Types.Resultat.OK and int(retour[1]) < libres:
		_relances_utilisees += 1
	return int(retour[0])


func choisir_marche_noir(id: String) -> int:
	if _detruite:
		return Types.Resultat.ARENE_MORTE
	var resultat := boutique.acheter_marche_noir(id, economie, inventaire)
	if resultat == Types.Resultat.OK:
		_compter_achat(id)
		synchroniser()
	return resultat


## Recalcule les statistiques et aligne les armes montées sur l'inventaire : une arme déjà
## montée garde sa recharge, un niveau de plus ne la remet pas à zéro. Appelée après chaque
## intention qui change l'inventaire (et par les tests qui l'équipent directement).
func synchroniser() -> void:
	_stats = _stats_de_la_tour()
	var anciennes := armes
	var prises: Array[bool] = []
	prises.resize(anciennes.size())
	var nouvelles: Array[ArmeEquipee] = []
	for id: String in inventaire.armes:
		var trouvee: ArmeEquipee = null
		for k: int in anciennes.size():
			if not prises[k] and anciennes[k].id == id:
				prises[k] = true
				trouvee = anciennes[k]
				break
		var neuve := trouvee == null
		if neuve:
			trouvee = ArmeEquipee.new(_donnees.armes[id])
		trouvee.definir_niveau(inventaire.niveau(id), _gain_cadence_niveau, _cadence_max)
		if neuve:
			trouvee.decaler_premiere_recharge(nouvelles.size(), _stats)
		nouvelles.append(trouvee)
	armes = nouvelles
	# Un objet de PV max soigne du même montant ; si le maximum baisse, les PV se recalent.
	var nouveau_max := _pv_max()
	if nouveau_max > _pv_max_connu:
		pv += nouveau_max - _pv_max_connu
	_pv_max_connu = nouveau_max
	pv = minf(pv, nouveau_max)
	# Un maximum de mana qui monte donne du même montant en mana, comme les PV.
	var nouvelle_mana_max := mana_max()
	if nouvelle_mana_max > _mana_max_connu:
		mana += nouvelle_mana_max - _mana_max_connu
	_mana_max_connu = nouvelle_mana_max
	mana = minf(mana, nouvelle_mana_max)


# --- Lecture -----------------------------------------------------------------------------------


## La vue publique, puis les évènements sont vidés : chacun n'est lu qu'une fois.
## `composition` : celle de la manche annoncée (familles et armures de la vue) ; sans elle, la seule
## famille `prochaine_famille` (négative : aucune) est annoncée.
func vue(
	phase: int,
	temps_restant: float,
	prochaine_famille: int,
	sans_fin: bool,
	composition: Composition = null
) -> VueArene:
	var v := VueArene.new()
	v.tick = _tick
	v.manche = _manche
	v.phase = Types.Phase.DEFAITE if _detruite else phase
	v.temps_restant = temps_restant
	var annoncees := PackedInt32Array()
	if composition != null:
		annoncees = composition.familles
	elif prochaine_famille >= 0:
		annoncees = PackedInt32Array([prochaine_famille])
	for f: int in annoncees:
		if f >= 0:
			v.prochaines_familles.append(f)
			v.prochaines_armures.append(_armure_de_famille(f))
	v.prochaine_famille = v.prochaines_familles[0] if not v.prochaines_familles.is_empty() else -1
	v.prochaine_armure = _armure_de_famille(v.prochaine_famille)
	v.sans_fin = sans_fin
	v.tour_pv = pv
	v.tour_pv_max = _pv_max()
	v.tour_mana = mana
	v.tour_mana_max = mana_max()
	v.tour_armure = _armure_tour + _stats.armure_totale(_temps)
	v.tour_epines = _stats.ratio_epines(_temps)
	v.tour_esquive = Combat.chance_esquive(_stats.esquive, _esquive_k)
	v.tour_regen = _stats.regen_totale(_temps)
	v.tour_vol_de_vie = _stats.vol_de_vie_coup + _stats.vol_de_vie_mort
	v.argent = economie.argent
	v.revenu = economie.revenu_par_periode(_manche, _stats, _temps)
	v.revenu_dans = economie.temps_avant_versement()
	v.cout_relance = boutique.cout_relance
	v.relances_gratuites = _relances_gratuites()
	for offre: Dictionary in boutique.offres:
		v.offres.append(offre.duplicate())
	for arme: ArmeEquipee in armes:
		v.armes.append(
			{"id": arme.id, "recharge_ratio": arme.recharge_ratio(_stats), "niveau": arme.niveau}
		)
	v.ameliorations = inventaire.ameliorations.duplicate(true)
	v.marche_noir_ouvert = _stats.marche_noir - inventaire.jetons_marche_noir_utilises > 0
	ennemis.vers_vue(v)
	poses.vers_vue(v)
	allies.vers_vue(v)
	v.evenements = _evenements
	_evenements = []
	v.eliminations = _eliminations
	v.degats_infliges = _degats_infliges
	v.manche_max = _manche_max
	return v


func est_detruite() -> bool:
	return _detruite


## Vrai quand le boss est mort et que la tour tient encore.
func boss_vaincu() -> bool:
	return _boss_mort and not _detruite


func nombre_ennemis() -> int:
	return ennemis.taille


func tick_courant() -> int:
	return _tick


func _pv_max() -> float:
	var base := float(_donnees.partie["tour"]["pv"]) + _stats.pv_max_bonus
	return maxf(base * _stats.pv_max_mult - float(_stats.revenu_contre_pv["pv"]), 1.0)


## Mana maximale : la valeur de départ des données (0) plus les améliorations.
## Mana gagnée (siphon, mana au coup) : jamais au-delà de la mana maximale, donc rien sans maximum.
## Un montant nul, négatif ou non fini est ignoré.
func mana_gagnee(montant: float) -> void:
	if not montant > 0.0 or not is_finite(montant):
		return
	mana = minf(mana + montant, mana_max())


func mana_max() -> float:
	return _stats.mana_max_totale(float(_donnees.partie["tour"]["mana_max"]))


## Plafond du siphon de mana de toute la tour, par seconde (somme de tous les ennemis siphonnés).
func _siphon_mana_max_par_s() -> float:
	return float(_donnees.partie["tour"]["siphon_mana_max_par_s"])


## Points de mana qu'il faut pour absorber un point de dégât.
func _mana_cout_par_pv() -> float:
	return float(_donnees.partie["tour"]["mana_cout_par_pv"])


## Points de mana par seconde : la valeur de départ des données plus les améliorations.
func _mana_regen() -> float:
	return float(_donnees.partie["tour"]["mana_regen"]) + _stats.mana_regen


func _relances_gratuites() -> int:
	return maxi(_stats.relances_gratuites - _relances_utilisees, 0)


func _armure_de_famille(index: int) -> int:
	if index < 0 or index >= _donnees.familles.size():
		return Types.Armure.AUCUNE
	return int(_donnees.familles[index]["armure"])
