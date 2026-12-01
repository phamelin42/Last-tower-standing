extends CasDeTest
## Les alliés, les crânes, l'accessoire du troupeau et la flamme du boss lisent leurs images dans
## l'atlas des ennemis (T10.9, suite de P4) : une texture de plus dans l'ordre de tri en profondeur
## coupe le regroupement du moteur, donc ces sprites doivent partager la texture des ennemis. La CI
## n'a pas de moteur de rendu : le gain se garde par la structure, et l'image affichée par ses
## pixels, comparés à ceux des feuilles d'origine.

const SCENE := "res://scenes/arene_2d.tscn"

var _arene: Arene2D = null
var _donnees: Donnees = null
var _tick: int = 0


func avant_chaque() -> void:
	_donnees = Donnees.charger()
	_arene = (load(SCENE) as PackedScene).instantiate() as Arene2D
	arbre.root.add_child(_arene)
	_arene.reinitialiser()
	_tick = 0


func apres_chaque() -> void:
	if is_instance_valid(_arene):
		if _arene.get_parent() != null:
			_arene.get_parent().remove_child(_arene)
		_arene.free()
	_arene = null


## Un ennemi de chaque entité (donc le troupeau et le boss), deux alliés d'unités différentes, et
## un ennemi qui meurt dans la vue pour poser un crâne.
func _vue(avec_mort: bool = false) -> VueArene:
	var vue := VueArene.new()
	_tick += 1
	vue.tick = _tick
	var ids: PackedStringArray = Apparence.ids_entites(_donnees)
	for entite: int in ids.size():
		vue.ennemis_id.append(entite + 1)
		vue.ennemis_pos.append(Vector2(100.0 + float(entite) * 30.0, -200.0))
		vue.ennemis_famille.append(entite)
		vue.ennemis_pv.append(255)
		vue.ennemis_statuts.append(0)
	var allies: Array[Dictionary] = []
	for u: int in _donnees.ids_unites.size():
		allies.append({"id": 900 + u, "pos": Vector2(-150.0 - 40.0 * u, 60.0), "unite": u})
	vue.allies = allies
	if avec_mort:
		var ou := Vector2(-300.0, -100.0)
		vue.evenements = [
			{"k": "mort", "t": _tick, "de": ou, "vers": ou, "type_degats": 0, "rayon": 0.0}
		]
	return vue


func _atlas_image() -> Image:
	var image: Image = _arene.atlas_unites().texture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image


func _feuille(chemin: String) -> Image:
	var image: Image = (load(chemin) as Texture2D).get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image


## Les pixels que dessine `sprite` dans l'atlas (sa région affichée).
func _pixels(atlas: Image, sprite: Sprite2D) -> PackedByteArray:
	if sprite.region_rect.size.x <= 0.0 or sprite.region_rect.size.y <= 0.0:
		return PackedByteArray()
	return atlas.get_region(Rect2i(sprite.region_rect)).get_data()


func _entite_au_troupeau() -> int:
	var ids: PackedStringArray = Apparence.ids_entites(_donnees)
	for entite: int in ids.size():
		if Apparence.entree(ids[entite]).has("accessoire"):
			return entite
	return -1


func test_les_allies_partagent_la_texture_des_ennemis() -> void:
	_arene.afficher(_vue(), 1.0)
	var atlas: Texture2D = _arene.atlas_unites().texture
	verifier(_donnees.ids_unites.size() >= 2, "au moins deux unités dans les données")
	verifier_egal(_arene.nombre_allies_visibles(), _donnees.ids_unites.size())
	for u: int in _donnees.ids_unites.size():
		verifier(_arene.sprite_allie(u).texture == atlas, "allié %d : texture de l'atlas" % u)


func test_un_crane_partage_la_texture_des_ennemis() -> void:
	_arene.afficher(_vue(true), 1.0)
	verifier_egal(_arene.nombre_morts_visibles(), 1, "un crâne posé")
	verifier(
		_arene.sprite_mort(0).texture == _arene.atlas_unites().texture, "crâne : texture de l'atlas"
	)


func test_l_accessoire_du_troupeau_partage_la_texture_des_ennemis() -> void:
	var entite: int = _entite_au_troupeau()
	verifier(entite >= 0, "une entité porte un accessoire")
	_arene.afficher(_vue(), 1.0)
	var accessoire := _arene.sprite_instance(entite, 0).get_node("Accessoire") as Sprite2D
	verifier_non_nul(accessoire, "l'accessoire est affiché")
	verifier(accessoire.texture == _arene.atlas_unites().texture, "accessoire : atlas")


func test_la_flamme_du_boss_partage_la_texture_des_ennemis() -> void:
	_arene.afficher(_vue(), 1.0)
	var boss: Sprite2D = _arene.sprite_instance(Apparence.ids_entites(_donnees).size() - 1, 0)
	var flamme := boss.get_node("Flamme") as Sprite2D
	verifier_non_nul(flamme, "la flamme est affichée")
	verifier(flamme.texture == _arene.atlas_unites().texture, "flamme : texture de l'atlas")


func test_les_images_des_allies_sont_celles_de_leur_feuille_au_pixel_pres() -> void:
	var atlas: Image = _atlas_image()
	var temps: float = 1.0
	for u: int in _donnees.ids_unites.size():
		var fiche: Dictionary = _donnees.unites[_donnees.ids_unites[u]]
		var e: Dictionary = Apparence.entree_allie(String(fiche["modele"]))
		var feuille: Image = _feuille(String(e["feuille"]))
		# Toutes les images que l'allié peut montrer (repos et course), lues dans sa feuille.
		var attendues: Array[PackedByteArray] = []
		for nom: String in ["repos", "course"]:
			var anim: Vector2i = e[nom]
			for k: int in anim.y:
				var p: Dictionary = Apparence.placement(
					String(e["cle_boites"]),
					anim.x * int(e["colonnes"]) + k,
					e["case"],
					int(e["colonnes"]),
					float(e["pieds"]),
					true
				)
				attendues.append(feuille.get_region(Rect2i(p["region"])).get_data())
		var vues: int = 0
		for pas: int in 14:
			temps += 0.1
			_arene.afficher(_vue(), temps)
			var sprite: Sprite2D = _arene.sprite_allie(u)
			verifier(
				attendues.has(_pixels(atlas, sprite)),
				"allié %d, temps %.1f : une image de sa feuille" % [u, temps]
			)
			vues += 1
		verifier_egal(vues, 14)


func test_les_images_du_crane_sont_celles_de_sa_feuille_au_pixel_pres() -> void:
	var atlas: Image = _atlas_image()
	var mort: Dictionary = Apparence.mort
	var feuille: Image = _feuille(String(mort["feuille"]))
	var vues: Dictionary = {}
	_arene.afficher(_vue(true), 1.0)
	for pas: int in int(mort["images"]):
		_arene.afficher_courant(1.0 + (float(pas) + 0.5) / float(mort["images_par_seconde"]))
		if _arene.nombre_morts_visibles() == 0:
			continue
		var sprite: Sprite2D = _arene.sprite_mort(0)
		var trouve: bool = false
		for image: int in int(mort["images"]):
			var p: Dictionary = Apparence.placement(
				String(mort["cle_boites"]),
				image,
				mort["case"],
				int(mort["colonnes"]),
				float(mort["pieds"]),
				true
			)
			if _pixels(atlas, sprite) == feuille.get_region(Rect2i(p["region"])).get_data():
				trouve = true
				vues[image] = true
		verifier(trouve, "image %d du crâne : une image de sa feuille" % pas)
	verifier(vues.size() >= 10, "le crâne a joué ses images (%d vues)" % vues.size())


func test_l_accessoire_est_sa_feuille_entiere_au_pixel_pres() -> void:
	var entite: int = _entite_au_troupeau()
	_arene.afficher(_vue(), 1.0)
	var e: Dictionary = Apparence.entree(Apparence.ids_entites(_donnees)[entite])
	var feuille: Image = _feuille(String((e["accessoire"] as Dictionary)["feuille"]))
	var accessoire := _arene.sprite_instance(entite, 0).get_node("Accessoire") as Sprite2D
	verifier_egal(Vector2i(accessoire.region_rect.size), feuille.get_size(), "même taille")
	verifier(
		_pixels(_atlas_image(), accessoire) == feuille.get_data(),
		"pixels de la feuille de l'accessoire"
	)


func test_chaque_image_de_la_flamme_est_celle_du_pack_au_pixel_pres() -> void:
	var feu: Dictionary = PlanchesEffets.pack("feu")
	var case_px: Vector2i = feu["case"]
	var feuille: Image = _feuille(PlanchesEffets.chemin_pack("feu"))
	var atlas: Image = _atlas_image()
	_arene.afficher(_vue(), 1.0)
	var boss: Sprite2D = _arene.sprite_instance(Apparence.ids_entites(_donnees).size() - 1, 0)
	var flamme := boss.get_node("Flamme") as FlammeBoss
	var vues: Dictionary = {}
	for pas: int in 2 * int(feu["images"]):
		flamme._process(1.0 / float(feu["images_par_seconde"]))
		var trouve: bool = false
		for image: int in int(feu["images"]):
			var source := Rect2i(image * case_px.x, 0, case_px.x, case_px.y)
			if _pixels(atlas, flamme) == feuille.get_region(source).get_data():
				trouve = true
				vues[image] = true
		verifier(trouve, "pas %d : une image du pack" % pas)
	verifier_egal(vues.size(), int(feu["images"]), "toutes les images de la flamme ont joué")


func test_les_images_annexes_tiennent_dans_l_atlas_sans_depasser_la_taille_permise() -> void:
	var atlas: AtlasUnites = _arene.atlas_unites()
	verifier_non_nul(
		atlas, "l'atlas existe : les annexes ne le font pas dépasser la taille permise"
	)
	var taille: Vector2i = Vector2i(atlas.texture.get_size())
	verifier(taille.x <= AtlasUnites.COTE_MAX and taille.y <= AtlasUnites.COTE_MAX, str(taille))
	var entrees: Array[Dictionary] = []
	for id: String in Apparence.ids_entites(_donnees):
		entrees.append(Apparence.entree(id))
	var demandes: Array[Dictionary] = ImagesAnnexes.demandes(entrees)
	verifier(demandes.size() > 30, "des images annexes sont demandées (%d)" % demandes.size())
	for demande: Dictionary in demandes:
		var region: Rect2i = demande["region"]
		verifier_egal(
			Vector2i(atlas.region(String(demande["feuille"]), region).size),
			region.size,
			"%s %s : dans l'atlas" % [demande["feuille"], region]
		)
