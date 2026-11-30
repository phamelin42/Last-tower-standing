# Revue tower-defense (T10.1)

Revue du 30/11/2026 sur `main` à 1e06b6f (D24, boutique à 8 offres, mur ×2,8, boss au corps à corps), Godot 4.7.2. Méthode du skill `tower-defense` : relier la courbe de puissance du joueur à celle des vagues, vérifier chaque contre, et ne proposer que ce qui est mesuré. **Rien n'a été changé dans le jeu** : les propositions attendent la décision de Phil.

## Ce qui a été mesuré, et comment

- **Parties de robots** : `StrategiesJoueur` (« bonne », « raisonnable », « passive ») jouées en entier par `Partie`, graines 1 à 10, jusqu'à la manche 31 (le boss). Une trace par seconde de jeu relève, à chaque début de manche : or détenu, revenu, armes, ennemis vivants, PV de la tour, dégâts infligés et éliminations depuis la manche précédente, or gagné, dépensé et part des primes ; les PV perdus sont cumulés par manche. Les graines 1 à 10 sont celles de D17 ; la cible du mur et du boss, elle, a été mesurée à 50 graines par T12.9 (`docs/equilibrage.md`) et n'est pas refaite.
- **Banc de DPS par arme** : une `Arene` avec une seule arme (niveau 1, aucune amélioration), des ennemis immobiles presque invulnérables, 30 s de jeu. 10 ennemis ou 60, par armure, et un seul ennemi. Les dégâts sont ceux de `VueArene.degats_infliges`.
- **Bancs ciblés** : portée (un ennemi immobile posé à 350 et à 650 de la tour), ciblage (six guerriers au contact et cinq archers à 650), archers contre armes courtes et longues, niveaux d'une arme (1, 5, 10, 20 et 37).
- **Données** : `data/difficulte.json`, `ennemis.json`, `partie.json`, `efficacite.json`, `armes.json`, `boutique.json`, lues par un script. Les chiffres « calculés » (nombre d'ennemis par manche) le sont d'après `partie.json`.

Les scripts de mesure sont dans le scratchpad de la session et ne sont pas versés. Aucun changement de code ni de données ; seul ce document est ajouté.

## Chiffres clés

Robot « bonne », graines 1 à 10, médiane sur les graines encore en jeu. Ce qui est lu à la manche _m_ est mesuré pendant la manche _m_ (le début de la suivante). 9 graines sur 10 atteignent le boss (la graine 10 tombe en manche 24) ; le « raisonnable » en amène 8 sur 10 (graines 3 et 2 en manches 20 et 24) ; le « passive » tombe en manche 3 sur les dix graines.

| Manche | Ennemis apparus (calculé) | Éliminations | Vivants en fin de manche | PV perdus (médiane, max) | Graines avec perte | Dégâts infligés |
| ------ | ------------------------- | ------------ | ------------------------ | ------------------------ | ------------------ | --------------- |
| 2      | 16                        | 14           | 6                        | 0, 4                     | 2/10               | 1 585           |
| 5      | 18                        | 18           | 5                        | 0, 24                    | 2/10               | 3 478           |
| 10     | 23                        | 20           | 10                       | 0, 101                   | 1/10               | 11 490          |
| 14     | 31                        | 28           | 10                       | 0, 0                     | 0/10               | 15 418          |
| 18     | 47                        | 44           | 12                       | 0, 7                     | 1/10               | 50 658          |
| 20     | 62                        | 56           | 17                       | 0, 665                   | 3/10               | 60 266          |
| 22     | 94                        | 84           | 32                       | 0, 411                   | 3/10               | 563 447         |
| 23     | 125                       | 72           | 92                       | 34, 1 587                | 7/10               | 1 515 760       |
| 24     | 188                       | 68           | 176                      | 213, 1 918               | 7/10               | 4 355 079       |
| 26     | 300                       | 113          | 506                      | 690, 1 246               | 6/9                | 44 654 746      |
| 28     | 300                       | 147          | 694                      | 873, 3 052               | 7/9                | 119 196 015     |
| 30     | 300                       | 41           | 1 108                    | 561, 3 479               | 6/9                | 752 086 193     |

## Constats

### C1 : vingt-deux manches sans danger, puis un mur (amélioration, décision de design)

- **Preuve** : la médiane des PV perdus vaut **0 de la manche 2 à la manche 22** (31 manches au total, boss compris) ; avant la manche 23, trois graines sur dix au plus perdent des PV, et jamais plus de 665 (manche 20). L'or détenu est dépensé (12 à 125 or au début de chaque manche) : le robot n'est pas à l'aise faute d'or, il l'est faute de menace. Dès la manche 23 sept graines sur dix perdent des PV, et les vivants en fin de manche passent de 32 (manche 22) à 92, 176, 506, 694, puis **1 108** au début de la manche 31, contre 17 en manche 20.
- **Règle** : « Aim for 0.6-0.95 with breathers between spikes » et l'avertissement sur les séries de vagues triviales (skill, étape 4). Ici toutes les vagues jusqu'à la 22 sont triviales pour un joueur correct, puis le mur arrive d'un coup.
- **D16 et D17** : conformes (voir plus bas). La cible « la bonne stratégie ne tombe pas avant la manche 20 » impose une courbe douce avant la 20 ; la platitude vient de ce qu'aucune vague ne sert de pic.
- **Proposition P1** (décision de Phil) : si la tension devait venir plus tôt, la lever dans les manches 8 à 20 seulement (un pic isolé, par exemple une manche à `pv` ×1,5 puis un repos), sans toucher aux 20 premières valeurs de D17 ; ou l'accepter : le jeu est conçu pour que le joueur soit à l'aise jusqu'à la 22.

### C2 : le mur après la manche 20 gagne dès la manche 26 (amélioration, point ouvert de `docs/equilibrage.md`)

- **Preuve** : le mur multiplie les PV des ennemis par 2,8 à chaque manche (×13,8 en manche 22, ×845 en 26, ×6 627 en 28, ×145 468 en 31). Les dégâts infligés par la tour croissent de ×3,0 par manche de la 22 à la 26 (563 447, 1 515 760, 4 355 079, … 44 654 746), puis de ×1,6 de la 26 à la 28 (119 196 015) et de ×2,5 de la 28 à la 30 (752 086 193) : sous le facteur 2,8 du mur. Les éliminations plafonnent à 113 puis 147 par manche pour 300 apparus, et tombent à **41 en manche 30**. Ce n'est pas la tour qui cède (PV perdus médians de 561 à 873 par manche), c'est la file des vivants qui grossit.
- **Règle** : « HP growth 1.15 holds for 30 waves while 1.25 walls by wave 2 » (skill, étape 3). Le mur de ×2,8 est une rupture de pente, pas une courbe.
- **Réserve** : le boss n'a pas de mur : 35 000 PV fixes, mesuré par T12.9 à 33 victoires sur 50 en moins de 600 s ; la file de 1 108 ennemis n'est pas le boss.
- **Proposition P2** (décision de Phil) : une pente en deux temps après la 20 (par exemple ×1,6 jusqu'à la 26 puis ×2,8), pour que la bascule arrive plus tard et plus nettement lisible, ou garder le mur et ajouter un indicateur de file au HUD. Chiffrer d'abord par `SimulationEquilibrage` à 50 graines avant de choisir.

### C3 : le plancher d'apparition de 0,1 s fixe 300 ennemis par manche dès la 25 (amélioration, S)

- **Preuve** : l'intervalle part de 2,0 s et baisse de 0,08 s par manche jusqu'au plancher de 0,1 s (manche 25) ; 30 s de manche donnent donc 15 ennemis en manche 1 et **300** à partir de la manche 25 (calculé). Les vivants mesurés suivent (506 en manche 26, 1 108 en 31).
- **Règle** : « Spike, breather, spike » : après la manche 25 l'apport est constant, plus aucun creux.
- **Proposition P3** : un plancher à 0,2 s (150 ennemis) plafonnerait la file visuellement (voir aussi `docs/revues/performance.md`, C1 : le coût des armes à 1 000 ennemis) ; à mesurer avec P2 plutôt que seul.

### C4 : contres d'armure, deux types sur cinq dominent (amélioration, décision de design)

- **Preuve** : la table `efficacite.json` ne donne qu'un ×2 par type (tranchant contre moyenne, perçant contre légère, magique contre lourde, siège contre fortifiée, chaos aucun) ; « aucune » et le boss sont à ×1 pour tous. Pondérés par les PV des six modèles (légère 4,3 %, moyenne 15,3 %, **lourde 24,9 %, fortifiée 49,8 %**, aucune 5,7 %), les DPS du banc à 10 ennemis donnent, par arme médiane : tranchant 678, magique 648, siège 610, **chaos 354, perçant 352**. Les deux derniers valent la moitié des autres. Le DPS médian de base (sans armure) est déjà plus bas pour le perçant (667 contre 1 744 tranchant et 1 777 magique, mesure à 60 ennemis).
- **Règle** : chaque ennemi existe pour punir un build paresseux (skill, étape 2). Ici le contre « perçant » ne punit rien d'important (4,3 % des PV) et le chaos n'a aucun rôle d'armure.
- **Réserve** : les parts d'armure sont celles d'une pondération uniforme des six modèles ; la vraie composition (deux ou trois familles par manche, 60 % de la majoritaire) les déplace manche par manche.
- **Proposition P4** (décision de Phil, valeurs dans `data/efficacite.json` seulement) : ×2 du perçant aussi contre moyenne (31 % des PV avec l'archer), ou une troisième valeur de ×1,5 pour le chaos contre « aucune » et le boss ; relancer le banc de DPS pondéré.

### C5 : pas d'ennemi volant ni régénérant, un contre manquant par construction (conforme)

- **Preuve** : `ennemis.json` ne contient ni volant, ni régénérant, ni bouclier. Les rôles couverts : essaim (torche), rapide (torche à 112 contre 52 à 97), blindé (quatre armures), tireur à distance (dynamite à 350, archer à 650), explosif (tonneau), convoi, boss. Aucune arme n'est « anti-air », donc rien à compenser.
- **Verdict** : conforme au catalogue actuel. Ajouter un volant (hors du chemin radial) demanderait un type de cible nouveau, à décider avant tout contenu.

### C6 : priorités de ciblage, les tireurs lointains ne sont jamais visés tant que la mêlée tient (amélioration, S)

- **Preuve** : 70 armes ciblent « plus proche », 19 « plus fort », 1 « plus faible » ; aucune ne vise « plus loin ». Sans chemin (les ennemis convergent sur la tour) « plus proche » joue le rôle de « premier ». Banc : six guerriers au contact (PV énormes) et cinq archers à 650, quatre armes à cible unique de 1 000 à 1 250 de portée (deux « plus proche », deux « plus fort ») : **les cinq archers sont intacts après 60 s**, onze ennemis sur onze. Un archer n'est visé qu'une fois la mêlée éliminée, et avec 1 108 vivants cela n'arrive plus.
- **Règle** : « Targeting: per tower: first, last, strongest, weakest, closest » (skill) ; le choix change plus le jeu que les statistiques.
- **Proposition P5** (décision de Phil) : un mode « plus loin » (ou « tireur d'abord ») pour quelques armes à cible unique de 1 000 et plus, des tireurs en priorité sans toucher aux autres.

### C7 : portée des tireurs ennemis contre celle des armes (point ouvert de `docs/equilibrage.md`, S)

- **Preuve** : plus aucune arme n'a la portée 300 du point ouvert : les portées sont 500 (16 armes), 750 (24), 1 000 (26) et 1 250 (24). L'archer s'arrête à **650** de la tour (`portee_attaque`, mesurée depuis le centre), l'artificier à 350. Banc d'un ennemi immobile à 350 puis à 650 : **18 armes touchent à 350 mais pas à 650** (11 de portée 500, 4 de portée 750 et 2 de 1 000 dont le rayon d'effet est court, 1 de 1 250), et cinq auras de portée 500 (moulinet de cuivre, cercle de givre, hache de garde, vasque d'arcanes, coupe d'oubli) ne touchent pas même à 350. Sur 90 armes, **67 touchent un archer à 650**, 23 non.
- **Banc archers** : vingt archers à 650 (PV et dégâts de la manche 20) contre quatre armes rares sans portée suffisante : la tour est **détruite** (1 000 PV perdus, 20 archers vivants en 60 s) ; contre quatre rares de longue portée, elle survit (908 PV perdus, 0 archer vivant).
- **Réserve** : vingt archers d'un coup est extrême ; en jeu les robots ont toujours une arme de portée suffisante (les parties arrivent au boss).
- **Proposition P6** (décision de Phil) : ne pas relever les portées de 500 ; si la décision est de garder un contre aux tireurs, garantir au moins une arme de portée ≥ 750 dans les premières offres dès la manche 5 (l'archer arrive en manche 5).

### C8 : l'économie vient à 92 % des primes, et tout est dépensé (conforme, une remarque)

- **Preuve** : la part des primes dans l'or gagné vaut 67 % en manche 2, 80 % en 5, 87 % en 10, 89 % de la 12 à la 18, puis **92 à 94 %**. L'or détenu au début de chaque manche reste entre 12 et 125 : l'argent gagné est dépensé (111 270 or dépensés pour 110 932 gagnés en médiane à la manche 31, départ de 500 compris). Le revenu par période de 10 s passe de 20 (manches 1 à 5) à 38 (manche 10), 63 (20), 137 (24), 206 (28) et 334 (31) avec les améliorations de revenu.
- **Règle** : « Kill bounty: most income early; wave-clear bonus grows later: late income should reward survival, not farming » (skill, tableau). Ici l'or de fin de partie vient presque entièrement des éliminations, pas de la survie.
- **Verdict** : conforme à D11 (les primes d'abord) ; la remarque est qu'une manche sans élimination (le mur, manche 30 : 41 éliminations) rapporte moins alors que le joueur en a le plus besoin. Aucune proposition : c'est le mur (C2) qui est en cause.

### C9 : où va l'or, et ce que valent les niveaux (amélioration, décision de design)

- **Preuve** : environ un cinquième de l'or dépensé par la « bonne » part dans les armes (20 %, borne haute prix × niveau, 28 % pour la « raisonnable ») ; le reste, ~80 %, dans les améliorations (347 exemplaires de 58 distinctes en médiane pour la « bonne », 260 de 45 pour la « raisonnable »). **90 % des niveaux d'armes** (93 % pour la « raisonnable ») sont sur des armes communes : sablier fêlé, pétard de rempart, faucille à ressort et chausse-trappe sont dans l'arsenal des **dix** graines (niveaux 30 à 40), l'orbe de brume dans huit.
- **Rendement** : DPS à 10 ennemis légers, par niveau (une arme seule, sans amélioration) : faucille 18, 68, 165, 407, 717 (niveaux 1, 5, 10, 20, 37) ; sablier 24 à 1 098 ; arbalète (peu commune) 86 à 3 398 ; faucheuse double (rare, 540 or) 317 à 12 972 ; épine de mille ans (ancestrale, 4 800 or) 21 914 au niveau 1. À prix égal par niveau, un niveau d'une commune rapporte **0,28 DPS par or** au niveau 37 (1 098 pour 36 niveaux de 110 or), une rare au niveau 1 **1,8**, l'ancestrale **4,6**, la souveraine **4,8** (l'œil du firmament : 45 211 pour 9 500 or). La cadence plafonne à ×3 dès le niveau 16 (`cadence_max`) : au-delà, seul le gain de dégâts de 30 % par niveau reste.
- **Cause probable** : les cinq communes (100 à 130 or) pèsent 20 à 55 % des offres d'armes (`poids` de `data/boutique.json`), donc leurs doublons reviennent souvent et le second exemplaire est parfois gratuit ; le robot s'arrête à 8 armes (`ARMES_VISEES`, ce n'est pas une règle du jeu : plus de plafond depuis le lot 8) et met alors ses niveaux là où les offres le lui permettent.
- **Réserve** : c'est le comportement des robots, pas celui d'un humain. Avec 80 % de l'or dans les améliorations, c'est leur accumulation (facteur de dégâts plafonné à ×20) plus que l'identité des armes qui porte la puissance.
- **Proposition P7** : un robot qui monte ses meilleures armes au lieu des communes serait un meilleur étalon ; à mesurer avant toute décision sur le poids des communes ou les gains de niveau.

### C10 : les ondes et les auras dominent contre la foule, par construction (conforme, une remarque)

- **Preuve** : DPS à 10 ennemis légers, médiane par rareté : commune 43, peu commune 156, rare 687, épique 1 604, ancestrale 4 648, souveraine 15 327 (60 ennemis : 95, 374, 1 910, 4 976, 25 087, 91 962). Le DPS par or médian monte de 0,43 à 1,74 (10 ennemis). Les cinq meilleures armes sur 90 portent **56 %** du DPS cumulé, les dix meilleures 71 % : l'œil du firmament (45 211) et la faux du dernier jour (38 880), deux ondes souveraines, dominent. Par genre, médiane à 60 ennemis : onde 5 928, aura 5 100, barrage 4 070, zone posée 3 409, bombe 2 670, tournant 1 692, rebond 754, zone 680, cible unique 346, mine 276, invocation 230, piège 142.
- **Règle** : « One tower wins everything → no enemy counters it » (skill, gotchas). Les ondes et les auras gagnent contre une foule ; un seul ennemi les ramène au niveau des autres (l'œil du firmament : 4 521 sur un seul ennemi d'armure moyenne, la faux 7 776).
- **Verdict** : conforme au contrat (chaque rareté est plus chère et plus forte), à surveiller seulement si la boutique donne trop souvent une souveraine : poids 6 sur 116 (5 %) à la manche 28.

### Ce qui est conforme

- **D16** : le robot « passive » tombe en manche 3 sur les graines 1 à 10 (10/10, 96 à 103 s de jeu).
- **D17** : les PV et dégâts du tableau des manches 1 à 20 de `data/difficulte.json` sont strictement croissants (vérifié par un script sur les vingt paliers). Aucune « bonne » ne tombe avant la manche 24 sur les graines 1 à 10.
- **Mana et vol de vie** : non revus ici (voir T12.9 dans `docs/equilibrage.md`).
- **Tirs ennemis visuels** : décision de Phil du 27/11 (« on laisse comme ça »), non revue.

## Propositions pour la suite

- **P1** (C1, S) : un pic isolé entre les manches 8 et 20 ou le statu quo, au choix de Phil.
- **P2** (C2, M) : une pente en deux temps après la 20 ; à chiffrer à 50 graines.
- **P3** (C3, S) : un plancher d'apparition à 0,2 s, à mesurer avec P2.
- **P4** (C4, S) : revoir deux valeurs de `data/efficacite.json` (perçant, chaos).
- **P5** (C6, S) : un mode de ciblage « plus loin ».
- **P6** (C7, S) : garantir une arme de portée ≥ 750 dans les offres dès la manche 5.
- **P7** (C9, S) : un robot qui monte ses meilleures armes, avant de toucher aux communes.

Hors périmètre : `sim/boutique.gd`, `ui/boutique*` et `reseau/protocole.gd` (T12.12 les modifie), le plafond du boss (D23) et tout changement de données ou de code : cette revue n'en fait aucun.
