extends SceneTree
## Rapport de difficulté par tirage (T12.11) : joue des graines, qualifie chaque tirage
## (`QualiteTirage`) et dit ce que chaque classe a donné. Sert à choisir les graines des scénarios
## et à rejouer ceux de `ScenariosDifficulte.TOUS`.
##   godot --headless --path . --script res://tools/scenarios_difficulte.gd -- \
##       [--graines 10] [--graine-depart 1] [--strategie bonne|raisonnable] [--scenarios]
##       [--sortie fichier.json] [--depuis fichier.json]
## `--sortie` garde l'état de chaque partie (armes, améliorations, bilan, manche) et `--depuis` le
## requalifie sans rejouer : changer un seuil de `QualiteTirage` ne coûte plus dix minutes.
## `--scenarios` rejoue `TOUS` et rend 1 si un scénario n'a pas son tirage ou son issue.


func _initialize() -> void:
	quit(_lancer(OS.get_cmdline_user_args()))


func _lancer(args: PackedStringArray) -> int:
	var graines := 10
	var depart := 1
	var strategie := StrategiesJoueur.BONNE
	var rejouer := false
	var sortie := ""
	var depuis := ""
	var i := 0
	while i < args.size():
		if args[i] == "--scenarios":
			rejouer = true
			i += 1
			continue
		if i + 1 >= args.size():
			printerr("Argument sans valeur : %s" % args[i])
			return 1
		match args[i]:
			"--graines":
				graines = maxi(int(args[i + 1]), 1)
			"--graine-depart":
				depart = int(args[i + 1])
			"--sortie":
				sortie = args[i + 1]
			"--depuis":
				depuis = args[i + 1]
			"--strategie":
				strategie = args[i + 1]
				if not StrategiesJoueur.TOUTES.has(strategie):
					printerr("Stratégie inconnue : %s" % strategie)
					return 1
			_:
				printerr("Argument inconnu : %s" % args[i])
				return 1
		i += 2
	var d := AidesPartie.donnees()
	var scenarios: Array[Dictionary] = []
	if rejouer:
		scenarios.assign(ScenariosDifficulte.TOUS)
	else:
		for graine: int in range(depart, depart + graines):
			scenarios.append(
				{"graine": graine, "strategie": strategie, "classe": "", "attendu": ""}
			)
	if depuis != "":
		return _requalifier(d, depuis)
	return _jouer(d, scenarios, rejouer, sortie)


func _jouer(
	d: Donnees, scenarios: Array[Dictionary], verifier_attendu: bool, sortie: String
) -> int:
	var par_classe := {}
	var brut := {}
	var archive: Array = []
	var ecarts := 0
	for s: Dictionary in scenarios:
		var jeu := ScenariosDifficulte.jouer(d, s)
		var texte := ScenariosDifficulte.ligne(jeu)
		if verifier_attendu:
			var ok := bool(jeu["tirage_conforme"]) and bool(jeu["issue_conforme"])
			texte += (
				" | attendu %s (%s) : %s" % [s["classe"], s["attendu"], "ok" if ok else "ÉCART"]
			)
			ecarts += 0 if ok else 1
		print(texte)
		var r: Dictionary = jeu["resultat"]
		archive.append(
			{
				"scenario": s,
				"manche": r["manche"],
				"victoire": r["victoire"],
				"duree_boss_s": r["duree_boss_s"],
				"armes": r["armes"],
				"ameliorations": r["ameliorations"],
				"bilan": r["bilan"]
			}
		)
		var classe := str((jeu["qualite"] as Dictionary)["classe"])
		var issues: Dictionary = par_classe.get(classe, {})
		var issue := str(jeu["issue"])
		issues[issue] = int(issues.get(issue, 0)) + 1
		par_classe[classe] = issues
		_compter(d, r, brut)
	if sortie != "":
		var f := FileAccess.open(sortie, FileAccess.WRITE)
		f.store_string(JSON.stringify(archive))
	# Six scénarios ne font pas une statistique : le plafond ne se juge que sur un tirage de graines.
	if not _resume(par_classe, brut) and not verifier_attendu:
		ecarts += 1
	return 1 if ecarts > 0 else 0


func _requalifier(d: Donnees, chemin: String) -> int:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(chemin)) != OK:
		printerr("Fichier illisible : %s" % chemin)
		return 1
	var par_classe := {}
	var brut := {}
	var archive: Array = json.data
	for entree: Variant in archive:
		var e: Dictionary = entree
		var r := {
			"manche": int(e["manche"]),
			"victoire": bool(e["victoire"]),
			"duree_boss_s": float(e.get("duree_boss_s", 0.0)),
			"armes": e["armes"],
			"ameliorations": e["ameliorations"],
			"bilan": e["bilan"]
		}
		var jeu := {
			"scenario": e["scenario"],
			"resultat": r,
			"qualite": QualiteTirage.qualifier(d, r["armes"], r["ameliorations"], r["bilan"]),
			"issue": ScenariosDifficulte.issue(d, r),
		}
		print(ScenariosDifficulte.ligne(jeu))
		var classe := str((jeu["qualite"] as Dictionary)["classe"])
		var issues: Dictionary = par_classe.get(classe, {})
		issues[jeu["issue"]] = int(issues.get(jeu["issue"], 0)) + 1
		par_classe[classe] = issues
		_compter(d, r, brut)
	return 0 if _resume(par_classe, brut) else 1


func _compter(d: Donnees, resultat: Dictionary, brut: Dictionary) -> void:
	var cas := ScenariosDifficulte.devenir(d, resultat)
	brut[cas] = int(brut.get(cas, 0)) + 1


## La répartition brute d'abord (la difficulté réelle, sans grille de classes), puis par classe.
## Rend faux si la part « boss atteint sans victoire en 600 s » dépasse son plafond (Phil, 01/12).
func _resume(par_classe: Dictionary, brut: Dictionary) -> bool:
	print("--- répartition brute ---")
	var total := 0
	for cas: String in ScenariosDifficulte.DEVENIRS:
		total += int(brut.get(cas, 0))
	for cas: String in ScenariosDifficulte.DEVENIRS:
		var n := int(brut.get(cas, 0))
		var part := 100.0 * float(n) / float(maxi(total, 1))
		print("%-32s : %2d (%.0f %%)" % [ScenariosDifficulte.libelle_devenir(cas), n, part])
	print("--- par classe de tirage (issues) ---")
	for classe: String in QualiteTirage.CLASSES:
		var issues: Dictionary = par_classe.get(classe, {})
		var n := 0
		for issue: String in issues:
			n += int(issues[issue])
		print("%-8s : %2d graine(s) %s" % [classe, n, issues])
	var part := ScenariosDifficulte.part_boss_sans_victoire(brut)
	var rare := ScenariosDifficulte.boss_sans_victoire_assez_rare(brut)
	print(
		(
			"boss atteint sans victoire en 600 s : %.0f %% (plafond %.0f %%) : %s"
			% [
				100.0 * part,
				100.0 * ScenariosDifficulte.PART_BOSS_SANS_VICTOIRE_MAX,
				"ok" if rare else "TROP FRÉQUENT"
			]
		)
	)
	return rare
