class_name ImagesAnnexes
extends RefCounted
## Les images d'unités qui ne vivent pas dans le pool d'ennemis (alliés, crânes, accessoire du
## troupeau, flamme du boss) entrent dans l'atlas des ennemis (T10.9, suite de P4) : ces sprites
## sont triés en profondeur avec eux, et une texture de plus coupe le regroupement du moteur. Cette
## classe dit quelles images demander à l'atlas et comment les relire ; la géométrie vient des
## données de `Apparence` et de `PlanchesEffets`, aucune n'est écrite ici. Un sprite dont une
## image manque dans l'atlas garde sa feuille d'origine.

## Les deux animations d'un allié (voir `Allies2D.afficher`).
const ANIMATIONS_ALLIES: Array[String] = ["repos", "course"]


## Toutes les images à ajouter à l'atlas : `{feuille, region}`, la région dans la feuille.
## `entrees` : les entrées des entités d'ennemis, dont certaines portent un accessoire.
static func demandes(entrees: Array[Dictionary]) -> Array[Dictionary]:
	var sortie: Array[Dictionary] = []
	var feuille_mort: String = String(Apparence.mort["feuille"])
	for r: Rect2 in geometrie_mort()["regions"]:
		sortie.append({"feuille": feuille_mort, "region": Rect2i(r)})
	for modele: String in Apparence.allies:
		var entree: Dictionary = Apparence.entree_allie(modele)
		var regions: PackedFloat32Array = geometrie_allie(entree)["regions"]
		for image: int in images_allie(entree):
			sortie.append({"feuille": String(entree["feuille"]), "region": _lire(regions, image)})
	for entree: Dictionary in entrees:
		if entree.has("accessoire"):
			var feuille: String = (entree["accessoire"] as Dictionary)["feuille"]
			sortie.append({"feuille": feuille, "region": Rect2i(Vector2i.ZERO, _taille(feuille))})
	var feu: String = PlanchesEffets.chemin_pack("feu")
	for case_feu: Rect2i in cases_flamme():
		sortie.append({"feuille": feu, "region": case_feu})
	return sortie


## Région et décalage de chaque image du crâne, dans sa feuille.
static func geometrie_mort() -> Dictionary:
	var mort: Dictionary = Apparence.mort
	var regions: Array[Rect2] = []
	var decalages := PackedVector2Array()
	for image: int in int(mort["images"]):
		var p: Dictionary = Apparence.placement(
			String(mort["cle_boites"]),
			image,
			mort["case"],
			int(mort["colonnes"]),
			float(mort["pieds"]),
			true
		)
		regions.append(p["region"])
		decalages.append(p["offset"])
	return {"regions": regions, "decalages": decalages}


## Régions (quatre flottants par image) et décalages (deux) de toutes les images de la feuille
## d'un allié, dans cette feuille.
static func geometrie_allie(entree: Dictionary) -> Dictionary:
	var regions := PackedFloat32Array()
	var decalages := PackedFloat32Array()
	var case_px: Vector2i = entree["case"]
	var colonnes: int = entree["colonnes"]
	for image: int in colonnes * int(entree["lignes"]):
		var p: Dictionary = Apparence.placement(
			String(entree["cle_boites"]), image, case_px, colonnes, float(entree["pieds"]), true
		)
		var r: Rect2 = p["region"]
		var d: Vector2 = p["offset"]
		regions.append_array([r.position.x, r.position.y, r.size.x, r.size.y])
		decalages.append_array([d.x, d.y])
	return {"regions": regions, "decalages": decalages}


## Les images qu'un allié peut afficher (repos et course).
static func images_allie(entree: Dictionary) -> PackedInt32Array:
	return AtlasUnites.images_affichables(entree, int(entree["colonnes"]), ANIMATIONS_ALLIES)


## Les cases (dans la feuille du pack) des images de la flamme du boss.
static func cases_flamme() -> Array[Rect2i]:
	var feu: Dictionary = PlanchesEffets.pack("feu")
	var case_px: Vector2i = feu["case"]
	var cases: Array[Rect2i] = []
	for image: int in int(feu["images"]):
		cases.append(Rect2i(image * case_px.x, 0, case_px.x, case_px.y))
	return cases


## `regions` d'un allié relues dans l'atlas ; vide si l'atlas manque une image affichable.
static func regions_allie_dans(
	atlas: AtlasUnites, entree: Dictionary, regions: PackedFloat32Array
) -> PackedFloat32Array:
	var sortie: PackedFloat32Array = regions.duplicate()
	var feuille: String = entree["feuille"]
	for image: int in images_allie(entree):
		var place: Rect2 = atlas.region(feuille, _lire(regions, image))
		if place.size == Vector2.ZERO:
			return PackedFloat32Array()
		sortie[image * 4] = place.position.x
		sortie[image * 4 + 1] = place.position.y
	return sortie


## Les régions `sources` de `feuille` relues dans l'atlas ; vide si l'atlas en manque une (ou
## n'existe pas).
static func regions_dans(
	atlas: AtlasUnites, feuille: String, sources: Array[Rect2]
) -> Array[Rect2]:
	var sortie: Array[Rect2] = []
	if atlas == null:
		return sortie
	for source: Rect2 in sources:
		var place: Rect2 = atlas.region(feuille, Rect2i(source))
		if place.size == Vector2.ZERO:
			return []
		sortie.append(place)
	return sortie


## L'accessoire d'un ennemi (`entree["accessoire"]`) : toute sa feuille, lue dans l'atlas si elle y
## est.
static func creer_accessoire(accessoire: Dictionary, atlas: AtlasUnites) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = "Accessoire"
	var feuille: String = accessoire["feuille"]
	var place: Array[Rect2] = regions_dans(
		atlas, feuille, [Rect2(Vector2.ZERO, Vector2(_taille(feuille)))] as Array[Rect2]
	)
	if place.is_empty():
		sprite.texture = load(feuille) as Texture2D
	else:
		sprite.texture = atlas.texture
		sprite.region_enabled = true
		sprite.region_rect = place[0]
	sprite.position = accessoire["decalage"]
	sprite.scale = Vector2.ONE * float(accessoire["echelle"])
	return sprite


static func _lire(regions: PackedFloat32Array, image: int) -> Rect2i:
	return Rect2i(
		int(regions[image * 4]),
		int(regions[image * 4 + 1]),
		int(regions[image * 4 + 2]),
		int(regions[image * 4 + 3])
	)


static func _taille(feuille: String) -> Vector2i:
	var texture := load(feuille) as Texture2D
	return Vector2i(texture.get_size()) if texture != null else Vector2i.ZERO
