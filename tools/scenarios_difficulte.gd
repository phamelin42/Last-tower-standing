extends SceneTree
## Rapport de difficulté par tirage (T12.11) : joue des graines, qualifie chaque tirage
## (`QualiteTirage`) et dit ce que chaque classe a donné. Sert à choisir les graines des scénarios
## et à rejouer ceux de `ScenariosDifficulte.TOUS`.
##   godot --headless --path . --script res://tools/scenarios_difficulte.gd -- \
##       [--graines 10] [--graine-depart 1] [--strategie bonne|raisonnable] [--scenarios]
## `--scenarios` rejoue `TOUS` et rend 1 si un scénario n'a pas son tirage ou son issue.


func _initialize() -> void:
	quit(_lancer(OS.get_cmdline_user_args()))


func _lancer(args: PackedStringArray) -> int:
	var graines := 10
	var depart := 1
	var strategie := StrategiesJoueur.BONNE
	var rejouer := false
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
	return _jouer(d, scenarios, rejouer)


func _jouer(d: Donnees, scenarios: Array[Dictionary], verifier_attendu: bool) -> int:
	var par_classe := {}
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
		var classe := str((jeu["qualite"] as Dictionary)["classe"])
		var issues: Dictionary = par_classe.get(classe, {})
		var issue := str(jeu["issue"])
		issues[issue] = int(issues.get(issue, 0)) + 1
		par_classe[classe] = issues
	print("--- par classe de tirage (issues) ---")
	for classe: String in QualiteTirage.CLASSES:
		var issues: Dictionary = par_classe.get(classe, {})
		var n := 0
		for issue: String in issues:
			n += int(issues[issue])
		print("%-8s : %2d graine(s) %s" % [classe, n, issues])
	return 1 if ecarts > 0 else 0
