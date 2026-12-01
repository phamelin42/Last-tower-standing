# Guide du joueur

Last Tower Standing : vous défendez votre tour au centre de votre arène. Les armes tirent seules.
Vous achetez, vous améliorez et vous survivez aux vagues. Le dernier en vie gagne.

## La boucle de jeu

- **Préparation** : 30 secondes avant la première vague. La boutique est ouverte.
- **Manches** de 30 secondes. Au début de chaque manche, une nouvelle offre apparaît et une
  famille d'ennemis est tirée au hasard. La difficulté monte.
- **Difficulté** : jusqu'à la manche 20, les ennemis suivent une table ; ensuite leurs PV et leurs dégâts
  croissent d'une quantité fixe par manche, et les dégâts qu'ils infligent montent en rampe de ×1
  (manche 14) à ×3 (manche 30). Tout ennemi est immunisé 2 secondes à l'étourdissement et au gel après
  un contrôle.
- **Boss** à la manche 31 : les apparitions normales s'arrêtent, et le boss marche sur votre tour.
  Le tuer vous donne la victoire.
- **Défaite** : la tour tombe à 0 PV. Vous voyez votre récapitulatif, puis vous pouvez observer
  les arènes des autres joueurs.
- **Fin de partie** : quand plus aucun joueur n'est en vie, ou quand les survivants ont vaincu le
  boss et quittent. Le classement se fait par manche atteinte, puis par victoire, puis par dégâts
  infligés.

## La boutique

- Chaque manche, la boutique propose **8 offres** sur deux lignes de quatre : **quatre armes** en haut,
  **quatre améliorations** en dessous. Chacune a une rareté : commune, peu commune, rare, épique, puis,
  en fin de partie, **ancestrale** et **souveraine** (les plus chères : plusieurs milliers d'or). Les
  raretés hautes sont absentes au début et deviennent plus fréquentes au fil des manches.
- **Niveaux d'arme** : acheter une arme que vous portez déjà la fait monter de niveau (elle ne s'empile
  plus) ; l'offre indique « niv. N → N + 1 » et les dégâts gagnés. Il n'y a plus de vente.
- Une offre achetée disparaît de l'offre en cours.
- **Acheter vite** : les touches **1** à **4** achètent les quatre armes, de gauche à droite, et **5** à **8**
  les quatre améliorations (la touche est écrite sur l'offre) ; **R** relance. **Tout acheter** (touche **T**) prend toutes les offres que votre
  or permet, de la moins chère à la plus chère.
- **Relancer** renouvelle les huit offres. La première relance payante coûte 50 or, et chaque relance
  payante de la même manche coûte 25 or de plus. Le prix repart de 50 à la manche suivante.
  Certains objets donnent des relances gratuites.
- **Armes** : vous avez 8 emplacements. Les armes ne se vendent pas. Les améliorations n'occupent pas
  d'emplacement.
- **Marché noir** : un objet spécial. Au lieu d'une offre au hasard, il vous laisse choisir une
  amélioration dans une liste (jusqu'à la rareté rare).

## La mana

Certains objets donnent de la **mana maximale** et de la **régénération de mana**. La mana absorbe
les coups reçus **avant** les PV de la tour ; elle se régénère d'elle-même, par seconde. Sans objet de
mana, la réserve est nulle.

## Les mécaniques des armes

Une arme a un **type de dégâts** (tranchant, perçant, magique, siège, chaos) et une **mécanique** : à cible
unique, en zone, à rebond, en aura autour de la tour, en onde, en barrage, en piège ou en mine posés au sol, en
lames tournantes, en zone posée, en bombe à retardement, ou en invocation d'un allié. L'icône de chaque offre
les rappelle. Une arme peut aussi poser des **statuts** sur les ennemis touchés : poison, brûlure, givre,
étourdissement, vol de vie, vulnérabilité (ils subissent plus de dégâts), malédiction, repoussement, siphon de
mana, mana au coup. Les effets cumulables ont un plafond : empiler une même altération ne rend pas un ennemi
sans défense.

Quelques améliorations ancestrales et souveraines ajoutent à **chaque coup** un pourcentage des **PV max**
de la cible (D24) : le bonus se cumule jusqu'à un plafond et ne pèse presque rien sur le boss.

### Types de dégâts et armures

Chaque ennemi porte une armure (légère, moyenne, lourde, fortifiée, ou aucune ; le boss n'en a pas) et chaque
type de dégâts a ses forces et ses faiblesses : le **tranchant** frappe double les armures moyennes, le
**perçant** les légères (et un peu plus que la normale les moyennes, lourdes et fortifiées), le **magique** les
lourdes, le **siège** les fortifiées, et le **chaos** frappe de 30 à 50 % de plus partout sauf contre
« aucune ». Les cinq types sont équitables : choisis-en un pour son rôle, pas parce qu'il serait plus fort.

## La tour qui change d'apparence

Votre tour change selon ce que vous achetez : pour chaque statistique suivie (épines, PV max, mana,
armure, esquive, régénération, vol de vie), des paliers ajoutent une superposition devant et derrière la tour.
Ces images sont purement décoratives : elles ne changent pas les chiffres. Vous pouvez aussi
choisir un **skin** de tour débloqué par un défi (voir « La progression, les défis et les skins »).

## La progression, les défis et les skins

- **Cinquante défis**, un par skin de tour : « Tenez jusqu’à la dixième manche », « Soyez la dernière
  tour debout d’une partie à plusieurs », « Jouez dix parties à plusieurs »… La liste complète, avec le
  skin que chacun débloque, est dans `docs/defis.md`. Quarante-sept défis valent en solo comme à
  plusieurs ; trois (dernière tour debout, dix parties à plusieurs, trois fois dernière tour debout) ne
  se jouent qu’à plusieurs.
- **À la fin de chaque partie**, l’écran de fin vous montre le récapitulatif de votre partie et, s’il y
  en a, les défis que vous venez de réussir et les skins qu’ils débloquent. Chaque poste lit **son**
  bilan : en ligne, personne ne valide un défi à votre place, et un serveur dédié, qui n’a pas de joueur,
  n’écrit aucun fichier.
- **L’écran « Progression »** (menu principal) affiche vos statistiques (parties jouées, meilleure manche)
  et chacun des défis, « Réussi » ou « Pas encore réussi », avec le skin qu’il débloque.
- **Choisir son skin** : dans le salon, la liste « Skin de la tour » propose la tour d’origine et les
  skins débloqués ; un skin verrouillé reste visible et dit le défi à réussir pour l’obtenir. Votre
  choix est gardé dans votre profil et vu par les autres joueurs de la partie. **En solo**, il n’y a pas
  de salon : la partie prend le skin choisi la dernière fois.
- **Le fichier de progression** est `progression.json` dans le dossier de données de l’utilisateur de
  Godot (`user://`) : `~/.local/share/godot/app_userdata/Last Tower Standing/` sous Linux,
  `%APPDATA%\Godot\app_userdata\Last Tower Standing\` sous Windows,
  `~/Library/Application Support/Godot/app_userdata/Last Tower Standing/` sous macOS. Il n’est écrit
  qu’après un contrôle de relecture et garde une copie de secours (`progression.json.bak`) ; un fichier
  abîmé est mis de côté (`.corrompu`) au lieu d’être écrasé, et un fichier d’une version plus récente
  du jeu n’est jamais modifié. Un échec d’écriture ne perd rien : le défi reste à gagner à la partie
  suivante.
- **Les images des skins** sont des rendus réalistes d’OpenGameArt (CC0 ou CC BY 3.0) : leurs auteurs
  et leurs licences sont dans `CREDITS.md` et `assets/tours/SOURCES.md`.

## La caméra et la mini-carte

- **Déplacer la vue** : les flèches ou `W`, `A`, `S`, `D`. **Espace** recentre la tour. La molette
  zoome (la sensibilité se règle dans les réglages) ; la vue s'éloigne au plus jusqu'à deux fois
  le cercle d'apparition des ennemis.
- **Mini-carte** : elle montre toute l'arène ; un clic y déplace la vue. Pendant l'observation, les
  vignettes des autres arènes s'y trouvent : cliquez sur l'une pour la regarder, **Espace** pour
  revenir à la vôtre.

## La taille de l'interface

Les réglages proposent cinq tailles pour toute l'interface : 75 %, 87,5 %, 100 %, 112,5 % et
125 %.

## L'économie

- Vous commencez avec **500 or**.
- Votre revenu tombe **toutes les 10 secondes**. Il est fait d'un revenu de base, qui augmente par
  paliers de manche, et de revenus que vous achetez.
- Chaque ennemi tué vous rapporte une **prime**. Son montant dépend de l'ennemi et d'un
  multiplicateur qui monte par paliers de manche. Certains objets l'augmentent.

## Efficacité des dégâts contre les armures

Le tableau donne le facteur appliqué aux dégâts : **×2** pour une combinaison favorable, **×1**
sinon. Il n'y a aucun malus.

| Type de dégâts \ Armure | légère | moyenne | lourde | fortifiée | aucune | boss |
| ----------------------- | ------ | ------- | ------ | --------- | ------ | ---- |
| tranchant               | 1      | 2       | 1      | 1         | 1      | 1    |
| perçant                 | 2      | 1       | 1      | 1         | 1      | 1    |
| magique                 | 1      | 1       | 2      | 1         | 1      | 1    |
| siège                   | 1      | 1       | 1      | 2         | 1      | 1    |
| chaos                   | 1      | 1       | 1      | 1         | 1      | 1    |

## Raccourcis clavier

| Touche        | Action                                          |
| ------------- | ----------------------------------------------- |
| Tabulation    | Afficher ou masquer le tableau des scores       |
| 1, 2, 3, 4    | Acheter l'offre correspondante dans la boutique |
| R             | Relancer la boutique                            |
| Flèche droite | Observation : arène suivante                    |
| Flèche gauche | Observation : arène précédente                  |
| Échap         | Ouvrir le menu de jeu                           |

## L’annuaire des parties en ligne

L’annuaire est un petit service qui liste les salons publics ouverts. Il ne retient que le nom du
salon, le nombre de joueurs, le maximum, la version et l’adresse IP et le port de l’hôte. Un salon
disparaît de la liste 30 secondes après sa dernière annonce, ou tout de suite quand l’hôte le
ferme. La partie, elle, se joue toujours directement chez l’hôte.

Vie privée : « Partie publique : votre adresse IP sera transmise à l’annuaire et visible des joueurs qui consultent la liste, tant que le salon est ouvert. Rien n’est conservé ensuite. »

**Héberger.** Sur la page « Créer une partie », la case « Partie publique » est cochée par défaut : le
salon est alors annoncé à l’annuaire dès que vous êtes dans votre salon et que votre box a répondu
(ouverture automatique du port, réussie ou non), puis toutes les 10 secondes, et retiré quand vous
quittez ou lancez la partie. Décochez-la pour ne rien envoyer. Si l’annuaire ne parvient pas à
joindre votre partie (port fermé, par exemple derrière un partage de connexion de l’opérateur), le
salon l’indique en texte et reste jouable en réseau local et par adresse IP. Un serveur dédié n’est
jamais annoncé.

**Port ouvert automatiquement.** À la création du salon, le jeu demande à votre box d’ouvrir le port
de jeu (UPnP, en UDP) : la redirection dure une heure, se renouvelle tant que le salon est ouvert,
et se retire quand vous quittez. Si la box refuse ou n’a pas d’UPnP, le salon affiche « Votre box
n’a pas ouvert le port : les joueurs extérieurs ne pourront pas vous rejoindre » ; il reste
jouable en réseau local, et vous pouvez rediriger le port à la main. Un port de jeu inférieur à
1 024 n’est jamais listé dans l’annuaire : le salon s’ouvre, mais seuls le réseau local et
l’adresse IP permettent de le rejoindre. Le jeu le dit à l’hôte à la création.

**Rejoindre.** « Rejoindre une partie » affiche les salons du réseau local et ceux de l’annuaire,
avec leur origine en texte (« Réseau local » ou « Annuaire »). Un salon d’une autre version du jeu
est marqué « autre version », sans être caché. Le jeu ne contacte l’annuaire qu’à l’ouverture de
cette page et quand vous cliquez sur « Actualiser », jamais en arrière-plan. Si l’annuaire est
injoignable, lent ou d’une autre version, un message le dit et le réseau local comme l’adresse IP
saisie continuent de marcher.

**Réglage.** L’écran des réglages a un champ « Adresse de l’annuaire » (par défaut
`annuaire-lts.phamelin.fr:7779`). Le vider désactive l’annuaire : plus rien n’est envoyé ni lu.

Pour héberger un annuaire sur un serveur équipé de
Docker, voir le [README](../README.md#annuaire-des-parties-en-ligne).
