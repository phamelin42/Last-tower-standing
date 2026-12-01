class_name MatriceEfficacite
extends RefCounted
## La matrice type de dégâts × armure de `data/efficacite.json`, écrite en clair pour les tests qui
## la figent (une table de référence unique, pas une règle recopiée dans chaque fichier). Calage sur
## la map (Phil, 01/12/2026) : elle remplace la variante F (#191). Normal ×2 contre moyenne, perçant
## ×2 contre légère, magique ×2 contre lourde, siège ×2 contre fortifiée (l'armure « héros » de la
## map), chaos et tout le reste à ×1, sans malus. Lignes : tranchant, perçant, magique, siège,
## chaos. Colonnes : légère, moyenne, lourde, fortifiée, aucune, boss.
const VALEURS: Array[Array] = [
	[1.0, 2.0, 1.0, 1.0, 1.0, 1.0],
	[2.0, 1.0, 1.0, 1.0, 1.0, 1.0],
	[1.0, 1.0, 2.0, 1.0, 1.0, 1.0],
	[1.0, 1.0, 1.0, 2.0, 1.0, 1.0],
	[1.0, 1.0, 1.0, 1.0, 1.0, 1.0],
]


static func attendu(type_degats: int, armure: int) -> float:
	return VALEURS[type_degats][armure]
