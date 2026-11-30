class_name TextesDefis
extends RefCounted
## Le nom et le texte d'un défi : des textes visibles, donc dans `i18n/textes_defis.csv` (S13), pas
## dans `data/defis.json` ni dans `progression/`, qui ne lisent aucun texte. Les clés se dérivent
## de l'id du défi.


static func cle_nom(id: String) -> String:
	return "DEFI_%s_NOM" % id.to_upper()


static func cle_texte(id: String) -> String:
	return "DEFI_%s_TEXTE" % id.to_upper()


## Nom du défi `id` ; « ? » pour un id inconnu ou sans texte (jamais la clé brute à l'écran).
static func nom(id: String) -> String:
	return _lire(cle_nom(id))


## Texte du défi `id` (ce qu'il faut faire) ; « ? » si l'id est inconnu.
static func texte(id: String) -> String:
	return _lire(cle_texte(id))


static func _lire(cle: String) -> String:
	var texte := TranslationServer.translate(cle)
	return "?" if texte == cle else texte
