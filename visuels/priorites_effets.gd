class_name PrioritesEffets
extends RefCounted
## Quel effet garder quand `Effets` est au plafond (T10.14, décision de Phil du 01/12/2026). Du
## plus au moins important, quatre priorités lues dans `data/assets.json` (`effets.priorites`) :
## le coup décisif (il tue, ou touche le boss), l'impact d'une arme rare ou tardive, l'impact
## ordinaire, le décor (objets au sol, traînées, marques de statut, éclat d'absorption). Un effet
## strictement plus important prend la place du moins important des effets vivants, le plus ancien
## à égalité ; un effet de priorité égale ou moindre est refusé, comme avant.

## Nombre de priorités : 1 est la plus importante, `NIVEAUX` la moins.
const NIVEAUX: int = 4

## Rang de naissance, partagé par les deux pools : le plus petit est le plus ancien.
static var _ordre: int = 0

## Les valeurs de `effets.priorites`, relues quand `Assets` change : `decisif`, `arme_rare`,
## `impact`, `decor`, puis la rareté minimale. Une pose d'effet les lit, sans parcourir le JSON.
static var _valeurs: PackedInt32Array = PackedInt32Array()
static var _version_assets: int = -1


static func _lire() -> PackedInt32Array:
	if _version_assets != Assets.version or _valeurs.is_empty():
		_version_assets = Assets.version
		var fiche: Dictionary = Assets.section("effets").get("priorites", {})
		var valeurs := PackedInt32Array()
		for cle: String in ["decisif", "arme_rare", "impact", "decor"]:
			valeurs.append(clampi(int(fiche.get(cle, valeurs.size() + 1)), 1, NIVEAUX))
		var rang: int = Types.rarete_depuis_nom(str(fiche.get("rarete_min", "rare")))
		valeurs.append(rang if rang >= 0 else Types.Rarete.RARE)
		_valeurs = valeurs
	return _valeurs


static func decisif() -> int:
	return _lire()[0]


static func arme_rare() -> int:
	return _lire()[1]


static func impact() -> int:
	return _lire()[2]


static func decor() -> int:
	return _lire()[3]


## La rareté (`Types.Rarete`) à partir de laquelle une arme compte comme rare ou tardive.
static func rarete_min() -> int:
	return _lire()[4]


## La rareté de chaque arme du catalogue (`ids_catalogue`), -1 pour ce qui n'est pas une arme.
static func raretes_du_catalogue(donnees: Donnees) -> PackedInt32Array:
	var raretes := PackedInt32Array()
	for id: String in donnees.ids_catalogue:
		raretes.append(
			(
				int((donnees.armes[id] as Dictionary).get("rarete", -1))
				if donnees.armes.has(id)
				else -1
			)
		)
	return raretes


static func prochain_ordre() -> int:
	_ordre += 1
	return _ordre


## Les comptes d'effets vivants par priorité (l'index 0 reste vide), partagés par référence.
static func compte_vide() -> Array[int]:
	var compte: Array[int] = []
	compte.resize(NIVEAUX + 1)
	compte.fill(0)
	return compte


## La priorité des effets d'un événement d'arène : décisif si `Arene2D` l'a marqué, sinon celle de
## son arme d'après sa rareté (`rarete_arme`, -1 sans arme), sinon ordinaire.
static func de_evenement(evenement: Dictionary, rarete_arme: int) -> int:
	if bool(evenement.get("decisif", false)):
		return decisif()
	return arme_rare() if rarete_arme >= rarete_min() else impact()


## Rang du plus ancien élément de `liste` de priorité `priorite`, -1 s'il n'y en a pas. Les
## éléments sont rangés du plus ancien au plus récent.
static func rang_de(liste: Array[Dictionary], priorite: int) -> int:
	for i: int in liste.size():
		if int(liste[i]["priorite"]) == priorite:
			return i
	return -1


## Retire de `liste` (des effets en attente, des tirs en vol) le plus ancien des moins importants
## s'il est strictement moins important que `priorite` ; faux sinon (rien n'est retiré).
static func evincer_liste(liste: Array[Dictionary], priorite: int) -> bool:
	var pire: int = priorite
	var rang: int = -1
	for i: int in liste.size():
		var autre: int = int(liste[i]["priorite"])
		if autre > pire:
			pire = autre
			rang = i
	if rang < 0:
		return false
	liste.remove_at(rang)
	return true


## Garde `tir` parmi les tirs en vol qu'un impact de la même arme attendra : la liste est bornée à
## `Effets.PLAFOND`, et plein, le tir prend la place d'un tir moins important, sinon il n'est pas
## gardé (son impact part alors tout de suite).
static func suivre_tir(liste: Array[Dictionary], tir: Dictionary, priorite: int) -> void:
	if liste.size() >= Effets.PLAFOND and not evincer_liste(liste, priorite):
		return
	tir["priorite"] = priorite
	liste.append(tir)


## Libère la place d'un effet de priorité `priorite` quand `effets` est au plafond : éteint le plus
## ancien des effets vivants de la plus basse priorité, dans les deux pools, s'il est strictement
## moins important. Faux sinon. Le plus bas niveau vivant se lit dans les comptes : un refus ne
## parcourt rien.
static func faire_place(effets: Effets, priorite: int) -> bool:
	var pire: int = NIVEAUX
	while pire > priorite and effets._compte[pire] == 0:
		pire -= 1
	if pire <= priorite:
		return false
	var elementaires: AttaquesElementaires = effets.elementaires()
	var ici: int = rang_de(effets._vivants, pire)
	var la: int = elementaires.ordre_de(pire)
	if ici >= 0 and (la < 0 or int(effets._vivants[ici]["ordre"]) < la):
		effets._liberer(ici)
	else:
		elementaires.evincer(pire)
	elementaires.place = Effets.PLAFOND - effets._vivants.size()
	return true
