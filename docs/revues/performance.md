# Revue performance (T10.1)

Revue du 30/11/2026 sur `main` à 3b8e779, Godot 4.7.2. Méthode du skill `performance-optimization` : mesurer, trouver le poste le plus cher, ne proposer que ce qui est prouvé. Les correctifs sûrs sont dans la branche `perf/t10-1-correctifs` (trois commits, un test de budget chacun) ; tout le reste est une proposition.

## Ce qui a été mesuré, et comment

**Machine.** Quatre cœurs partagés avec d'autres sessions, charge moyenne de 0,3 à 1 pendant les mesures. Rendu réel : Vulkan lavapipe (llvmpipe, rendu logiciel) sous `xvfb-run`, Forward+, sans synchronisation verticale. Le lavapipe ne donne que des valeurs relatives : un temps d'image en lavapipe n'est pas celui d'un GPU.

**Chiffres.** Toujours un 10e centile (`MesurePas`), accompagné de la médiane et du 99e centile quand le pire cas compte. Le pas de simulation est aussi donné en rapport à l'étalon de `test_cout_du_pas` (0,113 ms sur cette machine). Chaque mesure a été répétée au moins deux fois ; l'écart entre répétitions sur le 10e centile est de 3 % au plus, sauf mention.

**Scénarios.**

- Simulation : une `Arene` avec le catalogue complet (90 armes, toutes montées au même instant), N ennemis presque invulnérables autour de la tour (comme `test_cout_du_pas`), immobiles ou en marche ; le boss ; 64 alliés ; une fin de partie (manche 60, apparitions naturelles, 440 ennemis vivants). Le pas est rejoué section par section, chronométrée par `Time.get_ticks_usec`, avec l'étalon de la même exécution.
- Rendu : une vraie `Arene2D` alimentée à chaque image par la `VueArene` d'une vraie simulation (donc de vrais événements d'armes, de statuts et d'effets), plus un `Hud` et une `Minicarte`. Les sections de `Arene2D._process` sont chronométrées une à une (`Effets`, `ZonesBombes2D`, `SuperpositionsTour`, `ReactionsCoups`, `Decor`, affichage des sprites) ; `_recevoir` l'est par instrumentation temporaire, retirée ensuite.
- Draw calls, objets, nœuds, pipelines, mémoire : `Performance.get_monitor` en rendu lavapipe ; les postes sont isolés en masquant un à un les nœuds de l'arène.
- Banc : le `BancIps` existant (sans simulation), avec `OS.low_processor_usage_mode_sleep_usec = 0`.

Les scripts de mesure sont dans le scratchpad de la session et ne sont pas versés.

## Chiffres clés

Pas de simulation, catalogue complet, 10e centile (rapport à l'étalon entre parenthèses) :

| Scénario                               | Pas (ms)    | Rapport     | Postes principaux (ms)           |
| -------------------------------------- | ----------- | ----------- | -------------------------------- |
| 700 ennemis immobiles                  | 1,94        | 17,2        | ennemis 0,72 ; armes 0,82 à 0,87 |
| 1 000 ennemis immobiles                | 2,36        | 20,8        | ennemis 1,02 ; armes 0,96        |
| 1 400 ennemis immobiles                | 3,17 à 3,19 | 27,8 à 28,2 | ennemis 1,44 ; armes 1,16        |
| 1 400 ennemis en marche                | 3,39 à 3,47 | 30,0 à 30,7 | ennemis 1,41 à 1,48 ; armes 1,25 |
| 1 400 ennemis et le boss               | 3,07        | 26,9 à 27,1 | idem                             |
| 1 400 ennemis et 64 alliés             | 3,44 à 3,48 | 30,2 à 30,8 | alliés 0,08                      |
| fin de partie (manche 60, 440 ennemis) | 2,24 à 2,36 | 19,6 à 20,9 | armes 1,18 à 1,31                |

Les plafonds de `test_cout_du_pas` (65 à 1 000 ennemis, 5 ms visés par T12.9) tiennent avec une marge d'un facteur 2.

Rendu CPU de `Arene2D._process` (sections rejouées, sans le moteur), 90 armes montées, 10e centile puis médiane :

| Poste                                           | 700 ennemis                     | 1 400 ennemis        |
| ----------------------------------------------- | ------------------------------- | -------------------- |
| `_process` entier                               | 4,4 à 5,0 ms, médiane 5,1 à 5,5 | 9,3 ms, médiane 10,8 |
| affichage des sprites (`_afficher_echantillon`) | 2,9 à 3,1 ms                    | non relevé           |
| `Effets.avancer` (avec `AttaquesElementaires`)  | 1,1 ms, médiane 1,5 à 1,7       | non relevé           |
| réception d'une vue (`_recevoir`)               | 0,55 ms, médiane 1,2, p99 10    | non relevé           |
| `Minicarte.afficher` par vue                    | 0,45 ms                         | 0,68 ms              |
| `Hud.afficher` par vue                          | 0,09 ms                         | non relevé           |

Banc sans simulation, image entière sur CPU (sans rendu) : 2,7 ms à 700 ennemis (pire image 8 ms), 5,6 ms à 1 400 (pire image 17 à 27 ms, voir C7).

Rendu réel en lavapipe (valeurs relatives) :

| Scénario                                   | Draw calls | Objets | Image (médiane) |
| ------------------------------------------ | ---------- | ------ | --------------- |
| 700 ennemis d'une seule famille, sans arme | 24         | 829    | 21 ms           |
| 700 ennemis, 8 familles, sans arme         | 747        | 928    | 25 ms           |
| 700 ennemis, 8 familles, 90 armes          | 1 460      | 1 704  | 47,7 ms         |
| idem avec mini-carte                       | 1 460      | 1 704  | 46,9 ms         |
| 1 400 ennemis, 8 familles, sans arme       | 1 417      | 1 628  | 43 ms           |
| 1 400 ennemis, 8 familles, 90 armes        | 2 135      | 2 401  | 65 ms           |

Répartition des 1 458 draw calls de 700 ennemis et 90 armes (nœud masqué, delta mesuré) : ennemis 729, marqueurs d'état 539, pièges et zones posées 121, effets 120, décor, caméra et noms 20 à 30 chacun.

Effet des correctifs sur le scénario de rendu (700 ennemis, 90 armes, deux répétitions chacune, main puis branche de correctifs) : affichage des sprites 3,09 et 3,12 puis 2,93 et 2,87 ms (10e centile, environ -6 %) ; `_process` entier médiane 5,39 et 5,54 puis 5,11 et 5,06 ms (environ -6 %) ; réception d'une vue, 99e centile 10,1 et 10,2 puis 7,2 et 7,1 ms (-29 %).

## Constats

### C1 : toutes les armes tirent sur le même pas (amélioration, M)

- **Preuve** : sur 1 200 pas à 700 ennemis, le pas médian vaut 2,2 ms mais le 99e centile 19,9 ms et le pire 32,7 ms. Les pics tombent sur des pas multiples de 20 (pas 20, 40, 80, 140, 200 : 20 à 26 ms) et sont deux fois identiques d'un lancement à l'autre. La section `armes` fait 15 à 25 ms à ces pas (`sim/arene.gd:533` à `557`), les autres sections restent à leur valeur normale. Aucune arme seule ne dépasse 3,1 ms (pire : `moissonneuse_d_acier`) : c'est la somme de 90 armes prêtes en même temps. Dans la vue suivante, la même salve apporte jusqu'à 276 événements, d'où une image entière de 40 à 46 ms au pire en rendu CPU (sim 25 ms, réception 12 ms).
- **Règle** : « Hitches » et « big fights » (skill, § When to use) ; techniques pour faire moins à la fois, dont le time-slicing (skill, références).
- **Réserve** : le scénario est artificiel, toutes les armes sont montées à t = 0 avec la même recharge. Dans une vraie partie les achats s'étalent et les phases se désynchronisent. Le pas reste sous les 50 ms du 20 Hz, mais huit arènes qui tireraient ainsi sur un même serveur le dépasseraient.
- **Proposition** : décaler la première recharge de chaque arme selon son rang d'achat (déterministe, par la graine). Cela change le moment des premiers tirs : une décision d'équilibrage, pas un correctif. Non appliquée.

### C2 : réception des événements d'effets, en O(impacts × effets vivants) (défaut, corrigé en partie, S)

- **Preuve** : `Arene2D._recevoir` (`visuels/arene_2d.gd:495`) coûte 1,2 ms par vue à 700 ennemis en médiane et 10 ms au 99e centile. Mesuré par instrumentation temporaire (retirée), sur 620 images, `Effets.ajouter` prend en moyenne 1,6 ms par vue, dont l'impact (`_impact_maintenant`) 0,76 ms, `retirer_pieges` 0,42 ms (`visuels/attaques_elementaires.gd:350`, 18 µs par appel avec 150 effets : parcours de tous les effets à chaque impact), `tirer_arme` 0,28 ms et `_retirer_objet_sol` 0,09 ms (`visuels/effets.gd:834`, même schéma). Un piège n'est vivant que dans 2 images sur 400 de ce scénario.
- **Règle** : « faire moins de travail » avant d'optimiser une ligne (skill, § Core workflow, étape 5).
- **Correctif** : commit « Saute la recherche des pièges quand aucun n'est posé ». Compteur de pièges vivants ; le 99e centile de `_recevoir` passe de 10,1 à 7,2 ms. Test de budget : 238 à 244 fois l'étalon avant, 1,4 après, plafond 20.
- **Reste** : `_retirer_objet_sol` (0,09 ms par vue) a le même schéma ; gain trop petit pour un correctif. Le reste de `Effets.ajouter` est du travail utile (création des effets).

### C3 : la boucle par ennemi de l'affichage fait du travail inutile (défaut, corrigé, S)

- **Preuve** : `Arene2D._afficher_echantillon` (`visuels/arene_2d.gd:584`) prend 2,9 à 3,4 ms à 700 ennemis, soit 4 à 5 µs par ennemi et plus de la moitié de `_process`. Deux fonctions y travaillaient en vain pour presque chaque ennemi : `MarquesStatut.poser` (`visuels/marques_statut.gd:57`, appelé à `arene_2d.gd:629`) construisait un tableau et parcourait trois marqueurs même sans statut à marqueur (5,6 à 5,9 fois l'étalon pour mille appels) ; `ReactionsCoups.eclat` et `recul` (`visuels/reactions_coups.gd:95` et `103`) construisaient un dictionnaire vide par appel (`get(id, {})`, 6,6 à 7,0 fois l'étalon pour mille appels des deux).
- **Règle** : « Kill per-frame allocations » (skill, motif 6) : en GDScript, ne pas construire de tableau ou de dictionnaire à chaque image.
- **Correctifs** : deux commits. Après : 1,8 fois l'étalon pour les marqueurs, 3,7 pour les réactions. Sur le scénario de rendu, l'affichage des sprites perd environ 6 % (3,1 à 2,9 ms).
- **Fait (P3)** : chaque `Lutin` retient ce que son sprite montre (identifiant, position, statut, image d'animation) et `_afficher_echantillon` ne recalcule pas l'ennemi dont rien n'a changé ; seuls les marqueurs et la teinte de statut, refaits à chaque image, sont reposés. Un ennemi qui réagit à un coup se refait à l'image suivante, pour revenir au repos. Prototype jeté d'abord (vraie simulation sans armes, 20 Hz de simulation et rendu à 60 i/s, fenêtre de ±10 % autour de 700 puis 1 400 ennemis) : 56 % (700) et 68 % (1 400) des sprites ont une entrée inchangée d'une image à l'autre, 83 % quand tout est arrêté (le maximum est cinq images sur six : l'image d'animation change dix fois par seconde) ; l'affichage perd 19 % à 700 (10e centile 0,94 → 0,76 ms) et 29 % à 1 400 (1,88 → 1,34 ms), au-dessus du seuil de 10 % fixé pour continuer. Code versé, 10e centile de l'affichage des sprites (échantillon lissé compris), deux répétitions, avant → après : naturel (sans armes) 0,92 → 0,70 ms à 700 ennemis et 1,95 → 1,30 ms à 1 400 ; immortel (tous arrêtés) 1,22 → 0,79 ms et 2,29 → 1,41 ms. Les médianes sont plus bruitées (naturel à 700 : 1,08 → 0,80 et 1,15 ms). Limite : quand l'image d'animation change une image sur deux (banc `rendu.gd`, une vue par image à 20 i/s), la moitié des images recalcule tout et paie en plus l'écriture de la clé : médiane de 2,1 → 2,3 ms à 700 ennemis (+10 %), alors que le 10e centile passe de 1,36 à 0,98 ms ; à 60 i/s, cinq images sur six sautent. Gardé par `test_affichage_selectif.gd` (statut, image d'animation, mort qui décale les rangs, changement de famille au même rang, autre ennemi au même point, miroir, recouvrement par la tour, `reinitialiser()`, réaction et mouvement réduit : l'arène qui garde son état montre la même chose qu'une arène neuve) et par `test_cout_affichage_selectif.gd` (700 ennemis dont 9 sur 10 arrêtés : rapport à l'étalon 4,9 contre 6,9 sur l'ancien code, plafond 5,9).
- **Reste** : le parcours de l'échantillon n'est pas sélectif (`Interpolation.echantillon` 0,12 ms à 700 ennemis, décompte par famille, remplissage des teintes, `TirsEnnemis.mettre_a_jour` 0,10 ms) : environ 0,7 ms sur 0,8 restent à 700 ennemis arrêtés. `MultiMesh` n'a pas été essayé : la revue ne le permettait que si la mise à jour sélective ne gagnait rien.

### C4 : un draw call par ennemi dès que plusieurs familles se mêlent (amélioration, L) : fait

- **Preuve** : 700 ennemis d'une seule famille font 24 draw calls ; 700 ennemis des 8 familles en font 747, soit un par sprite (lavapipe : image médiane de 21 à 25 ms). `Arene2D._ennemis` est trié en profondeur (`visuels/arene_2d.gd:164`) : les sprites alternent de famille donc de texture, et le moteur ne peut plus les regrouper.
- **Règle** : « Cut draw calls » (skill, motif 5) : atlas de textures, matériaux partagés.
- **Proposition** : une feuille commune pour toutes les familles (atlas). Cela touche l'import des assets et `Apparence`, donc un lot à part. Le gain en GPU réel n'est pas mesuré : le lavapipe n'en donne qu'un ordre de grandeur.
- **Fait (P4)** : `AtlasUnites` (`visuels/atlas_unites.gd`) recopie au chargement les seules images qu'une animation peut afficher (régions recadrées de `Apparence.placement`, 578 images des 25 feuilles) dans une texture de 2 048 × 2 048, avec 1 px de marge, et `Arene2D` y lit les régions de ses sprites (aucune géométrie en dur : un autre pack redonne un autre atlas). Partagé entre les arènes ; refusé au-delà de 4 096 de côté (Forward+ garantit 4 096), l'arène garde alors une feuille par entité. Lavapipe, scène de comparaison (700 ennemis, 8 familles, 256 marqueurs) : 693 → 21 draw calls ; mémoire de textures 162 → 53 Mo (les 25 feuilles pèsent 126 Mo, l'atlas 16,8 Mo) ; les 24 images sont identiques au pixel avant et après (0 pixel différent, deux fois). Scène de la revue (700 ennemis, 90 armes) : 960 → 284 draw calls, textures 156 → 52 Mo, temps de `_process` inchangé (5,8 ms médiane), image totale du lavapipe dans le bruit (rastérisation logicielle). Coût de construction : environ 100 ms une fois par processus (+ 15 à 45 ms sur la première arène). Gardé par `test_atlas_unites.gd` et `test_arene_2d_atlas.gd` (une texture pour les 26 entités, pixels de chaque image atteignable identiques à la feuille, marge transparente, refus au-delà de la taille permise, rapport à l'étalon de la construction).
- **Fait (T10.9)** : les alliés (`visuels/allies_2d.gd`), les crânes (`visuels/cranes_arene.gd`), l'accessoire du troupeau et la flamme du boss (`visuels/flamme_boss.gd`) lisent leurs images dans le même atlas. `ImagesAnnexes` (`visuels/images_annexes.gd`) dit quelles images demander (régions recadrées de `Apparence.placement`, cases du pack « feu », feuille entière de l'accessoire ; les images d'un allié qui sont déjà celles d'un ennemi de la même feuille ne coûtent rien) et comment les relire ; aucune géométrie en dur, et le repli sur les feuilles d'origine reste. Atlas : 2 048 × 2 052 → 2 048 × 2 115 (16,8 → 17,3 Mo), loin des 4 096 permis. Lavapipe, scène dynamique (260 ennemis des 26 entités qui avancent, s'arrêtent et meurent, six alliés, statuts, impacts, boss et sa flamme, 80 images à 30 i/s) : draw calls 70 → 49 (médiane), pic 86 → 54, mémoire de textures 66,9 → 51,4 Mo ; 0 pixel différent sur ses 80 images et sur les 24 images de la scène de comparaison (deux captures « avant » identiques entre elles). Gardé par `test_atlas_annexes.gd` (une texture pour chaque type de sprite, pixels de chaque image atteignable identiques à la feuille, taille permise). Le gain en GPU réel n'est pas mesuré : le lavapipe n'en donne qu'un ordre de grandeur.

### C5 : les marqueurs d'état coûtent 539 draw calls (amélioration, M) : fait

- **Preuve** : le nœud `Marques` (256 marqueurs, plafond de `visuels/marques_statut.gd:9`) disparaît : -539 draw calls sur 1 458, 37 % du total, avec 90 armes. Chaque marqueur est un fond (disque) puis une forme : deux textures qui alternent, aucun regroupement. Un essai jetable (`z_index = -1` sur les fonds, 1 sur le nœud) fait passer le total de 1 460 à 1 210 (-250) et l'image médiane de 47,7 à 43,4 ms en lavapipe (une seule exécution de chaque, ordre de grandeur).
- **Règle** : motif 5, avec le reste du regroupement par texture.
- **Proposition** : tous les fonds, puis les formes triées par forme. L'ordre de dessin change là où deux marqueurs se recouvrent : décision visuelle, avec nouvelles captures. Non appliquée telle quelle : P2 a gardé l'ordre exact (voir ci-dessous).
- **Fait (P2)** : `MarquesStatut` dessine tous ses marqueurs dans son propre `_draw`, fond puis forme, marqueur après marqueur (même ordre qu'avant), à partir d'un atlas unique (disque et trois formes, 1 px de marge entre les cases). Plus aucun nœud ni sprite. Lavapipe, 700 ennemis et 90 armes (même scène que la revue) : 1 462 → 952 draw calls (-510, 35 %) ; scène de comparaison (700 ennemis, 256 marqueurs, recouvrements) : 1 204 → 693. Les 24 images de la scène de comparaison sont identiques au pixel avant et après (0 pixel différent). Coût CPU de la pose de 256 marqueurs : rapport à l'étalon 7,5 → 2,1. Gardé en CI (sans moteur de rendu, le moniteur de draw calls vaut 0) par `test_marques_regroupees.gd` (aucun enfant quel que soit le nombre de marqueurs, rapport à l'étalon) et `test_atlas_marques.gd` (une texture partagée, pixels identiques aux formes d'origine, rien hors des cases).

### C6 : le rendu CPU à 1 400 ennemis frôle le budget d'une image à 60 i/s (amélioration, L, à relativiser)

- **Preuve** : à 1 400 ennemis et 90 armes, `_process` coûte 9,3 ms (10e centile), 10,8 ms (médiane), 20 ms (99e centile). Avec 3,2 à 3,5 ms de simulation si la partie est locale, cela fait environ 12,5 ms (10e centile) à 14 ms (médiane) avant le moteur et le GPU, sur 16,7 ms.
- **Règle** : budget de l'image (skill, motif 1).
- **Lecture** : à 700 ennemis (une manche chargée) la marge est de 2 fois. Le seuil de 1 400 est un pire cas des tests (`test_cout_du_pas`). Voir P3 et P4.
- **Fait (C6)** : profil par ligne de `_afficher_echantillon` (700 ennemis, 2,3 ms) : recherches par id (recul, gel) 0,9 ms, animation et phase 0,6, marqueurs 0,4, couleur et teinte 0,6. Une foule sans réaction ne devait rien chercher par id : indicateur « calme » par image, `ReactionsCoups.suit`, couleur de chaque famille précalculée (pleine et sous la tour), teinte lue dans le `Lutin` plutôt que par `modulate`, teintes remplies d'un bloc. Banc de la revue (10e centile, machine bruitée), avant → après : affichage des sprites 2,3 → 1,7 ms à 700 ennemis et 4,8 → 3,4 ms à 1 400 ; `_process` 3,9 → 3,2 ms et 6,8 → 5,2 ms. Test de budget `test_cout_affichage_ennemis.gd` : rapport à l'étalon 16,8 → 6,3, plafond 10 (rouge sur l'ancien code, 17,7). 24 images de la scène de comparaison identiques au pixel.
- **Reste (C6)** : `Effets.avancer` (1,1 ms) n'a rien de mesurable à corriger : une vingtaine d'effets seulement sont posés par image, le reste est le travail utile des impacts qui arrivent et des effets élémentaires qui s'animent (hisser `String(effet["kind"])` et inliner `_animation` n'ont rien donné). À 1 400 ennemis `_process` reste vers 5 ms.

### C7 : « pire image de 15 à 20 ms » du banc : non reproduit, pas de cause dans le code (conforme)

- **Preuve** : sur le banc sans simulation, le pire temps d'image à 700 ennemis est de 8 à 9 ms ; à 1 400 il y a des images de 17 à 48 ms, mais elles arrivent en séries d'une dizaine d'images consécutives à 12 ms environ, à des numéros différents d'une exécution à l'autre, y compris sur des images sans nouvelle vue. C'est la charge de la machine partagée, pas une section du code. La pire image reproductible vient de C1.

## Conforme (et ce qui a été vérifié)

- **Pas de simulation** : 700, 1 000 et 1 400 ennemis, en marche ou immobiles, boss, 64 alliés, fin de partie : rapport de 17 à 31, plafonds de test de 40 à 65. La recherche de cibles et les déplacements (`ennemis.avancer`, 0,7 à 1,4 ms) restent linéaires en nombre d'ennemis, autour de 1 µs par ennemi.
- **Pas de fuite** : 600 images à 700 ennemis, objets 4 135 à 4 159, orphelins 0, mémoire statique 86 à 85 Mo.
- **Compilation de pipelines** : 6 pipelines canvas à la première image, 0 ensuite, y compris au premier usage de chaque arme sur 600 images : aucun accroc de compilation. Seule la première image est lourde (165 ms en CPU seul, 245 ms en lavapipe) ; elle est unique.
- **Mini-carte et HUD** : mise à jour à chaque vue seulement (15 Hz), 0,45 ms et 0,1 ms à 700 ennemis. Aucun `_process` coûteux dans `ui/` hors boutique : `scores.gd` et `compteur_ips.gd` ne font presque rien.
- **Compteur d'images** (`ui/compteur_ips.gd`) : mesure 4 fois par seconde.
- **Effets** : le plafond de 200 effets tient (107 à 180 vivants dans le pire scénario), pas de création de nœud en régime établi (pool).
- **Mémoire de textures** : 156 à 158 Mo, stable ; à surveiller si de nouveaux skins sont ajoutés.

## Propositions pour la suite

- **P1** (C1, M) : décaler la première recharge des armes (décision d'équilibrage de Phil).
- **P2** (C5, M) : regrouper les marqueurs d'état : **fait** (un seul `_draw` et un atlas, apparence identique au pixel, -510 draw calls).
- **P3** (C3 et C6, L) : ne remettre à jour que les sprites dont la position ou l'état changent entre deux vues : **fait** (T10.9 ; prototype d'abord, 56 à 83 % des sprites sautés, affichage des sprites -19 à -38 % au 10e centile, apparence identique au pixel). `MultiMesh` non nécessaire.
- **P4** (C4, L) : atlas des familles d'ennemis : **fait** (-672 draw calls sur la scène de comparaison, -109 Mo de textures, identique au pixel), puis alliés, crânes, accessoire du troupeau et flamme du boss (T10.9 : 70 → 49 draw calls sur la scène dynamique, -15,5 Mo de textures, identique au pixel).
- **P5** : relever le coût du rendu sur le GPU et le téléphone cibles ; cette revue n'a pu mesurer que le CPU et un rendu logiciel. **Testé par Phil sur sa machine (30/11), conforme** (A14 de `docs/revue_finale.md`).

Hors périmètre ou à ne pas toucher : `sim/boutique.gd`, `ui/boutique*` et `reseau/protocole.gd` (T12.12 les modifie), plafond de 200 effets (borne dure), `Engine.time_scale`. Aucun constat ne les concerne.
