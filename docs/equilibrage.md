# Équilibrage

Mesure d'une partie : `godot --headless --path . --script res://tools/equilibrage.gd -- --graines 50 --strategie <passive|raisonnable|bonne|toutes>`.
Un joueur seul, une partie complète à pleine vitesse. Les robots vivent dans
`tests/outils/strategies_joueur.gd` ; `tests/unitaires/test_equilibrage_partie.gd` garde les
cibles dans la suite. Une partie qui va jusqu'au boss dure plusieurs minutes : pour essayer un
réglage, lancer `SimulationEquilibrage.jouer(d, graine, robot, 20)`, qui s'arrête à la manche 20
(deux secondes par graine), puis les parties complètes sur les graines 1 à 10.

## Cibles et résultats (T8.21 et T9.26, 26/11/2026)

Catalogue final du lot 9 : 75 armes et 87 améliorations.

| Robot       | Cible                                                       | Mesuré, graines 1 à 10                                                                                                                                                                                  |
| ----------- | ----------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| passive     | tombe au plus tard à la fin de la manche 3 (D16, T8.8)      | manche 3 (tenu par `test_sans_achat_la_tour_tombe_…`)                                                                                                                                                   |
| bonne       | ne tombe pas avant la manche 20 ; bat le boss sur 10 à 30 % | **20 / 20 / 20 / 20 / 20 / 20 / 20 / 20 / 20 / 20** (arrêt à la 20) ; parties complètes : 31, 31 (victoire), 31, 31, 31, 31, 31, 31 (victoire), 25, 31 → minimum 25, médiane 31, **2 victoires sur 10** |
| raisonnable | manche médiane de 18 à 25                                   | 19, 31, 23, 20, 17, 19, 26, 25, 16, 17 → minimum 16, **médiane 20** (31 avant la limite de six armes)                                                                                                   |

La cible « la bonne stratégie ne tombe pas avant la manche 20 » est tenue sur les graines 1 à 10
(`test_le_robot_de_reference_n_est_pas_elimine_avant_la_manche_20`). **Correction du joueur raisonnable (Phil, 26/11/2026)** : sa médiane valait 31 (cinq graines sur dix
atteignaient le boss), parce que le robot bâtissait un arsenal complet de huit armes comme la
bonne stratégie. Il s'arrête désormais à six armes (`ARMES_VISEES_RAISONNABLE`, un joueur
raisonnable ne cherche pas l'arsenal parfait) : médiane 20, minimum 16. Avant : 21, 31, 31, 20, 18,
31, 31, 31, 18, 19 (médiane 31). Resserrer le mur après la 20 n'y changeait rien (graines 2, 3 et 8
passaient le boss même à ×3,6) et aurait supprimé les victoires de la bonne stratégie. La mesure
à 50 graines est à refaire après T9.22 (parties de plus d'une demi-heure pour la bonne stratégie).

Les D16 (passive en manche 3) et D17 (PV et dégâts strictement croissants) sont intacts.

## Ce qui a fait bouger les chiffres

| Réglage (robot « bonne », graines 1 à 10, arrêt manche 20)                 | Manches atteintes                       |
| -------------------------------------------------------------------------- | --------------------------------------- |
| T8.8 : dégâts ×0,2 → ×1,79, PV ×1 → ×2,16 sur les manches 1 à 20           | min 6, médiane 14                       |
| Rampes presque plates (dégâts ×1,01, PV ×1,002)                            | min 8 : la graine 6 manque d'or         |
| Prime des ennemis jaunes ×3, rampes ×1,03 par manche                       | min 17 sur l'ancien catalogue           |
| Catalogue de 75 armes, mêmes réglages                                      | min 5 (graine 4), 3 graines sous 12     |
| Prix des cinq communes promues ramenés à leur rendement                    | min 8, médiane 20                       |
| Primes 4,5 / 5 / 5,5 / 7 par palier                                        | min 13, médiane 20                      |
| **Poids de genre de la boutique : armes ×3 au début, ×2 dès la manche 12** | **toutes les graines atteignent la 20** |

Les rampes de dégâts et de PV ne sont pas le levier des morts précoces. Deux choses décident de
l'arsenal des premières manches :

- **L'or** : les primes du palier jaune (la bonne stratégie tombait en manche 8 faute d'or) ;
- **L'offre** : avec 75 armes, la boutique de départ ne proposait parfois aucune arme abordable
  (les communes sont cinq sur dix-huit communes ; les rares coûtent plus de 500 or). Le poids de
  genre (`poids_genre`, retiré en T12.12) réglait la part d'armes dans les offres sans toucher aux
  raretés ; la boutique a depuis deux lignes fixes de quatre offres (armes puis améliorations).

## Réglages retenus

- `data/difficulte.json` : dégâts ×0,2, ×0,224 et ×0,252 aux manches 1 à 3 (D16), puis ×1,03 par
  manche (×0,417 à la manche 20) ; PV ×1,03 par manche (×1,754 à la manche 20) ; vitesse et
  résistance de T8.8 ; `apres_table` : PV ×2,8 par manche après la 20, dégâts ×1,06.
- `data/ennemis.json` : primes des paliers 4,5 (jaune), 5 (rouge), 5,5 (violet), 7 (bleu), croissantes
  comme l'exige `test_la_force_croit_avec_le_palier` ; le Guerrier apparaît à la manche 2 et le
  Tonneau à la manche 4 ; le boss a 35 000 PV (20 000 avant).
- `data/armes.json` : prix des cinq communes promues, au rendement de leur rareté (lame de fil 110,
  arbalète de bureau 125, étincelle runique 120, bombarde de poche 165, dé pipé 100).
- `data/boutique.json` : poids de rareté de la manche 1 : 30 / 55 / 15 / 0 ; nouveau `poids_genre`.
- `data/partie.json` : la clé `emplacements_armes` est supprimée (plus de plafond d'armes depuis
  le lot 8), gardée par `test_emplacements_armes_n_est_plus_lu_nulle_part`.
- `tests/outils/strategies_joueur.gd` : la bonne stratégie achète d'abord trois armes avant
  l'économie (`ARMES_MINIMUM_BONNE`) ; le joueur raisonnable s'arrête à six armes
  (`ARMES_VISEES_RAISONNABLE`).

## Partie gagnable (Phil, 27/11/2026)

Définition de Phil, citée telle quelle :

> « Pour l'avenir on préparera des scénarios pour jauger la difficulté. Une partie gagnable est une partie
> où on trouve un peu toutes les bonnes armes et améliorations, il faut aussi trouver suffisamment
> d'améliorations d'income. »

Conséquences pour toute mesure d'équilibrage :

- Une partie est **gagnable** quand la boutique a donné au joueur assez de bonnes armes et de bonnes
  améliorations, **et** assez d'améliorations de revenu. Un tirage pauvre (peu de bonnes offres, peu de revenu)
  peut perdre : c'est voulu, pas un défaut d'équilibrage.
- Un résultat se juge donc **sur les graines qui ont donné le bon tirage**, pas sur la médiane de toutes les
  graines. Toute mesure donne la part de graines où le robot a trouvé « les bonnes armes et assez de revenu »
  et son résultat sur ces graines seulement.
- Les scénarios à graine fixe qui servent de référence sont décrits en T12.11 du plan.

## Points ouverts

- Le mur de PV après la manche 20 (×2,8 par manche) a été remplacé par la courbe linéaire de D25 (T12.13) : PV et dégâts
  croissent d'une quantité fixe par manche, les dégâts ennemis en rampe de ×1 à ×3. Il reste à surveiller : la puissance du
  joueur croît sans plafond (améliorations multiplicatives, or inutilisé une fois l'arsenal plein).
- Il n'y a plus d'arme de portée 300 : les portées sont celles de `data/armes.json`, et les archers à 650 ne sont visés
  qu'une fois la mêlée tombée (revue T10.1, C6, C7).
- Les robots sont approximatifs ; une bonne stratégie humaine peut faire nettement mieux ou pire.
- Mesure à 50 graines : après T9.22, et **reprise par T12.9** une fois les armes tardives du lot 12 en place
  (le lot 12 rééquilibre tout) ; aucune valeur de T9.22 n'est donc figée à 50 graines.

## Niveaux d'arme et fin de la vente (T12.1 et T12.1b, 27/11/2026)

Un doublon monte l'arme de niveau (+30 % de dégâts de base, `niveaux.gain_degats`, et un gain de cadence
`niveaux.gain_cadence`), la vente disparaît, et le robot « bonne » ne vend plus ; il monte les niveaux d'une
arme déjà portée quand l'arsenal est plein (`GAIN_NIVEAU` de `strategies_joueur.gd`). Robot « bonne », arrêt à
la manche 20, graines 1 à 10 : `gain_cadence` 0,10 → 19 pour la graine 6 (les autres 20) ; 0,15 → 18 pour la
graine 6 ; **0,20 → 20 sur les dix graines**, valeur retenue. La graine 6 est sensible : une mesure à 50 graines
et un nouveau réglage sont l'objet de T12.9.

## Rampe de dégâts ennemis (proposition du 27/11/2026, appliquée : voir « La mana chère »)

Phil a laissé la décision au lot 12 (T12.9). Mesure du 27/11 sur le robot « bonne », graines 1 à 4, build normal
(avec siphon de mana) et sans siphon ; `apres_table.degats` agit après la manche 20 seulement, donc D16 et D17
(manches 1 à 20) sont intactes à toute valeur.

| Manche | 1,06 (actuel) | 1,10 | 1,14 |
| ------ | ------------- | ---- | ---- |
| 25     | 0,80          | 0,97 | 1,16 |
| 30     | 1,29          | 1,87 | 2,67 |
| 35     | 1,73          | 3,01 | 5,14 |

- PV perdus sans siphon après la manche 20 (graines 1 et 4) : 14 397 et 3 490 à 1,06, contre 24 862 et 6 827 à
  1,14, sans mort avant le boss (manche 31 conservée). 1,10 pèse trop peu (+40 à 60 %) ; 1,18 tue des builds
  (graine 2 : 1 440 → 20 829 PV perdus).
- Avec siphon (`nova_celeste`), la tour reste invulnérable à toute rampe : voulu, le bouclier de mana n'a pas de
  plafond (D12).
- « Raisonnable » tombe avant la manche 20 : la rampe ne l'atteint pas.
- Partie gagnable (10 graines, « bonne ») : victoires sur 3 graines ; à 30 améliorations de revenu ou plus, 3
  victoires sur 6, en dessous 0 sur 4 : le revenu sépare les résultats, l'arme seule non.
- Plancher de défense de 15 % (`reduction_degats_max`, #135) : neutre en jeu tant que la mana siphonnée absorbe
  le reste.

## Suivis : ce qui ne se fait pas

- **Tirs des ennemis à distance (Phil, 27/11/2026 : « on laisse comme ça »)** : purement visuels
  (`visuels/tirs_ennemis.gd`, réglages dans `data/assets.json`), déduits de la vue d'arène. Aucun événement de tir
  ennemi dans `VueArene` ni dans `Protocole` : ne pas l'ajouter.

## Robots du lot 12 (T12.9, première phase, 27/11/2026)

`StrategiesJoueur` suit les règles du lot 12 : plus de vente, un niveau de plus d'une arme déjà portée quand
l'arsenal est plein (valeur : `niveaux.gain_degats + niveaux.gain_cadence`, lue dans les données), les raretés de fin
de partie s'achètent, et la « bonne » stratégie préfère de 2 fois les améliorations de revenu tant qu'elle en a moins de
30 (Phil, 27/11/2026 : « suffisamment d'améliorations d'income »). Mesure de départ, robot « bonne », graines 1 à 10,
catalogue d'avant les 15 armes tardives (T12.7), combat contre le boss limité à 400 s :

| Mesure                                  | Résultat                                                                      |
| --------------------------------------- | ----------------------------------------------------------------------------- |
| Or restant au début du combat du boss   | 99 à 584 or sur 9 graines (la graine 8 tombe en manche 23) : l'or est dépensé |
| Niveaux d'armes au boss                 | 63 à 102 niveaux répartis sur 8 armes                                         |
| Améliorations de fin de partie achetées | 1 à 5 par graine                                                              |
| Améliorations de revenu au boss         | 11 à 28 (le tirage en offre peu : la cible de 30 n'est jamais atteinte)       |
| Boss vaincu en moins de 400 s           | 0 graine sur 9 (une victoire en 142 s sans le boost de revenu, graine 6)      |

La mesure complète (boss, 50 graines, leviers) attend T12.7 (15 armes) et S27 : voir T12.9.

## La mana chère (T12.9, 27/11/2026)

Phil, 27/11/2026 : « arrivé jusqu'au boss avec 1 200 ennemis […] je ne perdais aucun point de vie […] le mana
ça semble trop fort ». Mesure sur `main` avant changement, robot de siphon (armes et améliorations de mana
d'abord, puis « bonne »), graine 5, manche 30 : 8 500 dégâts bruts par seconde, ramenés à 2 600 par l'armure et la
réduction du voile de brume, absorbés par la mana, que le siphon rendait à 4 600 à 5 600 par seconde. Le siphon
verse un débit **par ennemi** : il croît avec la foule et n'avait aucun plafond. Le vol de vie soigne aussi de
400 à 5 000 PV par seconde en manches 24 à 30 sur d'autres graines : non touché ici.

Décision de Phil (D12 inchangé : le bouclier absorbe tout, mais il coûte plus et se recharge moins) :

- `tour.siphon_mana_max_par_s` = **600** : plafond du siphon de mana de toute la tour, par seconde ;
- `tour.mana_cout_par_pv` = **2** : points de mana pour absorber un point de dégât ;
- `apres_table.degats` = **1,14** (au lieu de 1,06 : table ci-dessus).

Mesure (graines 1 à 8, 60 s de combat contre le boss ; « tient » = vivante après ces 60 s) :

| Configuration                   | Siphon : au boss | Bonne : au boss | Raisonnable : au boss (morts) |
| ------------------------------- | ---------------- | --------------- | ----------------------------- |
| Avant (plafond ∞, coût 1, 1,06) | 5/8              | 6/8             | 5/8 (19, 23, 24)              |
| Rampe 1,14 seule                | 5/8              | 5/8             | 4/8 (19, 23, 24, 26)          |
| 600/s, coût 2, 1,14 (retenu)    | 6/8              | 3/8             | 4/8 (17, 19, 23, 24)          |
| 400/s, coût 3, 1,14             | 5/8              | 3/8             | 3/8 (17, 19, 22, 24, 27)      |
| 600/s, coût 1,5, 1,14           | 5/8              | 4/8             | 4/8 (18, 19, 23, 24)          |
| 800 ou 1 000/s, coût 2, 1,14    | 6/8              | 3/8             | 4/8 (17, 19, 23, 24)          |

- Un siphon bien construit tient toujours (graines 4, 5, 6, 7 et 8 tiennent) mais ne reste plus à 100 % : graine 5,
  qui ne perdait aucun PV, passe sous 100 % pendant 79 des 272 secondes mesurées à partir de la manche 24 et
  descend à 82 %.
- Aucune « bonne » ne tombe avant la manche 23 (D17 intacte) ; la tour qui achète tout, jouée par un robot qui
  prend sans réfléchir, ne tenait déjà pas avant le changement (1 graine sur 8 au boss) : pas une référence.
- Le plafond de 600 par seconde ne pèse presque rien face au coût : 800 ou 1 000 donnent les mêmes résultats.
  C'est le coût de la mana qui travaille ; le plafond empêche la foule de le contourner.
- Prix : la « bonne » passe de 6 à 3 graines sur 8 au boss, et la graine 6 de « raisonnable » tombe en manche 17
  (26 avec la seule rampe, 31 avant). La mesure à 50 graines de T12.9 réajuste les leviers de puissance.
- Le plafond ne porte que sur le siphon ; la mana rendue au coup (`mana_au_coup`, 500 à 800 par seconde sur la
  graine 5) n'est pas plafonnée.

## Coût d'un pas de simulation (S27, 27/11/2026)

Profil par section d'un pas d'arène (`Arene.avancer`), catalogue complet, 10e centile de blocs de quatre pas avec
une lecture de la vue (`test_cout_du_pas`) :

| Scénario (90 armes, lot 12 compris) | Avant   | Après        |
| ----------------------------------- | ------- | ------------ |
| aucun ennemi                        | 8,2 ms  | 0,38 ms      |
| 500 ennemis à portée                | —       | 3,1 à 3,9 ms |
| 1 000 ennemis à portée              | 10,1 ms | 5,2 à 5,7 ms |
| 1 000 ennemis et 64 alliés          | 11,0 ms | 5,4 à 5,9 ms |

- Cause principale : le contexte de tir était reconstruit pour chaque arme prête à chaque pas, même sans ennemi à
  sa portée (`communes_par_type`, 60 µs par arme). Il l'est maintenant une fois par pas et seulement si une cible
  existe à portée.
- Le reste vient des coups portés : environ 4 µs par ennemi touché, 8 à 12 µs avec des statuts. Les armes du lot 12
  (auras, ondes et barrages à statuts, portée 1 000 à 1 250) en ajoutent. Le plan vise 5 ms au pire cas : il reste
  à tenir avec 1 000 ennemis, à reprendre en T12.9 (budget actuel du test : 7 ms).
- Comportement inchangé : empreintes de vue identiques avant et après sur 600 pas (catalogue complet) et sous
  charge (1 000 ennemis, 64 alliés), équilibrage identique sur 4 graines pour les trois robots.

## Mesure à 50 graines après la mana chère et la cadence (T12.9, 27/11/2026)

`main` au 27/11/2026 (mana chère #152, cadence des ennemis #157, 15 armes tardives T12.7), graines 1 à 50.
Robots « bonne » (combat contre le boss jusqu'à 600 s), « bonne » avec priorité au siphon de mana (300 s),
« raisonnable » (60 s) ; mesures faites avec un compteur temporaire dans l'arène, retiré (rien dans le dépôt).

| Robot                     | Au boss | Morts avant le boss (manche)                             | Boss vaincu | Or au boss (médiane, min, max) |
| ------------------------- | ------- | -------------------------------------------------------- | ----------- | ------------------------------ |
| « Bonne »                 | 35/50   | 17, 17, 19, 19, 23, 23, 24 ×4, 25 ×3, 26, 27             | **0/35**    | 431, 130, 1 834                |
| « Bonne », siphon d'abord | 32/50   | 17, 17, 22, 23, 23, 24 ×4, 25, 25, 26 ×3, 27, 28, 29, 29 | 0/32        | 408, 134, 1 467                |
| « Raisonnable »           | 25/50   | 9 à 19 (15 graines), 22, 24 ×5, 25, 25, 26, 30           | 0/25        | 383, 174, 619                  |

- **Cible « boss vaincu en moins de 10 min sur 5 graines sur 10 » : non tenue, 0 sur 35 graines au boss.** La tour
  survit au boss (aucune mort pendant les 600 s) mais ne le tue pas : 35 000 PV, jamais plafonnés (Phil, D23), contre
  une puissance insuffisante. C'est le levier de la suite : gains par niveau, raretés tardives, `facteur_degats_max`.
- **Or restant au boss** : 130 à 1 834 or (médiane 431) : l'or est dépensé. La part exacte de l'or gagné reste à
  mesurer avant de dire que la cible de 10 % est tenue.
- **D16/D17** : aucune « bonne » ne tombe avant la manche 17 (deux graines, 17 et 17) ; 41 graines sur 50 passent la
  manche 20. La cible « pas avant 20 sur les graines 1 à 10 » est à vérifier sur ces dix graines après la prochaine
  passe de leviers.
- **Armes en manche 2** : médiane 3, de 1 à 4 (« bonne »), 1 à 5 (« raisonnable ») ; la part d'armes en manche 1
  (`PART_ARMES_AVANT`) n'est plus un levier : depuis T12.12 elle vaut toujours une moitié (4 armes sur 8).

### Vol de vie (Phil l'avait dans son build)

Tour « bonne » : à partir de la manche 20, le vol de vie rend **879 PV/s en médiane** avant le boss (jusqu'à
6 121), soit 97 % des PV que la tour perd ; au boss, 2 306 PV/s pour 3 038 PV/s perdus bruts (76 %). La tour
descend sous 100 % de PV sur 29 graines au boss sur 35 et sous 50 % sur 5 : avec la mana chère, elle **n'est plus
invulnérable**.

Sans vol de vie (même robot, mesure à 120 s de boss) : **1 graine sur 50 atteint le boss**, les autres tombent entre
les manches 17 et 29 : le vol de vie porte la survie du robot, pas seulement le confort. Un plafond par seconde sur
le vol de vie (20 graines, 120 s de boss) : sans plafond 14/20 au boss ; plafond 1 000 PV/s 3/20 ; plafond
400 PV/s 2/20. Un plafond sous le débit médian du boss (2 300 PV/s) casse le robot ; au-dessus, il ne rognerait que
les 5 graines les plus soignées (jusqu'à 6 000 PV/s). Aucun plafond n'est appliqué : proposition à Phil si le vol de
vie reste jugé trop fort.

## Dégâts en % des PV max par coup (D24, T12.9b, 30/11/2026)

Mécanique : chaque coup ajoute `p × PV max` de la cible ; `p` est la somme des exemplaires, bornée par
`partie.json` `ameliorations.pct_pv_max_plafond`, puis multipliée par `pct_pv_max_boss_ratio` sur le boss. **Huit
améliorations** au catalogue (ancestrales et souveraines), valeurs **retenues par le choix C de Phil (30/11/2026)** :
0,5 % par coup pour l'ancestrale, 1,2 % pour la souveraine, plafond 6 %, boss ÷100, prix 2 000 et 4 500 or. Le premier
tableau, à quatre objets et valeurs provisoires, garde la trace des essais. Mesure sur `main` avec la boutique à 8 offres (T12.12), robot
« bonne » (qui valorise la stat), graines 1 à 10, victoire contre le boss en moins de 600 s :

| Réglage (ancestrale / souveraine / plafond / prix)   | Victoires | Graines qui achètent au moins une amélioration D24 |
| ---------------------------------------------------- | --------- | -------------------------------------------------- |
| Référence : aucune amélioration D24 achetée          | 0/10      | 0                                                  |
| 0,25 % / 0,6 % / 3 % / 3 800 à 9 600 or (provisoire) | 2/10      | 4                                                  |
| 0,25 % / 0,6 % (plus faible : 0,15 % / 0,4 %)        | 0/10      | 4                                                  |
| 0,4 % / 1 % / 5 % / prix inchangés                   | 3/10      | 4                                                  |
| 0,5 % / 1,2 % / 6 % / prix inchangés                 | 2/10      | 3                                                  |
| 0,5 % / 1,2 % / 6 % / **2 000 et 4 500 or**          | **4/10**  | 7                                                  |

Quand la tour en achète plusieurs, le boss tombe vite (huit exemplaires : 94 s ; deux exemplaires : 463 s) : la force
d'un exemplaire convient. Ce qui limite est l'**acquisition** : six graines sur dix n'en achètent aucune au prix actuel
(l'or part ailleurs, et quatre offres sur 111 ne sortent pas souvent). Leviers à décider : prix (3 000 à 5 000 et
8 000 à 10 000 posés par D23), nombre d'améliorations D24 dans le catalogue, poids des raretés tardives.

### Mesure à 50 graines avec la « bonne » corrigée (T12.9c, relance dès la manche 14)

`main` au 30/11/2026 (boutique à 8 offres, mur ×2,8, boss non plafonné, #184), robot « bonne », graines 1 à 50,
victoire contre le boss en moins de 600 s. Quatre morts avant le boss dans tous les réglages (graines 13 et 16 aux
manches 24 et 23, graines 27 et 43 à la manche 9) : aucune dans les graines 1 à 10, D17 est intacte.

| Réglage                                                          | Victoires en moins de 600 s | Quartiles du temps de victoire (s) |
| ---------------------------------------------------------------- | --------------------------- | ---------------------------------- |
| Référence, aucune amélioration D24                               | 1/50                        | (une victoire en 23 s)             |
| Provisoire : 0,25 % / 0,6 %, plafond 3 %, prix actuels, 4 objets | 24/50                       | 281 / 388 / 525                    |
| 0,25 % / 0,6 %, plafond 3 %, prix 2 000 et 4 500, 8 objets       | 36/50                       | 157 / 266 / 397                    |
| 0,5 % / 1,2 %, plafond 6 %, prix 2 000 et 4 500, 8 objets        | 38/50                       | 125 / 244 / 325                    |

Les valeurs provisoires sont déjà à la cible de Phil (« boss tué en moins de 10 min sur 5 graines sur 10 ») : 24 sur 50. Les achats D24 se font aussi pendant le combat contre le boss, l'or continuant d'arriver : trois graines
seulement en possèdent une au début du combat, et vingt-quatre gagnent.

## Scénarios de difficulté (T12.11, 30/11/2026)

Une partie se juge selon son tirage (définition de Phil du 27/11). `QualiteTirage` (`tests/outils/qualite_tirage.gd`) qualifie
ce que le joueur a trouvé et porté, puis `ScenariosDifficulte` (`tests/outils/scenarios_difficulte.gd`) rejoue des graines fixes
dont la classe de tirage fixe l'issue attendue : **chanceux → victoire, moyen → boss atteint, pauvre → perdu avant le boss**.

- **Bonne arme** : dans la meilleure moitié de sa rareté au rendement (`Equilibrage.rendement`). Par rareté, parce qu'un
  classement global ne garderait que des armes à 10 000 or. **Bonne amélioration** : ni du revenu, ni commune ni
  peu commune.
- **Mesures d'un tirage** : bonnes armes et part dans l'arsenal, bonnes améliorations et part, améliorations de revenu, or
  dépensé et or gagné (bilan de la partie).
- **Classes** (`QualiteTirage.SEUILS`) : chanceux, moyen, pauvre ; seuils recalés sur le robot « bonne » (voir « Recalage du 30/11/2026 » plus bas).
- **Rapport** : `godot --headless --path . --script res://tools/scenarios_difficulte.gd -- --graines 10 --strategie bonne
--sortie <fichier>` ; `--depuis <fichier>` requalifie sans rejouer (changer un seuil ne coûte pas dix minutes) ;
  `--scenarios` rejoue `ScenariosDifficulte.TOUS`.
- **Deux modes** : `ScenariosDifficulte.GARDE` à `false` (rapport : seule la classe du tirage est exigée, l'issue est imprimée) ou `true` (garde : l'issue attendue est exigée aussi). Il vaut `true` depuis le recalage.

Première mesure (matin du 30/11/2026, avant #180 et #184 ; **périmée**, gardée pour l'historique), boutique à 8 offres (T12.12), graines 1 à 50 :

| Robot       | Tirages (chanceux / moyen / pauvre) | Issues par classe                                                                                               |
| ----------- | ----------------------------------- | --------------------------------------------------------------------------------------------------------------- |
| bonne       | 14 / 33 / 3                         | aucune victoire ; boss atteint : 14/14 chanceux, 31/33 moyens, 1/3 pauvres ; perdus avant : 2 moyens, 2 pauvres |
| raisonnable | 22 / 15 / 13 (seuils de « bonne »)  | 22 victoires sur 50, réparties sur toutes les classes ; 5 perdus avant le boss                                  |

- **À signaler à T12.9** : le robot « raisonnable » bat le boss 22 fois sur 50, la « bonne » jamais. Il bâtit 6 armes et achète
  55 à 72 améliorations distinctes (63 à 256 revenus) contre 25 à 51 (14 à 44 revenus) pour la « bonne » : la victoire vient du volume d'améliorations de
  fin de partie, que le robot « bonne » ne cumule pas. Les classes de tirage sont calées sur la « bonne » seule.
- **Limite** : un tirage se qualifie sur ce que le robot a porté jusqu'à la fin de sa partie ; une mort précoce (graine 43, manche 9)
  donne mécaniquement peu d'objets. Voulu pour les scénarios (c'est le tirage « pauvre » que l'on veut voir perdre), à garder en tête
  pour les graines qui meurent tôt.
- **Rejeu** : six scénarios dans `ScenariosDifficulte.TOUS` (liste dans « Recalage »). Parties complètes : `tools/scenarios_difficulte.gd -- --scenarios` (code de sortie 1 au moindre écart, quelques minutes) ou `SCENARIOS_COMPLETS=1` devant le lanceur de tests ; la suite ordinaire ne joue que leurs premières manches.

### Recalage du 30/11/2026 : robot corrigé (T12.9c), choix C (D24)

Depuis #180 et #184 (le robot « bonne » lit le type de dégâts entier, relance son surplus dès la manche 14) et le choix C de
Phil, la « bonne » gagne 46 parties sur 50 (graines 1 à 50, `origin/main` 1e06b6f) : les 4 autres perdent avant le boss (graines 10 et 44
en manche 24, 31 en manche 8, 43 en manche 9). La difficulté est binaire : un tirage correct gagne, un tirage pauvre perd avant le
boss. Aucune graine n'atteint le boss **sans** le vaincre ; le boss tombe en 21 s à 2 735 s de combat.

- **Issue** : `ScenariosDifficulte.issue` rend « victoire » si le boss tombe en 600 s de combat au plus (`DUREE_BOSS_MAX_S`, cible de
  T12.9), « boss atteint » si sa manche est atteinte sans cela (vaincu plus lentement, ou invaincu), « perdu avant le boss » sinon.
  `SimulationEquilibrage.jouer` rend pour cela `duree_boss_s`.
- **Seuils recalés** : chanceux = 3 bonnes armes, 68 bonnes améliorations et 80 revenus au moins ; pauvre = aucune bonne arme ou moins de
  30 revenus. Sur 50 graines : 8 chanceux (les 8 gagnent en 70 s au plus), 38 moyens (25 gagnent en 600 s ou moins, 13 plus lentement),
  4 pauvres (les 4 perdent avant le boss). Le revenu et les bonnes améliorations font la vitesse ; le tirage moyen est mixte.
- **Scénarios** (rejeu complet, tous conformes) : chanceux 45 et 13 (boss en 50 s et 24 s), moyen 1 et 20 (boss en 1 365 s et 1 630 s),
  pauvre 43 et 10 (perdus en manches 9 et 24).
- **`GARDE` vaut `true`** : l'issue attendue est exigée par `tools/scenarios_difficulte.gd -- --scenarios` et par
  `SCENARIOS_COMPLETS=1` devant le lanceur. Un changement d'équilibrage (robot, rampes, boutique) qui déplace une issue doit
  recaler les graines (`--sortie` sur 50 graines, `--depuis` pour requalifier).

**Répartition brute** (affichée en tête du résumé du rapport, avant les classes), « bonne », graines 1 à 50 : boss vaincu en 600 s ou moins
33 (66 %), boss vaincu en plus de 600 s 13 (26 %), boss atteint et jamais vaincu 0, tour tombée avant le boss 4 (8 %). C'est la
difficulté réelle, sans grille de classes (`ScenariosDifficulte.devenir`).

## Courbe linéaire, rampe des dégâts ×1 → ×3, immunité de tous (D25, T12.13)

Réglages de Phil (30/11) : PV = 1,754 + pente × (manche − 20), dégâts = 0,417 + 0,1 × (manche − 20), dégâts ennemis en rampe
de ×1 (manche 14) à ×3 (manche 30), puis ×3 (`rampe_degats`), immunité de 2 s à l'étourdissement et au gel pour tout ennemi,
plancher de défense à 15 %. Premier essai, ×3 dès la manche 1 : 23 boss tués sur 50 avec 7 morts avant la 20 (rejeté).

Boss tué en moins de 600 s, 50 graines :

| Robot, pente         | Boss tué | Morts avant la 20 | Morts à partir de la 20 |
| -------------------- | -------- | ----------------- | ----------------------- |
| « Bonne », 500       | 27       | 2                 | 21                      |
| « Bonne », 700       | 26       | 2                 | 22                      |
| « Bonne », 1 000     | 21       | 2                 | 26                      |
| « Raisonnable », 700 | 17       | 8                 | 25                      |

Les deux morts de la « bonne » avant la 20 (graines 31 et 43, manches 8 et 9) existent déjà sur `main` (vérifié sur une copie
propre) : la rampe n'y est pour rien, elle ne commence qu'à la manche 14.

**Vingt attaquants au contact.** Tour de la « bonne » rejouée à la manche M, sans armes, N guerriers au contact pendant 60 s
(graines 1 à 10) : aux manches 10 et 20 la tour tombe dès 5 attaquants ; à partir de la 25, elle en encaisse encore 40 sur 2
graines sur 5. Le test n'est pas fiable (verrouillage, aura) : il n'est pas écrit.

**Morts avant la manche 20 tolérées.** Les graines 31 (manche 8) et 43 (manche 9) tombent aussi sur `main` avant D25. D17 reste
gardée sur les graines 1 à 10 : aucune mort de « bonne » avant la 20 (les graines 3, 7 et 10 tombent aux manches 22).

**Scénarios T12.11, recalés (Phil, 01/12/2026).** « Bonne », 50 graines sous D25 (pente 700, rampe ×1 → ×3) : 26 graines
(1 « chanceuse », la 25, et 25 « moyennes ») tuent le boss en 33 à 545 s ; 24 « pauvres » tombent avant lui, aux manches 8 à 28.
Aucune partie n'atteint le boss sans le vaincre en 600 s. Les seuils de `QualiteTirage` séparent déjà ces groupes : victoires à
41 bonnes améliorations au moins et 30 revenus au moins, défaites à 13 bonnes améliorations au plus et 26 revenus au plus
(graines 31 et 43 comprises). Ils ne changent pas. Ce qui change est l'issue attendue : `ISSUE_DE_CLASSE` ne compte plus que deux
issues, victoire pour un tirage chanceux ou moyen, défaite avant le boss pour un tirage pauvre. Scénarios retenus : victoires 25,
45 et 20 (boss en 104, 108 et 545 s) ; défaites 43 (manche 9), 10 (manche 22) et 47 (manche 28), dont deux après la manche 20.

**Garde-fou statistique.** Phil, 01/12/2026 : « les parties où on atteint le boss sans le battre doivent être rares ». La
part des parties qui atteignent le boss sans le vaincre en 600 s (victoire lente ou boss jamais battu) ne dépasse pas 10 %
(`ScenariosDifficulte.PART_BOSS_SANS_VICTOIRE_MAX`, seuil proposé, à confirmer par Phil). `tools/scenarios_difficulte.gd` l'imprime
à la fin du rapport des 50 graines et sort en erreur (code 1) au-delà. Mesure actuelle : 0 sur 50.

## Équité des types de dégâts (Phil, 30/11/2026 : « Les armes doivent être équitables »)

Demande : que les cinq types (tranchant, perçant, magique, siège, chaos) aient un DPS pondéré par armure comparable, en ne touchant
qu'aux valeurs de `data/efficacite.json`. Garde : `tests/unitaires/test_equite_types_degats.gd` (±15 % autour de la moyenne
géométrique des cinq types) ; la table de référence des tests est `tests/outils/matrice_efficacite.gd`.

**Méthode.**

- **DPS d'un type** : moyenne géométrique des DPS de ses 18 armes (les 90 du catalogue, mines, pièges et zones posées compris), chacune
  seule, niveau 1, sans amélioration, contre des ennemis d'armure « aucune » (efficacité 1 pour tous les types), 40 s ; puis multiplié
  par le multiplicateur moyen de sa ligne de la matrice.
- **Armures** : la vraie composition des manches (`Planning`, graines 1 à 100, manches 1 à 30, chaque manche à poids égal, familles
  pesées par leurs PV) : légère 10 %, moyenne 27 %, lourde 25 %, fortifiée 25 %, aucune 12 % (stable de la manche 1 à la 30). Une pondération
  uniforme des six modèles donnait 50 % de fortifiée : fausse.
- **Trois flots d'ennemis qui marchent** vers la tour (PV énormes, contact à 105) : 12 ennemis apparus un toutes les 1,5 s à vitesse
  100 ; 30 ennemis un toutes les 0,6 s à vitesse 70 ; 6 ennemis un toutes les 3 s à vitesse 100. Ce sont des choix de mesure : une autre
  densité peut déplacer les écarts de quelques points.

**Le perçant immobile était un artefact du banc.** Sur dix ennemis immobiles, le perçant paraissait 37 % sous la moyenne (DPS pondéré 391
contre 618 en moyenne) et une première matrice le relevait de 70 %. En marche, ses armes (qui percent des cibles alignées ou posent
des pièges) ne sont plus faibles : −5 %, −14 % et +3 % avec la matrice d'avant. Le seul type franchement trop faible est le chaos, et le magique
et le siège sont un peu trop forts. Un banc d'armes se fait donc avec des cibles qui bougent, et la première matrice (perçant ×2,5) sur-corrigeait.

| Matrice d'avant, écart à la moyenne | tranchant | perçant | magique | siège | chaos |
| ----------------------------------- | --------- | ------- | ------- | ----- | ----- |
| 12 ennemis, un toutes les 1,5 s     | +5 %      | −5 %    | +14 %   | +14 % | −23 % |
| 30 ennemis, un toutes les 0,6 s     | +9 %      | −14 %   | +22 %   | +22 % | −29 % |
| 6 ennemis, un toutes les 3 s        | 0 %       | +3 %    | +3 %    | +14 % | −17 % |
| 10 ennemis immobiles (artefact)     | +18 %     | −37 %   | +37 %   | +10 % | −11 % |

**Deux matrices candidates** (colonnes légère, moyenne, lourde, fortifiée ; « aucune » et le boss restent à 1) :

| Type      | Matrice d'avant | B                   | E                   |
| --------- | --------------- | ------------------- | ------------------- |
| tranchant | 1, 2, 1, 1      | 0,95, 2, 0,95, 0,95 | 1, 2, 1, 1          |
| perçant   | 2, 1, 1, 1      | 2, 1,1, 1,1, 1,1    | 2, 1,1, 1,1, 1,1    |
| magique   | 1, 1, 2, 1      | 0,9, 0,9, 2, 0,85   | 0,95, 0,95, 2, 0,9  |
| siège     | 1, 1, 1, 2      | 0,85, 0,85, 0,85, 2 | 0,9, 0,9, 0,9, 2    |
| chaos     | 1, 1, 1, 1      | 1,4, 1,3, 1,25, 1,2 | 1,4, 1,3, 1,3, 1,25 |

Les deux tiennent ±15 % sur les trois flots (pire écart : −14 % pour le chaos du flot dense). Robots, graines 1 à 10, avant le rééquilibrage
puis avec chacune :

| Mesure                         | Avant        | B                                | E                                                               |
| ------------------------------ | ------------ | -------------------------------- | --------------------------------------------------------------- |
| « passive » (D16)              | manche 3     | manche 3                         | non rejouée                                                     |
| « bonne » : victoires, minimum | 9/10, 24     | 8/10, **manche 18** (D17 rompue) | 10/10, 31                                                       |
| « raisonnable »                | 7/10, min 20 | 7/10, min 19                     | non rejouée                                                     |
| Scénarios dans leur classe     | 6 sur 6      | 2 sur 6                          | 0 sur 6 (graines 1, 20 et 43 gagnent à tort ; 45 ne gagne plus) |

B nerfe le tranchant, le magique et le siège : les robots bâtissent leur arsenal sur les mines et zones communes (pétard de rempart, faucille,
sablier, chausse-trape) et la « bonne » tombe plus tôt. E garde D17 mais rend la partie plus facile. **Aucune matrice n'est choisie** : la
difficulté change avec T12.13, la matrice sera remesurée sur cette base (équité, D16/D17, boss en moins de 600 s sur au moins 25 graines
sur 50) et les scénarios recalés à ce moment. Effets de bord de toute matrice qui monte le chaos : les épines et l'aura mixte (type chaos)
gagnent 20 à 40 % contre les armures de vague, et l'infobulle d'une arme liste ses quatre armures.

### Retenue : la variante F (01/12/2026, sur la base D25)

D17 est une décision de Phil : E la rompait (la « bonne » tombait en manche 18 sur la graine 7) et B aussi (manche 18). La variante F ne
baisse aucun type : seuls le perçant et le chaos montent. Colonnes légère, moyenne, lourde, fortifiée (« aucune » et le boss à 1) :
tranchant 1, 2, 1, 1 ; perçant 2, 1,15, 1,15, 1,15 ; magique 1, 1, 2, 1 ; siège 1, 1, 1, 2 ; chaos 1,5, 1,4, 1,3, 1,3. Une recherche
sur les trois flots donne ±13,5 % au pire sans aucun affaiblissement ; les nerfs de 0,95 à 0,98 sur le magique et le siège ne
gagnent que 0,5 à 1 point d'équité de plus (13 % à 12,5 %) et ne sont donc pas nécessaires.

| Critère (base D25, main 4ab81b8)                | Avant (main)                        | F                                                                        |
| ----------------------------------------------- | ----------------------------------- | ------------------------------------------------------------------------ |
| Équité en marche (±15 %)                        | chaos −29 %, magique et siège +22 % | pire écart 13,5 % (perçant −12 %, chaos −13 % au flot dense)             |
| D16 : « passive »                               | manche 3                            | manche 3                                                                 |
| D17 : « bonne », graines 1 à 10                 | aucune mort avant la 20             | minimum manche 25, 5/10 victoires (« raisonnable » : minimum 24, 5/10)   |
| Boss tué en 600 s ou moins, 50 graines          | 26                                  | 30 (60 %) ; vaincu plus lentement 4 (8 %) ; tour tombée avant le boss 16 |
| Garde-fou (boss atteint sans victoire en 600 s) | 0 %                                 | 8 % (plafond 10 %)                                                       |
| Scénarios                                       | 6 sur 6                             | 6 sur 6 après recalage (voir ci-dessous)                                 |

**Scénarios recalés pour F.** Sur 50 graines la « bonne » donne 1 tirage chanceux (la 34), 32 moyens (29 victoires, 3 boss non
battus en 600 s) et 17 pauvres (16 défaites). Les graines 25 (désormais « moyen ») et 10 (désormais une victoire en 71 s) sortaient de
leur classe : 25 devient 34 (chanceux, boss en 294 s) et 10 devient 11 (pauvre, 8 revenus, tombée en manche 22). Les autres restent :
victoires 45 (142 s) et 20 (134 s), défaites 43 et 47 (manche 22). Rejeu complet : 6 conformes.

**Garde-fou à surveiller (Phil, 01/12/2026).** Le plafond reste à 10 % ; F porte la part des parties qui atteignent le boss sans le
vaincre en 600 s à 8 % (4 graines sur 50 : 6, 21, 28 et 32), contre 0 % sur `main` D25. La prochaine retouche d'équilibrage (matrice,
rampes, boutique) relance `tools/scenarios_difficulte.gd -- --graines 50 --strategie bonne` et regarde cette ligne avant de pousser.

## Le robot « bonne » monte ses meilleures armes (T10.10, 01/12/2026)

Outil de mesure seul : `data/` et le jeu ne changent pas. Avant, 91 % des niveaux d'armes allaient à des communes (7 688 sur 8 417,
50 graines) : la « bonne » remplissait ses huit places de communes, bon marché, puis n'avait plus que leurs niveaux à acheter.

- **Niveaux** (`StrategiesJoueur._vaut_un_niveau`) : le niveau d'une arme dont le débit de base (`dps_estime`) est sous 40 %
  (`RAPPORT_NIVEAU_MIN`) de celui de sa meilleure arme portée ne vaut rien ; l'or reste pour un meilleur niveau ou pour les améliorations.
  Le rendement par or (`Equilibrage.rendement`) ne départage pas : il est resserré par construction (commune 0,43 ; rare 0,7 à 0,9 ;
  souveraine 1,2 à 1,35), un seuil dessus laissait 85 % des niveaux aux communes.
- **Arsenal plein** : une arme neuve au moins aussi rentable que la meilleure portée entre encore (il n'y a plus de plafond dans le jeu).
  Sans cette porte, la rare offerte en manche 15 ne trouvait pas de place : 77 % sur des communes et une mort en manche 18 (D17).
- **Mesure** : `tools/equilibrage.gd` imprime désormais la part des niveaux sur des communes.

| Critère                                | Avant                | Après                                                |
| -------------------------------------- | -------------------- | ---------------------------------------------------- |
| Niveaux sur des communes, 50 graines   | 91 % (7 688 / 8 417) | 16 % (72 / 445)                                      |
| D17 : « bonne », graines 1 à 10        | minimum manche 25    | minimum manche 26, 7/10 victoires                    |
| Boss tué en 600 s ou moins, 50 graines | 30 (60 %)            | 34 (68 %) ; plus lentement 2 (4 %) ; tombée avant 14 |
| Garde-fou (boss atteint sans victoire) | 8 %                  | 4 % (plafond 10 %)                                   |
| Scénarios                              | 6 sur 6              | 6 sur 6 après recalage                               |

Le robot « raisonnable » ne change pas. Moins de niveaux et plus d'armes (9 à 20 portées) : les tirages se qualifient autrement
(5 chanceux, 32 moyens, 13 pauvres), d'où des graines de scénarios recalées sans toucher `ISSUE_DE_CLASSE` : chanceux 45 (boss en
145 s), moyens 4 (24 s) et 7 (212 s), pauvres 31 (3 revenus, manche 8), 17 (10 revenus, manche 26) et 16 (manche 30). Rejeu complet :
6 conformes, `GARDE` à `true`. Deux essais écartés : un gain de niveau réel (la cadence plafonne au niveau 16, le gain grandit ensuite)
fait gagner les armes déjà montées, donc les communes (92 %, D17 cassée) ; la même règle sans la porte de l'arsenal plein, voir plus haut.

## Calage sur la map (Phil, 01/12/2026, lot 14)

Décisions de Phil : la règle « chiffres originaux » est levée (#207) ; la courbe de difficulté de la map, exponentielle, remplace la
progression linéaire de D25 (1A) ; nos ajouts de fin de partie restent au-dessus des quatre paliers de la map (2A) : raretés
ancestrale et souveraine, armes et améliorations tardives, D24. Les noms, les textes et les graphismes restent les nôtres ; ni le
fichier de la map ni ses données brutes ne sont dans le dépôt, seulement nos valeurs calculées dans `data/*.json`.

### Méthode

1. **Correspondance** : chaque élément de la map est associé à un élément de notre catalogue par palier de prix (rareté), type de dégâts,
   puis ressemblance de mécanique (ciblage, statuts, classe de portée, cadence) ; affectation optimale par palier et par type. Un
   appariement faible (mécanique trop différente) ou une arme dont les dégâts dépendent du mana, des PV ou des améliorations ne reprend
   que le prix du palier.
2. **Un facteur fixe par grandeur**, puis calcul de nos valeurs. Aucun chiffre n'est ajusté à la main pour « faire gagner » le robot.

| Grandeur | Facteur | Choix                                                                                                                                                    |
| -------- | ------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| PV       | ×0,2    | l'échelle où nos armes de départ (≈ 21 DPS) valent déjà 0,2 fois celles de la map ; la tour passe de 1 000 à 300 PV, les ennemis à 60 ou 120 PV          |
| Dégâts   | ×0,2    | même facteur que les PV : le rapport dégâts sur PV, donc le temps pour tuer et pour être tué, est celui de la map                                        |
| Or       | ×0,2    | paliers de prix 100, 400, 1 000, 2 000 ; départ 1 000, revenu 10 or/s puis +1 or/s par manche, relance 50 puis +10 sans remise à zéro                    |
| Temps    | ×1      | manche de 30 s, pas de 20 Hz, versement de 10 s (la map verse chaque seconde : montant ×10)                                                              |
| Distance | ×1,083  | 1 300 / 1 200 (notre rayon d'apparition garde 1 300) : appliqué aux vitesses des ennemis, du chariot et du boss ; portées d'arme : même classe de portée |

### Appliqué

- **Économie** (`economie.json`, `boutique.json`) : départ, revenu par manche sur 41 lignes, primes de 2 et 4 or sans palier de manche,
  chances de tirage de rareté recalculées manche par manche (la commune fixe de la boutique comprise), relance.
- **Tour** (`partie.json`) : 300 PV, armure 0, aucune régénération.
- **Efficacité** (`efficacite.json`) : la table de la map remplace la variante F (#191) : ×2 pour la bonne paire (tranchant contre
  moyenne, perçant contre légère, magique contre lourde, siège contre fortifiée, l'armure « héros » de la map), ×1 partout ailleurs, chaos
  neutre.
- **Armes** (`armes.json`) : prix du palier ; DPS par cible de l'arme équivalente × 0,2, recharge conservée ; classe de portée de la map.
  Les armes de fin de partie gardent leurs ratios de Phil (1,2 × ancestrale, 1,5 × souveraine le rendement de la meilleure épique du
  type, `test_armes_tardives`) : le prix de l'épique a doublé, leurs dégâts ont baissé d'autant.
- **Améliorations** (`ameliorations.json`) : prix et rareté du palier de la map, valeurs en pourcentage reprises telles quelles, valeurs
  plates ×0,2 (PV, régénération, bouclier de mana, or par versement). Fin de partie : les paliers de dégâts gardent leurs rapports 1,2 et
  1,5 à l'épique ; les quatre ancestrales D24 passent de 2 000 à 3 000 or pour rester au-dessus de l'épique. Plafond du produit des dégâts
  (`facteur_degats_max`) de ×20 à ×50 : toutes les améliorations appariées ensemble donnent ×32.
- **Ennemis** (`ennemis.json`) : PV, dégâts, prime, vitesse et cadence de l'ennemi équivalent ; les paliers de couleur ne changent plus
  les chiffres (les huit habillages de la map sont identiques). Chariot d'or aux manches 13 et 25, sans PV de manche. Boss : 4 000 000 PV,
  5 000 dégâts toutes les 0,5 s, sans multiplicateur de manche.
- **Courbe de difficulté** (`difficulte.json`) : 41 lignes (PV ×4,45 à la manche 10, ×25 à la 20, ×333 à la 30 ; dégâts ×3,85, ×30,
  ×396 ; vitesse +10 % par manche au début ; résistance au contrôle jusqu'à 0,1), puis un facteur par manche (`apres_table`). Les
  accélérations par temps de partie (ajout de T8.8) sont retirées : la map n'en a pas.
- **Mécaniques ajoutées en TDD** (`sim/`) : groupes d'apparition de 1 à 4 ennemis (22/15 en moyenne, `apparition_groupes`) et plancher
  de 0,4 s ; dégâts subis par les ennemis ×0,9 par manche dès la 21e (`degats_subis`) ; dégâts ennemis multipliés à chaque coup donné à
  la tour (`par_coup`) et à chaque seconde (`par_seconde`) ; boss dont les dégâts ×1,1 et le délai ×0,98 à chaque coup ; manches du chariot
  (`convoi.manches`) ; coût de relance sans remise à zéro (`relance.remise_a_zero`).

### Non appliqué

- Pointes (16 améliorations de la map, valeurs plates de dégâts renvoyés) : notre stat est un ratio, sans conversion honnête.
- Bouclier de mana qui se recharge de 5 % par seconde, relances gratuites de départ et bonus par palier de temps, préparation de 60 s
  (probable, non confirmée), durée de vie de 18 s du chariot (il atteint la tour en 16 s à sa vitesse), Death Revenant.
- Effets secondaires des améliorations appariées (régénération en plus des PV, puissance critique, etc.) : un effet par amélioration, comme le
  veulent les tests de catalogue.
- Équité des types (#191) : plus un objectif. Le siège de la map frappe nettement plus fort (+85 à +96 % de la moyenne géométrique des
  cinq types, pondéré par armure), le perçant et le chaos moins (−19 à −35 %) ; `test_equite_types_degats` ne garde plus qu'un écart grossier
  (×0,4 à ×2,5).
- Le rendement par or ne croît plus avec la rareté (c'est celui de la map : la rareté achète zone et effets) ; `test_contenu` garde un
  rapport de 1 à 5 entre paliers.

### Mesures, robot « bonne » (`tools/scenarios_difficulte.gd`)

| Mesure                                   | Avant (`main`, 64035fa)       | Après le calage                                      |
| ---------------------------------------- | ----------------------------- | ---------------------------------------------------- |
| Boss vaincu en 600 s ou moins            | 7 sur 10 (graines 1 à 10)     | **0 sur 10, 0 sur 50**                               |
| Tour tombée avant le boss                | 3 sur 10 (manches 27, 27, 26) | **10 sur 10, 50 sur 50**                             |
| Manche de la mort, graines 1 à 10        | 26 et 27 pour les 3 morts     | 11, 20, 14, 15, 9, 9, 11, 21, 17, 11 (minimum **9**) |
| Manche de la mort, 50 graines            | non rejouée                   | minimum 8, médiane 15, maximum 29                    |
| Morts avant la manche 20                 | 0 sur 10                      | 8 sur 10 ; 42 sur 50                                 |
| Garde-fou « boss atteint sans victoire » | 0 %                           | 0 % (le boss n'est jamais atteint)                   |
| D16 : « passive »                        | manche 3                      | manche 2 (tenue : « au plus tard à la manche 3 »)    |
| D17 : « bonne », aucune mort avant la 20 | tenue                         | **rompue** (manche 9 au plus tôt)                    |

Ce que le calage fait : la courbe de la map est conçue pour tuer tous les joueurs sauf un (dernier survivant, boss après la manche 30).
Appliquée au robot « bonne » par un facteur fixe, elle le tue entre les manches 8 et 29 sans qu'il atteigne le boss. Décomposition
(graines 1 à 6, manche atteinte) : réel 11, 20, 14, 15, 9, 9 ; sans montée par coup 15, 21, 14, 15, 9, 16 ; sans montée par seconde, sans
dégâts subis ou avec une tour de 1 000 PV : inchangé ; sans groupes d'apparition 11, 17, 14, 13, 12, 11. **Ce n'est donc ni la tour, ni les
mécaniques ajoutées** : c'est la courbe de PV et de dégâts elle-même contre l'arsenal que le robot réunit avec l'économie de la map. À titre
d'essai (non appliqué), comprimer PV, dégâts et vitesse de la courbe à la puissance 0,5 donne 31, 31, 20, 31, 21, 31 (le boss est atteint 4
fois sur 6), à la puissance 0,7 : 15, 31, 25, 17, 12, 16.

### Décision de Phil du 02/12/2026 : « B et C » (D26)

> « B et C » : B, on garde la courbe exacte de la map et D17 (« aucune mort de bonne avant la manche 20 ») est levée, le jeu devient une
> survie à la manière de la map ; C, on renforce le robot de mesure « bonne » pour qu'il joue comme un bon humain.

D26 est écrite dans `docs/superpowers/specs/2026-11-25-retours-partie-design.md`. Ce qui est levé est la cible de mesure attachée à D17 ; la montée
continue de D17 (PV et dégâts strictement croissants à chaque manche) reste vraie et testée.

**Le robot « bonne » renforcé** (`tests/outils/strategies_joueur.gd`, rien ne change dans `data/`), mesuré sur les graines 1 à 10 à chaque essai
(médiane des manches atteintes) :

| Essai                                                                                              | Médiane, graines 1 à 10       |
| -------------------------------------------------------------------------------------------------- | ----------------------------- |
| Robot d'avant (après le calage)                                                                    | 12,5 (9 à 21)                 |
| Épargne pour la meilleure offre (attendre un achat à 1 000 ou 2 000 or), bonus de rareté           | 9 : **écarté**                |
| Survie valorisée plus tôt, bouclier de mana valorisé                                               | 11,5 à 12 : **écarté**        |
| Survie sans poids (la tour tombe sous le nombre, pas par l'usure)                                  | 16                            |
| + arsenal sans plafond (huit armes avant)                                                          | 20                            |
| + revenu valorisé toute la partie, relance de tout le surplus dès la manche 1                      | 20,5, 3 boss atteints         |
| + survie, mana et PV valorisés dès la manche 28 (le boss frappe à 5 000 et monte de 10 % par coup) | **20,5, 3 boss, 2 victoires** |

Les niveaux d'arme ne changent presque rien (médiane 19 sans niveaux, 20 avec) ; le robot en monte beaucoup sur des communes, dont le niveau est un des
meilleurs rendements de la map (les deux tests T10.10 sont réécrits en conséquence). Réserve en or plus haute ou nulle : pire.

**Avant et après, robot « bonne »**

| Mesure                             | Avant le calage (`main`, 64035fa) | Calage, robot d'avant (graines 1 à 10) | Calage, robot renforcé (graines 1 à 10) | Robot renforcé, 50 graines |
| ---------------------------------- | --------------------------------- | -------------------------------------- | --------------------------------------- | -------------------------- |
| Manche médiane atteinte            | 31 (7 victoires sur 10)           | 12,5                                   | **20,5**                                | **17**                     |
| Boss atteint                       | 7 sur 10                          | 0                                      | 3                                       | 7 (14 %)                   |
| Boss vaincu en 600 s ou moins      | 7 sur 10                          | 0                                      | 2                                       | 3 (6 %)                    |
| Boss atteint, jamais vaincu        | 0                                 | 0                                      | 1                                       | 4 (8 %)                    |
| Mort entre la manche 20 et le boss | 3 sur 10                          | 2                                      | 2                                       | 13 (26 %)                  |
| Mort avant la manche 20            | 0                                 | 8                                      | 5                                       | 30 (60 %)                  |
| D16 « passive »                    | manche 3                          | manche 2                               | manche 2                                | manche 2 (10 graines)      |

Distribution des manches atteintes sur 50 graines (manche, nombre de graines) : 8 (2), 11 (3), 12 (5), 14 (3), 15 (4), 16 (6), 17 (4), 18 (2), 19 (1), 20 (2), 21 (1), 22 (5), 23 (1), 24 (2), 29 (2), 31 (7). Médiane 17.

**Scénarios** (`ScenariosDifficulte`) : quatre issues, victoire sur le boss, boss atteint, mort après la manche 20 (manche 20 comprise) et mort avant. Les
classes de tirage sont recalées (`QualiteTirage.SEUILS` : chanceux 25 bonnes armes, 8 bonnes améliorations, 40 revenus ; pauvre sous 26 revenus), et
chacune admet les issues mesurées sur 50 graines : **chanceux** (7) : le boss est atteint, battu 3 fois sur 7 (victoire ou boss atteint) ; **moyen** (3) :
mort après la 20 ; **pauvre** (40) : mort avant la 20 pour 30, après pour 10. Six scénarios, `GARDE` à `true` : 4 (chanceux, victoire, boss en 8 s),
9 (chanceux, boss atteint), 21 et 37 (moyens, morts en manche 29), 10 (pauvre, manche 16) et 31 (pauvre, manche 21).

**Garde-fou « boss atteint sans victoire »** (plafond 10 % des parties, Phil 01/12) : 8 % (4 sur 50), tenu. Il est presque vide de sens, parce que
seules 7 parties sur 50 atteignent le boss ; proposition de remplaçant : « au moins la moitié des parties qui atteignent le boss le battent en
600 s », aujourd'hui 3 sur 7 (43 %). Non appliqué, en attente de Phil.

**Reste à l'équilibre actuel** : la victoire exige un tirage riche (au moins 27 bonnes armes, 41 revenus, 100 000 or gagnés) ; aucune graine sous
100 000 or ne dépasse la manche 29.
