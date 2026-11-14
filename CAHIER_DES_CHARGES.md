# Cahier des charges — Metroidvania gothique en 2.5D

> Document de référence pour Claude Code. Travailler **jalon par jalon** (section 11), sans anticiper les jalons suivants.
> Les choix faits en cours de route sont consignés dans `DECISIONS.md`, les changements dans `CHANGELOG.md`.

Titre provisoire : **Blasphème** (nom du dossier). Il est proche du titre d'un jeu existant (*Blasphemous*) : à remplacer avant toute diffusion (pistes : *Ordo Doloris*, *Les Gémonies*, *Le Reliquaire*).

---

## 1. Vision

Jeu d'action-exploration de type **Metroidvania**, en vue de côté, au combat exigeant et punitif mais juste (inspiration « soulslike »). Le monde est un vaste ensemble de salles reliées entre elles, que l'on découvre en gagnant des capacités qui ouvrent de nouveaux passages.

Les **personnages et le décor sont en 3D** (rendu 2.5D) : le jeu se joue sur un plan, mais les modèles, l'éclairage et la profondeur du décor sont réels.

Piliers :
1. **Combat lisible et exigeant** : chaque attaque ennemie s'annonce ; parer au bon moment est récompensé, l'erreur se paie.
2. **Exploration récompensée** : chaque recoin cache un secret, un raccourci ou un objet.
3. **Atmosphère** : un monde gothique malade, beau et dérangeant, raconté par le décor et les objets plus que par les dialogues.
4. **Sensation de contrôle** : déplacements précis et réactifs (tolérances de saut, annulations).

Inspirations de **genre et de mécaniques** : les Metroidvania et les soulslike en général. Inspirations d'**ambiance** : l'architecture gothique et l'imagerie de l'horreur « baroque » des films *Hellraiser* (douleur rituelle, chair et métal, mécanismes occultes).

**Aucun nom, personnage, lieu, objet, design ou asset n'est repris** d'un jeu ou d'un film existant (propriété intellectuelle) : ni de *Blasphemous*, ni d'*Hellraiser* (pas de « cénobites », de « Lemarchand », de visage à clous, etc.). Tout l'univers ci-dessous est original.

---

## 2. Univers et direction artistique

### 2.1 Le monde

**Gémonie**, une cité-cathédrale verticale bâtie autour d'un puits sans fond. Ses bâtisseurs y ont trouvé le **Reliquaire**, un mécanisme de laiton et d'os aux faces mobiles : qui le résout ouvre un passage vers **l'Envers**, un domaine où la douleur est une liturgie et la chair un matériau. Depuis, la cité est tenue par **l'Ordre de l'Exquise Plaie**, des prêtres-chirurgiens qui ont fait de la souffrance un sacrement.

- La cité haute : cathédrales, cloîtres, reliquaires, vitraux brisés.
- La cité basse : ossuaires, cachots, forges de chaînes, abattoirs liturgiques.
- L'Envers : architecture impossible faite de piliers qui tournent comme les faces du Reliquaire, chaînes tendues dans le vide, lumière froide.

### 2.2 Le héros

**Le Captif** : un ancien gardien du Reliquaire, condamné par l'Ordre à porter une **cage de fer verrouillée sur la tête** et des chaînes rivées à la chair. Muet, il cherche à refermer le passage. Il combat avec **le Croc**, une longue lame en forme de crochet de boucher, forgée dans un crochet de l'Envers.

### 2.3 Ennemis (archétypes)

- **Pénitents enchaînés** : fidèles traînant leurs chaînes, lents, frappent en balayant.
- **Desservants** : serviteurs de l'Ordre en tablier de cuir, scalpels et crochets, rapides.
- **Hiérophantes** : prêtres de l'Ordre, peau scarifiée en motifs géométriques, invoquent des chaînes qui jaillissent du décor.
- **Reliquaires vivants** : machines de laiton et de chair qui se déploient.
- **Boss** : figures uniques de l'Ordre (un par zone).

### 2.4 Palette et rendu

| Élément | Choix |
|---|---|
| Couleurs dominantes | Noir bleuté, os et ivoire, cuir sombre |
| Accents | Laiton oxydé, rouge sang séché, vert-de-gris |
| Lumière | Bougies et braseros chauds contre une lumière d'ambiance froide ; lumière de l'Envers bleu pâle |
| Rendu | 3D temps réel, éclairage dynamique, brouillard, bloom léger, contours sombres |
| Motifs | Arcs brisés, rosaces, chaînes, crochets, motifs géométriques du Reliquaire (losanges, spirales) |
| Personnages (prototype) | Modèles construits par code à partir de primitives, animés de façon procédurale (méthode reprise de *Commando*) ; remplacés plus tard par des modèles `.glb` |

Le gore est **suggéré** (chaînes tendues, crochets, sang séché) plutôt que montré en détail.

---

## 3. Contraintes techniques

| Élément | Choix |
|---|---|
| Moteur | **Godot 4.7** (API Godot 4 récente, pas d'API dépréciée) |
| Langage | **GDScript typé statiquement** (`class_name`, variables et fonctions typées) |
| Rendu | Forward+ (Compatibilité pour le Web) |
| Physique | Jolt |
| Caméra | `Camera3D` en **perspective à faible focale**, de profil, qui suit le héros ; parallaxe naturelle du décor 3D |
| Plan de jeu | Personnages et collisions sur le plan **XY** (z = 0) ; décor en profondeur (z < 0) et premier plan (z > 0) |
| Tests | **GUT 9.7.1** (comme *Commando*) |
| Plateformes | Linux (prioritaire), Windows, Web (export HTML) |
| Résolution | 1920×1080, mise à l'échelle `canvas_items` + `expand` |
| Entrées | Clavier et manette, tout passe par l'**InputMap**, touches définies par position physique (AZERTY/QWERTY) |
| Échelle | 1 unité = 1 m ; héros de 1,85 m environ |

---

## 4. Architecture du projet

```
res://
├── addons/gut/              # Framework de tests
├── data/                    # Ressources .tres (réglages du héros, des ennemis)
├── scenes/
│   ├── player/              # Héros
│   ├── camera/              # Caméra de profil
│   ├── levels/              # Une salle par dossier
│   └── ui/                  # HUD, menus
├── scripts/
│   ├── autoload/            # EventBus, Sfx, GameState
│   ├── player/              # Contrôleur, modèle, entrées
│   ├── camera/
│   ├── components/          # Composants réutilisables (vie…)
│   ├── levels/              # Construction des salles
│   └── resources/           # Classes Resource (réglages)
└── tests/                   # unit/, gameplay/, helpers/
```

Principes :
- **Composition** : composants réutilisables (vie, hitbox…) plutôt que héritage profond.
- **Réglages en ressources** (`PlayerStats`, plus tard `EnemyStats`) : l'équilibrage se fait sans toucher au code.
- **Signaux** : `EventBus` réservé aux événements transverses.
- **Entrées séparées du contrôleur** : le héros lit un objet d'intentions (`PlayerControls`) que le joueur ou les tests remplissent.

### Couches physiques

| N° | Nom | Usage |
|---|---|---|
| 1 | Monde | Sol, murs, plafonds (pleins) |
| 2 | Plateformes | Plateformes franchissables par le dessous |
| 3 | Joueur | Héros |
| 4 | Ennemis | Ennemis |
| 5 | Interactables | Leviers, objets à ramasser, points de sauvegarde |
| 6 | Dangers | Pointes, vide mortel |

---

## 5. Déplacements du héros

| Capacité | Description | Jalon |
|---|---|---|
| Marche / course | Accélération et freinage courts ; vitesse constante (pas de course séparée) | M1 |
| Demi-tour | Le modèle 3D pivote en passant face à la caméra | M1 |
| Saut | Petit bond réaliste (héros lourdement équipé, < 1 m), hauteur variable selon la durée d'appui ; tolérance après le bord (« coyote time ») ; saut mémorisé juste avant de toucher le sol | M1 |
| Enjamber | Haut devant un obstacle à mi-hauteur : mouvement progressif (mains, traction, jambes) | M1 |
| Escalader | Haut devant un grand mur : montée progressive main sur main, bas pour redescendre, saut pour lâcher, se hisser en haut | M1 |
| Chute | Vitesse de chute plafonnée ; réception lourde au-delà d'une certaine vitesse | M1 |
| Accroche aux rebords | En chute contre un rebord, le héros s'y agrippe ; haut pour se hisser, bas pour lâcher | M1 |
| Roulade | Esquive au sol, invulnérable une partie du temps, passe sous les obstacles bas | M1 |
| Plateformes traversantes | On les traverse en sautant par-dessous ; bas + saut pour descendre | M1 |
| Échelles, chaînes à grimper | | M4 |
| Capacités gagnées | Double saut, saut mural, ruée aérienne, plongeon destructeur… | M5+ |

Le jeu doit rester agréable à la manette comme au clavier.

---

## 6. Combat

- Attaques au Croc : enchaînement au sol (3 coups), attaque en l'air, attaque vers le bas.
- **Parade active** : une touche, une courte fenêtre de temps ; une parade réussie ouvre un **contre** puissant. Certaines attaques (rouges) ne se parent pas et doivent être esquivées.
- Esquive : la roulade (§5).
- Recul et temps d'invulnérabilité après un coup reçu.
- Exécutions : un ennemi étourdi peut être achevé par une animation dédiée.
- Ennemis : comportement par machine à états (patrouille, repérage, approche, attaque, récupération), attaques annoncées (pose et éclat lumineux).
- **Extase** : jauge remplie en frappant et en parant, dépensée pour des **Psaumes** (sorts) et certaines attaques spéciales.

---

## 7. Progression

- **Autels des Chaînes** : points de sauvegarde ; s'y agenouiller soigne, recharge les soins et fait réapparaître les ennemis.
- **Cautères** : soins en nombre limité, rechargés aux autels, améliorables.
- **Ichor** : monnaie obtenue sur les ennemis ; sert aux améliorations.
- **Mort** : le héros réapparaît au dernier autel et laisse une **Écharde** à l'endroit de sa mort ; tant qu'il ne l'a pas récupérée, son Extase maximale est réduite et il gagne moins d'Ichor.
- **Équipement** : reliques (capacités passives de déplacement), grains de chapelet de fer (bonus passifs, nombre d'emplacements limité), Psaumes.
- Points de vie et d'Extase augmentés par des objets cachés.

---

## 8. Monde et salles

- Le monde est découpé en **salles** (scènes) reliées par des passages ; on change de salle en franchissant un bord, avec un fondu.
- Chaque salle déclare ses limites (la caméra ne les dépasse pas) et ses entrées.
- **Carte** : se dévoile au fil de l'exploration ; les autels et les portes y sont indiqués.
- Raccourcis à débloquer (portes ouvrables d'un côté, ascenseurs).
- Zones (cité haute, cité basse, Envers…) avec leur palette, leur musique et leurs ennemis.

---

## 9. Interface et son

- HUD minimal : vie, Extase, Cautères, Ichor.
- Menus : principal, pause, inventaire, carte, options (son, touches).
- Sons provisoires générés par code (méthode `Sfx` reprise de *Commando*), remplacés plus tard par des sons libres (CC0).
- Musique : orgue, chœurs, cordes graves, percussions métalliques (plus tard).
- Textes passés par `tr()` à partir de M7 (français, puis anglais).

---

## 10. Qualité

- Tests GUT : logique pure (`tests/unit/`) et parties jouées dans une salle de test (`tests/gameplay/`).
- Chaque jalon se termine par une suite de tests qui passe et une démonstration jouable.
- Lancement sans erreur ni avertissement dans la console.
- Code et commentaires en français, comme *Commando*.

---

## 11. Jalons

| Jalon | Contenu | Critère de fin |
|---|---|---|
| **M0 – Socle** | Projet, InputMap clavier/manette, couches, autoloads (`EventBus`, `Sfx`), GUT, modèle du héros adapté de *Commando*, caméra de profil, salle de test gothique éclairée | La salle se lance, le héros y est affiché et éclairé, les tests passent |
| **M1 – Déplacements** | §5 jalon M1 : marche, demi-tour, saut variable, coyote, mémoire du saut, chute, réception lourde, accroche et escalade de rebord, roulade, plateformes traversantes ; animations correspondantes | Tous les déplacements sont jouables et testés |
| M2 – Combat de base | Enchaînement au Croc, attaques aériennes, vie, recul, premier ennemi (Pénitent enchaîné), mort du héros et réapparition | Un combat complet contre un ennemi |
| M3 – Parade et ennemis | Parade, contre, attaques imparables, exécutions, Extase ; Desservant et Hiérophante | Trois ennemis différents, parade testée |
| M4 – Le monde | Salles reliées, transitions, limites de caméra, échelles, carte | Une zone de 8 à 10 salles |
| M5 – Progression | Autels, Cautères, Ichor, Écharde, sauvegarde sur disque, première relique | Boucle mort / réapparition complète |
| M6 – Premier boss | Boss à plusieurs phases, salle dédiée | Boss battable et testé |
| M7 – Direction artistique | Modèles et décors définitifs, effets, musique, menus, traduction | Démo d'une zone complète |
| M8 – Finitions | Options, accessibilité, export Linux/Windows/Web | Version de démonstration diffusable |
