extends SceneTree
func _initialize() -> void:
	var d := AidesPartie.donnees()
	var p := Partie.new(d, AidesPartie.config(5))
	p.ajouter_joueur(1, "R")
	p.demarrer()
	var t := 0.0
	var m_prec := -1
	while t < 400.0 and not p.est_terminee():
		var v := p.vue_arene(1, 1)
		if v == null:
			break
		var fin := v.temps_restant <= 0.1 and v.phase == Types.Phase.MANCHE
		var a := StrategiesJoueur.jouer("bonne", p, d, 1, fin)
		if v.manche != m_prec:
			m_prec = v.manche
			print("M", v.manche, " or ", v.argent, " pv ", int(v.tour_pv), "/", int(v.tour_pv_max), " armes ", v.armes.size(), " ennemis ", v.ennemis_famille.size())
		if a.size() > 0:
			print("   achats ", a, " or ", p.vue_arene(1, 1).argent)
		p.avancer(0.05)
		t += 0.05
	quit()
