class_name MatriceEfficacite
extends RefCounted
## La matrice type de dégâts × armure de `data/efficacite.json`, écrite en clair pour les tests qui
## la figent (une table de référence unique, pas une règle recopiée dans chaque fichier). Décision
## de Phil du 30/11/2026 (« Les armes doivent être équitables ») : les types sont équilibrés sur
## des ennemis qui marchent, mines, pièges et zones posées compris, pour que les cinq aient un DPS
## pondéré comparable (`test_equite_types_degats`). L'armure « aucune » et le boss restent à 1.
## Lignes : tranchant, perçant, magique, siège, chaos. Colonnes : légère, moyenne, lourde,
## fortifiée, aucune, boss.
const VALEURS: Array[Array] = [
	[0.95, 2.0, 0.95, 0.95, 1.0, 1.0],
	[2.0, 1.1, 1.1, 1.1, 1.0, 1.0],
	[0.9, 0.9, 2.0, 0.85, 1.0, 1.0],
	[0.85, 0.85, 0.85, 2.0, 1.0, 1.0],
	[1.4, 1.3, 1.25, 1.2, 1.0, 1.0],
]


static func attendu(type_degats: int, armure: int) -> float:
	return VALEURS[type_degats][armure]
