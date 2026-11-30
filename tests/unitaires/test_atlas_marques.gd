extends CasDeTest
## L'atlas des marqueurs d'état (P2 de la revue de performance) : une seule texture porte le disque
## et les trois formes, pour que tous les marqueurs se dessinent sans changer de texture. Il doit
## rendre exactement les pixels des formes d'origine et ne rien laisser déborder d'une case.


func test_l_atlas_est_une_seule_texture_partagee_par_toutes_les_marques() -> void:
	var a := MarquesStatut.new()
	var b := MarquesStatut.new()
	verifier(a.atlas() != null, "l'atlas existe")
	verifier(a.atlas() == b.atlas(), "construit une fois pour toutes les marques")
	a.free()
	b.free()


func test_l_atlas_garde_le_disque_et_chaque_forme_a_l_identique_sans_deborder() -> void:
	var marques := MarquesStatut.new()
	var atlas: Image = marques.atlas().get_image()
	var noms: Array[String] = ["disque"]
	for marque: Dictionary in MarquesStatut.MARQUES:
		noms.append(String(marque["forme"]))
	var cases: Array[Rect2i] = []
	for nom: String in noms:
		var source: Image = TexturesEffets.new().forme_dessinee(nom).get_image()
		var zone: Rect2i = marques.case_de(nom)
		verifier_egal(zone.size, source.get_size(), "%s : même taille que la forme" % nom)
		verifier(Rect2i(Vector2i.ZERO, atlas.get_size()).encloses(zone), "%s : dans l'atlas" % nom)
		if zone.size == source.get_size():
			verifier(
				atlas.get_region(zone).get_data() == source.get_data(),
				"%s : pixels identiques à la texture qu'utilisaient les sprites" % nom
			)
		for autre: Rect2i in cases:
			verifier(not autre.intersects(zone), "%s : chevauche une autre case" % nom)
		cases.append(zone)
	# Aucun pixel hors des cases ne dessine quoi que ce soit : rien ne peut déborder d'une case.
	var perdus: int = 0
	for y: int in atlas.get_height():
		for x: int in atlas.get_width():
			var dans_une_case: bool = false
			for zone: Rect2i in cases:
				dans_une_case = dans_une_case or zone.has_point(Vector2i(x, y))
			if not dans_une_case and atlas.get_pixel(x, y).a > 0.0:
				perdus += 1
	verifier_egal(perdus, 0, "pixels opaques entre les cases")
	verifier(
		MarquesStatut.MARGE_ATLAS >= 1 and cases[0].position.x >= MarquesStatut.MARGE_ATLAS,
		"une marge autour de chaque case"
	)
	marques.free()
