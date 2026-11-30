extends CasDeTest
## La boutique a deux lignes (T12.12, Phil 27/11 : « la map propose toujours 8 objets, première
## ligne de 4 pour les armes, deuxième ligne de 4 pour les améliorations ») : le partage est fixe,
## le nombre de chaque ligne vient des données, et il n'y a plus de poids de genre.

const GRAINES: Array[int] = [20261127, 7, 99, 4242]
const MANCHES := 40


func _boutique(d: Donnees, graine: int) -> Boutique:
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	return Boutique.new(d, rng)


func test_huit_offres_les_quatre_premieres_des_armes_les_quatre_suivantes_des_ameliorations(
) -> void:
	var d := Donnees.charger()
	for graine: int in GRAINES:
		var b := _boutique(d, graine)
		for manche: int in range(1, MANCHES + 1):
			b.nouvelle_manche(manche, 0)
			var ou := "graine %d, manche %d" % [graine, manche]
			verifier_egal(b.offres.size(), 8, ou)
			for i: int in b.offres.size():
				var attendu := Types.Genre.ARME if i < 4 else Types.Genre.AMELIORATION
				verifier_egal(int(b.offres[i]["genre"]), attendu, "%s, offre %d" % [ou, i])


func test_jamais_deux_fois_le_meme_objet_dans_les_huit_offres() -> void:
	var d := Donnees.charger()
	for graine: int in GRAINES:
		var b := _boutique(d, graine)
		for manche: int in range(1, MANCHES + 1):
			b.nouvelle_manche(manche, 0)
			var vus: Dictionary = {}
			for o: Dictionary in b.offres:
				vus[str(o["id"])] = true
			verifier_egal(vus.size(), 8, "graine %d, manche %d" % [graine, manche])


func test_une_relance_remplace_les_huit_offres_et_garde_les_deux_lignes() -> void:
	var d := Donnees.charger()
	var b := _boutique(d, GRAINES[0])
	var eco := Economie.new(d)
	eco.argent = 1000000
	var inv := Inventaire.new(d)
	b.nouvelle_manche(5, 0)
	b.acheter(0, eco, inv)
	b.acheter(4, eco, inv)
	verifier(bool(b.offres[0]["vendu"]) and bool(b.offres[4]["vendu"]))
	b.relancer(eco, 0)
	verifier_egal(b.offres.size(), 8)
	for i: int in b.offres.size():
		verifier_faux(bool(b.offres[i]["vendu"]), "offre %d" % i)
		var attendu := Types.Genre.ARME if i < 4 else Types.Genre.AMELIORATION
		verifier_egal(int(b.offres[i]["genre"]), attendu)


func test_le_nombre_d_offres_de_chaque_ligne_vient_des_donnees() -> void:
	var d := Donnees.charger()
	for lignes: Array in [[1, 1], [2, 5], [6, 3]]:
		d.boutique["lignes"] = {"armes": lignes[0], "ameliorations": lignes[1]}
		var b := _boutique(d, GRAINES[0])
		b.nouvelle_manche(10, 0)
		verifier_egal(b.offres.size(), int(lignes[0]) + int(lignes[1]), str(lignes))
		for i: int in b.offres.size():
			var attendu := Types.Genre.ARME if i < int(lignes[0]) else Types.Genre.AMELIORATION
			verifier_egal(int(b.offres[i]["genre"]), attendu, "%s, offre %d" % [lignes, i])


func test_chaque_ligne_suit_les_poids_de_rarete_de_la_manche() -> void:
	# Aucun épique à la manche 1, ni ancestral ni souverain avant leurs manches.
	var d := Donnees.charger()
	for graine: int in GRAINES:
		var b := _boutique(d, graine)
		for _i: int in 50:
			b.nouvelle_manche(1, 0)
			for o: Dictionary in b.offres:
				verifier(int(o["rarete"]) < Types.Rarete.EPIQUE, "graine %d" % graine)


func test_les_donnees_ne_connaissent_plus_ni_poids_de_genre_ni_nombre_d_offres_global() -> void:
	var d := Donnees.charger()
	verifier_faux(d.boutique.has("poids_genre"), "le partage est fixe")
	verifier_faux(d.partie.has("nb_offres"), "le nombre d'offres vient de boutique.lignes")
	var lignes: Dictionary = d.boutique["lignes"]
	verifier_egal(int(lignes["armes"]), 4)
	verifier_egal(int(lignes["ameliorations"]), 4)


func test_les_huit_offres_font_l_aller_retour_du_protocole_dans_l_ordre() -> void:
	verifier(Protocole.VERSION >= 14, "la version 14 introduit les huit offres")
	var d := Donnees.charger()
	var b := _boutique(d, GRAINES[0])
	b.nouvelle_manche(12, 0)
	var vue := VueArene.new()
	for o: Dictionary in b.offres:
		vue.offres.append(o.duplicate())
	var relue := Protocole.decoder_etat_arene(
		Protocole.encoder_etat_arene(vue, d.ids_catalogue), d.ids_catalogue
	)
	verifier_non_nul(relue, "l'état d'arène à huit offres se relit")
	verifier_egal(relue.offres, vue.offres)
	for i: int in relue.offres.size():
		var attendu := Types.Genre.ARME if i < 4 else Types.Genre.AMELIORATION
		verifier_egal(int(relue.offres[i]["genre"]), attendu, "offre %d" % i)
