class_name CoupsDecisifs
extends RefCounted
## Les coups décisifs d'une vue d'arène (T10.14) : celui qui tue et celui qui touche le boss.
## `Effets` leur garde leur effet au plafond (`PrioritesEffets`). Un coup tue quand il vise, à
## `MortsRetenues.PORTEE` près (ou dans son rayon, pour une zone), un ennemi dont la mort est
## annoncée dans la même vue, quel que soit l'ordre des événements : c'est la règle de
## `MortsRetenues`, qui retient l'ennemi jusqu'à cet impact. Il touche le boss quand il vise, à la
## même portée, l'ennemi de la famille du boss. La vue reçue n'est jamais modifiée.

var _mortes: Array[Vector2] = []
var _boss: Vector2 = Vector2.ZERO
var _a_boss: bool = false


## Lit `vue` ; `indice_boss` : famille du boss (-1 : aucun).
static func de(vue: VueArene, indice_boss: int) -> CoupsDecisifs:
	var lu := CoupsDecisifs.new()
	var coups: bool = false
	for evenement: Dictionary in vue.evenements:
		match String(evenement.get("k", "")):
			"mort":
				lu._mortes.append(evenement.get("de", Vector2.ZERO))
			"tir", "impact":
				coups = true
	if coups and indice_boss >= 0:
		var total: int = mini(vue.ennemis_famille.size(), vue.ennemis_pos.size())
		for i: int in total:
			if vue.ennemis_famille[i] == indice_boss:
				lu._boss = vue.ennemis_pos[i]
				lu._a_boss = true
				break
	return lu


## `evenement`, ou sa copie marquée `decisif` si c'est un tir ou un impact décisif.
func marquer(evenement: Dictionary) -> Dictionary:
	var k: String = evenement.get("k", "")
	if (k != "tir" and k != "impact") or not _decisif(evenement):
		return evenement
	return evenement.merged({"decisif": true})


func _decisif(evenement: Dictionary) -> bool:
	var vers: Vector2 = evenement.get("vers", Vector2.ZERO)
	var portee: float = maxf(MortsRetenues.PORTEE, float(evenement.get("rayon", 0.0)))
	for morte: Vector2 in _mortes:
		if morte.distance_to(vers) <= portee:
			return true
	return _a_boss and _boss.distance_to(vers) <= portee
