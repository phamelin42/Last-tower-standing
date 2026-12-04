# ADR 002 : rendu 3D optionnel de l'arène

**Statut : Accepté** (Phil, 04/12/2026), lot 13, étape 1. Les modèles viennent de la piste IA
(images sources générées puis converties en 3D, règle du `CLAUDE.md` du 01/12/2026) ; le
recensement reste la référence pour le sol, le décor et les replis. Prochaine étape : le
prototype jetable de l'étape 2.

## Contexte

Phil a demandé le 01/12/2026 une version 3D du jeu, faite d'assets Godot ou d'assets libres, et a
validé quatre choix :

1. La 3D est une **option des réglages** ; la 2D reste et continue de marcher.
2. **Caméra 3/4 fixe en plongée**, avec zoom, centrée sur la tour.
3. **Foule instanciée** (`MultiMeshInstance3D`) avec une animation simple sur le GPU (marche,
   balancement, coup) ; les animations complètes sont réservées au boss et aux alliés.
4. **Pas de low-poly** : un style réaliste, dans l'esprit des skins de tour réalistes de
   `data/skins_tour.json` (piste A).

Ce que le code impose :

- `sim/` est pure et `reseau/` ne parle qu'à `sim/partie.gd` ; la présentation ne lit que
  `SourceVue` (`app/source_vue.gd`), qui émet `vue_arene_recue(VueArene)` à 15 Hz.
- `app/jeu.gd` instancie `Arene2D` (`scenes/arene_2d.tscn`) et lui parle par une quinzaine de
  membres : `lier`, `reinitialiser`, `montrer_arene`, `definir_joueur`, `definir_skin`,
  `regarde_un_autre`, `recentrer_ou_quitter`, `mouvement_reduit`, les signaux
  `arene_regardee_quittee`, `son_impact_demande`, `son_mort_demande`, et la caméra
  (`CameraArene` : `cadrer`, `zoomer`, `zoomer_facteur`, `centrer_sur`, `recentrer`,
  `cadre_visible`, `vitesse_relative`). `ui/compteur_ips.gd` et `app/banc_ips.gd` lisent aussi
  `Arene2D`.
- `visuels/arene_2d.gd` est à 945 lignes sur 950 (gdlint) : on ne peut rien y ajouter.
- Règle « assets remplaçables » : chemins, échelles, ancrages, animations dans `data/`, lus par un
  nombre fermé de points d'accès gardés par `test_garde_ressources`.
- Une `VueArene` donne, par ennemi, un id, une position 2D (unités de jeu, tour en 0,0), une
  famille (26 entités : 6 modèles × 4 paliers, le convoi et le boss), des PV et des statuts ;
  plus les alliés, zones, bombes et les événements d'armes.

## Décision

### Couture : un `RenduArene` à deux adaptateurs

`app/jeu.gd` ne connaît plus `Arene2D` mais un **`RenduArene`** (`app/rendu_arene.gd`, classe
abstraite `extends Node`, sur le modèle de `SourceVue`). Son interface est exactement ce que `jeu.gd`,
`compteur_ips.gd` et `banc_ips.gd` utilisent aujourd'hui, caméra comprise :

```text
signal arene_regardee_quittee
signal son_impact_demande(type_degats: int)
signal son_mort_demande
var mouvement_reduit: bool
var vitesse_camera: float
func lier(source: SourceVue) -> void
func reinitialiser() -> void
func montrer_arene(id_joueur: int, nom: String, numero: int, skin: int = 0) -> void
func definir_joueur(numero: int, nom: String) -> void
func definir_skin(index: int) -> void
func regarde_un_autre() -> bool
func recentrer_ou_quitter() -> void
func cadrer(libre: Rect2, taille: Vector2) -> void      # zone libre entre HUD et boutique
func zoomer(delta: float) -> void
func zoomer_facteur(facteur: float) -> void
func centrer_sur(point_unites: Vector2) -> void
func recentrer() -> void
func cadre_visible() -> Rect2                           # en unités de jeu, pour la mini-carte
func ennemis_visibles() -> int                          # compteur d'images
```

Deux adaptateurs, donc une vraie couture (skill `codebase-design`) :

- **`RenduArene2D`** (`visuels/rendu_arene_2d.gd`) porte l'`Arene2D` actuelle en enfant et lui
  transmet tout. `Arene2D` ne change pas (elle est à la limite de lignes), ses tests non plus.
- **`Arene3D`** (`visuels3d/arene_3d.gd`) hérite directement de `RenduArene` ; son monde `Node3D`
  est un enfant. Le HUD, la boutique, la mini-carte et l'observation restent en 2D, dans leurs
  `CanvasLayer`, par-dessus la 3D.

La caméra fait partie de l'interface plutôt que d'être un second objet : `jeu.gd` n'a qu'une chose
à connaître, et `CameraArene3D` (plongée 3/4 fixe, zoom, déplacement borné à deux rayons comme la
2D) reste interne à `visuels3d/`. `cadre_visible` y rend le rectangle englobant du trapèze que le
champ de la caméra découpe au sol.

Ce qui reste partagé : `Interpolation`, `MortsRetenues`, les priorités d'effets et toute règle pure
de `visuels/` qui ne dépend ni de `Node2D` ni d'une texture se réutilisent tels quels depuis
`visuels3d/`. L'inverse est interdit.

### Où vit la 3D : `visuels3d/`

Un dossier frère de `visuels/`, pas un sous-dossier : la règle de dépendance se lit dans les chemins
(`visuels/` ne cite jamais `visuels3d/`, gardé par un test qui grep les `class_name` de l'un dans
l'autre, comme les règles de `sim/`), et les 60 fichiers de `visuels/` restent ceux du rendu 2D.
Les scènes vont dans `scenes/` (`arene_3d.tscn`), les shaders à côté de leur script.

### Sélection 2D ou 3D

- `Reglages.rendu` : `"2d"` (défaut) ou `"3d"`, enregistré comme les autres réglages, et une case
  « Rendu 3D » dans `ui/reglages_ui.gd` (texte dans `i18n/`). Argument `--rendu 3d` pour les bancs
  et captures.
- Le changement s'applique tout de suite : `jeu.gd` libère le `RenduArene`, monte l'autre, le lie à
  la même source et lui rejoue joueur, skin et arène regardée ; la vue suivante (au plus 67 ms)
  remplit la scène.
- Repli sur la 2D, case grisée avec une infobulle, quand la 3D ne peut pas tourner : pilote de rendu
  « Compatibility » ou absent (`--headless`, serveur dédié), ou échec de chargement des assets 3D
  (journalisé, jamais une partie bloquée).
- La simulation, le réseau et le protocole ne voient rien : deux joueurs d'une même partie peuvent
  être l'un en 2D, l'autre en 3D.

### Données et assets : un seul point d'accès

- `data/assets_3d.json`, lu par **`Assets3D`** (`visuels3d/assets_3d.gd`), seul fichier de
  `visuels3d/` autorisé à citer `res://assets/3d/` (ajouté aux listes fermées de
  `test_garde_ressources`). Par entité (les 26 de `Apparence.ids_entites`), skin de tour, allié et
  élément de décor : chemin du modèle, échelle, rotation de base, ancrages (barre de vie, statut,
  points d'impact), clips d'animation et leurs durées, LOD, teinte de palier.
- Échelle monde : `unites_par_metre` (une unité de jeu = un pixel de la 2D ; proposé : 40 unités par
  mètre, un humain d'environ 1,8 m vaut 72 unités, l'ordre de grandeur des sprites actuels).
- Fichiers sous `assets/3d/<source>/`, crédits dans `CREDITS.md` (licence, auteur, URL, version).
- Textures 1K pour la foule, 2K au plus pour la tour, le boss et le décor proche.

### Foule : `MultiMeshInstance3D` et animation sur le GPU

- Une `MultiMesh` par **modèle et niveau de détail** (6 modèles d'ennemis, le convoi), remplie
  d'un bloc à chaque image par `MultiMesh.buffer` (un `PackedFloat32Array` de 12 flottants de
  transformée + 4 de données par instance), jamais instance par instance. Les quatre paliers d'un
  modèle partagent sa `MultiMesh` : la teinte passe par `INSTANCE_CUSTOM`.
- Données par instance (`INSTANCE_CUSTOM`, 4 flottants) : clip (marche, balancement, coup, mort),
  phase dans le clip (décalée par l'id pour que la foule ne marche pas au pas), palier (teinte d'un
  masque de tissu ou de bannière, assez forte pour se lire de loin), éclat de coup et gel (réglage
  « mouvement réduit » : ni gel, ni recul, ni rebond, comme en 2D ; aucune secousse de caméra, D21).
- Animation : **texture d'animation de sommets** (VAT) quand le modèle a un squelette : un outil
  (`tools/cuire_animations_3d.gd`, GDScript, hors jeu) pose le squelette image par image et écrit
  les positions et normales de chaque sommet dans une texture (`RGBAH`), plus une ligne de métadonnées
  dans `data/assets_3d.json` (images par clip, cadence). Le shader `spatial` la lit par
  `VERTEX_ID`. Sans squelette (accessoire, tonneau, animal rigide) : animation procédurale dans le
  même shader (rebond de marche, roulis, élan du coup), réglée par des uniformes en données.
- Ombres : pas de carte d'ombre pour la foule (`cast_shadow = off`), une ombre portée en disque
  flou dans une `MultiMesh` dédiée ; la tour, le boss, les alliés et le décor ont de vraies ombres.
- LOD : le niveau de zoom choisit le LOD de toute la foule (la caméra est fixe, tous les ennemis
  sont à peu près à la même distance) ; la `MultiMesh` d'un LOD inactif a `visible_instance_count`
  à 0.
- Le boss et les deux alliés sont de vrais `Skeleton3D` animés (`AnimationTree`), peu nombreux.

### Effets

Le risque le plus lourd (30 armes à élément, règles D22). En deux temps :

1. Les `Effets` 2D actuels sont rendus dans un `SubViewport` aux coordonnées du sol et projetés à
   plat sur le terrain (un plan transparent au-dessus du sol) : toutes les armes restent lisibles,
   formes par type de dégâts comprises, dès le premier jour.
2. Les effets qui gagnent à la hauteur (projectiles en cloche, coups de siège, explosions, auras du
   boss) passent en 3D un par un (`GPUParticles3D`, maillages simples, shaders), sans changer leurs
   tests de lecture ni le plafond de 200.

### Budget de performance

Méthode de `docs/revues/performance.md` : 10e centile, médiane et 99e centile, deux répétitions au
moins, coût CPU en rapport à l'étalon de `MesurePas`, lavapipe pour les comptes (draw calls,
primitives, mémoire) et les valeurs relatives seulement.

| Poste                                     | Budget à 1 000 ennemis                                                     |
| ----------------------------------------- | -------------------------------------------------------------------------- |
| Image entière, machine de Phil (GPU réel) | 60 i/s soutenus (16,7 ms), 45 i/s au pire à 1 400                          |
| CPU de `Arene3D._process` (hors moteur)   | au plus celui de la 2D : rapport ≤ 10, comme `test_cout_affichage_ennemis` |
| Draw calls (lavapipe, monitor du moteur)  | ≤ 150, tour, décor et effets compris                                       |
| Triangles de la foule au zoom par défaut  | ≤ 2,5 M (≤ 2 500 par ennemi, LOD)                                          |
| Mémoire de textures                       | ≤ 512 Mo                                                                   |
| Poids des assets 3D versés                | ≤ 150 Mo                                                                   |

Comment c'est gardé : un test de coût CPU (rapport à l'étalon, plafond à trois fois le pire relevé
en CI), un test qui compte les `MultiMesh` et les nœuds de la scène (une par modèle et LOD, aucun
nœud par ennemi), un test de compilation des shaders sans écran, et le banc `--banc-ips N --rendu 3d`
pour les mesures en lavapipe et sur la machine de Phil (seule mesure du GPU réel).

## Conséquences

- Le chemin 2D ne change pas, sauf `jeu.gd`, `compteur_ips.gd` et `banc_ips.gd` qui passent par
  `RenduArene`.
- Ajouter un modèle 3D = déposer un glTF sous `assets/3d/`, une entrée dans `data/assets_3d.json`,
  relancer `tools/cuire_animations_3d.gd` s'il est animé, une ligne de `CREDITS.md`.
- L'import de Godot grossit (glTF et textures) : à mesurer en CI, l'import reste mono-fil
  (godot#125712).

## Risques

1. **Assets** : les personnages réalistes, animés et sous licence libre sont rares ; aucun pack ne
   couvre les six modèles, le boss et les alliés d'un même style. Parade : un corps humain réaliste
   commun, habillé et équipé par modèle (accessoires), teinté par palier ; voir le recensement.
2. **Style** : des effets pixel art sur un monde réaliste jurent. Parade : l'étape 1 des effets est
   provisoire ; les priorités de remplacement se fixent sur captures.
3. **Lisibilité** : 26 entités réalistes vues de haut se distinguent moins bien que des sprites aux
   couleurs franches. Parade : silhouette par modèle, teinte de palier sur une grande surface,
   vérifiée sur une planche à 1 000 ennemis au zoom par défaut.
4. **GPU réel inconnu** : le conteneur n'a que lavapipe (rendu logiciel). Seule la machine de Phil
   dit si les 60 i/s tiennent ; le téléphone reste en 2D (option).
5. **Poids du dépôt et temps d'import** : borne de 150 Mo, textures 1K, pas de 4K.
6. **Limites de gdlint** (950 lignes, 40 méthodes publiques) : `Arene3D` découpée dès le départ
   (foule, tour, décor, caméra, effets dans des fichiers distincts).
7. **Tests sans écran** : la CI n'a pas de moteur de rendu ; les tests portent sur les tampons de
   `MultiMesh`, les données d'instance et la compilation des shaders, les images sur des captures
   lavapipe relues à l'œil.

## Options écartées

- **Une `Arene3D` qui hérite d'`Arene2D`** : elle hériterait de `Node2D` et de 945 lignes de 2D.
- **Un `Sprite3D` ou `Node3D` par ennemi** : 1 000 nœuds, autant d'appels de dessin ; c'est le
  problème que l'atlas 2D a réglé (C4).
- **`Skeleton3D` par ennemi** : skinning CPU ou GPU de 1 000 squelettes, hors budget ; réservé au
  boss et aux alliés (choix 3 de Phil).
- **Low-poly (Kenney, KayKit, Quaternius stylisé)** : refusé par Phil.
