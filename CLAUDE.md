# CLAUDE.md

Blasphème (titre provisoire) : metroidvania gothique en 2.5D, Godot 4.7, GDScript typé. Jalons M0 à M3 faits (déplacements, combat, parade, trois ennemis) et M4 commencé : deux salles reliées, la chapelle (`TestChapel`, niveau d'initiation) et le cloître (`Cloister`). Reste de M4 : échelles, carte, autres salles.

## Documents

- `CAHIER_DES_CHARGES.md` : vision, univers, jalons. Travailler jalon par jalon, sans anticiper les suivants.
- `DECISIONS.md` : choix de conception et leurs raisons. Chercher le sujet ici avant de modifier un comportement : beaucoup de valeurs viennent d'une demande du porteur du projet. En cas de contradiction, il l'emporte sur le cahier des charges (qui décrit encore un jeu limité au plan z = 0), et une entrée récente l'emporte sur une ancienne.
- `CHANGELOG.md` : une section par changement, la plus récente en haut.
- `README.md` : contrôles, lancement, modes de l'outil de captures.

Pour un changement de comportement : ajouter ou adapter un test, compléter `CHANGELOG.md`, `DECISIONS.md` si un choix a été fait, et `README.md` (plus l'aide à l'écran : `Help` dans `scenes/world/world.tscn`, bulles de `TestChapel._build_hints`) si les contrôles changent.

## Commandes

`godot` n'est pas dans le PATH ; exécutable : `~/JEUX/GODOT/Godot_v4.7.2-stable_linux.x86_64` (`run_tests.sh`, `export_linux.sh` et `export_web.sh` le trouvent seuls, ou par la variable `GODOT`).

```sh
G=~/JEUX/GODOT/Godot_v4.7.2-stable_linux.x86_64
$G --path .                                          # jouer
$G --headless --path . --quit-after 120              # vérifier le chargement, sans erreur ni avertissement
./run_tests.sh                                       # toute la suite : 182 tests, environ 2 min 40
./run_tests.sh -gselect=test_parry.gd                # un fichier
./run_tests.sh -gselect=test_parry.gd -gunit_test_name=counter   # certains tests
$G --path . tools/screenshots.tscn -- <dossier> [mode]   # captures (ouvre une fenêtre) ; modes en tête de tools/screenshots.gd
$G --headless --path . --script res://tools/make_enemy_data.gd   # réécrit data/enemies/*.tres
./export_linux.sh --run                              # export Linux dans build/linux/ (ignoré par git)
./export_web.sh --serve                              # export Web dans build/web/ (ignoré par git)
./build_website.sh                                   # exporte et met à jour le site, ../blaspheme_website (--commit : le commite)
```

Les tests se jouent en temps réel : lancer d'abord les fichiers concernés, la suite entière à la fin. `run_tests.sh` importe le projet avant les tests, ce qui enregistre les nouvelles `class_name`.

## Architecture

- **Héros** : `PlayerControls` (intentions : boutons tenus) → `Player` (machine à états `State`, physique, coups) → `CaptiveModel` (pose procédurale). Le contrôleur ne touche pas aux articulations : il écrit des champs du modèle dans `_update_model`. Un nouvel état demande : `State`, une fonction `_update_*`, sa branche dans `_physics_process`, un champ et une fonction `_pose_*` du modèle, et sa sortie dans `take_hit`, `teleport` et `_die`.
- **Ennemis** : `Enemy` (machine à états, perception, attaques, coups reçus) et `EnemyModel`. Une sous-classe n'ajoute que `_default_stats_path`, `_alert_sound` et les effets `_on_walk`, `_on_telegraph`, `_on_strike_start`, `_on_attack_cancelled`.
- **Coups** : un `Hit` passé à `take_hit(hit) -> bool` (faux s'il ne porte pas). Pas d'`Area3D` : `Hit.query_targets` fait une requête de forme, puis `Hit.reaches` écarte les cibles derrière un mur (sauf pour le Psaume). Une parade renvoie faux et marque `hit.parried`, que l'ennemi lit ensuite.
- **Monde** : `World` (scène principale) possède héros, caméra, interfaces et rendu, et charge une salle à la fois (`World.ROOMS`). `GameState` (autoload) garde ce qui survit aux salles. Une nouvelle salle : une classe dérivée de `GothicRoom` (blocs, décor, `enemies_layout`, `add_passage`), sa scène, sa ligne dans `World.ROOMS`, et une porte dans chaque sens.
- **Salles** : `Room` construit la géométrie par code à partir de `Rect2` du plan XY (coin **bas** gauche, en mètres) et gère la réapparition. `TestChapel` décrit la chapelle en constantes.
- **Rendu** : `PixelRenderer` rend la scène dans un petit `SubViewport`, puis l'agrandit avec une palette réduite. Une couleur absente de la palette est ramenée à la plus proche : vérifier toute nouvelle teinte par une capture.
- **Autoloads** : `EventBus` (événements transverses seulement), `GameState`, `Sfx` (sons synthétisés par code) et `UiFont` (ajoute les flèches à la police par défaut). Aucun fichier de son, de texture ou de modèle : tout est généré ; seule exception, la police des flèches dans `assets/fonts/`.

## Réglages

- Héros : valeurs par défaut de `scripts/resources/player_stats.gd` ; `data/player/captive.tres` est vide et n'en change aucune.
- Ennemis : modifier `tools/make_enemy_data.gd` puis le relancer, pas les `.tres` à la main. Le Pénitent utilise les valeurs par défaut d'`EnemyStats` et `EnemyAttack`.
- Le monde tourne à `Engine.time_scale` = 1,3 (`World.game_speed`) : les durées réelles y sont 30 % plus courtes que les réglages. Les salles de test tournent à 1.

## Pièges

- **Axes** : X de côté, Y en hauteur, Z en profondeur (fond négatif, de `depth_min` à `depth_max`). `controls.move.y` sert à grimper et descendre (S / X), `controls.depth` à la profondeur (flèches). Toute requête physique doit partir de la profondeur du personnage, pas de z = 0.
- **Couches** : 1 Monde, 2 Plateformes, 3 Joueur (visée par les coups), 4 Ennemis, 7 Corps du joueur (bloque les ennemis, retirée pendant la roulade). Les constantes `MASK_*` sont des masques de bits, `LAYER_BODY` un numéro de couche.
- **Collision basse** : la roulade active `LowShape`. Tout ce qui interrompt une roulade doit rendre la forme debout dès qu'il y a la place.
- **Croc** : enjamber, grimper et saisir un rebord exigent `armed == false` ; en main, le héros s'arrête à 1,1 m des murs.
- **Téléportations** : appeler `reset_physics_interpolation()` (interpolation physique active).
- **Ressorts animés dans `_process`** : intégrer par pas fixes, sinon ils divergent quand le rendu ralentit.
- **Touches** : définies par position physique ; dans `project.godot`, la touche A d'un clavier AZERTY est `physical_keycode` 81 (Q).
- **Couleurs d'annonce** : orangé = parable, rouge = imparable, sans exception.

## Tests

GUT 9.7.1 dans `addons/gut` (code tiers, ne pas modifier). Les tests de jeu étendent `RoomTest` (`tests/helpers/room_test.gd`) : `make_room(blocs, plateformes, départ)`, puis `player.controls` piloté directement et attente par `frames` ou `frames_until`. Dans `RoomTest`, le héros part en course et Croc rangé, à l'inverse du jeu.

## Conventions

- Code, commentaires, documents et messages de commit en français ; identifiants en anglais. Indentation par tabulations.
- Typage statique partout ; commentaires de documentation `##` qui disent le pourquoi, avec les unités (m, s, m/s).
- Ajouter à git les fichiers `.uid` créés par Godot avec leur script.
- Univers original : ne reprendre aucun nom, personnage ni design de *Blasphemous* ou d'*Hellraiser*. Gore suggéré plutôt que montré.
