class_name TexturesProcedurales
extends RefCounted
## Les trois petites textures que les attaques élémentaires fabriquent au lieu de les charger : un
## anneau blanc fin, un carré blanc de particule et le dégradé qui l'éteint. Blanches, elles se
## teintent par `modulate` ou par la couleur de la particule ; une seule copie par processus.

const EPAISSEUR_ANNEAU: int = 4
const COTE_ANNEAU: int = 128
const COTE_CARRE: int = 4

static var _anneau: Texture2D = null
static var _carre: Texture2D = null
static var _degrade: Gradient = null


## Un anneau blanc fin (`modulate` le teinte), de 128 px.
static func anneau() -> Texture2D:
	if _anneau == null:
		var image := Image.create(COTE_ANNEAU, COTE_ANNEAU, false, Image.FORMAT_RGBA8)
		var centre := Vector2(COTE_ANNEAU, COTE_ANNEAU) * 0.5
		var exterieur: float = COTE_ANNEAU * 0.5
		for y: int in COTE_ANNEAU:
			for x: int in COTE_ANNEAU:
				var d: float = (Vector2(x + 0.5, y + 0.5) - centre).length()
				if d <= exterieur and d >= exterieur - EPAISSEUR_ANNEAU:
					image.set_pixel(x, y, Color.WHITE)
		_anneau = ImageTexture.create_from_image(image)
	return _anneau


static func carre() -> Texture2D:
	if _carre == null:
		var image := Image.create(COTE_CARRE, COTE_CARRE, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_carre = ImageTexture.create_from_image(image)
	return _carre


static func degrade_fondu() -> Gradient:
	if _degrade == null:
		_degrade = Gradient.new()
		_degrade.set_color(0, Color.WHITE)
		_degrade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	return _degrade
