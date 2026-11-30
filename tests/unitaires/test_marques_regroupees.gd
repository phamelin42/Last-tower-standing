extends CasDeTest
## Les marqueurs d'état (vulnérable, maudit, siphonné) sont dessinés d'un seul trait (P2 de la revue
## de performance du 30/11/2026) : au lieu de deux sprites par marqueur, dont les textures
## alternent et empêchent tout regroupement (539 draw calls sur 1 460 avec 256 marqueurs), un seul
## élément de canevas les dessine tous, à partir d'un atlas unique. La CI tourne sans moteur de
## rendu, donc sans compte de draw calls : le gain se garde par la structure (rien ne grandit avec
## le nombre de marqueurs, une seule texture) et par le coût CPU rapporté à un étalon.

const TROIS := Types.STATUT_VULNERABLE | Types.STATUT_MAUDIT | Types.STATUT_SIPHONNE
const ENNEMIS := 1000
## Rapport au coût de l'étalon (10e centile de 60 blocs) : 7,5 avec le pool de sprites, 2,1 après.
const RAPPORT_POSE_MAX := 3.5


func _poser(marques: MarquesStatut, ennemis: int, octet: int) -> void:
	marques.debut()
	for i: int in ennemis:
		marques.poser(Vector2(float(i), 0.0), 90.0, octet)
	marques.fin()


func test_les_marqueurs_n_ont_ni_noeud_ni_sprite_quel_que_soit_leur_nombre() -> void:
	for ennemis: int in [0, 1, 10, 100, 1000]:
		var marques := MarquesStatut.new()
		arbre.root.add_child(marques)
		_poser(marques, ennemis, TROIS)
		verifier_egal(
			marques.nombre(),
			mini(ennemis * 3, MarquesStatut.PLAFOND),
			"marqueurs posés (%d)" % ennemis
		)
		verifier_egal(marques.get_child_count(), 0, "aucun enfant pour %d ennemis" % ennemis)
		verifier_egal(marques.noeuds(), 0, "aucun nœud du pool pour %d ennemis" % ennemis)
		marques.free()


func test_poser_256_marqueurs_ne_coute_qu_un_remplissage_de_tableaux() -> void:
	var marques := MarquesStatut.new()
	arbre.root.add_child(marques)
	var etalon: float = MesurePas.etalon_ms()
	var blocs := PackedInt32Array()
	for _b: int in 60:
		var debut := Time.get_ticks_usec()
		_poser(marques, ENNEMIS, TROIS)
		blocs.append(Time.get_ticks_usec() - debut)
	var ms: float = MesurePas.centile_bas_ms(blocs, 1)
	var rapport: float = ms / etalon
	print(
		(
			"  [mesure] marqueurs d'état, 256 posés : %.3f ms, étalon %.3f ms, rapport %.2f"
			% [ms, etalon, rapport]
		)
	)
	verifier(
		rapport < RAPPORT_POSE_MAX, "rapport %.2f (plafond %.2f)" % [rapport, RAPPORT_POSE_MAX]
	)
	verifier_egal(marques.nombre(), MarquesStatut.PLAFOND, "plafond atteint")
	marques.free()
