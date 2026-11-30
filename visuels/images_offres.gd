class_name ImagesOffres
extends RefCounted
## Correspondance offre → objet dessiné sur une case, lue dans `data/images_offres.json` (changer
## une icône ou une couleur ne touche pas au code). Chaque offre a une icône `pack/nom` et un
## groupe de couleur : le type de dégâts pour une arme et pour un bonus de ce type, la famille pour
## les autres améliorations. Les cases sont composées par `tools/composer_images_offres.gd` dans
## `assets/icones/cases/<id>.png`.
##
## Direction artistique (S26, Phil, 27/11/2026) : chaque type de dégâts a sa teinte, et les icônes
## des packs Painterly et DustyChest y sont ramenées (voir `docs/direction-artistique-offres.md`) :
## tranchant rouge, perçant azur, magique violet, siège orange (explosions), chaos vert. La
## couleur ne porte jamais seule l'information : le texte de la carte dit aussi le type. Deux
## offres n'ont jamais à la fois la même icône et la même couleur (test).

const DOSSIER_CASES := "res://assets/icones/cases/"
const FICHIER := "res://data/images_offres.json"

static var _table: Dictionary = {}


## Table complète (`packs`, `couleurs`, `offres`), lue une fois.
static func table() -> Dictionary:
	if _table.is_empty():
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(FICHIER)) == OK and json.data is Dictionary:
			_table = json.data
	return _table


## Tous les identifiants d'offre de la table, dans l'ordre de déclaration.
static func ids() -> PackedStringArray:
	var liste: PackedStringArray = []
	var offres: Dictionary = table().get("offres", {})
	for id: Variant in offres:
		liste.append(String(id))
	return liste


## `{icone, couleur}` de l'offre, ou un dictionnaire vide si elle est inconnue.
static func entree(id: String) -> Dictionary:
	var offres: Dictionary = table().get("offres", {})
	if not offres.has(id):
		return {}
	return offres[id]


## Groupes de couleur : `{nom: {centre, bord, teinte}}` (`teinte` en degrés, ou null).
static func couleurs() -> Dictionary:
	return table().get("couleurs", {})


## Packs d'icônes : `{nom: {dossier, teinter, cadre}}`.
static func packs() -> Dictionary:
	return table().get("packs", {})


## `pack/nom` désigne `<dossier du pack>/<nom>.png`, ou "" si le pack est inconnu.
static func chemin_icone(icone: String) -> String:
	var morceaux: PackedStringArray = icone.split("/", true, 1)
	var pack: Dictionary = packs().get(morceaux[0], {})
	if morceaux.size() < 2 or pack.is_empty():
		return ""
	return String(pack["dossier"]) + morceaux[1] + ".png"


static func chemin_case(id: String) -> String:
	return DOSSIER_CASES + id + ".png"
