extends CasDeTest
## Coût de l'affichage des sprites d'ennemis à une manche chargée (T10.1, C6). Le profil du
## 30/11/2026 mettait 3 ms par image à 700 ennemis dans `Arene2D._afficher_echantillon`, dont la
## plus grande part à chercher par id (recul, gel, flash) des réactions que presque aucun ennemi
## n'a, et à recalculer une couleur qui ne change pas. Le budget se juge au rapport à l'étalon
## de la même exécution (10e centile de 60 images), comme `test_cout_du_pas`.

const ENNEMIS := 700
const RAPPORT_MAX := 10.0


func test_une_foule_au_repos_s_affiche_sans_recherche_par_ennemi() -> void:
	var donnees := Donnees.charger()
	var arene := (load("res://scenes/arene_2d.tscn") as PackedScene).instantiate() as Arene2D
	arbre.root.add_child(arene)
	arene.reinitialiser()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var vue := VueArene.new()
	vue.tick = 1
	var entites: int = donnees.familles.size() + 2
	for i: int in ENNEMIS:
		vue.ennemis_id.append(i + 1)
		vue.ennemis_pos.append(Vector2.from_angle(rng.randf() * TAU) * 1300.0 * rng.randf())
		vue.ennemis_famille.append(i % entites)
		vue.ennemis_pv.append(255)
		vue.ennemis_statuts.append(0)
	arene.afficher(vue, 0.0)
	var blocs := PackedInt32Array()
	for _b: int in 60:
		var debut := Time.get_ticks_usec()
		arene.afficher_courant(0.0)
		blocs.append(Time.get_ticks_usec() - debut)
	var ms: float = MesurePas.centile_bas_ms(blocs, 1)
	var etalon: float = MesurePas.etalon_ms()
	var rapport: float = ms / etalon
	print(
		(
			"  [mesure] affichage de %d ennemis au repos : %.3f ms, étalon %.3f ms, rapport %.2f"
			% [ENNEMIS, ms, etalon, rapport]
		)
	)
	verifier_egal(arene.nombre_instances_visibles(0) > 0, true, "des sprites sont affichés")
	verifier(rapport < RAPPORT_MAX, "rapport %.2f (plafond %.1f)" % [rapport, RAPPORT_MAX])
	arbre.root.remove_child(arene)
	arene.free()
