class_name FichesOffres
extends RefCounted
## Ce que la boutique lit des données d'une offre : sa fiche, sa catégorie, le niveau et les dégâts
## d'une arme portée, et le texte de son infobulle. Sans aucun nœud : `BoutiqueUi` en tient une.

var _donnees: Donnees = null


func _init(donnees: Donnees = null) -> void:
	_donnees = donnees


func entree(id: String, genre: int) -> Dictionary:
	if _donnees == null:
		return {}
	var table: Dictionary = _donnees.armes if genre == Types.Genre.ARME else _donnees.ameliorations
	return table.get(id, {})


## Nom, ligne d'effet complète (type compris) puis phrase d'ambiance : tout ce qu'on lit sur la
## carte, pour les endroits où l'offre n'a pas de carte.
func infobulle(fiche: Dictionary, genre: int) -> String:
	var morceaux := PackedStringArray()
	morceaux.append(NomsOffres.nom(str(fiche.get("id", ""))))
	var mot := CategorieOffre.mot(categorie(str(fiche.get("id", "")), genre))
	if not mot.is_empty():
		morceaux.append(mot)
	if genre == Types.Genre.ARME:
		var reperes := ReperesArme.texte_court(fiche)
		if not reperes.is_empty():
			morceaux.append(reperes)
	var effet := DescriptionOffre.ligne_effet(fiche, genre, _donnees)
	if not effet.is_empty():
		morceaux.append(effet)
	var efficacite := DescriptionOffre.efficacite(fiche, _donnees)
	if not efficacite.is_empty():
		morceaux.append(efficacite)
	morceaux.append(NomsOffres.description(str(fiche.get("id", ""))))
	return "\n".join(morceaux)


## Catégorie d'une offre d'après les données ; à défaut (identifiant inconnu), celle de son genre.
## -1 si rien ne la dit : le repère disparaît, jamais d'exception.
func categorie(id: String, genre: int) -> int:
	var trouvee := _donnees.categorie_de(id) if _donnees != null else -1
	if trouvee >= 0:
		return trouvee
	if genre == Types.Genre.ARME:
		return Types.Categorie.ARME
	if genre == Types.Genre.AMELIORATION:
		return Types.Categorie.AMELIORATION
	return -1


## Niveau de l'arme `id` dans la vue (0 si elle n'est pas portée).
static func niveau_dans(vue: VueArene, id: String) -> int:
	for arme: Dictionary in vue.armes:
		if str(arme["id"]) == id:
			return int(arme.get("niveau", 1))
	return 0


## Dégâts de l'arme au niveau `niveau` : sa base plus `niveaux.gain_degats` par niveau au-dessus
## du premier (la même formule que la simulation, lue dans les mêmes données).
func degats_au_niveau(id: String, niveau: int) -> float:
	if _donnees == null or not _donnees.armes.has(id):
		return 0.0
	var base := float((_donnees.armes[id] as Dictionary)["degats"])
	var gain := float((_donnees.partie["niveaux"] as Dictionary)["gain_degats"])
	return base * (1.0 + gain * float(maxi(niveau - 1, 0)))
