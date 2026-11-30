extends CasDeTest
## L'atlas des unités (P4 de la revue de performance) : les images d'ennemis se recopient dans une
## seule texture pour que des sprites voisins dans l'ordre de tri en profondeur la partagent (un
## draw call par ennemi dès que deux familles alternent, sinon). Il doit rendre exactement les
## pixels des feuilles d'origine, ne rien laisser déborder d'une case et refuser de dépasser la
## taille de texture permise plutôt que de la tronquer.

const RACINE := "res://assets/tiny_swords/"
const FEUILLES: Array[String] = [
	"Factions/Knights/Troops/Warrior/Blue/Warrior_Blue.png",
	"Factions/Goblins/Troops/Torch/Red/Torch_Red.png",
	"Resources/Sheep/HappySheep_All.png",
]


func _image(feuille: String) -> Image:
	var image: Image = (load(RACINE + feuille) as Texture2D).get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image


## Toutes les régions recadrées des images de la feuille (celles qu'affiche l'arène).
func _demandes() -> Array[Dictionary]:
	var sortie: Array[Dictionary] = []
	var cles: Array[String] = ["warrior", "torch", "mouton"]
	var cases: Array[Vector2i] = [Vector2i(192, 192), Vector2i(192, 192), Vector2i(128, 128)]
	var colonnes: Array[int] = [6, 7, 8]
	var lignes: Array[int] = [8, 5, 2]
	for k: int in FEUILLES.size():
		for image: int in colonnes[k] * lignes[k]:
			var p: Dictionary = Apparence.placement(
				cles[k], image, cases[k], colonnes[k], 100.0, true
			)
			var region: Rect2 = p["region"]
			sortie.append({"feuille": RACINE + FEUILLES[k], "region": Rect2i(region)})
	return sortie


func test_chaque_image_est_recopiee_a_l_identique_dans_une_seule_texture() -> void:
	var demandes := _demandes()
	var atlas := AtlasUnites.obtenir(demandes)
	verifier_non_nul(atlas, "l'atlas tient dans la taille permise")
	if atlas == null:
		return
	var pixels: Image = atlas.texture.get_image()
	pixels.convert(Image.FORMAT_RGBA8)
	var sources: Dictionary = {}
	for d: Dictionary in demandes:
		var feuille: String = d["feuille"]
		if not sources.has(feuille):
			sources[feuille] = _image(feuille.trim_prefix(RACINE))
		var region: Rect2i = d["region"]
		var zone := Rect2i(atlas.region(feuille, region))
		verifier_egal(zone.size, region.size, "%s %s : même taille" % [feuille, region])
		verifier(Rect2i(Vector2i.ZERO, pixels.get_size()).encloses(zone), "dans l'atlas")
		var source: Image = sources[feuille]
		verifier(
			pixels.get_region(zone).get_data() == source.get_region(region).get_data(),
			"%s %s : pixels identiques" % [feuille.get_file(), region]
		)


func test_les_images_ne_se_chevauchent_pas_et_gardent_une_marge_transparente() -> void:
	var demandes := _demandes()
	var atlas := AtlasUnites.obtenir(demandes)
	verifier_non_nul(atlas, "atlas")
	if atlas == null:
		return
	var pixels: Image = atlas.texture.get_image()
	var zones: Array[Rect2i] = []
	for d: Dictionary in demandes:
		var zone := Rect2i(atlas.region(String(d["feuille"]), d["region"]))
		var marge := zone.grow(AtlasUnites.MARGE)
		for autre: Rect2i in zones:
			if autre != zone:
				verifier(not autre.intersects(zone), "deux images se chevauchent")
		# Un pixel de plus que la marge : jamais le bord d'une autre image.
		verifier(Rect2i(Vector2i.ZERO, pixels.get_size()).encloses(marge), "marge dans l'atlas")
		zones.append(zone)
	var perdus: int = 0
	for y: int in pixels.get_height():
		for x: int in pixels.get_width():
			if pixels.get_pixel(x, y).a <= 0.0:
				continue
			var dedans: bool = false
			for zone: Rect2i in zones:
				dedans = dedans or zone.has_point(Vector2i(x, y))
			if not dedans:
				perdus += 1
	verifier_egal(perdus, 0, "pixels opaques hors des images")


func test_une_image_demandee_plusieurs_fois_n_a_qu_une_place() -> void:
	var demandes := _demandes()
	var doubles: Array[Dictionary] = demandes.duplicate()
	doubles.append_array(demandes)
	var simple := AtlasUnites.obtenir(demandes)
	var double := AtlasUnites.obtenir(doubles)
	verifier_non_nul(simple, "atlas simple")
	verifier(simple == double, "le même atlas, construit une fois et partagé")


func test_un_atlas_plus_grand_que_la_taille_permise_est_refuse() -> void:
	verifier(AtlasUnites.obtenir(_demandes(), 256) == null, "refusé plutôt que tronqué")
	verifier(AtlasUnites.obtenir(_demandes(), 4096) != null, "accepté dans 4096")


func test_une_region_inconnue_n_a_pas_de_place() -> void:
	var atlas := AtlasUnites.obtenir(_demandes())
	verifier_non_nul(atlas, "atlas")
	if atlas != null:
		verifier_egal(atlas.region("res://absente.png", Rect2i(0, 0, 4, 4)), Rect2(), "inconnue")
