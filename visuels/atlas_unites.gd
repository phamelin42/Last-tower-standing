class_name AtlasUnites
extends RefCounted
## Atlas des feuilles d'unités (P4 de la revue de performance) : les images affichées de toutes les
## familles d'ennemis sont recopiées dans une seule texture. Les ennemis sont triés en profondeur,
## donc des sprites de familles différentes alternent ; avec une texture par feuille, chaque
## changement coupe le regroupement du moteur et coûte un draw call par ennemi (747 pour 700
## ennemis de 8 familles, contre 24 pour une seule famille). Construit au chargement à partir des
## feuilles et des régions que `Arene2D` demande : aucune géométrie n'est écrite ici, un pack
## remplacé redonne un autre atlas. Les images sont recopiées telles quelles (même pixels) et
## gardent une marge transparente, que le filtrage des sprites en plus proche voisin n'a pas
## besoin de franchir.

## Largeur de l'atlas ; sa hauteur vient du rangement. Deux feuilles de 2 048 de côté tiennent dans
## 2 048 × 2 048 aujourd'hui (16,8 Mo, contre 126 Mo pour les 25 feuilles d'origine).
const LARGEUR: int = 2048
## Plus grande taille de texture sûre (Vulkan garantit 4 096 : le moteur de rendu est Forward+).
## Au-delà, l'atlas est refusé et l'arène retombe sur les feuilles d'origine.
const COTE_MAX: int = 4096
const MARGE: int = 1

## Atlas déjà construits, par signature des demandes : toutes les arènes partagent le même.
static var _construits: Dictionary = {}

var texture: Texture2D = null
## Clé d'une demande → région de l'image dans l'atlas.
var _places: Dictionary = {}


## L'atlas qui contient chaque demande `{feuille: String, region: Rect2i}` (région dans la feuille).
## Il est construit une seule fois par ensemble de demandes. `null` s'il dépasse `cote_max` ou si
## une image est plus large que lui : l'appelant garde alors les feuilles d'origine.
static func obtenir(demandes: Array[Dictionary], cote_max: int = COTE_MAX) -> AtlasUnites:
	var uniques: Dictionary = {}
	for d: Dictionary in demandes:
		var region: Rect2i = d["region"]
		if region.size.x > 0 and region.size.y > 0:
			uniques[_cle(String(d["feuille"]), region)] = d
	var cles: Array = uniques.keys()
	cles.sort()
	var signature: String = ("%d|%s" % [cote_max, "\n".join(PackedStringArray(cles))]).md5_text()
	if _construits.has(signature):
		return _construits[signature]
	var atlas := _construire(uniques, cles, cote_max)
	if atlas != null:
		_construits[signature] = atlas
	return atlas


## Oublie les atlas construits : un test qui en fabrique plusieurs ne les garde pas en mémoire.
static func oublier() -> void:
	_construits.clear()


## Région de l'image `region_source` de `feuille` dans l'atlas (vide si elle n'a pas été demandée).
func region(feuille: String, region_source: Rect2i) -> Rect2:
	return _places.get(_cle(feuille, region_source), Rect2())


static func _cle(feuille: String, region_source: Rect2i) -> String:
	return (
		"%s|%d,%d,%d,%d"
		% [
			feuille,
			region_source.position.x,
			region_source.position.y,
			region_source.size.x,
			region_source.size.y
		]
	)


static func _construire(uniques: Dictionary, cles: Array, cote_max: int) -> AtlasUnites:
	var largeur: int = mini(LARGEUR, cote_max)
	# Les plus hautes d'abord : les rangées perdent moins de place. À hauteur égale l'ordre des
	# clés rend le rangement identique d'une exécution à l'autre.
	var ordre: Array = cles.duplicate()
	ordre.sort_custom(
		func(a: String, b: String) -> bool:
			var ha: int = (uniques[a]["region"] as Rect2i).size.y
			var hb: int = (uniques[b]["region"] as Rect2i).size.y
			return ha > hb if ha != hb else a < b
	)
	var coins: Dictionary = {}
	var x: int = 0
	var y: int = 0
	var rangee: int = 0
	for cle: String in ordre:
		var taille: Vector2i = (uniques[cle]["region"] as Rect2i).size
		if taille.x + 2 * MARGE > largeur:
			return null
		if x + taille.x + 2 * MARGE > largeur:
			x = 0
			y += rangee
			rangee = 0
		coins[cle] = Vector2i(x + MARGE, y + MARGE)
		x += taille.x + 2 * MARGE
		rangee = maxi(rangee, taille.y + 2 * MARGE)
	var hauteur: int = y + rangee
	if hauteur > cote_max or hauteur <= 0:
		return null
	var pixels := Image.create(largeur, hauteur, false, Image.FORMAT_RGBA8)
	var feuilles: Dictionary = {}
	var atlas := AtlasUnites.new()
	for cle: String in ordre:
		var demande: Dictionary = uniques[cle]
		var chemin: String = demande["feuille"]
		if not feuilles.has(chemin):
			var source := load(chemin) as Texture2D
			var image: Image = source.get_image() if source != null else null
			if image != null:
				image.convert(Image.FORMAT_RGBA8)
			feuilles[chemin] = image
		var feuille: Image = feuilles[chemin]
		var region_source: Rect2i = demande["region"]
		if feuille == null or not Rect2i(Vector2i.ZERO, feuille.get_size()).encloses(region_source):
			continue
		var coin: Vector2i = coins[cle]
		pixels.blit_rect(feuille, region_source, coin)
		atlas._places[cle] = Rect2(Vector2(coin), Vector2(region_source.size))
	atlas.texture = ImageTexture.create_from_image(pixels)
	return atlas


## Toutes les entités lisent leurs images dans un seul atlas : des sprites voisins dans l'ordre de
## tri en profondeur ont alors la même texture et le moteur les dessine d'un trait. Seules les
## images qu'une animation peut afficher y entrent. `regions` (région affichée de chaque image, par
## entité) est réécrit pour pointer dans l'atlas, `regions_feuille` en garde la copie dans la
## feuille d'origine et `textures` reçoit la texture de chaque entité. Si l'atlas ne tient pas dans
## la taille de texture permise, chaque entité garde sa feuille et `null` est rendu. `annexes` :
## d'autres images (`ImagesAnnexes.demandes`) qui partagent la même texture sans être des entités.
static func regrouper(
	entrees: Array[Dictionary],
	colonnes: PackedInt32Array,
	noms_animations: Array[String],
	regions: Array[PackedFloat32Array],
	regions_feuille: Array[PackedFloat32Array],
	textures: Array[Texture2D],
	annexes: Array[Dictionary] = []
) -> AtlasUnites:
	# Un tableau compact se passe par référence : chaque copie est faite à part.
	regions_feuille.clear()
	for r: PackedFloat32Array in regions:
		regions_feuille.append(r.duplicate())
	var images: Array[PackedInt32Array] = []
	var demandes: Array[Dictionary] = []
	for f: int in entrees.size():
		images.append(images_affichables(entrees[f], colonnes[f], noms_animations))
		for image: int in images[f]:
			var source := Rect2i(region_dans(regions_feuille, f, image))
			demandes.append({"feuille": String(entrees[f]["feuille"]), "region": source})
	demandes.append_array(annexes)
	var atlas := obtenir(demandes)
	for f: int in entrees.size():
		var feuille: String = entrees[f]["feuille"]
		if atlas == null:
			textures[f] = load(feuille) as Texture2D
			continue
		textures[f] = atlas.texture
		var r: PackedFloat32Array = regions[f]
		for image: int in images[f]:
			var place: Rect2 = atlas.region(feuille, Rect2i(region_dans(regions_feuille, f, image)))
			r[image * 4] = place.position.x
			r[image * 4 + 1] = place.position.y
		regions[f] = r
	return atlas


## Région de l'image `image` de l'entité `entite` dans `regions` (quatre flottants par image).
static func region_dans(regions: Array[PackedFloat32Array], entite: int, image: int) -> Rect2:
	var r: PackedFloat32Array = regions[entite]
	return Rect2(r[image * 4], r[image * 4 + 1], r[image * 4 + 2], r[image * 4 + 3])


## Les images de la feuille d'une entité qu'une de ses animations peut afficher.
static func images_affichables(
	entree: Dictionary, colonnes: int, noms_animations: Array[String]
) -> PackedInt32Array:
	var sortie := PackedInt32Array()
	for nom: String in noms_animations:
		var anim: Vector2i = entree[nom]
		for k: int in anim.y:
			var image: int = anim.x * colonnes + k
			if not sortie.has(image):
				sortie.append(image)
	return sortie
