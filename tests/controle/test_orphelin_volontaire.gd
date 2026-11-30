extends CasDeTest
## Un test qui laisse un nœud orphelin DOIT échouer (S4) : `--controle` prouve que le lanceur
## détecte la fuite que le moteur signale à la sortie (« ObjectDB instances were leaked »). Ce
## nœud-ci reste volontairement non libéré : le contrôle sort avec cet avertissement.


func test_noeud_orphelin_non_libere() -> void:
	var orphelin := Node2D.new()
	orphelin.add_child(Sprite2D.new())
	verifier(orphelin.get_child_count() == 1, "cette assertion réussit, puis le nœud fuit")
