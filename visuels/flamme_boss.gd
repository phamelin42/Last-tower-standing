class_name FlammeBoss
extends Sprite2D
## Une flamme en boucle, posée derrière l'unité qui la porte (le boss). Elle s'anime seule.

## La flamme dépasse sous les pieds du boss, que son corps large cacherait sinon.
const DECALAGE_FLAMME: float = 10.0

## Mouvement réduit (D21) : la flamme se fige sur l'image fixe des données et son horloge s'arrête.
var mouvement_reduit: bool = false:
	set(valeur):
		if valeur == mouvement_reduit:
			return
		mouvement_reduit = valeur
		_poser()

var _temps: float = 0.0
## Région de chaque image dans l'atlas des ennemis ; vide : les images se lisent dans la feuille.
var _regions: Array[Rect2] = []


static func creer(atlas: AtlasUnites = null) -> FlammeBoss:
	var flamme := FlammeBoss.new()
	flamme.name = "Flamme"
	var feu: Dictionary = PlanchesEffets.pack("feu")
	var case_px: Vector2i = feu["case"]
	var feuille: String = PlanchesEffets.chemin_pack("feu")
	var cases: Array[Rect2] = []
	for case_feu: Rect2i in ImagesAnnexes.cases_flamme():
		cases.append(Rect2(case_feu))
	flamme._regions = ImagesAnnexes.regions_dans(atlas, feuille, cases)
	flamme.texture = atlas.texture if not flamme._regions.is_empty() else load(feuille) as Texture2D
	flamme.region_enabled = true
	flamme.region_rect = Rect2(0.0, 0.0, case_px.x, case_px.y)
	if not flamme._regions.is_empty():
		flamme.region_rect = flamme._regions[0]
	flamme.offset = Vector2(0.0, case_px.y * 0.5 - float(feu["pieds"]) + DECALAGE_FLAMME)
	flamme.show_behind_parent = true
	flamme.scale = Vector2.ONE * float(feu["echelle_boss"])
	return flamme


func _process(delta: float) -> void:
	if not mouvement_reduit:
		_temps += delta
	_poser()


func _poser() -> void:
	var feu: Dictionary = PlanchesEffets.pack("feu")
	var case_px: Vector2i = feu["case"]
	var image: int = PlanchesEffets.image_fixe("flamme_boss")
	if not mouvement_reduit:
		image = int(_temps * float(feu["images_par_seconde"])) % int(feu["images"])
	if _regions.is_empty():
		region_rect = Rect2(image * case_px.x, 0.0, case_px.x, case_px.y)
	else:
		region_rect = _regions[image]
