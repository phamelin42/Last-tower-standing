class_name BoutiqueUi
extends Control
## Panneau de boutique : quatre cartes (ruban de catégorie, nom, rareté en texte et en couleur,
## prix), relance, grille des armes équipées (en lecture, sans vente), améliorations
## achetées et choix du marché noir. Il lit une `VueArene` et n'agit que par les intentions de la
## `SourceVue`. Une offre trop chère reste cliquable : la source tranche, l'interface annonce
## « or insuffisant » en texte. Le panneau se replie (touche B ou bouton) : il ne reste alors que
## le bouton pour le déplier, et le marché noir s'il est ouvert.

## Le panneau vient de se replier (`true`) ou de se déplier : la mise en page de la partie
## recalcule la zone libre de l'arène.
signal repli_change(replie: bool)
## La hauteur du bandeau a changé (un nom passe à la ligne) : la mise en page de la partie la relit.
signal hauteur_changee

## Actions d'entrée : `project.godot` (T2.7) les déclare, liées à 1 à 4 et R. Les lire comme
## actions plutôt que comme touches laisse la lectrice les reconfigurer.
const ACTIONS_OFFRES: Array[String] = [
	"boutique_offre_1",
	"boutique_offre_2",
	"boutique_offre_3",
	"boutique_offre_4",
	"boutique_offre_5",
	"boutique_offre_6",
	"boutique_offre_7",
	"boutique_offre_8",
]
const ACTION_RELANCER := "boutique_relancer"
const ACTION_TOUT_ACHETER := "boutique_tout_acheter"
const ACTION_REPLIER := "boutique_replier"
## Deux lignes de quatre cartes (T12.12) : les armes en haut, les améliorations en dessous.
const NB_OFFRES := 8
const PAR_LIGNE := 4
const HAUTEUR_CONTROLE := 48.0
const LARGEUR_CARTE := 180.0
const LARGEUR_TEXTE := 130.0
## Largeur de la colonne d'actions (relance, message) et du panneau des armes.
const LARGEUR_ACTIONS := 160.0
const LARGEUR_COTE := 300.0
const LARGEUR_NOM_ARME := 100.0
## Image de l'offre en tête de carte : la plus grande taille qui tient, entre ces bornes. Elle
## grandit avec la fenêtre (de 648 à 1080 px de haut) et cède avant le texte quand la place manque.
const IMAGE_MIN := 64.0
const IMAGE_MAX := 72.0
const HAUTEUR_IMAGE_MIN := 648.0
const HAUTEUR_IMAGE_MAX := 1080.0
## Ce que la carte prend autour de l'image et du texte : marges du bandeau et de la carte.
const MARGES_CARTE := 24.0
## Rareté la plus longue (111 px) et prix le plus long (52 px), côte à côte à droite de l'image.
const LARGEUR_ENTETE_TEXTE := 165.0
## Largeur plancher du nom : de quoi tenir un mot, le reste vient de la place laissée par l'image.
const LARGEUR_MOT_NOM := 48.0
## Petite image devant le nom d'une arme équipée, et devant un choix du marché noir.
const IMAGE_NOIR := 40.0
## Case d'une grille d'icônes (armes équipées, améliorations achetées) : une cible de 48 px,
## l'icône dedans et l'icône de la catégorie en coin.
const CELLULE := 48.0
const IMAGE_CELLULE := 36.0
const ICONE_COIN := 16.0
const ESPACE_CELLULES := 4
## Largeur que la barre de défilement du panneau latéral prend sur la grille.
const LARGEUR_ASCENSEUR := 20.0
## Hauteur d'une ligne de 16 px sans interligne.
const HAUTEUR_LIGNE_SERREE := 23.0
## Marges verticales du style des boutons (haut et bas) autour du texte.
const HAUTEUR_MARGES_BOUTON := 36.0
## Interligne du bouton de relance (négatif : resserre les deux lignes dans la plaque du pack).
const INTERLIGNE_RELANCE := -6
## Interligne du nom d'une carte (deux lignes au plus) : huit cartes tiennent sous 45 % (D13).
const INTERLIGNE_NOM := -2
## Hauteur réservée au nom : deux lignes entières (sinon la deuxième est remplacée par « … »).
const HAUTEUR_NOM := 44.0
## Marges verticales de la carte et du bandeau, au plus juste pour la même raison.
const MARGE_VERTICALE_CARTE := 0.5
const MARGE_HORIZONTALE_CARTE := 4.0
const MARGE := 4
const MARGE_COTE := ThemeJeu.MARGE_PANNEAU
const OPACITE_VENDUE := 0.45
## Le prix d'une offre que l'or ne paie pas (le texte dit aussi ce qui manque).
const COULEUR_OR_MANQUANT := Color(0.95, 0.5, 0.42)
const SEPARATEUR_NOTES := " · "

const CLES_RESULTAT: Dictionary = {
	Types.Resultat.OK: "BOUTIQUE_RESULTAT_OK",
	Types.Resultat.OR_INSUFFISANT: "BOUTIQUE_RESULTAT_OR_INSUFFISANT",
	Types.Resultat.EMPLACEMENTS_PLEINS: "BOUTIQUE_RESULTAT_EMPLACEMENTS_PLEINS",
	Types.Resultat.OFFRE_INVALIDE: "BOUTIQUE_RESULTAT_OFFRE_INVALIDE",
	Types.Resultat.DEJA_ACHETE: "BOUTIQUE_RESULTAT_DEJA_ACHETE",
	Types.Resultat.MAUVAISE_PHASE: "BOUTIQUE_RESULTAT_MAUVAISE_PHASE",
	Types.Resultat.ARENE_MORTE: "BOUTIQUE_RESULTAT_ARENE_MORTE",
	Types.Resultat.INDICE_INVALIDE: "BOUTIQUE_RESULTAT_INDICE_INVALIDE",
	Types.Resultat.NON_DISPONIBLE: "BOUTIQUE_RESULTAT_NON_DISPONIBLE",
	Types.Resultat.ARMES_AU_MAXIMUM: "BOUTIQUE_RESULTAT_ARMES_AU_MAXIMUM",
}

var _donnees: Donnees = null
var _source: SourceVue = null
var _offres: Array[Dictionary] = []
var _armes_ids: Array[String] = []
var _armes_niveaux: Array[int] = []
var _cartes: Array[PanelContainer] = []
var _raretes: Array[Label] = []
var _noms: Array[Label] = []
var _images: Array[TextureRect] = []
var _prix: Array[Label] = []
var _touches: Array[Label] = []
var _achats: Array[Button] = []
var _relance: Button
var _tout_acheter: Button
var _vue: VueArene = null
var _note_relance: Label
var _message: Label
var _noir: VBoxContainer
var _section_armes: VBoxContainer
var _grille_armes: GridContainer
var _section_amelios: VBoxContainer
var _grille_amelios: GridContainer
var _amelios_vues: Dictionary = {}
var _rubans: Array[HBoxContainer] = []
var _categories_cartes: Array[int] = []
var _reperes: Array[Control] = []
var _reperes_cartes: Array[String] = []
var _bouton_repli: Button
var _replie: bool = false
var _bandeau: PanelContainer
var _cote: PanelContainer
var _defilement: ScrollContainer
var _contenu_cote: VBoxContainer
var _zone_libre: Rect2 = Rect2()


func _init() -> void:
	ThemeJeu.appliquer(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_construire_bandeau()
	_construire_cote()
	_construire_repli()


## Bandeau du bas : quatre cartes et, à droite, la relance et les messages. Il pousse vers le haut
## à partir du bord inférieur et ne prend que la hauteur de son contenu.
func _construire_bandeau() -> void:
	_bandeau = PanelContainer.new()
	_bandeau.name = "Bandeau"
	_bandeau.anchor_left = 0.0
	_bandeau.anchor_right = 1.0
	_bandeau.anchor_top = 1.0
	_bandeau.anchor_bottom = 1.0
	_bandeau.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bandeau.add_theme_stylebox_override("panel", _style_bandeau())
	add_child(_bandeau)
	# Sa hauteur change quand les noms passent à la ligne : le bouton de repli la suit.
	_bandeau.minimum_size_changed.connect(_sur_hauteur_bandeau)
	var rangee := HBoxContainer.new()
	_bandeau.add_child(rangee)
	var lignes := VBoxContainer.new()
	lignes.name = "Lignes"
	lignes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lignes.add_theme_constant_override("separation", 0)
	rangee.add_child(lignes)
	for ligne: int in NB_OFFRES / PAR_LIGNE:
		var cartes := HBoxContainer.new()
		cartes.name = "Ligne%d" % ligne
		cartes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lignes.add_child(cartes)
		for i: int in PAR_LIGNE:
			cartes.add_child(_construire_carte(ligne * PAR_LIGNE + i))
	var actions := VBoxContainer.new()
	actions.name = "Actions"
	# Sans interligne : « Tout acheter » s'ajoute à la relance sans faire dépasser les cartes (D13).
	actions.add_theme_constant_override("separation", 0)
	actions.custom_minimum_size = Vector2(LARGEUR_ACTIONS, 0.0)
	rangee.add_child(actions)
	_relance = _bouton(Callable(self, "relancer"))
	# « Relancer » puis le prix : deux lignes de 23 px et les marges du bouton (36 px), sinon la
	# seconde ligne est coupée.
	_relance.custom_minimum_size.y = 2.0 * HAUTEUR_LIGNE_SERREE + HAUTEUR_MARGES_BOUTON
	# La plaque du pack a une hauteur fixe (≈ 40 px utiles) : à 23 px d'interligne, la seconde
	# ligne mordait sur son cadre. Les glyphes font 12 px : deux lignes serrées y tiennent.
	_relance.add_theme_constant_override("line_spacing", INTERLIGNE_RELANCE)
	actions.add_child(_relance)
	_tout_acheter = _bouton(Callable(self, "tout_acheter"))
	_tout_acheter.name = "ToutAcheter"
	_tout_acheter.autowrap_mode = TextServer.AUTOWRAP_OFF
	actions.add_child(_tout_acheter)
	_note_relance = _etiquette("NoteRelance")
	_message = _etiquette("Message")
	for libelle: Label in [_note_relance, _message]:
		libelle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		libelle.custom_minimum_size = Vector2(LARGEUR_ACTIONS - 8.0, 0.0)
		libelle.max_lines_visible = 3
		actions.add_child(libelle)


## Panneau compact sur le côté de l'arène : armes équipées et marché noir. Il se place
## sous le HUD, au bord droit, et défile si la liste dépasse l'arène visible.
func _construire_cote() -> void:
	_cote = PanelContainer.new()
	_cote.name = "Cote"
	_cote.anchor_left = 1.0
	_cote.anchor_right = 1.0
	_cote.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_cote.custom_minimum_size = Vector2(LARGEUR_COTE, 0.0)
	_cote.offset_right = -MiseEnPage.MARGE
	add_child(_cote)
	_defilement = ScrollContainer.new()
	_defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cote.add_child(_defilement)
	var colonne := VBoxContainer.new()
	colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_defilement.add_child(colonne)
	_contenu_cote = colonne
	_noir = VBoxContainer.new()
	_noir.name = "MarcheNoir"
	_noir.visible = false
	colonne.add_child(_noir)
	_section_armes = VBoxContainer.new()
	_section_armes.name = "SectionArmes"
	colonne.add_child(_section_armes)
	var entete := HBoxContainer.new()
	_section_armes.add_child(entete)
	entete.add_child(CategorieOffre.creer_ruban(Types.Categorie.ARME, "RubanArmes"))
	var titre_armes := _etiquette("TitreArmes", "BOUTIQUE_ARMES_TITRE")
	titre_armes.add_theme_color_override("font_color", ThemeJeu.LAITON_CLAIR)
	entete.add_child(titre_armes)
	_grille_armes = _creer_grille("GrilleArmes")
	_section_armes.add_child(_grille_armes)
	_section_amelios = VBoxContainer.new()
	_section_amelios.name = "SectionAmeliorations"
	_section_amelios.visible = false
	colonne.add_child(_section_amelios)
	var titre_amelios := _etiquette("TitreAmeliorations", "BOUTIQUE_AMELIORATIONS_TITRE")
	titre_amelios.add_theme_color_override("font_color", ThemeJeu.LAITON_CLAIR)
	_section_amelios.add_child(titre_amelios)
	_grille_amelios = _creer_grille("GrilleAmeliorations")
	_section_amelios.add_child(_grille_amelios)
	_placer_cote()


## Bouton qui replie et déplie le panneau : il reste visible, en bas à gauche, au-dessus du
## bandeau déplié ou dans le coin quand tout est replié (la mini-carte occupe le coin droit).
func _construire_repli() -> void:
	_bouton_repli = _bouton(Callable(self, "basculer_repli"))
	_bouton_repli.name = "BoutonRepli"
	_bouton_repli.autowrap_mode = TextServer.AUTOWRAP_OFF
	_bouton_repli.anchor_left = 0.0
	_bouton_repli.anchor_right = 0.0
	_bouton_repli.anchor_top = 1.0
	_bouton_repli.anchor_bottom = 1.0
	_bouton_repli.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bouton_repli.offset_left = MiseEnPage.MARGE
	add_child(_bouton_repli)
	_appliquer_repli()


func est_replie() -> bool:
	return _replie


func basculer_repli() -> void:
	definir_replie(not _replie)


func definir_replie(replie: bool) -> void:
	if replie == _replie:
		return
	_replie = replie
	_appliquer_repli()
	repli_change.emit(_replie)


func _appliquer_repli() -> void:
	_bandeau.visible = not _replie
	_section_armes.visible = not _replie
	_section_amelios.visible = not _replie and _grille_amelios.get_child_count() > 0
	# Le panneau latéral n'apparaît que s'il a quelque chose à montrer : armes équipées, améliorations
	# achetées, ou le marché noir (qui reste là même replié : un choix attend).
	var contenu := not _armes_ids.is_empty() or _grille_amelios.get_child_count() > 0
	_cote.visible = _noir.visible or (not _replie and contenu)
	_bouton_repli.text = tr("BOUTIQUE_DEPLIER") if _replie else tr("BOUTIQUE_REPLIER")
	_bouton_repli.tooltip_text = _raccourci_repli()
	_placer_cote()


func _raccourci_repli() -> String:
	if not InputMap.has_action(ACTION_REPLIER):
		return ""
	var evenements := InputMap.action_get_events(ACTION_REPLIER)
	return "" if evenements.is_empty() else tr("BOUTIQUE_RACCOURCI") % evenements[0].as_text()


## Le bouton se pose juste au-dessus du bandeau déplié, ou au ras du bas une fois replié.
func _sur_hauteur_bandeau() -> void:
	_placer_repli()
	hauteur_changee.emit()


func _placer_repli() -> void:
	var dessous := 0.0 if _replie else _bandeau.get_combined_minimum_size().y
	_bouton_repli.offset_bottom = -(dessous + MiseEnPage.MARGE)
	_bouton_repli.offset_top = (
		_bouton_repli.offset_bottom
		- maxf(HAUTEUR_CONTROLE, _bouton_repli.get_combined_minimum_size().y)
	)


## Fenêtre libre entre le HUD et le bandeau : le panneau des armes s'y loge.
func definir_zone_libre(libre: Rect2) -> void:
	_zone_libre = libre
	_placer_cote()


## Rectangle écran du bandeau (cartes, relance, messages) ; replié, celui du bouton de dépliage.
func rect_bandeau() -> Rect2:
	return _bouton_repli.get_global_rect() if _replie else _bandeau.get_global_rect()


## Taille minimale du bandeau : sa hauteur ne dépend que du contenu des cartes. Replié, il ne
## prend plus rien : l'arène visible retrouve sa place (le bouton de dépliage flotte dessus).
func rect_bandeau_minimal() -> Vector2:
	return Vector2.ZERO if _replie else _bandeau.get_combined_minimum_size()


## Panneaux visibles de la boutique, pour les contrôles de mise en page.
func panneaux() -> Array[PanelContainer]:
	var visibles: Array[PanelContainer] = []
	for panneau: PanelContainer in [_bandeau, _cote]:
		if panneau.visible:
			visibles.append(panneau)
	return visibles


func _placer_cote() -> void:
	_cote.offset_top = _zone_libre.position.y + MiseEnPage.MARGE
	_cote.offset_bottom = _cote.offset_top
	var vide := _zone_libre.size.y <= 0.0
	var disponible := maxf(
		ThemeJeu.HAUTEUR_CONTROLE, _zone_libre.size.y - 2.0 * MiseEnPage.MARGE - 2.0 * MARGE_COTE
	)
	var voulu := _contenu_cote.get_combined_minimum_size().y
	_defilement.custom_minimum_size = Vector2(0.0, voulu if vide else minf(voulu, disponible))


## Fournit les noms et descriptions, et branche les messages de résultat.
func configurer(donnees: Donnees, source: SourceVue) -> void:
	if _source != null and _source.resultat_intention.is_connected(_sur_resultat):
		_source.resultat_intention.disconnect(_sur_resultat)
	_donnees = donnees
	_source = source
	if _source != null:
		_source.resultat_intention.connect(_sur_resultat)
	_construire_marche_noir()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_regler_images()
		_placer_repli()


## Taille de l'image d'une carte pour une fenêtre de cette taille : celle que la hauteur permet,
## ramenée à ce que la largeur laisse au texte, sans jamais sortir des bornes.
static func taille_image(fenetre: Vector2) -> float:
	var t := remap(fenetre.y, HAUTEUR_IMAGE_MIN, HAUTEUR_IMAGE_MAX, IMAGE_MIN, IMAGE_MAX)
	t = clampf(t, IMAGE_MIN, IMAGE_MAX)
	if fenetre.x > 0.0:
		var carte := (fenetre.x - LARGEUR_ACTIONS - 2.0 * MARGE) / float(PAR_LIGNE)
		t = minf(t, carte - MARGES_CARTE - LARGEUR_ENTETE_TEXTE)
	return clampf(floorf(t), IMAGE_MIN, IMAGE_MAX)


func _regler_images() -> void:
	var taille := taille_image(size)
	for image: TextureRect in _images:
		ImageOffre.regler_taille(image, taille)


func afficher(vue: VueArene) -> void:
	_vue = vue
	_offres = vue.offres
	for i: int in NB_OFFRES:
		var offre: Dictionary = vue.offres[i] if i < vue.offres.size() else {}
		_afficher_carte(i, offre, vue)
	_afficher_relance(vue)
	_afficher_tout_acheter(vue)
	_noir.visible = vue.marche_noir_ouvert
	_afficher_armes(vue)
	_afficher_ameliorations(vue)
	_appliquer_repli()
	_placer_repli()


func acheter_offre(index: int) -> void:
	if _source == null or index < 0 or index >= _offres.size():
		return
	var vendu: bool = _offres[index]["vendu"]
	if not vendu:
		_source.acheter(index)


func relancer() -> void:
	if _source != null:
		_source.relancer()


## Achète tout ce que l'or permet sur les offres affichées, de la moins chère à la plus chère.
func tout_acheter() -> void:
	if _source == null or _vue == null:
		return
	for index: int in AchatsGroupes.ordre_tout_acheter(_vue):
		_source.acheter(index)


## Les raccourcis n'agissent que si la boutique est visible et qu'aucun champ de saisie ne
## porte le focus : taper un nom dans le salon ne doit rien acheter.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return
	for i: int in NB_OFFRES:
		if InputMap.has_action(ACTIONS_OFFRES[i]) and event.is_action_pressed(ACTIONS_OFFRES[i]):
			acheter_offre(i)
			_consommer()
			return
	if InputMap.has_action(ACTION_RELANCER) and event.is_action_pressed(ACTION_RELANCER):
		relancer()
		_consommer()
		return
	if InputMap.has_action(ACTION_TOUT_ACHETER) and event.is_action_pressed(ACTION_TOUT_ACHETER):
		tout_acheter()
		_consommer()
		return
	if InputMap.has_action(ACTION_REPLIER) and event.is_action_pressed(ACTION_REPLIER):
		basculer_repli()
		_consommer()


func _consommer() -> void:
	get_viewport().set_input_as_handled()


# --- Construction ----------------------------------------------------------------------------


func _construire_carte(i: int) -> PanelContainer:
	var carte := PanelContainer.new()
	carte.name = "Carte%d" % i
	carte.theme_type_variation = "Carte"
	carte.custom_minimum_size = Vector2(LARGEUR_CARTE, 0.0)
	carte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fond := ThemeJeu.creer().get_stylebox("panel", "Carte") as StyleBoxTexture
	if fond != null:
		fond = fond.duplicate() as StyleBoxTexture
		fond.content_margin_top = MARGE_VERTICALE_CARTE
		fond.content_margin_bottom = MARGE_VERTICALE_CARTE
		fond.content_margin_left = MARGE_HORIZONTALE_CARTE
		fond.content_margin_right = MARGE_HORIZONTALE_CARTE
		carte.add_theme_stylebox_override("panel", fond)
	var colonne := VBoxContainer.new()
	# Sans interligne entre les rangées : le bandeau a 45 % de la hauteur au plus.
	colonne.add_theme_constant_override("separation", 0)
	carte.add_child(colonne)
	var rarete := _etiquette("Rarete%d" % i)
	var nom := _etiquette("Nom%d" % i)
	var prix := _etiquette("Prix%d" % i)
	for libelle: Label in [rarete, nom, prix]:
		libelle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		libelle.custom_minimum_size = Vector2(LARGEUR_TEXTE, 0.0)
	# Les détails de la carte sont au rôle « petit » : Metamorphous est plus large que l'ancienne
	# police et le bandeau doit rester bas (D13).
	for libelle: Label in [rarete, prix]:
		libelle.theme_type_variation = "Petit"
	# Rangées : rareté et prix ; nom (à la ligne s'il est très long) ; type de dégâts et notes ;
	# effet (toujours entier) puis ambiance (atténuée).
	# En tête : l'image, puis rareté et prix, nom, type et notes en colonne à sa droite.
	var entete := HBoxContainer.new()
	entete.add_theme_constant_override("separation", 1)
	colonne.add_child(entete)
	var image := ImageOffre.creer("Image%d" % i, IMAGE_MIN)
	entete.add_child(image)
	var textes := VBoxContainer.new()
	textes.add_theme_constant_override("separation", 0)
	textes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entete.add_child(textes)
	# Rareté et prix côte à côte quand la carte est assez large ; sinon le prix passe dessous plutôt
	# que d'écraser la rareté (à 125 % de taille d'interface, les deux ne tiennent plus ensemble).
	var haut := HBoxContainer.new()
	haut.add_theme_constant_override("separation", 6)
	colonne.add_child(haut)
	colonne.move_child(haut, 0)
	# En tête de carte : le ruban de la catégorie (icône et mot), posé par `_afficher_carte`.
	var repere := HBoxContainer.new()
	repere.name = "Repere%d" % i
	colonne.add_child(repere)
	colonne.move_child(repere, 0)
	_rubans.append(repere)
	_categories_cartes.append(-1)
	# À droite du ruban, sur la même ligne (la boutique ne peut pas grandir, D13) : type de dégâts,
	# mécanique et statuts de l'arme, en icônes dont le mot est en infobulle et en nom accessible.
	var ligne := HFlowContainer.new()
	ligne.add_theme_constant_override("h_separation", 6)
	ligne.add_theme_constant_override("v_separation", 0)
	colonne.add_child(ligne)
	colonne.move_child(ligne, 0)
	repere.name = "Ruban%dHote" % i
	ligne.name = "Repere%d" % i
	repere.get_parent().remove_child(repere)
	ligne.add_child(repere)
	var reperes := ReperesArme.creer_fixe("Reperes%d" % i, ReperesArme.statuts_max_carte())
	ligne.add_child(reperes)
	_reperes.append(reperes)
	_reperes_cartes.append("")
	# Rareté et prix sur la largeur de la carte : Metamorphous est plus large que l'ancienne
	# police, et dans la colonne à droite de l'image la rareté passait sur cinq lignes.
	prix.autowrap_mode = TextServer.AUTOWRAP_OFF
	prix.custom_minimum_size.x = 0.0
	rarete.custom_minimum_size = Vector2(0.0, HAUTEUR_LIGNE_SERREE)
	# Jamais à la ligne ni rognée : un mot de rareté coupé en deux (« Peu » / « commune ») serait
	# masqué par la hauteur d'une seule ligne.
	rarete.autowrap_mode = TextServer.AUTOWRAP_OFF
	rarete.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prix.add_theme_color_override("font_color", ThemeJeu.LAITON_CLAIR)
	haut.add_child(rarete)
	# La touche de l'offre, à droite de la rareté : l'achat se fait d'un clic sur toute la carte.
	var touche := _etiquette("Touche%d" % i)
	touche.theme_type_variation = "Petit"
	touche.add_theme_color_override("font_color", ThemeJeu.PARCHEMIN_ATTENU)
	haut.add_child(touche)
	_touches.append(touche)
	# La colonne de texte n'a plus que la largeur laissée par l'image : le nom passe à la ligne,
	# sur deux lignes au plus (le nom entier est dans l'infobulle).
	nom.custom_minimum_size = Vector2(LARGEUR_MOT_NOM, HAUTEUR_NOM)
	nom.add_theme_color_override("font_color", ThemeJeu.LAITON_CLAIR)
	nom.add_theme_constant_override("line_spacing", INTERLIGNE_NOM)
	nom.max_lines_visible = 2
	nom.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	textes.add_child(nom)
	# Le prix se range sous le nom ; sa ligne dit aussi l'état de l'offre (vendue, or manquant).
	textes.add_child(prix)
	# Carte compacte (D13, T12.12) : huit cartes sur deux lignes. La carte entière est le bouton
	# d'achat, posé par-dessus ; l'effet entier et l'ambiance se lisent dans l'infobulle.
	var achat := _bouton(Callable(self, "acheter_offre").bind(i))
	achat.name = "Achat%d" % i
	achat.flat = true
	achat.focus_mode = Control.FOCUS_ALL
	achat.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	achat.custom_minimum_size = Vector2.ZERO
	for etat: String in ["normal", "disabled"]:
		achat.add_theme_stylebox_override(etat, StyleBoxEmpty.new())
	achat.add_theme_stylebox_override("hover", _voile(0.10))
	achat.add_theme_stylebox_override("pressed", _voile(0.20))
	achat.add_theme_stylebox_override("focus", _filet_focus())
	carte.add_child(achat)
	_cartes.append(carte)
	_raretes.append(rarete)
	_noms.append(nom)
	_images.append(image)
	# Les infobulles ne s'ouvrent que sur un contrôle qui reçoit la souris : un `Label` l'ignore
	# par défaut. La carte entière porte celle de l'offre (le bouton posé dessus la reprend).
	carte.mouse_filter = Control.MOUSE_FILTER_STOP
	_prix.append(prix)
	_achats.append(achat)
	return carte


## Voile clair du survol et de l'appui sur une carte.
static func _voile(opacite: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 1.0, 1.0, opacite)
	return style


## Filet de focus d'une carte (clavier et manette) : le laiton clair du thème, sans fond.
static func _filet_focus() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	style.border_color = ThemeJeu.LAITON_CLAIR
	style.set_border_width_all(3)
	return style


## Hauteur d'une ligne de texte de 16 px : les zones de texte réservent leurs lignes d'avance, la
## hauteur des cartes ne change donc pas d'une offre à l'autre.
static func _hauteur_ligne() -> float:
	return 26.0


func _style_bandeau() -> StyleBoxFlat:
	var boite := ThemeJeu.boite_barre()
	boite.set_content_margin_all(MARGE)
	boite.content_margin_top = MARGE_VERTICALE_CARTE * 2.0
	boite.content_margin_bottom = MARGE_VERTICALE_CARTE * 2.0
	boite.set_corner_radius_all(0)
	boite.border_width_bottom = 0
	boite.border_width_left = 0
	boite.border_width_right = 0
	return boite


func _construire_marche_noir() -> void:
	for enfant: Node in _noir.get_children():
		_noir.remove_child(enfant)
		enfant.free()
	_noir.add_child(_etiquette("TitreNoir", "BOUTIQUE_NOIR_TITRE"))
	if _donnees == null:
		return
	# Même règle que `Boutique.choix_marche_noir` : raretés jusqu'à `raretes_max`, ids triés.
	var reglage: Dictionary = _donnees.boutique["marche_noir"]
	var max_rarete := Types.rarete_depuis_nom(str(reglage["raretes_max"]))
	var ids: Array[String] = []
	for id: String in _donnees.ameliorations:
		var amelio: Dictionary = _donnees.ameliorations[id]
		if int(amelio["rarete"]) <= max_rarete:
			ids.append(id)
	ids.sort()
	for id: String in ids:
		var amelio: Dictionary = _donnees.ameliorations[id]
		var choix := VBoxContainer.new()
		choix.name = "Choix_%s" % id
		choix.add_theme_constant_override("separation", 0)
		var categorie := _categorie(id, Types.Genre.AMELIORATION)
		var repere := HBoxContainer.new()
		repere.add_child(CategorieOffre.creer_ruban(categorie, "Ruban"))
		choix.add_child(repere)
		var bouton := _bouton(Callable(self, "_choisir_noir").bind(id))
		bouton.text = tr("BOUTIQUE_CHOISIR") % NomsOffres.nom(id)
		bouton.tooltip_text = _infobulle(amelio, Types.Genre.AMELIORATION)
		bouton.icon = ImageOffre.texture(id)
		bouton.expand_icon = true
		bouton.add_theme_constant_override("icon_max_width", int(IMAGE_NOIR))
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		choix.add_child(bouton)
		_noir.add_child(choix)


func _choisir_noir(id: String) -> void:
	if _source != null:
		_source.choisir_marche_noir(id)


# --- Affichage -------------------------------------------------------------------------------


func _afficher_carte(i: int, offre: Dictionary, vue: VueArene) -> void:
	_achats[i].disabled = offre.is_empty() or bool(offre["vendu"])
	_cartes[i].modulate.a = 1.0
	var touche := AchatsGroupes.touche_de(ACTIONS_OFFRES[i])
	_touches[i].text = tr("BOUTIQUE_TOUCHE_OFFRE") % touche if touche != "" else ""
	_prix[i].add_theme_color_override("font_color", ThemeJeu.LAITON_CLAIR)
	if offre.is_empty():
		_poser_ruban(i, -1)
		_poser_reperes(i, {}, -1)
		for libelle: Label in [_raretes[i], _noms[i], _prix[i]]:
			libelle.text = ""
		_images[i].texture = null
		_cartes[i].tooltip_text = ""
		_achats[i].tooltip_text = ""
		return
	var genre: int = offre["genre"]
	var rarete: int = offre["rarete"]
	var prix: int = offre["prix"]
	var vendu: bool = offre["vendu"]
	var entree := _entree(str(offre["id"]), genre)
	_poser_ruban(i, _categorie(str(offre["id"]), genre))
	_poser_reperes(i, entree, genre)
	ImageOffre.poser(_images[i], str(offre["id"]))
	_raretes[i].text = (
		"%s %s" % [Apparence.symbole_rarete(rarete), tr(Apparence.cle_libelle_rarete(rarete))]
	)
	_raretes[i].add_theme_color_override("font_color", Apparence.couleur_rarete(rarete))
	_noms[i].text = NomsOffres.nom(str(offre["id"]))
	var infobulle := _infobulle(entree, genre)
	# La ligne du prix dit l'état de l'offre : vendue, ou l'or qui manque (jamais la couleur seule).
	_prix[i].text = tr("BOUTIQUE_PRIX") % Nombres.groupe(prix)
	if vendu:
		_prix[i].text = tr("BOUTIQUE_VENDU")
		_cartes[i].modulate.a = OPACITE_VENDUE
	else:
		if vue.argent < prix:
			var manque := Nombres.groupe(prix - vue.argent)
			_prix[i].text = tr("BOUTIQUE_PRIX_MANQUE") % Nombres.groupe(prix)
			_prix[i].add_theme_color_override("font_color", COULEUR_OR_MANQUANT)
			infobulle = tr("BOUTIQUE_OR_MANQUANT") % manque + "\n" + infobulle
		if genre == Types.Genre.ARME and vue.armes.size() >= Inventaire.ARMES_MAX:
			infobulle = tr("BOUTIQUE_ARMES_AU_MAXIMUM") + "\n" + infobulle
		# Une arme déjà portée n'est pas un doublon : l'achat la monte d'un niveau (D23).
		var niveau := _niveau_dans(vue, str(offre["id"])) if genre == Types.Genre.ARME else 0
		if niveau > 0:
			var gain := (
				_degats_au_niveau(str(offre["id"]), niveau + 1)
				- _degats_au_niveau(str(offre["id"]), niveau)
			)
			infobulle = (
				tr("BOUTIQUE_NIVEAU_SUIVANT") % [niveau, niveau + 1, Nombres.groupe(roundi(gain))]
				+ "\n"
				+ infobulle
				+ "\n"
				+ tr("BOUTIQUE_NIVEAU_GAIN") % Nombres.groupe(roundi(gain))
			)
	_cartes[i].tooltip_text = infobulle
	_achats[i].tooltip_text = infobulle


## Ruban de la catégorie en tête de la carte `i` ; refait seulement quand la catégorie change,
## vide (rien d'affiché) pour une catégorie inconnue ou une carte sans offre.
func _poser_ruban(i: int, categorie: int) -> void:
	if _categories_cartes[i] == categorie and _rubans[i].get_child_count() > 0:
		return
	_categories_cartes[i] = categorie
	for enfant: Node in _rubans[i].get_children():
		_rubans[i].remove_child(enfant)
		enfant.free()
	_rubans[i].add_child(CategorieOffre.creer_ruban(categorie, "Ruban%d" % i))


## Repères (type, mécanique, statuts) de l'arme de la carte `i` ; refaits seulement quand l'offre
## change. Une amélioration ou une carte vide n'en a pas : tous les emplacements sont cachés.
func _poser_reperes(i: int, entree: Dictionary, genre: int) -> void:
	var cle := str(entree.get("id", "")) if genre == Types.Genre.ARME else ""
	if _reperes_cartes[i] == cle:
		return
	_reperes_cartes[i] = cle
	ReperesArme.remplir(_reperes[i], entree if genre == Types.Genre.ARME else {})


## « Relancer » sur une ligne, le prix sur la suivante : le retour à la ligne est voulu, pour que
## le prix ne se coupe jamais au milieu (« 50 » / « or »).
## « Tout acheter » : actif quand au moins une offre se paie. Le bouton ne tient que sur une ligne
## (une seconde ferait grandir le bandeau, D13) : la touche liée se lit dans l'infobulle.
func _afficher_tout_acheter(vue: VueArene) -> void:
	var touche := AchatsGroupes.touche_de(ACTION_TOUT_ACHETER)
	_tout_acheter.text = tr("BOUTIQUE_TOUT_ACHETER")
	_tout_acheter.disabled = AchatsGroupes.ordre_tout_acheter(vue).is_empty()
	_tout_acheter.tooltip_text = (
		tr("BOUTIQUE_TOUT_ACHETER_AIDE_TOUCHE") % touche
		if touche != ""
		else tr("BOUTIQUE_TOUT_ACHETER_AIDE")
	)


func _libelle_relance(detail: String) -> String:
	return tr("BOUTIQUE_RELANCER") + "\n" + detail


func _afficher_relance(vue: VueArene) -> void:
	if vue.relances_gratuites > 0:
		_relance.text = _libelle_relance(tr("BOUTIQUE_RELANCER_GRATUITE"))
		_note_relance.text = ""
		return
	_relance.text = _libelle_relance(
		tr("BOUTIQUE_RELANCER_COUT") % Nombres.groupe(vue.cout_relance)
	)
	_note_relance.text = tr("BOUTIQUE_OR_INSUFFISANT") if vue.argent < vue.cout_relance else ""


## La grille n'est reconstruite que si la liste des armes change : l'état arrive à 15 Hz, et
## refaire les cases à chaque fois leur ferait perdre le survol et le focus.
func _afficher_armes(vue: VueArene) -> void:
	var ids: Array[String] = []
	var niveaux: Array[int] = []
	for arme: Dictionary in vue.armes:
		ids.append(str(arme["id"]))
		niveaux.append(int(arme.get("niveau", 1)))
	if ids == _armes_ids and niveaux == _armes_niveaux and _grille_armes.get_child_count() > 0:
		return
	_armes_ids = ids
	_armes_niveaux = niveaux
	_vider(_grille_armes)
	for i: int in ids.size():
		var entree := _entree(ids[i], Types.Genre.ARME)
		var case := Button.new()
		case.name = "Arme%d" % i
		case.theme_type_variation = ThemeJeu.TYPE_CELLULE
		case.custom_minimum_size = Vector2(CELLULE, CELLULE)
		case.icon = ImageOffre.texture(ids[i])
		case.expand_icon = true
		case.tooltip_text = (
			_infobulle(entree, Types.Genre.ARME)
			+ "\n"
			+ (
				tr("BOUTIQUE_NIVEAU_INFOBULLE")
				% [niveaux[i], Nombres.groupe(roundi(_degats_au_niveau(ids[i], niveaux[i])))]
			)
		)
		if niveaux[i] > 1:
			case.add_child(_insigne_niveau(i, niveaux[i]))
		case.add_child(_coin(_categorie(ids[i], Types.Genre.ARME)))
		var type_degats := ReperesArme.creer_icone_type(entree, ICONE_COIN)
		if type_degats != null:
			case.add_child(type_degats)
		_grille_armes.add_child(case)
	if ids.is_empty():
		_grille_armes.add_child(_etiquette("AucuneArme", "BOUTIQUE_AUCUNE_ARME"))


## Améliorations achetées (id → nombre d'achats), rangées par identifiant. Chaque case porte le
## repère de sa catégorie (amélioration ou revenu) et son nombre ; le détail est en infobulle.
func _afficher_ameliorations(vue: VueArene) -> void:
	if vue.ameliorations == _amelios_vues and _grille_amelios.get_child_count() > 0:
		return
	_amelios_vues = vue.ameliorations.duplicate()
	_vider(_grille_amelios)
	var ids: Array[String] = []
	for id: Variant in _amelios_vues:
		ids.append(str(id))
	ids.sort()
	for id: String in ids:
		var entree := _entree(id, Types.Genre.AMELIORATION)
		var case := PanelContainer.new()
		case.name = "Amelioration_%s" % id
		case.theme_type_variation = ThemeJeu.TYPE_CELLULE_FIXE
		case.custom_minimum_size = Vector2(CELLULE, CELLULE)
		case.mouse_filter = Control.MOUSE_FILTER_STOP
		case.tooltip_text = _infobulle(entree, Types.Genre.AMELIORATION)
		var image := ImageOffre.creer("Image", IMAGE_CELLULE)
		ImageOffre.poser(image, id)
		image.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		case.add_child(image)
		case.add_child(_coin(_categorie(id, Types.Genre.AMELIORATION)))
		var nombre := int(_amelios_vues[id]) if _amelios_vues[id] is int else 1
		if nombre > 1:
			var quantite := _etiquette("Quantite", "")
			quantite.text = tr("BOUTIQUE_QUANTITE") % Nombres.groupe(nombre)
			quantite.theme_type_variation = "Petit"
			quantite.add_theme_color_override("font_outline_color", ThemeJeu.ENCRE)
			quantite.add_theme_constant_override("outline_size", 6)
			quantite.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			quantite.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			quantite.mouse_filter = Control.MOUSE_FILTER_IGNORE
			case.add_child(quantite)
		_grille_amelios.add_child(case)
	_section_amelios.visible = not _replie and not ids.is_empty()


## Repère de catégorie dans le coin bas droit d'une case : l'icône, le mot est dans l'infobulle.
## Niveau de l'arme `id` dans la vue (0 si elle n'est pas portée).
func _niveau_dans(vue: VueArene, id: String) -> int:
	for arme: Dictionary in vue.armes:
		if str(arme["id"]) == id:
			return int(arme.get("niveau", 1))
	return 0


## Dégâts de l'arme au niveau `niveau` : sa base plus `niveaux.gain_degats` par niveau au-dessus
## du premier (la même formule que la simulation, lue dans les mêmes données).
func _degats_au_niveau(id: String, niveau: int) -> float:
	if _donnees == null or not _donnees.armes.has(id):
		return 0.0
	var base := float((_donnees.armes[id] as Dictionary)["degats"])
	var gain := float((_donnees.partie["niveaux"] as Dictionary)["gain_degats"])
	return base * (1.0 + gain * float(maxi(niveau - 1, 0)))


## Le niveau d'une arme, en haut à droite de sa case ; le détail est dans l'infobulle.
func _insigne_niveau(index: int, niveau: int) -> Label:
	var insigne := Label.new()
	insigne.name = "Niveau%d" % index
	insigne.text = tr("BOUTIQUE_NIVEAU_INSIGNE") % niveau
	insigne.theme_type_variation = "Petit"
	insigne.add_theme_color_override("font_color", ThemeJeu.LAITON_CLAIR)
	insigne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	insigne.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	insigne.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	return insigne


func _coin(categorie: int) -> TextureRect:
	var icone := CategorieOffre.creer_icone(categorie, CategorieOffre.NOM_REPERE, ICONE_COIN)
	icone.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	icone.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	icone.grow_vertical = Control.GROW_DIRECTION_BEGIN
	icone.visible = icone.texture != null
	return icone


func _creer_grille(nom: String) -> GridContainer:
	var grille := GridContainer.new()
	grille.name = nom
	grille.columns = maxi(
		1,
		int(
			(
				(LARGEUR_COTE - 2.0 * MARGE_COTE - LARGEUR_ASCENSEUR)
				/ (CELLULE + float(ESPACE_CELLULES))
			)
		)
	)
	grille.add_theme_constant_override("h_separation", ESPACE_CELLULES)
	grille.add_theme_constant_override("v_separation", ESPACE_CELLULES)
	return grille


func _vider(conteneur: Node) -> void:
	for enfant: Node in conteneur.get_children():
		conteneur.remove_child(enfant)
		enfant.free()


func _sur_resultat(_genre: String, code: int) -> void:
	_message.text = tr(CLES_RESULTAT.get(code, "BOUTIQUE_RESULTAT_INCONNU"))


# --- Données ---------------------------------------------------------------------------------


func _entree(id: String, genre: int) -> Dictionary:
	if _donnees == null:
		return {}
	var table: Dictionary = _donnees.armes if genre == Types.Genre.ARME else _donnees.ameliorations
	return table.get(id, {})


## Nom, ligne d'effet complète (type compris) puis phrase d'ambiance : tout ce qu'on lit sur la
## carte, pour les endroits où l'offre n'a pas de carte.
func _infobulle(entree: Dictionary, genre: int) -> String:
	var morceaux := PackedStringArray()
	morceaux.append(NomsOffres.nom(str(entree.get("id", ""))))
	var mot := CategorieOffre.mot(_categorie(str(entree.get("id", "")), genre))
	if not mot.is_empty():
		morceaux.append(mot)
	if genre == Types.Genre.ARME:
		var reperes := ReperesArme.texte_court(entree)
		if not reperes.is_empty():
			morceaux.append(reperes)
	var effet := DescriptionOffre.ligne_effet(entree, genre, _donnees)
	if not effet.is_empty():
		morceaux.append(effet)
	var efficacite := DescriptionOffre.efficacite(entree, _donnees)
	if not efficacite.is_empty():
		morceaux.append(efficacite)
	morceaux.append(NomsOffres.description(str(entree.get("id", ""))))
	return "\n".join(morceaux)


## Catégorie d'une offre d'après les données ; à défaut (identifiant inconnu), celle de son genre.
## -1 si rien ne la dit : le repère disparaît, jamais d'exception.
func _categorie(id: String, genre: int) -> int:
	var categorie := _donnees.categorie_de(id) if _donnees != null else -1
	if categorie >= 0:
		return categorie
	if genre == Types.Genre.ARME:
		return Types.Categorie.ARME
	if genre == Types.Genre.AMELIORATION:
		return Types.Categorie.AMELIORATION
	return -1


# --- Contrôles -------------------------------------------------------------------------------


func _etiquette(nom: String, cle: String = "") -> Label:
	var libelle := Label.new()
	libelle.name = nom
	libelle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if not cle.is_empty():
		libelle.text = tr(cle)
	return libelle


func _bouton(action: Callable) -> Button:
	var bouton := Button.new()
	bouton.custom_minimum_size = Vector2(0.0, HAUTEUR_CONTROLE)
	bouton.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bouton.pressed.connect(action)
	return bouton
