class_name NomsEnnemis
extends RefCounted
## Le nom d'une famille d'ennemis, du convoi et du boss : des textes visibles, donc dans
## `i18n/textes_ennemis.csv` (S13), pas dans `data/ennemis.json`. Les clés se dérivent des ids
## (une famille a l'id `<modèle>_<palier>`).


static func cle_famille(id: String) -> String:
	return "FAMILLE_" + id.to_upper()


static func cle_convoi(id: String) -> String:
	return "CONVOI_" + id.to_upper()


static func cle_boss(id: String) -> String:
	return "BOSS_" + id.to_upper()


static func famille(id: String) -> String:
	return TranslationServer.translate(cle_famille(id))


static func convoi(id: String) -> String:
	return TranslationServer.translate(cle_convoi(id))


static func boss(id: String) -> String:
	return TranslationServer.translate(cle_boss(id))
