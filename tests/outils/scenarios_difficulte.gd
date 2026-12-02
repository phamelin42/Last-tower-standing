class_name ScenariosDifficulte
extends RefCounted
## Scénarios de difficulté à graine fixe (T12.11). Phil, 27/11/2026 : « Une partie gagnable est une
## partie où on trouve un peu toutes les bonnes armes et améliorations, il faut aussi trouver
## suffisamment d'améliorations d'income. » Plutôt qu'une médiane de graines, chaque scénario fixe
## une graine, un robot, la classe de tirage qu'elle donne (`QualiteTirage`) et l'issue attendue.
## Phil (01/12/2026) : « les parties où on atteint le boss sans le battre doivent être rares »
## (plafond statistique). Phil (02/12/2026, D26) : calage exact sur la map, le jeu est une survie ;
## les issues sont la victoire sur le boss, le boss atteint, la mort après la manche 20 et la mort
## avant, et chaque classe en admet un petit ensemble, mesuré sur 50 graines.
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
const MORT_APRES_20 := "mort_apres_20"
const MORT_AVANT_20 := "mort_avant_20"
## Manche à partir de laquelle une mort est dite tardive (la cible « aucune mort avant la 20 » de
## D17 est levée par D26, Phil 02/12/2026 : on ne fait plus que compter ces morts).
const MANCHE_MORT_TARDIVE := 20
## Durée de combat contre le boss au-delà de laquelle une victoire ne compte plus (cible de T12.9).
const DUREE_BOSS_MAX_S := 600.0
## Répartition brute d'une partie, sans la grille des classes : ce que Phil lit pour juger la
## difficulté réelle (un boss vaincu en 600 s ou moins, vaincu plus tard, jamais vaincu, ou la tour
## qui tombe avant lui).
const VICTOIRE_RAPIDE := "victoire_rapide"
const VICTOIRE_LENTE := "victoire_lente"
const BOSS_NON_BATTU := "boss_non_battu"
const DEVENIRS: Array[String] = [
	VICTOIRE_RAPIDE, VICTOIRE_LENTE, BOSS_NON_BATTU, MORT_APRES_20, MORT_AVANT_20
]
const ISSUES: Array[String] = [VICTOIRE, BOSS_ATTEINT, MORT_APRES_20, MORT_AVANT_20]

## Part maximale, sur les 50 graines, des parties qui atteignent le boss sans le vaincre en
## `DUREE_BOSS_MAX_S` (lentes ou invaincues). Proposition de seuil, à confirmer par Phil.
const PART_BOSS_SANS_VICTOIRE_MAX := 0.10

## Issues admises par classe de tirage (D26, Phil 02/12/2026 : calage exact sur la map). Un tirage
## chanceux atteint le boss (et le bat dans 3 cas sur 7 sur 50 graines), un tirage moyen tombe après
## la manche 20, un tirage pauvre tombe, avant la 20 le plus souvent (30 sur 40) mais pas toujours.
const ISSUE_DE_CLASSE := {
	QualiteTirage.CHANCEUX: [VICTOIRE, BOSS_ATTEINT],
	QualiteTirage.MOYEN: [MORT_APRES_20],
	QualiteTirage.PAUVRE: [MORT_AVANT_20, MORT_APRES_20],
}

## `{nom, graine, strategie, classe, attendu}`, robot « bonne » renforcé (02/12/2026), courbe de la
## map, choisis sur les graines 1 à 50 (docs/equilibrage.md) : `attendu` est l'issue mesurée, une
## des issues admises de la classe. Chanceux : 4 (victoire, boss en 8 s) et 9 (boss atteint, tour
## tombée au bout de 9 s). Moyens : 21 et 37 (tombés en manche 29). Pauvres : 10 (manche 16) et
## 31 (manche 21, 7 revenus).
const TOUS: Array[Dictionary] = [
	{
		"nom": "chanceux_vainqueur",
		"graine": 4,
		"strategie": "bonne",
		"classe": QualiteTirage.CHANCEUX,
		"attendu": VICTOIRE,
	},
	{
		"nom": "chanceux_boss_atteint",
		"graine": 9,
		"strategie": "bonne",
		"classe": QualiteTirage.CHANCEUX,
		"attendu": BOSS_ATTEINT,
	},
	{
		"nom": "moyen_tardif",
		"graine": 21,
		"strategie": "bonne",
		"classe": QualiteTirage.MOYEN,
		"attendu": MORT_APRES_20,
	},
	{
		"nom": "moyen_tardif_bis",
		"graine": 37,
		"strategie": "bonne",
		"classe": QualiteTirage.MOYEN,
		"attendu": MORT_APRES_20,
	},
	{
		"nom": "pauvre_avant_20",
		"graine": 10,
		"strategie": "bonne",
		"classe": QualiteTirage.PAUVRE,
		"attendu": MORT_AVANT_20,
	},
	{
		"nom": "pauvre_extreme",
		"graine": 31,
		"strategie": "bonne",
		"classe": QualiteTirage.PAUVRE,
		"attendu": MORT_APRES_20,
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
	return MORT_APRES_20 if int(resultat["manche"]) >= MANCHE_MORT_TARDIVE else MORT_AVANT_20


## Part des parties (`brut` : devenir → nombre) qui atteignent le boss sans le vaincre en
## `DUREE_BOSS_MAX_S` : victoire lente ou boss jamais battu.
static func part_boss_sans_victoire(brut: Dictionary) -> float:
	var total := 0
	for cas: String in DEVENIRS:
		total += int(brut.get(cas, 0))
	if total == 0:
		return 0.0
	var sans := int(brut.get(VICTOIRE_LENTE, 0)) + int(brut.get(BOSS_NON_BATTU, 0))
	return float(sans) / float(total)


static func boss_sans_victoire_assez_rare(brut: Dictionary) -> bool:
	return part_boss_sans_victoire(brut) <= PART_BOSS_SANS_VICTOIRE_MAX


## Un des quatre `DEVENIRS` d'une partie rendue par `SimulationEquilibrage.jouer`.
static func devenir(d: Donnees, resultat: Dictionary) -> String:
	if bool(resultat["victoire"]):
		return VICTOIRE_RAPIDE if victoire_assez_rapide(resultat) else VICTOIRE_LENTE
	if int(resultat["manche"]) >= int(d.partie["manche_boss"]):
		return BOSS_NON_BATTU
	if int(resultat["manche"]) >= MANCHE_MORT_TARDIVE:
		return MORT_APRES_20
	return MORT_AVANT_20


static func libelle_devenir(cas: String) -> String:
	match cas:
		VICTOIRE_RAPIDE:
			return "boss vaincu en 600 s ou moins"
		VICTOIRE_LENTE:
			return "boss vaincu en plus de 600 s"
		BOSS_NON_BATTU:
			return "boss atteint, jamais vaincu"
		MORT_APRES_20:
			return "tour tombée entre la manche 20 et le boss"
		MORT_AVANT_20:
			return "tour tombée avant la manche 20"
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
		"issue_admise": (ISSUE_DE_CLASSE.get(str(q["classe"]), []) as Array).has(obtenue),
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
