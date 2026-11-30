extends CasDeTest
## Toutes les familles d'ennemis, le convoi et le boss lisent leurs images dans une seule texture
## (atlas) : des sprites voisins dans l'ordre de tri en profondeur la partagent et le moteur les
## dessine d'un trait, au lieu d'un draw call par ennemi dès que deux familles alternent (P4 de la
## revue de performance : 24 draw calls à 700 ennemis d'une famille, 747 avec 8 familles). L'image
## affichée doit rester celle de la feuille, au pixel près. La CI n'a pas de moteur de rendu,
## donc pas de compte de draw calls : le gain se garde par la structure.

const SCENE := "res://scenes/arene_2d.tscn"
const RACINE_TEST := "res://assets/tiny_swords/"

var _arene: Arene2D = null
var _donnees: Donnees = null


func avant_chaque() -> void:
	_donnees = Donnees.charger()
	_arene = (load(SCENE) as PackedScene).instantiate() as Arene2D
	arbre.root.add_child(_arene)
	_arene.reinitialiser()


func apres_chaque() -> void:
	if is_instance_valid(_arene):
		_arene.get_parent().remove_child(_arene)
		_arene.free()
	_arene = null


func _vue_toutes_entites() -> VueArene:
	var vue := VueArene.new()
	vue.tick = 1
	for entite: int in _donnees.familles.size() + 2:
		vue.ennemis_id.append(entite + 1)
		vue.ennemis_pos.append(Vector2(100.0 + float(entite) * 30.0, -200.0))
		vue.ennemis_famille.append(entite)
	return vue


func test_toutes_les_entites_partagent_une_seule_texture() -> void:
	_arene.afficher(_vue_toutes_entites(), 1.0)
	var textures: Dictionary = {}
	for entite: int in _donnees.familles.size() + 2:
		var sprite := _arene.sprite_instance(entite, 0)
		verifier_non_nul(sprite, "entité %d : un sprite" % entite)
		if sprite != null:
			textures[sprite.texture] = true
	verifier_egal(textures.size(), 1, "textures distinctes pour 24 familles, convoi et boss")


func test_chaque_image_atteignable_est_celle_de_la_feuille_au_pixel_pres() -> void:
	var ids: PackedStringArray = Apparence.ids_entites(_donnees)
	var feuilles: Dictionary = {}
	for entite: int in ids.size():
		var e: Dictionary = Apparence.entree(ids[entite])
		var chemin: String = e["feuille"]
		if not feuilles.has(chemin):
			var image: Image = (load(chemin) as Texture2D).get_image()
			image.convert(Image.FORMAT_RGBA8)
			feuilles[chemin] = image
		var atlas: Image = _arene.atlas_unites().texture.get_image()
		atlas.convert(Image.FORMAT_RGBA8)
		for nom: String in Arene2D.NOMS_ANIMATIONS:
			var anim: Vector2i = e[nom]
			for k: int in anim.y:
				var image_id: int = anim.x * int(e["colonnes"]) + k
				var dans_atlas: Rect2i = Rect2i(_arene.region_atlas(entite, image_id))
				var dans_feuille: Rect2i = Rect2i(_arene.region_feuille(entite, image_id))
				verifier_egal(
					dans_atlas.size, dans_feuille.size, "%s %d : taille" % [ids[entite], image_id]
				)
				verifier(
					(
						atlas.get_region(dans_atlas).get_data()
						== (feuilles[chemin] as Image).get_region(dans_feuille).get_data()
					),
					"%s image %d : pixels de la feuille" % [ids[entite], image_id]
				)
