# Revue finale (T10.3)

Synthèse des revues T10.1 (visuels, code, performance, tower-defense) et de la veille T10.2, rédigée le 01/12/2026 sur `main` à
`85c6dab`. **Chaque point porte son état sur `main` aujourd'hui, vérifié par un grep ou un test, et la PR qui l'a réglé.** La
plupart des défauts relevés les 27 et 30/11 sont déjà corrigés : cette revue dit ce qui reste.

## Sources

- `docs/revues/performance.md` et `docs/revues/tower-defense.md` (versées en #170 et #185).
- Rapports de la pilote, jamais versés avant celui-ci : T10.2 veille (27/11), T10.1 visuels (27/11), T10.1 code (27/11). Leur contenu
  est repris ici, point par point, avec les étiquettes **[vis]**, **[code]**, **[perf]**, **[td]** et **[veille]**.

## En bref

| Catégorie                            | Total | Réglés ou conformes | Ouverts |
| ------------------------------------ | ----- | ------------------- | ------- |
| Défauts                              | 23    | 19                  | 4       |
| Améliorations                        | 17    | 7                   | 10      |
| Points « conforme » (rien à trouver) | 22    | 22                  | 0       |

**Ouverts, mécaniques (sans Phil)** : fichiers au-dessus de 950 lignes (D1), assertions sur l'horloge (D2), outillage non épinglé
(D3), documentation et test périmés (D4), mise à jour sélective des sprites (A6), robot étalon (A10), moniteurs du profileur (A11).

**Ouverts, pour Phil** : rythme des manches 8 à 22 (A7), plancher d'apparition (A8), ciblage « plus loin » (A9), portée contre les
archers (A12), politique du plafond d'effets (A5), export du serveur dédié (A13), mesure sur GPU réel (A14), et deux seuils à confirmer.

## Légende

- **Réglé** : la correction est sur `main`, avec sa preuve.
- **Ouvert** : rien n'est corrigé sur `main` ; une tâche T10.5 et suivantes est proposée plus bas.
- Une preuve est un fichier et une ligne, ou le nom d'un test, lisible sur `main`.

## 1. Défauts

Classés par gain pour le joueur, puis par coût. Les défauts réglés sont gardés pour la traçabilité.

### Ouverts

| #   | Constat                                                                                                                                                                                                                                                                                                                                             | Gain / coût | Preuve sur `main`                                                                                                                                                                                               | Tâche |
| --- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| D1  | **[code]** Trois fichiers dépassent la limite de 950 lignes que `CLAUDE.md` pose pour éviter qu'une fusion de deux PR franchisse les 1 000 de gdlint : `ui/boutique_ui.gd` 968, `visuels/attaques_elementaires.gd` 960, `tests/unitaires/test_donnees.gd` 969. Rien ne garde la limite de 950.                                                      | maintenance | `wc -l` ; `.gdlintrc` ne fixe pas de limite de fichier (le défaut de gdlint est 1 000) ; `donnees.gd` (825) et `tir.gd` (837) ont été réglés par #155, mais rien n'a empêché `boutique_ui.gd` de remonter à 968 | T10.5 |
| D2  | **[code]** Des tests affirment sur le temps d'horloge réel : `test_serveur.gd:369` (< 2 000 ms), `test_session_upnp.gd:207` (< 1 500 ms), `test_upnp_hote.gd:306` (< 1 500 ms). Le rapport T10.1 en comptait quatre ; la quatrième n'est pas identifiable sans le rapport. Ils échouent sous charge.                                                | fiabilité   | `grep -rn "get_ticks_msec() - debut <" tests/unitaires` ; le piège est déjà écrit dans `CLAUDE.md` (« un budget de temps se mesure au 10e centile », `MesurePas`) mais ces trois assertions ne le suivent pas   | T10.6 |
| D3  | **[code]** L'outillage de la CI n'est pas épinglé : `tools/install-gdtoolkit.sh:16` installe `gdtoolkit==4.*` (la version change d'un jour à l'autre), et `tools/install-godot.sh:104-115` continue quand la liste de sommes est injoignable (« archive non vérifiée »).                                                                            | fiabilité   | `grep -n 'PAQUET=' tools/install-gdtoolkit.sh` ; `grep -n "non vérifiée" tools/install-godot.sh`                                                                                                                | T10.7 |
| D4  | **[td][vis]** Deux textes périmés : `docs/equilibrage.md` (« Points ouverts », lignes 87 à 92) cite le mur de ×2,8 (remplacé par D25, #190) et des armes de portée 300 (il n'en existe plus) ; `tests/outils/cas_attaques_chaos_lot9.gd:100` garde `PARTICULES_MAX = 8` alors que la décision du 27/11 supprime toute borne de 8 ou de 12 par coup. | lisibilité  | `sed -n 87,92p docs/equilibrage.md` ; `grep -n "PARTICULES_MAX" tests/outils/cas_attaques_chaos_lot9.gd` ; plan « Particules par coup (décision du 27/11/2026) »                                                | T10.8 |

### Réglés

| #   | Constat                                                                                                          | Réglé par       | Preuve sur `main`                                                                                                                                                                                         |
| --- | ---------------------------------------------------------------------------------------------------------------- | --------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| D5  | **[vis]** `impact_visible` émis au plafond de 200 sans effet dessiné : gel et recul sans cause visible.          | #154, #117      | `visuels/effets.gd:782` n'émet que si un effet a été créé ; `test_impact_non_dessine.gd` (3 tests)                                                                                                        |
| D6  | **[vis]** 28 fichiers `tir_*.ogg` orphelins (nom amputé de la première lettre de l'id), sans test dossier ↔ ids. | #154            | `ls assets/sons \| grep -c '^tir_.*\.ogg$'` = 90, un par arme ; `test_catalogue_sons.gd:61` (« chaque fichier ogg du dossier correspond à un son du catalogue »)                                          |
| D7  | **[code]** Un bonjour refusé et répété n'était jamais coupé.                                                     | #153 puis #156  | `reseau/serveur.gd:304` (« le délai ne se réarme pas »), `BONJOURS_INVALIDES_MAX` ; `test_serveur_salon_rouvert.gd`                                                                                       |
| D8  | **[code]** `rouvrir_salon` : les anciens clients restaient bloqués hors du salon.                                | #156, #166 (S5) | `_Pair.ancien` (`reseau/serveur.gd:74`) ; `test_reseau_complet.gd` (retour au même salon, mêmes identités)                                                                                                |
| D9  | **[code]** `donnees.gd` (994) et `tir.gd` (971) au-delà de 950 lignes.                                           | #155            | `sim/donnees_armes.gd` et `sim/tir_coups.gd` créés ; `wc -l` : 825 et 837                                                                                                                                 |
| D10 | **[code]** `CLAUDE.md` parlait d'« un seul point d'accès » aux chemins d'assets alors qu'il y en a 5.            | #155            | `CLAUDE.md`, section « Règles pour les agents », « quelques points d'accès, tous gardés par la liste fermée de `test_garde_ressources` »                                                                  |
| D11 | **[code]** Trois fonctions publiques mortes.                                                                     | #155            | `MenuPrincipal.ouvrir_reglages`, `ouvrir_progression` et `ImagesOffres.est_rapprochement_faible` supprimées ; un balayage par script ce jour ne trouve plus aucune fonction publique citée une seule fois |
| D12 | **[code]** La section « Structure » de `CLAUDE.md` ne citait ni `app/`, ni `sons/`, ni `scenes/`.                | #155            | `grep -n "^- \`app/\`\|^- \`sons/\`\|^- \`scenes/\`" CLAUDE.md`                                                                                                                                           |
| D13 | **[code]** Le format ne couvrait ni `progression/` ni `sons/`.                                                   | #155            | `tools/verifier.sh:121`, la boucle des dossiers ; la CI lance `tools/verifier.sh --etape format` (`ci.yml:70`)                                                                                            |
| D14 | **[code]** `ci.yml` sans `timeout-minutes`.                                                                      | #155            | `.github/workflows/ci.yml:17`, `timeout-minutes: 30`                                                                                                                                                      |
| D15 | **[code]** Le lanceur sortait en 0 quand aucun test ne tournait.                                                 | #155            | `tests/lanceur.gd:53`, `tests/moteur.gd:58` ; cas dans `test_moteur.gd`                                                                                                                                   |
| D16 | **[code]** Le test de fin de vente n'aurait pas de balayage.                                                     | existait (#155) | `test_fin_de_la_vente.gd:31` (`test_aucun_fichier_ne_cite_la_vente`) ; #155 conclut « rien à faire »                                                                                                      |
| D17 | **[perf]** Réception des événements d'effets en O(impacts × effets vivants) (C2).                                | #171            | compteur de pièges vivants ; 99e centile de `_recevoir` 10,1 → 7,2 ms ; `_retirer_objet_sol` (0,09 ms par vue) reste, gain trop petit pour un correctif                                                   |
| D18 | **[perf]** La boucle par ennemi de l'affichage allouait à chaque image (C3).                                     | #171, #181      | `test_cout_affichage_ennemis.gd` (rapport à l'étalon 16,8 → 6,3, plafond 10)                                                                                                                              |
| D19 | **[perf]** Un draw call par ennemi dès que plusieurs familles se mêlent (C4).                                    | #182            | `visuels/atlas_unites.gd` ; `test_atlas_unites.gd`, `test_arene_2d_atlas.gd` ; 960 → 285 draw calls sur la scène de la revue                                                                              |
| D20 | **[perf]** Les marqueurs d'état coûtaient 539 draw calls (C5).                                                   | #178            | `MarquesStatut` dessine dans son `_draw` ; `test_marques_regroupees.gd`, `test_atlas_marques.gd`                                                                                                          |
| D21 | **[perf]** Toutes les armes tirent sur le même pas : pics de 20 à 26 ms (C1, P1).                                | #176            | `sim/arme_equipee.gd:65` `decaler_premiere_recharge`, appelé à `sim/arene.gd:698`                                                                                                                         |
| D22 | **[td]** Le mur de ×2,8 gagne dès la manche 26 (C2).                                                             | #190 (D25)      | `data/difficulte.json` : `lineaire` (700 PV par manche, 0,1 de dégâts) et `rampe_degats` (×1 à la manche 14, ×3 à la 30) ; `docs/equilibrage.md` § D25                                                    |
| D23 | **[td]** Deux types de dégâts sur cinq dominent, le perçant et le chaos valent la moitié des autres (C4).        | #191            | `data/efficacite.json` (variante F) ; `test_equite_types_degats.gd` (±15 % autour de la moyenne géométrique) ; `tests/outils/matrice_efficacite.gd`                                                       |

## 2. Améliorations

### Ouvertes

| #   | Constat                                                                                                                                                                                                                                                        | Gain / coût                    | Preuve sur `main`                                                                                                           | À qui           | Tâche  |
| --- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------ | --------------------------------------------------------------------------------------------------------------------------- | --------------- | ------ |
| A5  | **[vis]** Le plafond de 200 effets se remplit au premier arrivé : au plafond, les coups suivants n'ont aucun effet, quel que soit leur poids. Le plafond lui-même reste une borne dure (aucun correctif ne le touche).                                         | lisibilité des gros combats, S | `visuels/effets.gd:6` (« les nouveaux sont ignorés ») et `:23` ; test d'impact au plafond dans `test_impact_non_dessine.gd` | Phil            | T10.14 |
| A6  | **[perf]** À 700 ennemis, `_afficher_echantillon` coûte encore 1,7 ms par image (4 µs par ennemi) ; les alliés invoqués, l'accessoire du troupeau, la flamme du boss et les crânes gardent leur texture propre et coupent le regroupement de l'atlas (P3, P4). | fluidité à 1 400 ennemis, M    | `docs/revues/performance.md` C3, C4, C6 ; `grep -n "atlas" visuels/allies_2d.gd` ne trouve rien                             | mécanique       | T10.9  |
| A7  | **[td]** Vingt-deux manches sans danger (médiane des PV perdus à 0 de la 2 à la 22), puis tension. D25 monte les dégâts dès la manche 14 mais la courbe n'a pas été re-mesurée par manche : le constat est à rejouer avant toute décision.                     | tension du début, S            | `docs/revues/tower-defense.md` C1 (mesure d'avant D25) ; `docs/equilibrage.md` § D25 ne reprend pas la trace par manche     | Phil            | T10.12 |
| A8  | **[td]** Le plancher d'apparition de 0,1 s fixe 300 ennemis par manche dès la 25 (aucun creux).                                                                                                                                                                | rythme, S                      | `data/partie.json` : `spawn_plancher` 0.1, `spawn_baisse_par_manche` 0.08                                                   | Phil            | T10.12 |
| A9  | **[td]** Aucune arme ne vise « plus loin » : 70 armes en `plus_proche`, 19 en `plus_fort`, 1 en `plus_faible` ; les archers lointains ne sont pas visés tant que la mêlée tient.                                                                               | profondeur tactique, S         | `python3` sur `data/armes.json` : `Counter(ciblage)` = 70 / 19 / 1                                                          | Phil            | T10.13 |
| A10 | **[td]** Le robot « bonne » monte surtout des armes communes (90 % des niveaux), ce qui fait de lui un étalon moins fiable pour les décisions d'équilibrage (C9, P7).                                                                                          | fiabilité des mesures, S       | `tests/outils/strategies_joueur.gd` (`GAIN_NIVEAU`) ; #184 a changé la relance, pas le choix de l'arme montée               | mécanique       | T10.10 |
| A11 | **[veille]** Piste B : aucun moniteur personnalisé du profileur (effets actifs, ennemis visibles).                                                                                                                                                             | confort de mesure, S (faible)  | `grep -rn add_custom_monitor` ne trouve rien                                                                                | mécanique       | T10.11 |
| A12 | **[td]** 18 armes sur 90 touchent un ennemi à 350 mais pas à 650 (portée de l'archer) ; 23 armes ne touchent pas un archer à 650. Aucune garantie d'arme de portée suffisante dans les premières offres.                                                       | équité contre les archers, S   | `docs/revues/tower-defense.md` C7 ; `sim/boutique.gd` ne contient aucune garantie de portée                                 | Phil            | T10.13 |
| A13 | **[veille]** Piste C : pas d'export de serveur dédié (ni préréglage, ni balise `dedicated_server`), le serveur tourne par `--serveur` avec un binaire complet.                                                                                                 | déploiement, S à M             | `ls export_presets.cfg` : absent ; `grep -rn dedicated_server` ne trouve rien                                               | Phil (lot 7)    | T10.15 |
| A14 | **[perf]** Le coût de rendu sur GPU réel et sur le téléphone cible n'a jamais été mesuré (lavapipe seulement) (P5).                                                                                                                                            | risque de perf, S              | `docs/revues/performance.md` P5                                                                                             | Phil (matériel) | T10.15 |

### Réglées

| #   | Constat                                                                                                                                                                                                                                                                       | Réglé par  | Preuve sur `main`                                                                                                                    |
| --- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------- | ------------------------------------------------------------------------------------------------------------------------------------ |
| A1  | **[vis]** Les zones posées disparaissent sous la foule (16 à 33 % visibles au pic).                                                                                                                                                                                           | #158       | `ContoursPoses` créé par `ZonesBombes2D` ; `test_contours_poses.gd` (8 tests)                                                        |
| A2  | **[vis]** Le son d'impact précède l'impact visible de 50 à 233 ms (médiane 167).                                                                                                                                                                                              | #158       | `Effets.impact_visible_de_type` ; `test_son_impact_suit_effet.gd`, `test_son_impact_arene.gd`, `test_son_mort_arene.gd`              |
| A3  | **[vis]** L'interpolation saute de 6 fois le pas quand deux vues arrivent dans la même image.                                                                                                                                                                                 | #158       | `test_interpolation.gd` (`test_deux_vues_dans_la_meme_image_ne_font_pas_sauter_l_ennemi`)                                            |
| A4  | **[perf]** Le rendu CPU à 1 400 ennemis frôle le budget d'une image à 60 i/s (C6).                                                                                                                                                                                            | #181       | `test_cout_affichage_ennemis.gd` ; affichage des sprites 4,8 → 3,4 ms à 1 400 ennemis                                                |
| A15 | **[vis]** Décisions de Phil sur la revue visuelle (points 7 à 10 et 12 : mouvement réduit figé, flash et recul du coup qui tue, contour des tirs fins, taille des coups de siège, marque de rareté des armes tardives ; le point 11 n'est pas détaillé dans le rapport reçu). | #164, #163 | `effets.mouvement_reduit` et `effets.contour_tirs` dans `data/assets.json` ; `visuels/contours_tirs.gd`, `visuels/marques_rarete.gd` |
| A16 | **[vis]** Les paliers de particules de la fiche D22 (8 ou 12) ne tenaient pas pour 12 armes.                                                                                                                                                                                  | #154       | plan, « Particules par coup (décision du 27/11/2026) » : paliers du skill (6 à 12, 20 à 40), « aucune borne de 8 ou de 12 par coup » |
| A17 | **[vis]** Les étoiles de la couronne ne se voyaient qu'une image sur deux.                                                                                                                                                                                                    | #154       | `effets.maison.images_vol.couronne_etoiles` (12 images) dans `data/assets.json` ; `test_vol_couronne_etoiles.gd`                     |

## 3. Conforme

Ce qui a été vérifié sans rien trouver.

**Veille (T10.2).**

- Typage strict : `project.godot` (`untyped_declaration=2`, `unsafe_*=2`).
- Pool d'effets plafonné : `Effets.PLAFOND` (`visuels/effets.gd:23`).
- Flash : au plus 3 par seconde par ennemi (`visuels/reactions_coups.gd`, WCAG 2.3.1).
- Mouvement réduit : `Reglages.mouvement_reduit` ; aucune secousse de caméra (D21).
- La couleur ne porte jamais seule l'information : icônes de type, de genre et de statut (S25) ; « Vendu » et la croix « ✗ » du prix (T12.12).
- Échelle de l'interface réglable (75 à 125 %) : `Reglages.echelle_ui`.
- Pas fixe de 20 Hz et interpolation à l'affichage.
- ENet : trafic fréquent non fiable (`reseau/canal.gd`).
- Serveur sans fenêtre : option `--serveur`.
- Courbe de puissance de fin de partie (D23) et variété de builds par la boutique aléatoire (D18).
- Gel visuel à la place de `Engine.time_scale`.

**Écartées par la veille** (pas à faire) : `MultiMeshInstance2D` (une texture par instance ; l'atlas #182 règle déjà les draw calls), réglage de vitesse de jeu (simulation à pas fixe partagée), mode daltonien (les signes en plus de la couleur suffisent), économie du tower-defense (touche des chiffres déjà mesurés).

**Performance (T10.1).**

- Pas de simulation de 700 à 1 400 ennemis, boss et 64 alliés compris : rapport de 17 à 31 à l'étalon, marge d'un facteur 2 sur `test_cout_du_pas`.
- Aucune fuite : 600 images à 700 ennemis, 0 orphelin, mémoire statique stable.
- Aucune compilation de pipeline après la première image.
- Mini-carte et HUD mis à jour à chaque vue seulement (0,45 et 0,1 ms).
- Les « pires images de 15 à 20 ms » du banc (C7) sont de la charge de la machine, pas du code.

**Tower-defense (T10.1).**

- Pas d'ennemi volant ni régénérant : aucune arme n'est « anti-air », rien à compenser (C5).
- L'or vient à 92 % des primes et tout est dépensé, conforme à D11 (C8).
- Les ondes et auras dominent la foule par construction, un seul ennemi les ramène au niveau des autres (C10).
- D16 : le robot « passive » tombe en manche 3 ; D17 : PV et dégâts des manches 1 à 20 strictement croissants.

## 4. À soumettre à Phil

Tout ce qui touche à une de ses décisions ou demande son matériel. Chaque point renvoie à sa tâche de correction.

| #   | Question                                                                                                                                                                          | Option conseillée                                                                                            | Décision touchée            |
| --- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------ | --------------------------- |
| P1  | Le début est-il assez tendu ? Vingt-deux manches sans perte de PV avant D25 (A7).                                                                                                 | Re-mesurer sous D25 d'abord (T10.12), puis décider d'un pic isolé entre les manches 8 et 20 ou du statu quo. | D16, D17, D25               |
| P2  | Plancher d'apparition à 0,1 s, 300 ennemis par manche dès la 25 : le relever à 0,2 s (A8) ?                                                                                       | À mesurer avec P1, pas seul.                                                                                 | D17, D25                    |
| P3  | Un mode de ciblage « plus loin » (ou « tireur d'abord ») pour quelques armes à cible unique de 1 000 et plus (A9) ?                                                               | Oui pour quelques armes, sans toucher aux autres.                                                            | catalogue D18               |
| P4  | Garantir une arme de portée ≥ 750 dans les premières offres dès la manche 5, ou ne rien changer (A12) ?                                                                           | Garantie dans la boutique, pas de changement de portée.                                                      | D18, boutique               |
| P5  | Plafond de 200 effets : garder le premier arrivé, ou laisser un coup fort remplacer un effet de fond (A5) ?                                                                       | Éviction de l'effet le plus ancien et le moins important ; la borne de 200 ne bouge pas.                     | D22                         |
| P6  | Veut-il un export du serveur dédié (préréglage et balise `dedicated_server`), pour le déploiement du lot 7 (A13) ?                                                                | Oui si le serveur public est maintenu ; sinon laisser `--serveur`.                                           | lot 7                       |
| P7  | Mesure sur un GPU réel et sur le téléphone cible (A14) : fournit-il la machine ou le téléphone ?                                                                                  | Une mesure d'une heure sur sa machine.                                                                       | —                           |
| P8  | Confirmer le seuil de 10 % de parties qui atteignent le boss sans le vaincre en 600 s.                                                                                            | Garder 10 % (mesure actuelle : 0 sur 50).                                                                    | D25 (« seuil proposé »)     |
| P9  | Confirmer les valeurs provisoires des huit améliorations D24 (dégâts en % des PV max par coup) ; la mesure à 50 graines (24 victoires) date de la première série d'améliorations. | Garder les valeurs provisoires.                                                                              | D24 (`docs/equilibrage.md`) |

Décision déjà prise, à ne plus rouvrir : **opacité des effets refusée par Phil** (veille, piste A, 27/11).

## 5. Plan des corrections (T10.5 et suivantes)

T10.4 est faite (#122, #124, #148). Chaque tâche suit le format du plan : objectif, preuve attendue, fichiers.

### Mécaniques, sans décision de Phil

- **T10.5 : fichiers sous 950 lignes, et la limite gardée** (D1, S, `sonnet`). Sortir un morceau de `ui/boutique_ui.gd` (le marché noir et les grilles d'armes sont les candidats), de `visuels/attaques_elementaires.gd` et de `tests/unitaires/test_donnees.gd` ; abaisser `max-file-lines` de `.gdlintrc` à 950 (la règle de `CLAUDE.md` devient automatique). Preuve : `gdlint` rouge sur un fichier de 951 lignes, vert après la coupe. À faire avant tout ajout dans `boutique_ui.gd`.
- **T10.6 : plus d'assertion sur l'horloge** (D2, S, `haiku`). Les trois assertions deviennent des mesures au 10e centile (`MesurePas`) ou des comptages (nombre d'appels, de pas) ; retrouver la quatrième du rapport T10.1. Preuve : le test reste vert avec un processeur chargé.
- **T10.7 : outillage épinglé** (D3, S, `sonnet`). `gdtoolkit==4.5.0` (version actuelle) au lieu de `4.*` ; somme SHA-512 de Godot obligatoire (échec dur si la liste est injoignable, ou somme écrite dans le script) ; un test du script avec une archive fausse et sans liste. Preuve : le script refuse une archive modifiée.
- **T10.8 : textes périmés** (D4, S, `haiku`). `docs/equilibrage.md` « Points ouverts » à jour de D25 et des portées réelles ; `PARTICULES_MAX` du lot 9 chaos supprimé ou justifié ; ajouter à `CLAUDE.md` le piège relevé par les sessions : un sous-agent d'arrière-plan qui reprend la branche d'une session la modifie en même temps qu'elle. Preuve : relecture du `git diff`, Prettier.
- **T10.9 : affichage des ennemis, mise à jour sélective** (A6, M, `sonnet`). Prototype jeté d'abord : ne remettre à jour que les sprites dont la position ou l'état change, ou `MultiMesh` ; verser les alliés, crânes, accessoire et flamme du boss à l'atlas. Preuve : images identiques au pixel, gain chiffré par un test de budget à l'étalon. Pas de merge sans gain mesuré.
- **T10.10 : un robot qui monte ses meilleures armes** (A10, S, `sonnet`). `StrategiesJoueur` : le niveau suivant va à l'arme de meilleur rendement, pas à la première commune. À mesurer à 10 graines avant les 50. Preuve : part des niveaux sur communes sous 50 %.
- **T10.11 : moniteurs du profileur** (A11, S, `haiku`, facultative). `Performance.add_custom_monitor` pour les effets actifs et les ennemis visibles.

### Pour Phil (une tâche par décision, mécanique une fois tranchée)

- **T10.12 : rythme des manches** (P1, P2, M, `sonnet`). Rejouer la trace par manche de la revue tower-defense sous D25 (graines 1 à 10, puis 50) et proposer, avec chiffres, un pic isolé entre les manches 8 et 20 et un plancher d'apparition à 0,2 s. Aucun changement de données avant la réponse.
- **T10.13 : ciblage « plus loin » et portée** (P3, P4, S, `sonnet`). Valeur `plus_loin` du ciblage pour quelques armes de portée 1 000 et plus, et garantie d'une arme de portée ≥ 750 parmi les offres à partir de la manche 5, mesurées par `SimulationEquilibrage`.
- **T10.14 : politique du plafond d'effets** (P5, S, `sonnet`). Éviction de l'effet le plus ancien ou le moins important quand un coup fort arrive au plafond ; capture avant et après dans une foule de 700 ennemis. La borne de 200 ne change pas.
- **T10.15 : déploiement et GPU** (P6, P7, S, `sonnet`). Préréglage d'export « serveur dédié » et prise en charge de `OS.has_feature("dedicated_server")` ; mesure de rendu sur le GPU de Phil. Dépend de sa réponse.

## 6. Faits transverses

- **Suivis soldés** : S4 (#174), S5 (#166), S8 (#167, #173), S13 (#186, #189), S16 (#169), S17 (#165, #177, #179), S26 (#172) ; S28 (#161, #175).
- **Décisions fusionnées** : D24, dégâts en % des PV max par coup (#180) ; D25, courbe linéaire, rampe de dégâts ×1 → ×3 et immunité de tous (#190) ; types de dégâts équitables (#191) ; boutique à huit offres (#175) ; scénarios de difficulté à graine fixe (#183, #187, #188).
- **Pièges relevés par les sessions et déjà dans `CLAUDE.md`** : les outils `mcp__github__*` sont retirés, toute opération GitHub passe par `gh api` (#168 pour l'auto-fusion « déjà propre » sans CI verte) ; les noms et textes visibles sont dans `i18n/` (`test_textes_i18n`).
- **Piège relevé, pas encore écrit** : un sous-agent d'arrière-plan qui reprend la branche (voir T10.8).
- **Ce que cette revue n'a pas refait** : aucune mesure de performance ni d'équilibrage. Les chiffres viennent des revues d'origine ; seuls les états sur `main` ont été vérifiés aujourd'hui.
