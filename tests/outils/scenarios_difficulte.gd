class_name ScenariosDifficulte
extends RefCounted
## Scénarios de difficulté à graine fixe (T12.11). Phil, 27/11/2026 : « Une partie gagnable est une
## partie où on trouve un peu toutes les bonnes armes et améliorations, il faut aussi trouver
## suffisamment d'améliorations d'income. » Plutôt qu'une médiane de graines, chaque scénario fixe
## une graine, un robot, la classe de tirage qu'elle donne (`QualiteTirage`) et l'issue attendue :
## un tirage chanceux gagne en `DUREE_BOSS_MAX_S` de combat, un tirage moyen atteint le boss sans
## le vaincre à temps, un tirage pauvre perd avant lui.
##
## Deux modes (`GARDE`) :
## - rapport (`false`) : les parties complètes vérifient seulement que chaque tirage est de la
##   classe annoncée (sinon le scénario est invalide) et impriment l'écart d'issue ;
## - garde (`true`) : l'issue attendue est aussi exigée. Activé à la clôture de T12.11 : les six
##   scénarios la tiennent. Les parties complètes (minutes) restent hors de la suite ordinaire.
const GARDE := true
## Vrai si `TOUS` peut être vide (graines pas encore choisies) ; `false` depuis T12.12.
const ATTEND_BOUTIQUE := false

const VICTOIRE := "victoire"
const BOSS_ATTEINT := "boss_atteint"
const PERDU_AVANT_BOSS := "perdu_avant_boss"
## Durée de combat contre le boss au-delà de laquelle une victoire ne compte plus (cible de T12.9).
const DUREE_BOSS_MAX_S := 600.0
## Répartition brute d'une partie, sans la grille des classes : ce que Phil lit pour juger la
## difficulté réelle (un boss vaincu en 600 s ou moins, vaincu plus tard, jamais vaincu, ou la tour
## qui tombe avant lui).
const VICTOIRE_RAPIDE := "victoire_rapide"
const VICTOIRE_LENTE := "victoire_lente"
const BOSS_NON_BATTU := "boss_non_battu"
const MORT_AVANT := "mort_avant"
const DEVENIRS: Array[String] = [VICTOIRE_RAPIDE, VICTOIRE_LENTE, BOSS_NON_BATTU, MORT_AVANT]
const ISSUES: Array[String] = [VICTOIRE, BOSS_ATTEINT, PERDU_AVANT_BOSS]

## Issue attendue par classe de tirage : la règle de Phil, une fois pour toutes.
const ISSUE_DE_CLASSE := {
	QualiteTirage.CHANCEUX: VICTOIRE,
	QualiteTirage.MOYEN: BOSS_ATTEINT,
	QualiteTirage.PAUVRE: PERDU_AVANT_BOSS,
}

## `{nom, graine, strategie, classe, attendu}`, robot « bonne » (T12.9c, relance dès la manche 14),
## boutique à 8 offres, choisis sur les graines 1 à 50 (docs/equilibrage.md). Chanceux : tirages
## riches dont le boss tombe en 24 et 50 s. Moyens : le boss n'est vaincu qu'en 1 365 et 1 630 s
## (au-delà de la limite). Pauvres : 2 et 20 revenus, perdus en manches 9 et 24.
const TOUS: Array[Dictionary] = [
	{
		"nom": "chanceux_riche",
		"graine": 45,
		"strategie": "bonne",
		"classe": QualiteTirage.CHANCEUX,
		"attendu": VICTOIRE,
	},
	{
		"nom": "chanceux_revenus",
		"graine": 13,
		"strategie": "bonne",
		"classe": QualiteTirage.CHANCEUX,
		"attendu": VICTOIRE,
	},
	{
		"nom": "moyen_lent",
		"graine": 1,
		"strategie": "bonne",
		"classe": QualiteTirage.MOYEN,
		"attendu": BOSS_ATTEINT,
	},
	{
		"nom": "moyen_tres_lent",
		"graine": 20,
		"strategie": "bonne",
		"classe": QualiteTirage.MOYEN,
		"attendu": BOSS_ATTEINT,
	},
	{
		"nom": "pauvre_extreme",
		"graine": 43,
		"strategie": "bonne",
		"classe": QualiteTirage.PAUVRE,
		"attendu": PERDU_AVANT_BOSS,
	},
	{
		"nom": "pauvre_en_revenu",
		"graine": 10,
		"strategie": "bonne",
		"classe": QualiteTirage.PAUVRE,
		"attendu": PERDU_AVANT_BOSS,
	},
]

const GABARIT_LIGNE := (
	"graine %3d %-11s | %-7s | armes bonnes %d/%d, améliorations bonnes %d/%d, revenus %2d"
	+ " | or %6.0f dépensés / %6.0f gagnés | manche %2d → %s (boss %4.0f s)"
)


## Issue d'une partie rendue par `SimulationEquilibrage.jouer` : victoire si le boss tombe en
## `DUREE_BOSS_MAX_S` de combat au plus ; sinon boss atteint dès que sa manche l'est (vaincu trop
## lentement ou invaincu) ; sinon perdu avant lui.
static func issue(d: Donnees, resultat: Dictionary) -> String:
	if victoire_assez_rapide(resultat):
		return VICTOIRE
	if int(resultat["manche"]) >= int(d.partie["manche_boss"]):
		return BOSS_ATTEINT
	return PERDU_AVANT_BOSS


## Un des quatre `DEVENIRS` d'une partie rendue par `SimulationEquilibrage.jouer`.
static func devenir(d: Donnees, resultat: Dictionary) -> String:
	if bool(resultat["victoire"]):
		return VICTOIRE_RAPIDE if victoire_assez_rapide(resultat) else VICTOIRE_LENTE
	if int(resultat["manche"]) >= int(d.partie["manche_boss"]):
		return BOSS_NON_BATTU
	return MORT_AVANT


static func libelle_devenir(cas: String) -> String:
	match cas:
		VICTOIRE_RAPIDE:
			return "boss vaincu en 600 s ou moins"
		VICTOIRE_LENTE:
			return "boss vaincu en plus de 600 s"
		BOSS_NON_BATTU:
			return "boss atteint, jamais vaincu"
		MORT_AVANT:
			return "tour tombée avant le boss"
	return ""


## Vrai pour une victoire venue en `DUREE_BOSS_MAX_S` de combat contre le boss au plus.
static func victoire_assez_rapide(resultat: Dictionary) -> bool:
	return bool(resultat["victoire"]) and float(resultat["duree_boss_s"]) <= DUREE_BOSS_MAX_S


## Joue le scénario. Rend `{scenario, resultat, qualite, issue, tirage_conforme, issue_conforme}` ;
## `manche_arret` > 0 arrête la partie à cette manche (essais rapides : issue non significative).
static func jouer(d: Donnees, scenario: Dictionary, manche_arret: int = 0) -> Dictionary:
	var r := SimulationEquilibrage.jouer(
		d, int(scenario["graine"]), str(scenario["strategie"]), manche_arret
	)
	var q := QualiteTirage.qualifier(d, r["armes"], r["ameliorations"], r["bilan"])
	var obtenue := issue(d, r)
	return {
		"scenario": scenario,
		"resultat": r,
		"qualite": q,
		"issue": obtenue,
		"tirage_conforme": str(q["classe"]) == str(scenario["classe"]),
		"issue_conforme": obtenue == str(scenario["attendu"]),
	}


## Une ligne lisible : graine, robot, tirage, issue.
static func ligne(jeu: Dictionary) -> String:
	var s: Dictionary = jeu["scenario"]
	var q: Dictionary = jeu["qualite"]
	var r: Dictionary = jeu["resultat"]
	return (
		GABARIT_LIGNE
		% [
			int(s["graine"]),
			str(s["strategie"]),
			str(q["classe"]),
			int(q["bonnes_armes"]),
			int(q["armes_portees"]),
			int(q["bonnes_ameliorations"]),
			int(q["ameliorations_portees"]),
			int(q["revenus"]),
			float(q["or_depense"]),
			float(q["or_gagne"]),
			int(r["manche"]),
			str(jeu["issue"]),
			float(r["duree_boss_s"]),
		]
	)
