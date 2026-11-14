# Blasphème (titre provisoire)

Metroidvania gothique en 2.5D : personnages et décors en 3D, jeu de profil (Godot 4.7, GDScript typé).
Voir `CAHIER_DES_CHARGES.md` pour la vision, l'univers et les jalons, `DECISIONS.md` pour les choix faits en cours de route.

## Lancement

```sh
godot --path .                                   # salle d'essai (chapelle)
godot --headless --path . --quit-after 120       # vérification sans affichage
godot --path . tools/screenshots.tscn -- /tmp/captures   # captures d'écran de la salle d'essai
godot --path . tools/screenshots.tscn -- /tmp/captures pixel   # comparaison rendu normal / pixel-art
```

(`godot` = exécutable Godot 4.7.x, par défaut `~/JEUX/GODOT/Godot_v4.7.2-stable_linux.x86_64`.)

## Contrôles

| Action | Clavier (AZERTY) | Manette |
|---|---|---|
| Marcher | Q / D, ← / → | Stick gauche, croix |
| Basculer marche / course | C | Clic stick gauche |
| Croc en main / porté sur le côté (sur le côté pour enjamber et escalader ; pas de sortie trop près d'un mur) | A | Y |
| Sauter (petit bond, tenir = un peu plus haut) | Espace, K | A |
| Roulade (esquive) | Maj gauche, L | B |
| Enjamber un obstacle à mi-hauteur (devant lui, Croc sur le côté) | Z, ↑ | Haut |
| Escalader un grand mur (devant lui, Croc sur le côté) / se hisser sur un rebord | Z, ↑ (ou saut, suspendu) | Haut |
| Redescendre le long du mur (agrippé ou suspendu) | S, ↓ | Bas |
| Lâcher le mur | Espace | A |
| Se laisser pendre au bord d'un mur (debout au bord) | S, ↓ | Bas |
| Traverser une plateforme vers le bas | S + Espace | Bas + A |
| Quitter (avec confirmation) | Échap, bouton « Quitter » | Select |

Mise au point : l'allure et la position du Croc s'affichent en haut à droite ; le bouton « Lumière » (en haut à droite) fait défiler trois niveaux d'éclairage (normale, forte, maximale) ; le bouton « Rendu » essaie un rendu pixel-art (normal, puis pixel 540, 360, 270, 180, 135 et 90 : hauteur de l'image en pixels, plus elle est petite plus les pixels sont gros).

Les touches sont définies par position physique : sur un clavier QWERTY, ZQSD devient WASD.

## Tests

[GUT](https://github.com/bitwes/Gut) 9.7.1 (licence MIT), dans `addons/gut`.

```sh
./run_tests.sh                                   # toute la suite (environ 30 s)
./run_tests.sh -gdir=res://tests/unit            # tests unitaires seuls
./run_tests.sh -gselect=test_ledge.gd            # un fichier
```

- `tests/unit/` : réglages, modèle du héros (IK, images clés).
- `tests/gameplay/` : déplacements joués dans des salles construites pour chaque test (`RoomTest`).
- `tests/levels/` : chargement de la salle d'essai, caméra.

## Export Web

`./export_web.sh` (voir `--help`), comme pour *Commando*. Le Web utilise le rendu Compatibilité : pas de brouillard volumétrique ni de SSAO.
