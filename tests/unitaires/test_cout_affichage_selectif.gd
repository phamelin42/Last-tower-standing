extends CasDeTest
## Une manche chargée est surtout faite d'ennemis arrêtés au contact de la tour : leur sprite n'a
## pas à être recalculé d'une image à l'autre (T10.9, P3). Le scénario : 700 ennemis dont neuf
## sur dix sont arrêtés et un sur dix avance, vues à 20 Hz et image à 60 i/s (lissage entre deux
## vues comme en jeu). Le budget se juge au rapport à l'étalon de la même exécution (10e centile),
## comme `test_cout_affichage_ennemis`.

const ENNEMIS := 700
const IMAGES := 90
## Mesuré : 4,9 avec la mise à jour sélective, 6,9 sans (le plafond est entre les deux).
const RAPPORT_MAX := 5.9

var _arene: Arene2D = null
var _source: SourceVue = null


func avant_chaque() -> void:
	_arene = (load("res://scenes/arene_2d.tscn") as PackedScene).instantiate() as Arene2D
	arbre.root.add_child(_arene)
	_source = SourceVue.new()
	arbre.root.add_child(_source)
	_arene.lier(_source)
	_arene.reinitialiser()


func apres_chaque() -> void:
	for noeud: Node in [_arene, _source]:
		if is_instance_valid(noeud):
			noeud.get_parent().remove_child(noeud)
			noeud.free()
	_arene = null
	_source = null


## La vue `k` : les ennemis dont le rang est multiple de dix avancent de 6 unités par vue.
func _vue(k: int, entites: int) -> VueArene:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var vue := VueArene.new()
	vue.tick = k + 1
	for i: int in ENNEMIS:
		var depart := Vector2.from_angle(rng.randf() * TAU) * (300.0 + 900.0 * rng.randf())
		if i % 10 == 0:
			depart += Vector2(6.0 * float(k), 0.0)
		vue.ennemis_id.append(i + 1)
		vue.ennemis_pos.append(depart)
		vue.ennemis_famille.append(i % entites)
		vue.ennemis_pv.append(255)
		vue.ennemis_statuts.append(0)
	return vue


func test_une_foule_surtout_arretee_s_affiche_sans_recalculer_les_ennemis_qui_ne_changent_pas(
) -> void:
	var entites: int = Donnees.charger().familles.size() + 2
	# Trois séries de 90 images, la meilleure compte : une machine occupée ralentit une série
	# entière, jamais les trois.
	var ms: float = INF
	for serie: int in 3:
		var blocs := PackedInt32Array()
		for i: int in IMAGES + 6:
			var j: int = serie * (IMAGES + 6) + i
			if j % 3 == 0:
				_source.vue_arene_recue.emit(_vue(j / 3, entites))
			var debut := Time.get_ticks_usec()
			_arene.afficher_courant(float(j) / 60.0)
			if i >= 6:
				blocs.append(Time.get_ticks_usec() - debut)
		ms = minf(ms, MesurePas.centile_bas_ms(blocs, 1))
	var etalon: float = MesurePas.etalon_ms()
	var rapport: float = ms / etalon
	print(
		(
			"  [mesure] affichage de %d ennemis, 9 sur 10 arrêtés : %.3f ms, étalon %.3f ms, rapport %.2f"
			% [ENNEMIS, ms, etalon, rapport]
		)
	)
	verifier(_arene.nombre_instances_visibles(0) > 0, "des sprites sont affichés")
	verifier(rapport < RAPPORT_MAX, "rapport %.2f (plafond %.1f)" % [rapport, RAPPORT_MAX])
