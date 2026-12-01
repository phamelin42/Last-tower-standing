extends CasDeTest
## Les installeurs de la CI (T10.7) : gdtoolkit épinglé à une version exacte, et Godot jamais
## installé sans que sa somme SHA-512 ait été vérifiée. Le script est lancé pour de vrai, vers des
## URL `file://` et des dossiers temporaires : rien n'est téléchargé ni installé hors du test.

const SCRIPT_GODOT := "res://tools/install-godot.sh"
const SCRIPT_GDTOOLKIT := "res://tools/install-gdtoolkit.sh"
const ARCHIVE := "Godot_v4.7.2-stable_linux.x86_64.zip"


## Lance `install-godot.sh` avec une archive et une liste de sommes choisies. Renvoie
## `{code, sortie, installe}` : `installe` vaut vrai si quelque chose a été posé dans la racine.
func _installer(contenu_archive: String, liste: String, avec_liste: bool = true) -> Dictionary:
	var dossier := ProjectSettings.globalize_path(dossier_temporaire())
	var archive := dossier.path_join(ARCHIVE)
	var f := FileAccess.open(archive, FileAccess.WRITE)
	f.store_string(contenu_archive)
	f.close()
	var sommes := dossier.path_join("SHA512-SUMS.txt")
	if avec_liste:
		var g := FileAccess.open(sommes, FileAccess.WRITE)
		g.store_string(liste)
		g.close()
	var racine := dossier.path_join("opt")
	var sortie: Array = []
	var code := (
		OS
		. execute(
			"env",
			[
				"GODOT_ARCHIVE_URL=%s" % _url(archive),
				"GODOT_SUMS_URL=%s" % _url(sommes),
				"GODOT_INSTALL_ROOT=%s" % racine,
				"GODOT_BIN_LINK=%s" % dossier.path_join("lien"),
				"bash",
				ProjectSettings.globalize_path(SCRIPT_GODOT),
			],
			sortie,
			true
		)
	)
	var installe := DirAccess.dir_exists_absolute(racine)
	return {"code": code, "sortie": "\n".join(PackedStringArray(sortie)), "installe": installe}


## URL `file://` d'un chemin (le dossier de l'utilisateur de Godot contient des espaces).
func _url(chemin: String) -> String:
	return "file://" + chemin.replace(" ", "%20")


## Somme SHA-512 d'un contenu, calculée par `sha512sum` (GDScript n'a que SHA-256).
func _somme(contenu: String) -> String:
	var chemin := ProjectSettings.globalize_path(dossier_temporaire()).path_join(
		"a_hacher_%d" % contenu.hash()
	)
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_string(contenu)
	f.close()
	var sortie: Array = []
	OS.execute("sha512sum", [chemin], sortie, true)
	return str(sortie[0]).split(" ")[0]


func test_godot_refuse_d_installer_quand_la_liste_de_sommes_est_injoignable() -> void:
	var r := _installer("archive", "", false)
	verifier(int(r["code"]) != 0, "le script échoue (code %d)" % int(r["code"]))
	verifier_contient(str(r["sortie"]), "injoignable")
	verifier_faux(
		"non vérifiée" in str(r["sortie"]), "aucun repli silencieux sur une archive non vérifiée"
	)
	verifier_faux(bool(r["installe"]), "rien n'est installé")


func test_godot_refuse_une_archive_dont_la_somme_ne_correspond_pas() -> void:
	var liste := "%s  %s\n" % [_somme("autre contenu"), ARCHIVE]
	var r := _installer("archive modifiée", liste)
	verifier(int(r["code"]) != 0, "le script échoue (code %d)" % int(r["code"]))
	verifier_contient(str(r["sortie"]), "différente")
	verifier_faux("vérifiée" in str(r["sortie"]).replace("différente", ""), "jamais dite vérifiée")
	verifier_faux(bool(r["installe"]), "rien n'est installé")


func test_godot_refuse_une_archive_absente_de_la_liste() -> void:
	var r := _installer("archive", "%s  autre_archive.zip\n" % _somme("x"))
	verifier(int(r["code"]) != 0, "le script échoue (code %d)" % int(r["code"]))
	verifier_contient(str(r["sortie"]), "absent de la liste")
	verifier_faux(bool(r["installe"]), "rien n'est installé")


func test_godot_accepte_la_somme_exacte_avant_de_continuer() -> void:
	# Contrôle négatif des trois autres : une somme exacte passe la vérification (le script échoue
	# ensuite, car ce n'est pas une vraie archive Godot, mais seulement après l'avoir dite vérifiée).
	var contenu := "archive intacte"
	var r := _installer(contenu, "%s  %s\n" % [_somme(contenu), ARCHIVE])
	verifier_contient(str(r["sortie"]), "somme SHA512 vérifiée")
	verifier_faux(bool(r["installe"]), "mais rien n'est posé : l'archive n'est pas un zip")


func test_gdtoolkit_est_epingle_a_une_version_exacte() -> void:
	var texte := FileAccess.get_file_as_string(SCRIPT_GDTOOLKIT)
	var regex := RegEx.create_from_string('(?m)^GDTOOLKIT_VERSION="(\\d+\\.\\d+\\.\\d+)"$')
	verifier_non_nul(regex.search(texte), "la version est écrite en trois nombres, pas « 4.* »")
	verifier_contient(
		texte, 'PAQUET="gdtoolkit==${GDTOOLKIT_VERSION}"', "le paquet reprend la version"
	)
	verifier_faux("gdtoolkit==4.*" in texte, "plus de joker sur la version")
	verifier_contient(texte, '== "${commande} ${GDTOOLKIT_VERSION}"', "l'idempotence est exacte")
