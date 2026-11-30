class_name MarquesStatut
extends Node2D
## Le petit marqueur posé au-dessus d'un ennemi qui porte l'un des trois statuts du lot 9
## (vulnérable, maudit, siphonné) : une forme propre à chacun sur un fond sombre, côte à côte s'il
## en porte plusieurs. Les cinq statuts plus anciens ne se lisent que par leur teinte. Le nombre de
## marqueurs est plafonné : au-delà, les ennemis suivants n'en ont pas.
##
## Tous les marqueurs se dessinent dans le `_draw` de ce seul nœud, fond puis forme, marqueur
## après marqueur, à partir d'un atlas unique : le moteur les regroupe en quelques draw calls au
## lieu de deux par marqueur (revue de performance du 30/11/2026, C5). Le filtrage est celui de
## l'arène (plus proche voisin), hérité du parent comme l'étaient les sprites.

## Marqueurs affichés en même temps au plus.
const PLAFOND: int = 256
## Vide entre deux cases de l'atlas et autour d'elles (pixels), pour qu'aucune forme ne déborde
## sur sa voisine quelle que soit l'échelle ou le filtrage.
const MARGE_ATLAS: int = 1
## Côté du marqueur à l'écran (pixels), écart entre deux marqueurs et au-dessus de la tête.
const TAILLE: float = 28.0
const ECART: float = 2.0
const MARGE_TETE: float = 6.0
const FOND := Color(0.1, 0.07, 0.15, 0.8)
## Les trois bits qui portent un marqueur : un ennemi qui n'en a aucun (presque tous, à chaque
## image) ne doit rien coûter, ni tableau ni parcours.
const MASQUE_MARQUES: int = Types.STATUT_VULNERABLE | Types.STATUT_MAUDIT | Types.STATUT_SIPHONNE
## Forme (`FormesSignatures`) et statut d'arme dont elle reprend la couleur, par bit d'octet.
const MARQUES: Array[Dictionary] = [
	{"bit": Types.STATUT_VULNERABLE, "forme": "cible_brisee", "statut": "vulnerabilite"},
	{"bit": Types.STATUT_MAUDIT, "forme": "voile", "statut": "malediction_toucher"},
	{"bit": Types.STATUT_SIPHONNE, "forme": "siphon", "statut": "siphon"},
]

## Atlas des quatre textures (disque et formes), construit une fois pour toutes les marques :
## texture, case de chaque forme (pixels) et couleur de dessin de chaque marque.
static var _atlas: ImageTexture = null
static var _cases: Dictionary = {}
static var _couleurs: Array[Color] = []

var _formes: PackedStringArray = PackedStringArray()
var _indices: PackedInt32Array = PackedInt32Array()
var _positions: PackedVector2Array = PackedVector2Array()
var _rang: int = 0
var _dessine: bool = false


## L'atlas unique des marqueurs.
func atlas() -> ImageTexture:
	_assurer_atlas()
	return _atlas


## Case (pixels) du disque ou d'une forme dans l'atlas.
func case_de(nom: String) -> Rect2i:
	_assurer_atlas()
	return _cases.get(nom, Rect2i())


## Nombre de marqueurs posés à la dernière image.
func nombre() -> int:
	return _rang


## Nœuds enfants : aucun, les marqueurs se dessinent tous dans ce nœud.
func noeuds() -> int:
	return get_child_count()


func position_de(i: int) -> Vector2:
	return _positions[i] if i >= 0 and i < _rang else Vector2.ZERO


func forme_de(i: int) -> String:
	return _formes[i] if i >= 0 and i < _rang else ""


## À appeler avant de poser les marqueurs d'une image.
func debut() -> void:
	_rang = 0
	_formes.clear()
	_indices.clear()
	_positions.clear()


## Pose les marqueurs des bits de `octet` au-dessus de la tête d'un ennemi dont les pieds sont à
## `pieds` (pixels) et qui mesure `hauteur` pixels.
func poser(pieds: Vector2, hauteur: float, octet: int) -> void:
	if octet & MASQUE_MARQUES == 0 or _rang >= PLAFOND:
		return
	var portees: int = 0
	for m: int in MARQUES.size():
		if octet & int(MARQUES[m]["bit"]) != 0:
			portees += 1
	var pas: float = TAILLE + ECART
	var x: float = pieds.x - pas * float(portees - 1) * 0.5
	var y: float = pieds.y - hauteur - MARGE_TETE
	for m: int in MARQUES.size():
		if octet & int(MARQUES[m]["bit"]) == 0:
			continue
		if _rang >= PLAFOND:
			return
		_formes.append(String(MARQUES[m]["forme"]))
		_indices.append(m)
		_positions.append(Vector2(x, y))
		_rang += 1
		x += pas


## Demande le dessin de l'image : à appeler après la dernière pose.
func fin() -> void:
	if _rang > 0 or _dessine:
		_dessine = _rang > 0
		queue_redraw()


func _draw() -> void:
	if _rang == 0:
		return
	_assurer_atlas()
	var fond: Rect2 = Rect2(_cases["disque"])
	var demi_fond := Vector2.ONE * (TAILLE + ECART * 2.0) * 0.5
	var demi := Vector2.ONE * TAILLE * 0.5
	for i: int in _rang:
		var centre: Vector2 = _positions[i]
		draw_texture_rect_region(_atlas, Rect2(centre - demi_fond, demi_fond * 2.0), fond, FOND)
		var m: int = _indices[i]
		draw_texture_rect_region(
			_atlas,
			Rect2(centre - demi, demi * 2.0),
			Rect2(_cases[MARQUES[m]["forme"]]),
			_couleurs[m]
		)


static func _assurer_atlas() -> void:
	if _atlas != null:
		return
	var tex := TexturesEffets.new()
	var noms: Array[String] = ["disque"]
	for marque: Dictionary in MARQUES:
		noms.append(String(marque["forme"]))
	var images: Array[Image] = []
	var largeur: int = MARGE_ATLAS
	var hauteur: int = 0
	for nom: String in noms:
		var image: Image = tex.forme_dessinee(nom).get_image()
		image.convert(Image.FORMAT_RGBA8)
		images.append(image)
		largeur += image.get_width() + MARGE_ATLAS
		hauteur = maxi(hauteur, image.get_height())
	var feuille: Image = Image.create_empty(
		largeur, hauteur + MARGE_ATLAS * 2, false, Image.FORMAT_RGBA8
	)
	var x: int = MARGE_ATLAS
	for k: int in noms.size():
		feuille.blit_rect(
			images[k], Rect2i(Vector2i.ZERO, images[k].get_size()), Vector2i(x, MARGE_ATLAS)
		)
		_cases[noms[k]] = Rect2i(Vector2i(x, MARGE_ATLAS), images[k].get_size())
		x += images[k].get_width() + MARGE_ATLAS
	_couleurs.clear()
	for marque: Dictionary in MARQUES:
		_couleurs.append(Effets.couleur_statut(String(marque["statut"])))
	_atlas = ImageTexture.create_from_image(feuille)
