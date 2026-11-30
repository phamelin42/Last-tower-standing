extends CasDeTest
## C1 de la revue de performance : les 90 armes montées ensemble tiraient toutes au même pas, d'où
## les pics de 20 à 33 ms. La première recharge de chaque arme est décalée d'une fraction
## déterministe de son intervalle (rang d'achat, sans hasard), sans changer sa cadence moyenne.

const DT := 0.05
const GRAINE := 5
## Part maximale des armes qui tirent au même pas pendant la première seconde et demie.
const PART_MAX := 0.25

var d: Donnees


func avant_chaque() -> void:
	delai_max = 60.0
	d = Donnees.charger()
	d.partie["tour"]["pv"] = 1.0e18


## Le catalogue complet contre 500 ennemis immobiles et presque invulnérables, à portée de tout.
func _arene() -> Arene:
	var a := Arene.new(d, GRAINE)
	for id: String in d.ids_catalogue:
		a.inventaire.ajouter(id)
	a.synchroniser()
	a.demarrer_manche(
		20,
		Composition.unique(0),
		{"pv": 1.0, "degats": 1.0, "vitesse": 0.0, "resistance_controle": 1.0}
	)
	for n: int in 500:
		var p := Vector2.from_angle(float(n) * 0.0188496) * (150.0 + float(n % 150))
		a.ennemis.ajouter(0, p, 1.0e12, 0.0, 1.0, 45.0, 1.0, 1, Types.Armure.LEGERE)
	return a


## Combien d'armes viennent de tirer pendant ce pas : sans tir, la recharge baisse de `DT` (ou reste
## à zéro) ; un tir la remet à sa durée, même quand celle-ci tient en moins d'un pas.
func _avancer_et_compter(a: Arene, tirs: PackedInt32Array) -> int:
	var avant := PackedFloat64Array()
	for arme: ArmeEquipee in a.armes:
		avant.append(arme.recharge_restante)
	a.avancer(DT)
	var n := 0
	for k: int in a.armes.size():
		if a.armes[k].recharge_restante > maxf(avant[k] - DT, 0.0) + 1.0e-9:
			n += 1
			tirs[k] += 1
	return n


func test_aucun_pas_ne_voit_tirer_plus_du_quart_des_armes_au_demarrage() -> void:
	var a := _arene()
	verifier_egal(a.armes.size(), d.armes.size(), "toutes les armes sont montées")
	var tirs := PackedInt32Array()
	tirs.resize(a.armes.size())
	var pire := 0
	for _i: int in 30:
		pire = maxi(pire, _avancer_et_compter(a, tirs))
	var part := float(pire) / float(a.armes.size())
	print(
		(
			"  [mesure] au plus %d armes sur %d tirent au même pas (%.0f %%)"
			% [pire, a.armes.size(), part * 100.0]
		)
	)
	verifier(
		part <= PART_MAX, "au plus %.0f %% des armes par pas (%.2f)" % [PART_MAX * 100.0, part]
	)


## Tirs d'une arme seule pendant 60 s, contre dix cibles immobiles qui ne meurent pas : le seul
## écart avec une autre exécution vient donc de la phase de départ.
func _tirs_sur_60_s(id: String, rang: int) -> int:
	var cibles := Ennemis.new(d)
	for n: int in 10:
		cibles.ajouter(
			0, Vector2(100.0 + float(n), 0.0), 1.0e12, 0.0, 1.0, 45.0, 1.0, 1, Types.Armure.LEGERE
		)
	var stats := StatsTour.new()
	var arme := ArmeEquipee.new(d.armes[id])
	arme.decaler_premiere_recharge(rang, stats)
	var rng := RandomNumberGenerator.new()
	rng.seed = GRAINE
	var tirs := 0
	for _i: int in 1200:
		var avant := arme.recharge_restante
		Tir.avancer_arme(arme, DT, stats, cibles, Vector2.ZERO, d, rng, 0.0, Tir.Bilan.new())
		if arme.recharge_restante > maxf(avant - DT, 0.0) + 1.0e-9:
			tirs += 1
	return tirs


func test_la_cadence_moyenne_de_chaque_arme_sur_60_s_est_inchangee_a_un_tir_pres() -> void:
	for id: String in d.armes:
		var depart := _tirs_sur_60_s(id, 0)
		for rang: int in [1, 2, 5]:
			var decale := _tirs_sur_60_s(id, rang)
			verifier(
				absi(decale - depart) <= 1,
				"%s, rang %d : %d tirs contre %d sans décalage" % [id, rang, decale, depart]
			)


func test_deux_parties_de_meme_graine_donnent_le_meme_resultat() -> void:
	var a := _arene()
	var b := _arene()
	var vide := PackedInt32Array()
	vide.resize(a.armes.size())
	for _i: int in 200:
		_avancer_et_compter(a, vide)
		_avancer_et_compter(b, vide)
	for k: int in a.armes.size():
		verifier_egal(
			a.armes[k].recharge_restante, b.armes[k].recharge_restante, "%s" % a.armes[k].id
		)
	verifier_egal(a.nombre_ennemis(), b.nombre_ennemis(), "mêmes ennemis restants")
