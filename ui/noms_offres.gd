class_name NomsOffres
extends RefCounted
## Le nom d'une arme ou d'une amélioration : un texte visible, donc dans `i18n/textes_catalogue.csv`
## (S13), jamais dans `data/` ni dans `sim/`, qui ne lit aucun texte. La clé se dérive de l'id.


## `NOM_` puis l'id en majuscules (« lame_de_fil » → « NOM_LAME_DE_FIL »).
static func cle(id: String) -> String:
	return "NOM_" + id.to_upper()


## Nom traduit de l'offre `id` ; la clé elle-même si le nom manque (un test le refuse).
static func nom(id: String) -> String:
	return TranslationServer.translate(cle(id))


## `DESC_` puis l'id en majuscules : la phrase d'ambiance de l'offre.
static func cle_description(id: String) -> String:
	return "DESC_" + id.to_upper()


static func description(id: String) -> String:
	return TranslationServer.translate(cle_description(id))


## `UNITE_` puis l'id : le nom d'une unité alliée invoquée par une arme.
static func cle_unite(id: String) -> String:
	return "UNITE_" + id.to_upper()


static func unite(id: String) -> String:
	return TranslationServer.translate(cle_unite(id))
