extends CasDeTest
## Un ennemi dont rien n'a changé depuis l'image précédente n'est pas recalculé (T10.9, P3), mais
## dès que sa position, son statut, son image d'animation, sa famille, sa place dans la famille ou
## sa réaction à un coup change, son sprite se met à jour. Chaque cas se juge en comparant
## l'arène qui a gardé son état d'une image à l'autre à une arène neuve qui affiche la même vue au
## même instant : elles doivent montrer exactement la même chose.

const SCENE := "res://scenes/arene_2d.tscn"
const IMAGE: float = 1.0 / 60.0
const CIBLE := Vector2(800, 100)

var _arene: Arene2D = null
var _donnees: Donnees = null
var _tick: int = 0


func avant_chaque() -> void:
	_donnees = Donnees.charger()
	_arene = _nouvelle_arene()
	_tick = 0


func apres_chaque() -> void:
	_liberer(_arene)
	_arene = null


func _nouvelle_arene() -> Arene2D:
	var arene := (load(SCENE) as PackedScene).instantiate() as Arene2D
	arene.donnees = _donnees
	arbre.root.add_child(arene)
	arene.reinitialiser()
	return arene


func _liberer(arene: Arene2D) -> void:
	if is_instance_valid(arene):
		if arene.get_parent() != null:
			arene.get_parent().remove_child(arene)
		arene.free()


## Un ennemi : `[id, famille, position, statuts]`.
func _vue(ennemis: Array, evenements: Array[Dictionary] = []) -> VueArene:
	var vue := VueArene.new()
	_tick += 1
	vue.tick = _tick
	for e: Array in ennemis:
		vue.ennemis_id.append(int(e[0]))
		vue.ennemis_pos.append(e[2])
		vue.ennemis_famille.append(int(e[1]))
		vue.ennemis_pv.append(255)
		vue.ennemis_statuts.append(int(e[3]))
	vue.evenements = evenements
	return vue


## Tout ce qu'un joueur voit des ennemis affichés : par famille et par rang, position, image,
## sens, teinte, visibilité ; plus le nombre de marqueurs de statut.
func _etat(arene: Arene2D) -> Array:
	var etat: Array = []
	for f: int in arene._pools.size():
		for rang: int in arene.nombre_instances_visibles(f):
			var s: Sprite2D = arene.sprite_instance(f, rang)
			etat.append([f, rang, s.position, s.region_rect, s.offset, s.flip_h, s.modulate])
	etat.append(arene.marques_statut().nombre())
	return etat


## Affiche `vue` à l'instant `t` dans l'arène qui a de la mémoire, puis dans une arène neuve, et
## compare ce qu'elles montrent.
func _comparer(vue: VueArene, t: float, message: String) -> void:
	_arene.afficher(vue, t)
	var neuve := _nouvelle_arene()
	neuve.mouvement_reduit = _arene.mouvement_reduit
	neuve.afficher(vue, t)
	var attendu: Array = _etat(neuve)
	var recu: Array = _etat(_arene)
	_liberer(neuve)
	verifier(attendu.size() > 1, "%s : des ennemis sont affichés" % message)
	verifier_egal(recu.size(), attendu.size(), "%s : même nombre de sprites" % message)
	for i: int in mini(recu.size(), attendu.size()):
		verifier_egal(recu[i], attendu[i], "%s : sprite %d" % [message, i])


func _zone(ou: Vector2) -> Dictionary:
	return {
		"k": "impact",
		"t": _tick,
		"de": ou,
		"vers": ou,
		"type_degats": 3,
		"rayon": 120.0,
		"genre": 2
	}


func test_un_ennemi_immobile_dont_le_statut_change_est_remis_a_jour() -> void:
	var statuts: Array[int] = [
		0,
		Types.STATUT_VULNERABLE,
		Types.STATUT_MAUDIT | Types.STATUT_SIPHONNE,
		1,
		0,
		Types.STATUT_VULNERABLE | Types.STATUT_MAUDIT | Types.STATUT_SIPHONNE,
		0
	]
	for k: int in statuts.size():
		var vue := _vue([[1, 0, CIBLE, statuts[k]], [2, 0, CIBLE * -1.0, 0]])
		_comparer(vue, 1.0, "statut %d" % statuts[k])
	verifier_egal(_arene.marques_statut().nombre(), 0, "le dernier état n'a aucun marqueur")


func test_l_image_d_animation_d_un_ennemi_immobile_avance_avec_le_temps() -> void:
	var vue := _vue([[1, 0, CIBLE, 0], [2, 1, CIBLE * -1.0, 0], [3, 0, Vector2(500, -300), 0]])
	var regions: Dictionary = {}
	for k: int in 16:
		_comparer(vue, 1.0 + 0.1 * k, "temps %d" % k)
		regions[_arene.sprite_instance(0, 0).region_rect] = true
	verifier(regions.size() >= 2, "l'image affichée change avec le temps (%d)" % regions.size())


func test_la_mort_d_un_ennemi_qui_decale_les_rangs_remet_les_suivants_a_jour() -> void:
	var positions: Array[Vector2] = [Vector2(300, 80), Vector2(-420, 160), Vector2(520, -240)]
	var tous: Array = []
	for k: int in 3:
		tous.append([k + 1, 0, positions[k], k])
	_comparer(_vue(tous), 1.0, "trois ennemis")
	_comparer(_vue([tous[1], tous[2]]), 1.0, "le premier est mort")
	_comparer(_vue([tous[2]]), 1.0, "le deuxième aussi")
	_comparer(_vue([tous[0], tous[2]]), 1.0, "un revient devant l'autre")


func test_un_autre_ennemi_a_la_meme_place_n_herite_pas_de_l_image_du_precedent() -> void:
	# L'image d'animation dépend de l'identifiant : deux ennemis au même point ne sont pas en phase.
	var p := Vector2(350, 120)
	for id: int in [1, 2, 3, 4, 1]:
		_comparer(_vue([[id, 0, p, 0]]), 1.0, "ennemi %d" % id)


func test_un_ennemi_qui_change_de_famille_au_meme_rang_prend_l_apparence_de_la_nouvelle() -> void:
	var p := Vector2(400, 200)
	var suite: Array[int] = [0, 1, 0, 2, 1, 1, 0]
	for k: int in suite.size():
		_comparer(_vue([[7, suite[k], p, 0]]), 1.0, "famille %d (étape %d)" % [suite[k], k])


func test_le_sens_et_le_recouvrement_par_la_tour_suivent_la_position() -> void:
	var f: int = 0
	var haut: float = _arene._couvre_h[f]
	var demi: float = _arene._couvre_x[f]
	var chemin: Array[Vector2] = [
		Vector2(demi + 20.0, haut * 0.5),
		Vector2(demi - 20.0, haut * 0.5),
		Vector2(5.0, haut * 0.5),
		Vector2(-5.0, haut * 0.5),
		Vector2(-demi - 20.0, haut * 0.5),
		Vector2(-5.0, -30.0),
		Vector2(5.0, haut + 20.0),
	]
	for k: int in chemin.size():
		_comparer(_vue([[1, f, chemin[k], 0]]), 1.0, "position %s" % chemin[k])
	# Le même point revu à l'identique garde la même apparence.
	_comparer(_vue([[1, f, chemin[2], 0]]), 1.0, "recouvert")
	_comparer(_vue([[1, f, chemin[2], 0]]), 1.0, "recouvert, inchangé")


func test_reinitialiser_puis_reafficher_la_meme_vue_remet_les_sprites() -> void:
	var vue := _vue([[1, 0, CIBLE, Types.STATUT_VULNERABLE], [2, 1, CIBLE * -1.0, 0]])
	_comparer(vue, 1.0, "avant")
	_arene.reinitialiser()
	verifier_egal(_arene.nombre_instances_visibles(0), 0, "plus rien d'affiché")
	_comparer(vue, 1.0, "après réinitialisation")


func _reaction_puis_retour(reduit: bool) -> void:
	_arene.mouvement_reduit = reduit
	var vue := _vue([[1, 0, CIBLE, 0], [2, 0, CIBLE * -1.0, 0]])
	_comparer(vue, 1.0, "au repos")
	var repos: Array = _etat(_arene)
	_arene.afficher(_vue([[1, 0, CIBLE, 0], [2, 0, CIBLE * -1.0, 0]], [_zone(CIBLE)]), 1.0)
	var eclat_max: float = 0.0
	var recul_max: float = 0.0
	for _i: int in 6:
		_arene._process(IMAGE)
		var sprite: Sprite2D = _arene.sprite_instance(0, 0)
		eclat_max = maxf(eclat_max, sprite.modulate.r)
		recul_max = maxf(recul_max, sprite.position.distance_to(Apparence.vers_pixels(CIBLE)))
	verifier(eclat_max > (repos[0] as Array)[6].r, "l'ennemi touché s'éclaircit (%.2f)" % eclat_max)
	if reduit:
		verifier(recul_max < 0.001, "mouvement réduit : aucun recul (%.2f)" % recul_max)
	else:
		verifier(recul_max > 0.5, "l'ennemi touché recule (%.2f)" % recul_max)
	# Longtemps après : il est revenu comme au repos, comme dans une arène neuve.
	for _i: int in 40:
		_arene._process(IMAGE)
	var vue_apres := _vue([[1, 0, CIBLE, 0], [2, 0, CIBLE * -1.0, 0]])
	_comparer(vue_apres, 2.0, "revenu au repos")


func test_un_ennemi_touche_reagit_puis_revient_au_repos() -> void:
	_reaction_puis_retour(false)


func test_en_mouvement_reduit_l_ennemi_touche_flashe_sans_reculer_puis_revient() -> void:
	_reaction_puis_retour(true)


func test_une_foule_qui_bouge_et_change_reste_identique_a_une_arene_neuve() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var entites: int = _donnees.familles.size() + 2
	var foule: Array = []
	for k: int in 120:
		foule.append(
			[
				k + 1,
				k % entites,
				Vector2(rng.randf_range(-900.0, 900.0), rng.randf_range(-500.0, 500.0)),
				0
			]
		)
	for etape: int in 8:
		var suite: Array = []
		for k: int in foule.size():
			var e: Array = (foule[k] as Array).duplicate()
			if (k + etape) % 4 == 0:
				e[2] = (e[2] as Vector2) * 0.9
			if (k * 3 + etape) % 7 == 0:
				e[3] = (etape * 5 + k) % 8
			if etape % 3 == 2 and k % 11 == 0:
				continue
			suite.append(e)
		foule = suite
		_comparer(_vue(foule), 1.0 + 0.07 * etape, "foule, étape %d" % etape)
