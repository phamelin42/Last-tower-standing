class_name CoupsDecisifs
extends RefCounted
## Les coups décisifs d'une vue d'arène (T10.14) : celui qui tue et celui qui touche le boss.
## `Effets` leur garde leur effet au plafond (`PrioritesEffets`). Un coup tue quand il vise, à
## `MortsRetenues.PORTEE` près (ou dans son rayon, pour une zone), un ennemi dont la mort est
## annoncée dans la même vue, quel que soit l'ordre des événements : c'est la règle de
## `MortsRetenues`, qui retient l'ennemi jusqu'à cet impact. Il touche le boss quand il vise, à la
## même portée, l'ennemi de la famille du boss. La vue reçue n'est jamais modifiée.

var _mortes: Array[Vector2] = []
## Les abscisses des morts, rangées par ordre croissant comme `_mortes` : un coup ne regarde que les
## morts de sa bande de `portee` en x (recherche native), pas toutes.
var _abscisses: PackedFloat64Array = PackedFloat64Array()
var _boss: Vector2 = Vector2.ZERO
var _a_boss: bool = false


## Lit `vue` ; `indice_boss` : famille du boss (-1 : aucun).
static func de(vue: VueArene, indice_boss: int) -> CoupsDecisifs:
	var lu := CoupsDecisifs.new()
	var coups: bool = false
	for evenement: Dictionary in vue.evenements:
		var k: String = evenement.get("k", "")
		if k == "mort":
			lu._mortes.append(evenement.get("de", Vector2.ZERO))
		elif k == "impact" or k == "tir":
			coups = true
	if lu._mortes.size() > 1:
		lu._mortes.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for morte: Vector2 in lu._mortes:
		lu._abscisses.append(morte.x)
	if coups and indice_boss >= 0:
		# `find` cherche en natif : la foule entière ne se parcourt pas en GDScript à chaque vue.
		var rang: int = vue.ennemis_famille.find(indice_boss)
		if rang >= 0 and rang < vue.ennemis_pos.size():
			lu._boss = vue.ennemis_pos[rang]
			lu._a_boss = true
	return lu


## `evenement`, ou sa copie marquée `decisif` si c'est un tir ou un impact décisif.
func marquer(evenement: Dictionary) -> Dictionary:
	if _mortes.is_empty() and not _a_boss:
		return evenement
	var k: String = evenement.get("k", "")
	if (k != "tir" and k != "impact") or not _decisif(evenement):
		return evenement
	return evenement.merged({"decisif": true})


func _decisif(evenement: Dictionary) -> bool:
	var vers: Vector2 = evenement.get("vers", Vector2.ZERO)
	var portee: float = maxf(MortsRetenues.PORTEE, float(evenement.get("rayon", 0.0)))
	var rang: int = _abscisses.bsearch(vers.x - portee, true)
	while rang < _abscisses.size() and _abscisses[rang] <= vers.x + portee:
		if _mortes[rang].distance_to(vers) <= portee:
			return true
		rang += 1
	return _a_boss and _boss.distance_to(vers) <= portee
