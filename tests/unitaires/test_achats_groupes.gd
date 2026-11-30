extends CasDeTest
## Acheter vite (S28, Phil 27/11) : la touche de chaque offre est écrite sur son bouton et suit la
## table d'entrées, « Tout acheter » prend ce que l'or permet de la moins chère à la plus chère,
## et la touche T l'actionne comme le bouton.

const CSV_BOUTIQUE := "res://i18n/textes_boutique.csv"
const CSV_COMMUNS := "res://i18n/textes_communs.csv"
const SCENE := "res://scenes/boutique.tscn"
const ACTIONS_OFFRES: Array[String] = [
	"boutique_offre_1", "boutique_offre_2", "boutique_offre_3", "boutique_offre_4"
]

var _ui: BoutiqueUi
var _source: SourceFactice
var _donnees: Donnees
var _traduction: Translation
var _locale_avant: String = "en"


func avant_chaque() -> void:
	InputMap.load_from_project_settings()
	_locale_avant = TranslationServer.get_locale()
	_traduction = Translation.new()
	_traduction.locale = "fr"
	for chemin: String in [CSV_BOUTIQUE, CSV_COMMUNS]:
		var textes := CsvTextes.lire(chemin)
		for cle: String in textes:
			_traduction.add_message(cle, textes[cle])
	TranslationServer.add_translation(_traduction)
	TranslationServer.set_locale("fr")
	_donnees = Donnees.charger()
	_source = SourceFactice.new()
	arbre.root.add_child(_source)
	_ui = (load(SCENE) as PackedScene).instantiate() as BoutiqueUi
	arbre.root.add_child(_ui)
	_ui.configurer(_donnees, _source)


func apres_chaque() -> void:
	for noeud: Node in [_ui, _source]:
		if is_instance_valid(noeud):
			noeud.get_parent().remove_child(noeud)
			noeud.free()
	InputMap.load_from_project_settings()
	TranslationServer.remove_translation(_traduction)
	TranslationServer.set_locale(_locale_avant)


# --- Aides ---------------------------------------------------------------------------------


func _ids(table: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for id: String in table:
		ids.append(id)
	ids.sort()
	return ids


## Une vue de quatre offres : trois armes et une amélioration, aux prix donnés.
func _vue(prix: Array[int], argent: int) -> VueArene:
	var vue := VueArene.new()
	vue.argent = argent
	var armes := _ids(_donnees.armes)
	var amelios := _ids(_donnees.ameliorations)
	# Quatre offres : trois armes et une amélioration ; huit : quatre armes puis quatre améliorations.
	var nb_armes := 3 if prix.size() <= 4 else 4
	for i: int in prix.size():
		var arme := i < nb_armes
		(
			vue
			. offres
			. append(
				{
					"id": armes[i] if arme else amelios[i],
					"genre": Types.Genre.ARME if arme else Types.Genre.AMELIORATION,
					"rarete": Types.Rarete.COMMUNE,
					"prix": prix[i],
					"vendu": false,
				}
			)
		)
	return vue


func _bouton(nom: String) -> Button:
	return _ui.find_child(nom, true, false) as Button


func _touche(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	return e


# --- Quoi acheter --------------------------------------------------------------------------


func test_tout_acheter_prend_les_offres_de_la_moins_chere_a_la_plus_chere() -> void:
	var vue := _vue([300, 100, 500, 200], 650)
	# 100 + 200 + 300 = 600 ; 500 ne tient plus dans les 50 restants.
	verifier_egal(AchatsGroupes.ordre_tout_acheter(vue), [1, 3, 0] as Array[int])


func test_tout_acheter_a_prix_egal_suit_l_ordre_d_affichage() -> void:
	var vue := _vue([100, 100, 100, 100], 250)
	verifier_egal(AchatsGroupes.ordre_tout_acheter(vue), [0, 1] as Array[int])


func test_tout_acheter_saute_une_offre_trop_chere_et_prend_les_suivantes() -> void:
	var vue := _vue([900, 100, 100, 100], 350)
	verifier_egal(AchatsGroupes.ordre_tout_acheter(vue), [1, 2, 3] as Array[int])


func test_tout_acheter_ne_prend_ni_vendu_ni_case_vide() -> void:
	var vue := _vue([100, 100, 100, 100], 1000)
	vue.offres[0]["vendu"] = true
	vue.offres[2] = {}
	verifier_egal(AchatsGroupes.ordre_tout_acheter(vue), [1, 3] as Array[int])


func test_tout_acheter_sans_or_n_achete_rien() -> void:
	verifier_egal(AchatsGroupes.ordre_tout_acheter(_vue([100, 200, 300, 400], 99)).size(), 0)
	verifier_egal(AchatsGroupes.ordre_tout_acheter(VueArene.new()).size(), 0)


func test_tout_acheter_ecarte_une_arme_nouvelle_quand_les_emplacements_sont_pleins() -> void:
	var vue := _vue([100, 100, 100, 100], 1000)
	var ids := _ids(_donnees.armes)
	# Le maximum d'armes portées, dont celle de l'offre 1 : elle monte d'un niveau, les offres 0 et 2
	# sont des armes nouvelles, refusées par la simulation.
	vue.armes.append({"id": ids[1], "niveau": 1})
	for i: int in Inventaire.ARMES_MAX - 1:
		vue.armes.append({"id": "arme_test_%d" % i, "niveau": 1})
	verifier_egal(AchatsGroupes.ordre_tout_acheter(vue), [1, 3] as Array[int])


# --- Touches affichées ---------------------------------------------------------------------


func _touche_affichee(i: int) -> String:
	return (_ui.find_child("Touche%d" % i, true, false) as Label).text


func test_chaque_carte_porte_la_touche_de_son_offre_de_1_a_8() -> void:
	_ui.afficher(_vue([100, 200, 300, 400, 500, 600, 700, 800], 1000))
	for i: int in 8:
		verifier_egal(_touche_affichee(i), "[%d]" % (i + 1), "offre %d" % (i + 1))


func test_la_touche_affichee_suit_la_table_d_entrees() -> void:
	InputMap.action_erase_events(ACTIONS_OFFRES[0])
	InputMap.action_add_event(ACTIONS_OFFRES[0], _touche(KEY_Q))
	_ui.afficher(_vue([100, 200, 300, 400], 1000))
	verifier_egal(_touche_affichee(0), "[Q]")


func test_sans_touche_liee_la_carte_n_affiche_pas_de_crochets() -> void:
	InputMap.action_erase_events(ACTIONS_OFFRES[2])
	_ui.afficher(_vue([100, 200, 300, 400], 1000))
	verifier_egal(_touche_affichee(2), "")


# --- Deux lignes de quatre -----------------------------------------------------------------


func test_huit_cartes_sur_deux_lignes_de_quatre_les_armes_en_haut() -> void:
	_ui.afficher(_vue([100, 200, 300, 400, 500, 600, 700, 800], 1000))
	await attendre_images(3)
	var haut := (_ui.find_child("Carte0", true, false) as Control).get_global_rect().position.y
	var bas := (_ui.find_child("Carte4", true, false) as Control).get_global_rect().position.y
	verifier(bas > haut + 50.0, "la seconde ligne est sous la première (%s, %s)" % [haut, bas])
	for i: int in 8:
		var carte := _ui.find_child("Carte%d" % i, true, false) as Control
		var attendu := haut if i < 4 else bas
		verifier_proche(carte.get_global_rect().position.y, attendu, 1.0, "carte %d" % i)
		if i % 4 > 0:
			var voisine := _ui.find_child("Carte%d" % (i - 1), true, false) as Control
			verifier(
				carte.get_global_rect().position.x > voisine.get_global_rect().position.x,
				"carte %d à droite de la précédente" % i
			)


func test_la_carte_entiere_est_le_bouton_d_achat_et_garde_un_focus_visible() -> void:
	_ui.afficher(_vue([100, 200, 300, 400, 500, 600, 700, 800], 1000))
	await attendre_images(3)
	for i: int in 8:
		var carte := _ui.find_child("Carte%d" % i, true, false) as Control
		var achat := _ui.find_child("Achat%d" % i, true, false) as Button
		verifier_non_nul(achat, "bouton de la carte %d" % i)
		verifier(
			achat.size.x >= carte.size.x - 12.0 and achat.size.y >= carte.size.y - 6.0,
			"le bouton couvre la carte %d : %s pour %s" % [i, achat.size, carte.size]
		)
		verifier(achat.focus_mode == Control.FOCUS_ALL, "carte %d : focalisable" % i)
		var filet := achat.get_theme_stylebox("focus") as StyleBoxFlat
		verifier(filet != null and filet.border_width_left >= 2, "carte %d : filet de focus" % i)


func test_un_clic_sur_la_carte_envoie_l_achat_de_son_indice() -> void:
	_ui.afficher(_vue([100, 200, 300, 400, 500, 600, 700, 800], 1000))
	for i: int in 8:
		(_ui.find_child("Achat%d" % i, true, false) as Button).pressed.emit()
	var indices: Array[int] = []
	for appel: Dictionary in _source.appels:
		if appel["nom"] == "acheter":
			indices.append(int(appel["args"][0]))
	verifier_egal(indices, [0, 1, 2, 3, 4, 5, 6, 7] as Array[int])


func test_vendu_et_or_insuffisant_s_ecrivent_sur_la_carte_pas_seulement_en_couleur() -> void:
	var vue := _vue([100, 5000, 300, 400, 500, 600, 700, 800], 1000)
	vue.offres[0]["vendu"] = true
	_ui.afficher(vue)
	var prix0 := (_ui.find_child("Prix0", true, false) as Label).text
	var prix1 := (_ui.find_child("Prix1", true, false) as Label).text
	var prix2 := (_ui.find_child("Prix2", true, false) as Label).text
	verifier_egal(prix0, "Vendu")
	verifier(prix1.begins_with("✗"), "or insuffisant : croix devant le prix (%s)" % prix1)
	verifier_faux(prix2.begins_with("✗") or prix2 == "Vendu", "offre payable : prix seul")
	var infobulle := (_ui.find_child("Carte1", true, false) as Control).tooltip_text
	verifier(infobulle.contains("Or insuffisant"), "l'infobulle le dit : " + infobulle)
	verifier(infobulle.contains(Nombres.groupe(4000)), "et dit combien d'or manque : " + infobulle)


# --- Le bouton et la touche ----------------------------------------------------------------


func test_le_bouton_tout_acheter_envoie_un_achat_par_offre_payee() -> void:
	_ui.afficher(_vue([300, 100, 500, 200], 650))
	_bouton("ToutAcheter").pressed.emit()
	var indices: Array[int] = []
	for appel: Dictionary in _source.appels:
		if appel["nom"] == "acheter":
			indices.append(int(appel["args"][0]))
	verifier_egal(indices, [1, 3, 0] as Array[int])


func test_la_touche_t_fait_comme_le_bouton() -> void:
	_ui.afficher(_vue([300, 100, 500, 200], 650))
	_ui._unhandled_input(_touche(KEY_T))
	var achats := 0
	for appel: Dictionary in _source.appels:
		achats += 1 if appel["nom"] == "acheter" else 0
	verifier_egal(achats, 3)


func test_le_bouton_est_grise_quand_aucune_offre_ne_se_paie() -> void:
	_ui.afficher(_vue([300, 100, 500, 200], 50))
	verifier(_bouton("ToutAcheter").disabled, "rien à acheter : le bouton est grisé")
	_ui.afficher(_vue([300, 100, 500, 200], 150))
	verifier_faux(_bouton("ToutAcheter").disabled, "une offre se paie : le bouton est actif")


func test_le_bouton_tient_sur_une_ligne_et_son_infobulle_dit_la_touche() -> void:
	_ui.afficher(_vue([100, 200, 300, 400], 1000))
	var b := _bouton("ToutAcheter")
	verifier_egal(b.text, "Tout acheter")
	verifier(b.tooltip_text.contains("Touche : T"), "l'infobulle dit la touche : " + b.tooltip_text)
	verifier(b.focus_mode != Control.FOCUS_NONE, "atteignable à la manette et au clavier")
