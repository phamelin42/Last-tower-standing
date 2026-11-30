# Direction artistique des icônes d'offres

Demandée par Phil le 27/11/2026 (S26) : « les icônes de la map ont vraiment une DA unique,
typiquement les armes de chaos sont toutes plus ou moins vertes, les armes de siège ont toutes un
rapport avec une explosion etc. ». Les choix vivent dans `data/images_offres.json` ; les cases sont
régénérées par `tools/composer_images_offres.gd` (mêmes octets à chaque exécution).

## Règle par type de dégâts

Une case a une couleur de fond (la couleur ne porte jamais seule l'information : le texte de la
carte dit aussi le type). Pour les cinq types, les icônes des packs Painterly (sorts peints) et
DustyChest (objets cadrés) sont de plus **ramenées à la teinte du type** : les pixels colorés
prennent la teinte, les gris et la lumière sont gardés. Les icônes Ravenmore, LudicArts et le
sablier gardent leurs couleurs.

| Type      | Case   | Teinte | Motif des icônes                                          |
| --------- | ------ | ------ | --------------------------------------------------------- |
| Tranchant | brique | 0°     | lames, griffes, haches, entailles                         |
| Perçant   | azur   | 205°   | flèches, carreaux, traits, pointes, lances                |
| Magique   | violet | 270°   | éclairs, givre, orbes, runes, grimoires                   |
| Siège     | brun   | 28°    | explosions, boules de feu, météores, tonneaux, braises    |
| Chaos     | vert   | 120°   | poison, acide, malédictions, yeux, feuilles, sorts brisés |

Changement par rapport à l'ancienne planche : le perçant passe du vert à l'azur et le chaos du
pourpre au vert, pour que chaque type ait sa teinte propre.

Un bonus de dégâts d'un type (palier courant ou épique) prend la case et les icônes Ravenmore du
type : même couleur que ses armes.

## Règle par famille d'amélioration (non teintée)

| Famille                                       | Case     | Motif                                      |
| --------------------------------------------- | -------- | ------------------------------------------ |
| Bonus général de dégâts                       | doré     | étincelles, rouages, cadrans, sablier      |
| Défense, survie, épines, régénération, armure | pierre   | boucliers, cuirasses, gants, cœur, ronces  |
| Économie                                      | or       | pièces, coffre, parchemins, enveloppes     |
| Utilitaire (critique, cadence, états, mana)   | sarcelle | gemmes, fioles, flèches, outils, grimoires |

## Garde-fous

Une icône de chaque offre existe ; deux offres n'ont jamais la même icône avec la même couleur ;
chaque type a sa teinte propre et une famille n'en a pas ; une icône des packs Painterly,
DustyChest ou LudicArts qui ne sert à aucune offre est retirée du dépôt (`test_images_offres`).
