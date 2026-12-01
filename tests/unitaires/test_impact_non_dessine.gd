extends CasDeTest
## Un coup que le plafond d'effets empêche de dessiner ne fait réagir personne : pas de gel ni de
## recul d'ennemi sans cause visible. Sous le plafond, le même coup émet toujours son impact.

const IMAGE: float = 1.0 / 60.0
const ARMES_DE_SIEGE: Array[String] = ["catapulte_a_contrepoids", "obusier_de_breche"]

## Position (unités) des tirs de remplissage, loin de la cible de l'arme.
const LIMITE_REMPLISSAGE: float = 1000.0

var _effets: Effets = null
var _vitrine: VitrineArmes = null
var _impacts: Array[bool] = []


func avant_chaque() -> void:
	_effets = Effets.new()
	arbre.root.add_child(_effets)
	_vitrine = VitrineArmes.new()
	_vitrine.armes = ARMES_DE_SIEGE.duplicate()
	_impacts.clear()
	_effets.impact_visible.connect(
		func(ou: Vector2, _rayon: float, fort: bool) -> void:
			# Seul le coup de l'arme compte, pas le remplissage.
			if ou.x < LIMITE_REMPLISSAGE:
				_impacts.append(fort)
	)


func apres_chaque() -> void:
	if is_instance_valid(_effets):
		if _effets.get_parent() != null:
			_effets.get_parent().remove_child(_effets)
		_effets.free()
	_effets = null
	if is_instance_valid(_vitrine):
		_vitrine.free()
	_vitrine = null


## Remplit le pool de tirs lointains. Ils ont la priorité d'un impact ordinaire, celle du coup de
## siège de ces tests : au plafond, un effet de priorité égale est refusé. (Avant T10.14, des mines
## au sol faisaient l'affaire ; du décor, moins important, céderait maintenant sa place.)
func _remplir() -> void:
	var i: int = 0
	while _effets.nombre_vivants() < Effets.PLAFOND and i < 4 * Effets.PLAFOND:
		(
			_effets
			. ajouter(
				{
					"k": "tir",
					"t": 0,
					"de": Vector2(5000 + i, 0),
					"vers": Vector2(5000 + i, 100),
					"type_degats": Types.TypeDegats.PERCANT,
					"rayon": 0.0,
				}
			)
		)
		i += 1


func test_un_coup_de_siege_sous_le_plafond_emet_un_impact_fort() -> void:
	for id: String in ARMES_DE_SIEGE:
		_impacts.clear()
		_effets.vider()
		_effets.ajouter(_vitrine.evenement_de(id, "impact"))
		verifier_egal(_impacts.size(), 1, "%s : un impact visible" % id)
		verifier(_impacts.has(true), "%s : un coup fort" % id)


func test_un_coup_de_siege_que_le_plafond_empeche_de_dessiner_ne_fait_reagir_personne() -> void:
	for id: String in ARMES_DE_SIEGE:
		_effets.vider()
		_remplir()
		_impacts.clear()
		verifier_egal(_effets.nombre_vivants(), Effets.PLAFOND, "plafond plein")
		_effets.ajouter(_vitrine.evenement_de(id, "impact"))
		verifier_egal(_impacts.size(), 0, "%s : rien n'est dessiné, aucun impact visible" % id)


func test_un_coup_de_siege_decisif_prend_la_place_d_un_tir_et_fait_reagir() -> void:
	for id: String in ARMES_DE_SIEGE:
		_effets.vider()
		_remplir()
		_impacts.clear()
		var impact: Dictionary = _vitrine.evenement_de(id, "impact")
		impact["decisif"] = true
		_effets.ajouter(impact)
		verifier_egal(_impacts.size(), 1, "%s : le coup décisif est dessiné" % id)
		verifier(_impacts.has(true), "%s : et fort, il gèle et fait reculer" % id)
		verifier_egal(_effets.nombre_vivants(), Effets.PLAFOND, "%s : toujours 200" % id)


func test_un_impact_differe_dont_l_arrivee_tombe_au_plafond_ne_fait_reagir_personne() -> void:
	for id: String in ARMES_DE_SIEGE:
		_effets.vider()
		_impacts.clear()
		_effets.ajouter(_vitrine.evenement_de(id, "tir"))
		# Le pool se remplit après le départ du projectile, avant que son impact n'arrive.
		_remplir()
		_effets.ajouter(_vitrine.evenement_de(id, "impact"))
		for _f: int in 90:
			_remplir()
			_effets.avancer(IMAGE)
		verifier_egal(_impacts.size(), 0, "%s : plafond plein à l'arrivée, aucun impact" % id)
