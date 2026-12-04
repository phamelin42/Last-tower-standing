class_name StrategiesJoueur
extends RefCounted
## Stratégies de joueur automatique pour mesurer l'équilibrage (et le garder). Chacune est une
## fonction pure de la vue d'arène, des données et de l'API publique de `Partie` : aucune n'existe
## dans `sim/`. `jouer` est appelée une fois par seconde de jeu ; les achats faits sont rendus
## sous forme d'ids pour que l'outil de mesure les compte.

const PASSIVE := "passive"
const RAISONNABLE := "raisonnable"
const BONNE := "bonne"
const TOUTES: Array[String] = [PASSIVE, RAISONNABLE, BONNE]

const ACHATS_MAX_PAR_APPEL := 24
## Or gardé de côté par les stratégies actives, pour ne pas se vider sur une relance.
const RESERVE := 60
## Améliorations de revenu que la « bonne » stratégie cherche à réunir (Phil, 27/11/2026 : une
## partie gagnable a « suffisamment d'améliorations d'income », environ 30) ; tant qu'elle en a
## moins, elle les préfère `BOOST_REVENU` fois plus.
const REVENUS_VISES := 30
const BOOST_REVENU := 2.0
## La « bonne » stratégie investit dans l'économie jusqu'à cette manche, puis dans les dégâts.
const MANCHES_ECONOMIE := 8
const ARMES_VISEES := 8
## Le joueur « raisonnable » ne bâtit pas un arsenal complet : il s'arrête à ce nombre d'armes.
const ARMES_VISEES_RAISONNABLE := 6
## Calage sur la map (Phil, 02/12/2026 : « C », le robot « bonne » joue comme un bon humain). Sous
## l'économie et la courbe de la map, mesuré sur les graines 1 à 10 (docs/equilibrage.md) :
## - plus de plafond d'arsenal : toute arme au rendement positif s'achète (médiane 14 à 20) ;
## - tout le surplus part en relances, dès la première manche ;
## - le revenu garde sa valeur jusqu'à `MANCHES_REVENU` (le placer en dégâts plus tôt coûte) ;
## - les améliorations de survie ne valent rien : la tour tombe sous le nombre, pas par l'usure.
const ARMES_VISEES_BONNE := 90
const MANCHES_REVENU := 30
const POIDS_SURVIE_BONNE := 0.0
## À l'approche du boss (5 000 dégâts par coup, qui montent à chaque coup), la survie compte à
## nouveau : à partir de cette manche les PV, l'armure et le bouclier de mana valent `POIDS_BOSS`.
const MANCHE_PREPARATION_BOSS := 28
const POIDS_BOSS := 10.0
const VALEUR_MANA := 0.5
## Avant l'économie, la « bonne » stratégie s'arme : une tour sans arme ne tient pas la manche 6.
const ARMES_MINIMUM_BONNE := 3
## La « bonne » ne monte une arme que si son débit atteint ce rapport de celui de sa meilleure arme
## portée (T10.10, P7) : une commune ne prend plus les niveaux d'une rare ou d'une ancestrale.
const RAPPORT_NIVEAU_MIN := 0.4

## Valeur d'un point de `degats_pct_pv_max` (D24) pour le robot : 0,25 % vaut un peu plus qu'une
## ancestrale de dégâts globaux (×1,2). Les mesures de référence la mettent à 0.
static var valeur_pct_pv_max: float = 16000.0


## Joue un tour d'achats pour le joueur `id`. Rend les ids achetés.
static func jouer(
	nom: String, p: Partie, d: Donnees, id: int, fin_de_manche: bool = false
) -> Array[String]:
	var achetes: Array[String] = []
	if nom == PASSIVE:
		return achetes
	for _i: int in ACHATS_MAX_PAR_APPEL:
		var v := p.vue_arene(id, id)
		if v == null:
			return achetes
		if v.marche_noir_ouvert:
			_marche_noir(p, d, id, nom, v.manche)
		var index := _choisir(nom, v, d)
		if index >= 0:
			var offre: Dictionary = v.offres[index]
			if p.intention_acheter(id, index) == Types.Resultat.OK:
				achetes.append(str(offre["id"]))
				continue
			return achetes
		if _veut_relancer(nom, v, fin_de_manche) and p.intention_relancer(id) == Types.Resultat.OK:
			continue
		return achetes
	return achetes


static func _marche_noir(p: Partie, d: Donnees, id: int, nom: String, manche: int) -> void:
	var meilleur := ""
	var valeur := -1.0
	for ami: String in d.ameliorations:
		var a: Dictionary = d.ameliorations[ami]
		var s := _valeur_amelioration(a, PackedInt32Array([1, 1, 1, 1, 1]), nom, manche)
		if s > valeur:
			valeur = s
			meilleur = ami
	p.intention_marche_noir(id, meilleur)


static func _veut_relancer(nom: String, v: VueArene, fin_de_manche: bool) -> bool:
	if v.relances_gratuites > 0:
		return true
	# On ne relance que pour dépenser un surplus, pas pour brûler l'or d'un achat futur.
	if v.argent < v.cout_relance + RESERVE * 2:
		return false
	# Une tour qui relance voit plus d'offres et achète plus d'améliorations : la « bonne » dépense
	# tout son surplus en relances (T12.9 ; calage du 02/12 : dès la première manche).
	if nom == BONNE:
		return true
	return fin_de_manche or v.armes.size() < ARMES_VISEES


## Nombre d'armes portées par type de dégâts.
static func _types_possedes(v: VueArene, d: Donnees) -> PackedInt32Array:
	var types_possedes := PackedInt32Array([0, 0, 0, 0, 0])
	for arme: Dictionary in v.armes:
		var a: Dictionary = d.armes[str(arme["id"])]
		var t: int = int(a["type_degats"])
		types_possedes[t] += 1
	return types_possedes


## Index de l'offre la meilleure selon la stratégie, ou −1 si aucune ne vaut le coup.
static func _choisir(nom: String, v: VueArene, d: Donnees) -> int:
	var types_possedes := _types_possedes(v, d)
	var choix := -1
	var meilleur := 0.0
	for i: int in v.offres.size():
		var offre: Dictionary = v.offres[i]
		var prix := int(offre["prix"])
		if bool(offre["vendu"]) or prix > v.argent - _reserve_pour(v, prix):
			continue
		var s := _valeur_offre(nom, v, d, offre, types_possedes)
		if s > meilleur:
			meilleur = s
			choix = i
	return choix


## Une grosse dépense peut entamer la réserve ; une petite non.
static func _reserve_pour(v: VueArene, prix: int) -> int:
	return 0 if float(prix) >= float(v.argent) * 0.6 else RESERVE


static func _valeur_offre(
	nom: String, v: VueArene, d: Donnees, offre: Dictionary, types_possedes: PackedInt32Array
) -> float:
	var prix := float(maxi(int(offre["prix"]), 1))
	if int(offre["genre"]) == Types.Genre.ARME:
		var visees := ARMES_VISEES
		if nom == RAISONNABLE:
			visees = ARMES_VISEES_RAISONNABLE
		elif nom == BONNE:
			visees = ARMES_VISEES_BONNE
		var possedee := _niveau_de(v, str(offre["id"])) > 0
		# Arsenal plein : seul un niveau de plus d'une arme déjà portée reste intéressant (D23).
		var a: Dictionary = d.armes[str(offre["id"])]
		if v.armes.size() >= visees and not possedee:
			# La « bonne » ne referme pas son arsenal sur des communes : une arme au moins aussi
			# rentable que sa meilleure y entre encore (T10.10, P7) ; il n'y a plus de plafond.
			if nom != BONNE or Equilibrage.rendement(a) < _meilleur_rendement(v, d):
				return 0.0
		if nom == BONNE and possedee and not _vaut_un_niveau(v, d, a):
			return 0.0
		var base := Equilibrage.rendement(a) * (_gain_niveau(d) if possedee else 1.0)
		if nom == BONNE:
			var t: int = int(a["type_degats"])
			var eff := 1.0
			if v.prochaine_armure >= 0:
				eff = Combat.efficacite(d.efficacite, t, v.prochaine_armure)
			if v.manche < MANCHES_ECONOMIE and v.armes.size() >= ARMES_MINIMUM_BONNE:
				return base * 0.1 * eff
			return base * eff
		return base
	# Sans arme pour tuer, une amélioration ne sauve personne : on monte d'abord un arsenal minimal.
	var minimum := 2 if nom == BONNE else 4
	if v.armes.size() < minimum and _armes_disponibles(v):
		return 0.0
	var amelioration: Dictionary = d.ameliorations[str(offre["id"])]
	var poids := 1.0
	if nom == BONNE and int(amelioration["categorie"]) == Types.Categorie.REVENU:
		if _nombre_de_revenus(v, d) < REVENUS_VISES:
			poids *= BOOST_REVENU
	if nom == BONNE and v.armes.size() < 3 and v.manche >= MANCHES_ECONOMIE:
		poids = 0.3
	return _valeur_amelioration(amelioration, types_possedes, nom, v.manche) / prix * poids


## Le gain d'un niveau est proportionnel au débit de base de l'arme : à prix égal par niveau, une
## arme à gros débit en gagne le plus en valeur absolue (`dps_estime`). La « bonne » laisse passer
## le niveau d'une arme dont le débit est sous `RAPPORT_NIVEAU_MIN` fois celui de sa meilleure arme
## portée, et garde son or pour un niveau mieux placé (T10.10, P7).
static func _vaut_un_niveau(v: VueArene, d: Donnees, arme: Dictionary) -> bool:
	var meilleur := 0.0
	for portee: Dictionary in v.armes:
		meilleur = maxf(meilleur, Equilibrage.dps_estime(d.armes[str(portee["id"])]))
	return Equilibrage.dps_estime(arme) >= meilleur * RAPPORT_NIVEAU_MIN


static func _meilleur_rendement(v: VueArene, d: Donnees) -> float:
	var meilleur := 0.0
	for portee: Dictionary in v.armes:
		meilleur = maxf(meilleur, Equilibrage.rendement(d.armes[str(portee["id"])]))
	return meilleur


## Part du débit de dégâts de base qu'un niveau de plus d'une arme ajoute : le gain de dégâts et le
## gain de cadence de `partie.json` (`niveaux`), lus dans les données.
static func _gain_niveau(d: Donnees) -> float:
	var niveaux: Dictionary = d.partie["niveaux"]
	return float(niveaux["gain_degats"]) + float(niveaux["gain_cadence"])


## Améliorations de revenu possédées (chaque achat compte).
static func _nombre_de_revenus(v: VueArene, d: Donnees) -> int:
	var n := 0
	for id: String in v.ameliorations:
		if int((d.ameliorations[id] as Dictionary)["categorie"]) == Types.Categorie.REVENU:
			n += int(v.ameliorations[id])
	return n


## Niveau de l'arme `id` dans la vue (0 si elle n'est pas portée).
static func _niveau_de(v: VueArene, id: String) -> int:
	for arme: Dictionary in v.armes:
		if str(arme["id"]) == id:
			return int(arme["niveau"])
	return 0


## Vrai si une arme figure dans les offres encore à vendre (sinon on ne bloque pas les achats).
static func _armes_disponibles(v: VueArene) -> bool:
	for offre: Dictionary in v.offres:
		if not bool(offre["vendu"]) and int(offre["genre"]) == Types.Genre.ARME:
			return true
	return false


## Valeur grossière, en « dps équivalents », de chaque statistique ; les dégâts ne valent que si
## une arme du type est portée.
static func _valeur_amelioration(
	a: Dictionary, types_possedes: PackedInt32Array, nom: String, manche: int
) -> float:
	var total := 0.0
	var defense := 1.0
	if nom == BONNE:
		defense = POIDS_BOSS if manche >= MANCHE_PREPARATION_BOSS else POIDS_SURVIE_BONNE
	var effets: Array = a["effets"]
	for entree: Variant in effets:
		var effet: Dictionary = entree
		var stat := str(effet["stat"])
		var val := float(effet.get("valeur", 0.0))
		match stat:
			"degats_type":
				var t: int = int(effet["type_degats"])
				total += val * 100.0 * float(types_possedes[t])
			"degats_global", "cadence":
				total += val * 200.0
			"critique_chance":
				total += val * 100.0
			"tirs_multiples":
				total += 40.0
			"eclaboussure", "focalisation":
				total += val * 30.0
			"pv_max":
				total += val * 0.12 * defense
			"mana_max":
				total += val * VALEUR_MANA * defense
			"regen":
				total += val * 5.0 * defense
			"armure":
				total += val * 4.0 * defense
			"esquive":
				total += val * 100.0
			"epines":
				total += val * 15.0
			"vol_de_vie_coup", "vol_de_vie_mort":
				total += val * 20.0
			"revenu_fixe":
				total += val * _valeur_revenu(nom, manche)
			"revenu_croissant":
				total += val * 3.0 * _valeur_revenu(nom, manche)
			"revenu_mult":
				total += val * 50.0 * _valeur_revenu(nom, manche)
			"prime_mult":
				total += val * 18.0 * _valeur_revenu(nom, manche)
			"degats_pct_pv_max":
				total += val * valeur_pct_pv_max
			_:
				total += 5.0
	return total


## L'économie ne vaut quelque chose que tôt ; la « bonne » stratégie la privilégie.
static func _valeur_revenu(nom: String, manche: int) -> float:
	if nom == BONNE:
		return 25.0 if manche < MANCHES_REVENU else 2.0
	return 6.0 if manche < 15 else 1.5
