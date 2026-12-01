extends CasDeTest
## T10.14 : l'arène sait quel coup est décisif et le dit à `Effets` (clé `decisif` de l'événement),
## qui garde alors son effet au plafond de 200. Décisif : le coup qui tue (un impact qui vise un
## ennemi dont la mort est annoncée dans la même vue) et le coup porté au boss (un impact qui
## vise le boss). Tout autre impact reste ordinaire et, au plafond, est refusé.

const SCENE := "res://scenes/arene_2d.tscn"
const POSITION := Vector2(200.0, 100.0)
const POSITION_BOSS := Vector2(300.0, 150.0)
## Loin de tout ennemi : les effets qui remplissent le pool.
const LOIN := Vector2(2000.0, 0.0)
const TYPE_TOUCHE: int = Types.TypeDegats.TRANCHANT

var _arene: Arene2D = null
var _effets: Effets = null
var _tick: int = 0


func avant_chaque() -> void:
	_arene = (load(SCENE) as PackedScene).instantiate() as Arene2D
	arbre.root.add_child(_arene)
	_arene.reinitialiser()
	_effets = _arene.find_child("Effets", true, false) as Effets
	_tick = 0


func apres_chaque() -> void:
	if is_instance_valid(_arene):
		if _arene.get_parent() != null:
			_arene.get_parent().remove_child(_arene)
		_arene.free()
	_arene = null


func _remplir() -> void:
	for i: int in Effets.PLAFOND:
		_effets.ajouter(_impact(LOIN + Vector2(10.0 * float(i), 0.0)))
	verifier_egal(_effets.nombre_vivants(), Effets.PLAFOND, "pool plein")


func _impact(vers: Vector2, rayon: float = 0.0) -> Dictionary:
	return {
		"k": "impact",
		"t": 0,
		"de": Vector2.ZERO,
		"vers": vers,
		"type_degats": TYPE_TOUCHE,
		"rayon": rayon,
	}


func _mort(ou: Vector2) -> Dictionary:
	return {"k": "mort", "t": 0, "de": ou, "vers": ou, "type_degats": 0, "rayon": 0.0}


func _vue(famille: int, ou: Vector2, evenements: Array[Dictionary]) -> VueArene:
	var vue := VueArene.new()
	_tick += 1
	vue.tick = _tick
	vue.ennemis_id.append(7)
	vue.ennemis_pos.append(ou)
	vue.ennemis_famille.append(famille)
	vue.ennemis_pv.append(255)
	vue.ennemis_statuts.append(0)
	vue.evenements = evenements
	return vue


func _dessine(vers: Vector2) -> bool:
	return _effets.departs().has(Apparence.vers_pixels(vers))


func test_le_coup_qui_tue_garde_son_effet_au_plafond() -> void:
	_remplir()
	_arene.afficher(_vue(0, POSITION, [_impact(POSITION), _mort(POSITION)]), 0.0)
	verify_dessine(POSITION, "impact avant la mort dans la vue")


func test_la_mort_annoncee_avant_l_impact_donne_le_meme_resultat() -> void:
	_remplir()
	_arene.afficher(_vue(0, POSITION, [_mort(POSITION), _impact(POSITION)]), 0.0)
	verify_dessine(POSITION, "mort avant l'impact dans la vue")


func test_une_zone_dont_le_rayon_couvre_la_victime_la_tue() -> void:
	_remplir()
	var centre: Vector2 = POSITION + Vector2(100.0, 0.0)
	_arene.afficher(_vue(0, POSITION, [_impact(centre, 150.0), _mort(POSITION)]), 0.0)
	verify_dessine(centre, "zone de 150 unités")


func verify_dessine(ou: Vector2, titre: String) -> void:
	verifier(_dessine(ou), "%s : le coup décisif a son effet" % titre)
	verifier_egal(_effets.nombre_vivants(), Effets.PLAFOND, "toujours 200 effets")


func test_un_coup_qui_ne_tue_personne_est_refuse_au_plafond() -> void:
	_remplir()
	_arene.afficher(_vue(0, POSITION, [_impact(POSITION)]), 0.0)
	verifier_faux(_dessine(POSITION), "sans mort annoncée, l'impact est ordinaire")


func test_un_coup_loin_de_la_mort_est_refuse_au_plafond() -> void:
	_remplir()
	var loin: Vector2 = POSITION + Vector2(MortsRetenues.PORTEE + 20.0, 0.0)
	_arene.afficher(_vue(0, POSITION, [_impact(loin), _mort(POSITION)]), 0.0)
	verifier_faux(_dessine(loin), "au-delà de la portée de la mort, l'impact est ordinaire")


func test_un_coup_porte_au_boss_garde_son_effet_au_plafond() -> void:
	var boss: int = _arene._barres.indice_boss
	verifier(boss > 0, "l'arène connaît l'indice du boss")
	_remplir()
	_arene.afficher(_vue(boss, POSITION_BOSS, [_impact(POSITION_BOSS)]), 0.0)
	verifier(_dessine(POSITION_BOSS), "le coup porté au boss a son effet")


func test_un_coup_porte_a_un_ennemi_ordinaire_n_a_pas_cette_priorite() -> void:
	_remplir()
	_arene.afficher(_vue(0, POSITION_BOSS, [_impact(POSITION_BOSS)]), 0.0)
	verifier_faux(_dessine(POSITION_BOSS), "un ennemi de famille ordinaire n'est pas le boss")


func test_la_vue_recue_n_est_pas_modifiee() -> void:
	var evenement: Dictionary = _impact(POSITION)
	var vue: VueArene = _vue(0, POSITION, [evenement, _mort(POSITION)])
	_arene.afficher(vue, 0.0)
	verifier_faux(evenement.has("decisif"), "la clé n'est posée que sur la copie envoyée à Effets")
