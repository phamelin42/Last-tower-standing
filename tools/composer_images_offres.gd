extends SceneTree
## Compose les cases des offres de la boutique : l'icône d'un pack peint, lissée et non
## pixelisée (ramenée à la teinte du type de dégâts pour Painterly et DustyChest), posée sur une
## case carrée de 128 px au fond en dégradé radial de la couleur de l'offre, au cadre biseauté
## sombre et à l'ombre portée (allure de l'essai validé par Phil). La
## correspondance est dans `visuels/images_offres.gd`. Aucune source de hasard : la même exécution
## sort toujours les mêmes octets.
##   godot --headless --path . --script res://tools/composer_images_offres.gd
##     [-- --sortie <dossier>]

const TAILLE: int = 128
## Plus grand côté du contenu visible de l'icône : environ 78 % de la case.
const TAILLE_ICONE: int = 100
const SEUIL_CONTENU: float = 0.35
const SORTIE_DEFAUT := "res://assets/icones/cases"

const ENCRE := Color("161c2e")
const RAYON_EXTERIEUR: float = 6.0
const BORD: float = 4.0
const BISEAU: float = 2.0
const OMBRE_DECALAGE := Vector2i(3, 4)
const OMBRE_OPACITE: float = 0.55
## Une icône « cadrée » (DustyChest) est rognée de son propre biseau puis posée telle quelle.
const ROGNE_CADRE: float = 0.07
const TAILLE_CADRE: int = 108
const RAYON_CADRE: float = 5.0
## En dessous de cette saturation, un pixel est un gris (acier, cadre) : la teinte n'y touche pas.
## Les icônes lumineuses (Painterly : lueurs sur fond transparent) se posent sur un fond assombri.
const FOND_SOMBRE: float = 0.55
const SATURATION_MIN_TEINTE: float = 0.2


func _initialize() -> void:
	quit(_lancer(OS.get_cmdline_user_args()))


func _lancer(args: PackedStringArray) -> int:
	var sortie: String = ProjectSettings.globalize_path(SORTIE_DEFAUT)
	var i: int = 0
	while i < args.size():
		if args[i] == "--sortie" and i + 1 < args.size():
			sortie = args[i + 1]
			i += 2
		else:
			printerr("Argument inconnu : %s" % args[i])
			return 1
	DirAccess.make_dir_recursive_absolute(sortie)
	var fonds: Dictionary = {}
	var icones: Dictionary = {}
	for id: String in ImagesOffres.ids():
		var e: Dictionary = ImagesOffres.entree(id)
		var couleur: String = e["couleur"]
		var icone: String = e["icone"]
		var groupe: Dictionary = ImagesOffres.couleurs()[couleur]
		var sombre: bool = _est_sombre(icone)
		var cle_fond: String = couleur + ("|sombre" if sombre else "")
		if not fonds.has(cle_fond):
			var centre := Color(groupe["centre"])
			var bord := Color(groupe["bord"])
			if sombre:
				centre = centre.lerp(Color.BLACK, FOND_SOMBRE)
				bord = bord.lerp(Color.BLACK, FOND_SOMBRE)
			fonds[cle_fond] = _fond([centre, bord])
		var cle: String = "%s|%s" % [icone, couleur]
		if not icones.has(cle):
			var charge: Image = _icone(icone, groupe.get("teinte"))
			if charge == null:
				printerr("Icône illisible : %s" % icone)
				return 1
			icones[cle] = charge
		var img: Image = (fonds[cle_fond] as Image).duplicate()
		if _est_cadree(icone):
			_poser_cadre(img, icones[cle])
		else:
			_poser_icone(img, icones[cle])
		var erreur: int = img.save_png(sortie.path_join(id + ".png"))
		if erreur != OK:
			printerr("Écriture impossible : %s (%d)" % [id, erreur])
			return 1
	print("Cases écrites : %s" % sortie)
	return 0


func _est_cadree(nom: String) -> bool:
	var pack: Dictionary = ImagesOffres.packs().get(nom.get_slice("/", 0), {})
	return bool(pack.get("cadre", false))


func _est_sombre(nom: String) -> bool:
	var pack: Dictionary = ImagesOffres.packs().get(nom.get_slice("/", 0), {})
	return bool(pack.get("fond_sombre", false))


func _est_teintee(nom: String) -> bool:
	var pack: Dictionary = ImagesOffres.packs().get(nom.get_slice("/", 0), {})
	return bool(pack.get("teinter", false))


## Ramène la teinte des pixels colorés vers `degres` (type de dégâts) ; gris et lumière gardés.
func _teinter(img: Image, degres: float) -> void:
	var h: float = degres / 360.0
	for y: int in img.get_height():
		for x: int in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.0 and c.s > SATURATION_MIN_TEINTE:
				img.set_pixel(x, y, Color.from_hsv(h, c.s, c.v, c.a))


func _icone(nom: String, teinte: Variant) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(ImagesOffres.chemin_icone(nom)))
	if img == null:
		return null
	img.convert(Image.FORMAT_RGBA8)
	if teinte != null and _est_teintee(nom):
		_teinter(img, float(teinte))
	if _est_cadree(nom):
		return _rogner_cadre(img)
	# Recadrage sur les pixels visibles : les icônes laissent de grandes marges transparentes.
	var haut: int = img.get_height()
	var bas: int = -1
	var gauche: int = img.get_width()
	var droite: int = -1
	for y: int in img.get_height():
		for x: int in img.get_width():
			if img.get_pixel(x, y).a > SEUIL_CONTENU:
				haut = mini(haut, y)
				bas = maxi(bas, y)
				gauche = mini(gauche, x)
				droite = maxi(droite, x)
	if bas < 0:
		return null
	var contenu: Image = img.get_region(Rect2i(gauche, haut, droite - gauche + 1, bas - haut + 1))
	var echelle: float = (
		float(TAILLE_ICONE) / float(maxi(contenu.get_width(), contenu.get_height()))
	)
	contenu.resize(
		maxi(1, roundi(contenu.get_width() * echelle)),
		maxi(1, roundi(contenu.get_height() * echelle)),
		Image.INTERPOLATE_LANCZOS
	)
	return contenu


## Intérieur d'une icône cadrée, sans son biseau, à la taille de la case.
func _rogner_cadre(img: Image) -> Image:
	var marge: int = roundi(img.get_width() * ROGNE_CADRE)
	var dedans: Image = img.get_region(
		Rect2i(marge, marge, img.get_width() - 2 * marge, img.get_height() - 2 * marge)
	)
	dedans.resize(TAILLE_CADRE, TAILLE_CADRE, Image.INTERPOLATE_LANCZOS)
	for y: int in TAILLE_CADRE:
		for x: int in TAILLE_CADRE:
			var d: float = _distance_boite(Vector2(x + 0.5, y + 0.5), RAYON_CADRE)
			var c: Color = dedans.get_pixel(x, y)
			c.a = clampf(0.5 - d, 0.0, 1.0)
			dedans.set_pixel(x, y, c)
	return dedans


func _distance_boite(p: Vector2, rayon: float) -> float:
	var demi: float = TAILLE_CADRE / 2.0
	var q: Vector2 = (p - Vector2(demi, demi)).abs() - Vector2(demi - rayon, demi - rayon)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - rayon


## Icône cadrée : posée au centre de la case, sans ombre ni recadrage, filet sombre autour.
func _poser_cadre(case_img: Image, icone: Image) -> void:
	var origine := Vector2i((TAILLE - TAILLE_CADRE) / 2, (TAILLE - TAILLE_CADRE) / 2)
	var plein := Rect2i(Vector2i.ZERO, icone.get_size())
	var filet: Image = icone.duplicate()
	for y: int in filet.get_height():
		for x: int in filet.get_width():
			filet.set_pixel(x, y, Color(ENCRE, filet.get_pixel(x, y).a))
	case_img.blend_rect(filet, plein, origine + Vector2i(1, 1))
	case_img.blend_rect(icone, plein, origine)


## Icône centrée, précédée de son ombre portée (sa silhouette en encre, décalée).
func _poser_icone(case_img: Image, icone: Image) -> void:
	var taille: Vector2i = icone.get_size()
	var origine := Vector2i((TAILLE - taille.x) / 2, (TAILLE - taille.y) / 2 - 2)
	var ombre: Image = icone.duplicate()
	for y: int in ombre.get_height():
		for x: int in ombre.get_width():
			var a: float = ombre.get_pixel(x, y).a * OMBRE_OPACITE
			ombre.set_pixel(x, y, Color(ENCRE, a))
	var plein := Rect2i(Vector2i.ZERO, taille)
	case_img.blend_rect(ombre, plein, origine + OMBRE_DECALAGE)
	case_img.blend_rect(icone, plein, origine)


## Distance signée au rectangle arrondi [marge, TAILLE - marge] : négative dedans.
func _distance(p: Vector2, marge: float, rayon: float) -> float:
	var demi: float = TAILLE / 2.0 - marge
	var q: Vector2 = (
		(p - Vector2(TAILLE / 2.0, TAILLE / 2.0)).abs() - Vector2(demi - rayon, demi - rayon)
	)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - rayon


func _fond(couleurs: Array) -> Image:
	var centre: Color = couleurs[0]
	var bord: Color = couleurs[1]
	var img := Image.create(TAILLE, TAILLE, false, Image.FORMAT_RGBA8)
	var interieur: float = TAILLE - 2.0 * BORD
	var foyer := Vector2(BORD + 0.4 * interieur, BORD + 0.35 * interieur)
	var rayon_degrade: float = 0.85 * interieur
	for y: int in TAILLE:
		for x: int in TAILLE:
			var p := Vector2(x + 0.5, y + 0.5)
			var couverture: float = clampf(0.5 - _distance(p, 0.0, RAYON_EXTERIEUR), 0.0, 1.0)
			if couverture <= 0.0:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			var dans: float = clampf(0.5 - _distance(p, BORD, 2.0), 0.0, 1.0)
			var t: float = clampf(p.distance_to(foyer) / rayon_degrade, 0.0, 1.0)
			var c: Color = centre.lerp(bord, t)
			var v: float = clampf((p.y - BORD) / interieur, 0.0, 1.0)
			if v < 0.5:
				c = c.lerp(Color.WHITE, 0.18 * (1.0 - v * 2.0))
			else:
				c = c.lerp(Color.BLACK, 0.25 * (v - 0.5) * 2.0)
			var d: float = _distance(p, BORD, 2.0)
			if d > -BISEAU:
				var clair: bool = p.x < TAILLE / 2.0 and p.y < TAILLE / 2.0
				if p.x > TAILLE - BORD - BISEAU or p.y > TAILLE - BORD - BISEAU:
					clair = false
				elif p.x < BORD + BISEAU or p.y < BORD + BISEAU:
					clair = true
				c = c.lerp(Color.WHITE if clair else Color.BLACK, 0.45)
			c = ENCRE.lerp(c, dans)
			c.a = couverture
			img.set_pixel(x, y, c)
	return img
