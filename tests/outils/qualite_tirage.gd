class_name QualiteTirage
extends RefCounted
## Qualifie le tirage d'une partie (T12.11). Phil, 27/11/2026 : « Une partie gagnable est une partie
## où on trouve un peu toutes les bonnes armes et améliorations, il faut aussi trouver suffisamment
## d'améliorations d'income. » Un tirage se juge sur ce que le joueur a trouvé et porté, pas sur
## l'issue de la partie : c'est ce qui permet de dire si une défaite est due au tirage ou à
## l'équilibrage.
##
## « Bonne » est défini par les données, sans dépendre d'un robot :
## - une bonne arme est dans la meilleure moitié de sa rareté au rendement
## (`Equilibrage.rendement`) ;
## - une bonne amélioration n'est pas du revenu et a une rareté de `RARETES_BONNES`.

const CHANCEUX := "chanceux"
const MOYEN := "moyen"
const PAUVRE := "pauvre"
const CLASSES: Array[String] = [CHANCEUX, MOYEN, PAUVRE]
const RARETES_BONNES: Array[int] = [
	Types.Rarete.RARE,
	Types.Rarete.EPIQUE,
	Types.Rarete.ANCESTRALE,
	Types.Rarete.SOUVERAINE,
]

## Seuils des classes. Chanceux : au moins `chanceux_armes` bonnes armes, `chanceux_ameliorations`
## bonnes améliorations et `chanceux_revenus` améliorations de revenu. Pauvre : moins de
## `pauvre_armes` bonnes armes ou moins de `pauvre_revenus` revenus. Recalés le 02/12/2026 sur le
## robot « bonne » renforcé et la courbe de la map, graines 1 à 50 (docs/equilibrage.md) : les
## 7 tirages chanceux atteignent tous le boss (3 le battent), les 3 moyens tombent tous après la
## manche 20, les 40 pauvres tombent (30 avant la 20, 10 après). Ils valent pour ce robot : le
## « raisonnable » n'achète pas les mêmes objets, sa classe ne dit rien de son issue.
const SEUILS := {
	"chanceux_armes": 25,
	"chanceux_ameliorations": 8,
	"chanceux_revenus": 40,
	"pauvre_armes": 1,
	"pauvre_revenus": 26,
}


## Ids de la meilleure moitié de chaque rareté d'armes au rendement (égalités départagées par l'id).
## Par rareté, parce que le rendement croît avec la rareté : un classement global ne retiendrait que
## des armes à 10 000 or que personne n'achète avant la fin de la partie.
static func bonnes_armes(d: Donnees) -> Dictionary:
	var par_rarete := {}
	for id: String in d.armes:
		var rarete := int((d.armes[id] as Dictionary)["rarete"])
		var ids: Array = par_rarete.get(rarete, [])
		ids.append(id)
		par_rarete[rarete] = ids
	var out := {}
	for rarete: int in par_rarete:
		var ids: Array = par_rarete[rarete]
		ids.sort_custom(
			func(a: String, b: String) -> bool:
				var ra := Equilibrage.rendement(d.armes[a])
				var rb := Equilibrage.rendement(d.armes[b])
				return a < b if is_equal_approx(ra, rb) else ra > rb
		)
		for i: int in ids.size() / 2:
			out[ids[i]] = true
	return out


static func bonnes_ameliorations(d: Donnees) -> Dictionary:
	var out := {}
	for id: String in d.ameliorations:
		var a: Dictionary = d.ameliorations[id]
		if int(a["categorie"]) != Types.Categorie.REVENU and RARETES_BONNES.has(int(a["rarete"])):
			out[id] = true
	return out


## `armes` et `ameliorations` : id → niveau ou nombre d'achats (ce que porte la vue d'arène) ;
## `bilan` : `Partie.bilan_joueur`. Rend les mesures et la classe.
static func qualifier(
	d: Donnees, armes: Dictionary, ameliorations: Dictionary, bilan: Dictionary
) -> Dictionary:
	var bonnes_a := bonnes_armes(d)
	var bonnes_m := bonnes_ameliorations(d)
	var n_armes := _compter(armes, bonnes_a)
	var n_ameliorations := _compter(ameliorations, bonnes_m)
	var revenus := int(bilan.get("ameliorations_revenu_achetees", 0.0))
	var q := {
		"bonnes_armes": n_armes,
		"armes_portees": armes.size(),
		"part_bonnes_armes": _part(n_armes, armes.size()),
		"bonnes_ameliorations": n_ameliorations,
		"ameliorations_portees": ameliorations.size(),
		"part_bonnes_ameliorations": _part(n_ameliorations, ameliorations.size()),
		"revenus": revenus,
		"or_depense": float(bilan.get("or_depense", 0.0)),
		"or_gagne": float(bilan.get("or_gagne_total", 0.0)),
	}
	q["classe"] = _classe(n_armes, n_ameliorations, revenus)
	return q


static func libelle(classe: String) -> String:
	match classe:
		CHANCEUX:
			return "tirage chanceux"
		MOYEN:
			return "tirage moyen"
		PAUVRE:
			return "tirage pauvre"
	return ""


static func _classe(bonnes_armes_n: int, bonnes_ameliorations_n: int, revenus: int) -> String:
	if bonnes_armes_n < int(SEUILS["pauvre_armes"]) or revenus < int(SEUILS["pauvre_revenus"]):
		return PAUVRE
	if (
		bonnes_armes_n >= int(SEUILS["chanceux_armes"])
		and bonnes_ameliorations_n >= int(SEUILS["chanceux_ameliorations"])
		and revenus >= int(SEUILS["chanceux_revenus"])
	):
		return CHANCEUX
	return MOYEN


static func _compter(portes: Dictionary, bonnes: Dictionary) -> int:
	var n := 0
	for id: String in portes:
		if bonnes.has(id):
			n += 1
	return n


static func _part(n: int, total: int) -> float:
	return float(n) / float(total) if total > 0 else 0.0
