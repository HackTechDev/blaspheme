# Blasphème (titre provisoire)

Metroidvania gothique en 2.5D : personnages et décors en 3D, jeu de profil (Godot 4.7, GDScript typé).
Voir `CAHIER_DES_CHARGES.md` pour la vision, l'univers et les jalons, `DECISIONS.md` pour les choix faits en cours de route.

## Lancement

```sh
godot --path .                                   # jouer (départ dans la chapelle)
godot --headless --path . --quit-after 120       # vérification sans affichage
godot --path . tools/screenshots.tscn -- /tmp/captures   # captures d'écran de la salle d'essai
godot --path . tools/screenshots.tscn -- /tmp/captures pixel   # comparaison rendu normal / pixel-art
godot --path . tools/screenshots.tscn -- /tmp/captures combat  # attaques, Pénitent, mort du héros
godot --path . tools/screenshots.tscn -- /tmp/captures m3      # parade, contre, exécution, Psaume, Desservant, Hiérophante
godot --path . tools/screenshots.tscn -- /tmp/captures roll    # demi-tour en roulade sous le passage bas
godot --path . tools/screenshots.tscn -- /tmp/captures rooms   # porte de la chapelle et cloître
godot --headless --path . --script res://tools/make_enemy_data.gd   # réécrit data/enemies/*.tres
```

(`godot` = exécutable Godot 4.7.x, par défaut `~/JEUX/GODOT/Godot_v4.7.2-stable_linux.x86_64`.)

## Contrôles

| Action | Clavier (AZERTY) | Manette |
|---|---|---|
| Marcher | Q / D, ← / → | Stick gauche, croix |
| Aller vers le fond / vers l'avant (profondeur, comme dans *Golden Axe*) | ↑ / ↓ | Stick gauche, croix (haut / bas) |
| Basculer marche / course | C | Clic stick gauche |
| Attaquer au Croc (enchaînement de 3 coups ; en l'air : attaque en l'air, avec X : vers le bas) ; le Croc sort tout seul | J | X |
| Parer (fenêtre de 0,2 s ; attaques à l'annonce orangée seulement, de face) ; le Croc sort tout seul | I | RB |
| Contre (attaquer juste après une parade réussie) ; exécution (attaquer devant un ennemi à genoux) | J | X |
| Psaume du Glas : onde autour du héros (coûte la moitié de l'Extase) | O | LB |
| Croc en main / porté sur le côté (sur le côté pour enjamber et escalader ; en main, le héros s'arrête à 1,1 m d'un mur ; pas de sortie plus près) | A | Y |
| Sauter (petit bond, tenir = un peu plus haut) | Espace, K | A |
| Roulade (esquive) | Maj gauche, L | B |
| Enjamber un obstacle à mi-hauteur (devant lui, Croc sur le côté) | S | Stick droit haut |
| Escalader un grand mur (devant lui, Croc sur le côté) / se hisser sur un rebord | S (ou saut, suspendu) | Stick droit haut |
| Redescendre le long du mur (agrippé ou suspendu) | X | Stick droit bas |
| Lâcher le mur | Espace | A |
| Se laisser pendre au bord d'un mur (debout au bord) | X | Stick droit bas |
| Traverser une plateforme vers le bas | X + Espace | Stick droit bas + A |
| Quitter (avec confirmation) | Échap, bouton « Quitter » | Select |

Combat : la barre de vie est en haut à gauche, la jauge d'Extase dessous (elle se remplit en frappant, en parant et en exécutant ; le trait marque le coût du Psaume). Les ennemis annoncent leurs attaques : éclat **orangé**, on peut parer ; éclat **rouge**, il faut esquiver (roulade, ou sortir de la zone). Une parade déséquilibre l'ennemi ; un contre l'étourdit (à genoux, losanges pâles au-dessus de la tête) ; on peut alors l'exécuter.

- Pénitent enchaîné (nef, crypte) : lent, balayage au fléau (orangé), il encaisse les coups légers pendant son attaque.
- Desservant (crypte) : rapide et fragile ; taillade au scalpel de près (orangé), ruée crochet en avant de plus loin (rouge).
- Hiérophante (chœur) : garde ses distances ; un signe rouge s'allume au sol sous le héros, puis des chaînes en jaillissent (rouge) ; de près, revers de la main (orangé).

À la mort, le héros réapparaît à l'entrée de la salle et tous les ennemis reviennent (l'Extase est gardée).

Salles : au bout du chœur de la chapelle, à droite, une porte mène au cloître ; il suffit d'y marcher. Les ennemis vaincus ne reviennent pas quand on change de salle.

Niveau d'initiation : des bulles d'aide indiquent les touches devant chaque obstacle et en combat.

Mise au point : l'allure et la position du Croc s'affichent en haut à droite ; la salle démarre en rendu pixel 540 et en lumière normale ; le bouton « Lumière » (en haut à droite) fait défiler trois niveaux d'éclairage (normale, forte, maximale) ; le bouton « Recommencer » recommence la partie dans la chapelle (héros, ennemis et réglages remis à zéro) ; le bouton « Rendu » essaie un rendu pixel-art (normal, puis pixel 540, 360, 270, 180, 135 et 90 : hauteur de l'image en pixels, plus elle est petite plus les pixels sont gros).

Les touches sont définies par position physique : sur un clavier QWERTY, Q, A et Z deviennent A, Q et W (S et X ne changent pas).

## Tests

[GUT](https://github.com/bitwes/Gut) 9.7.1 (licence MIT), dans `addons/gut`.

```sh
./run_tests.sh                                   # toute la suite (environ 3 min)
./run_tests.sh -gdir=res://tests/unit            # tests unitaires seuls
./run_tests.sh -gselect=test_ledge.gd            # un fichier
```

- `tests/unit/` : réglages, modèle du héros (IK, images clés).
- `tests/gameplay/` : déplacements et combat joués dans des salles construites pour chaque test (`RoomTest`), dont un combat complet contre un Pénitent (`test_full_fight.gd`), la parade (`test_parry.gd`) et chaque ennemi.
- `tests/levels/` : chargement de la salle d'essai, caméra, interfaces, rendu pixel-art.

## Export Linux

`./export_linux.sh` (voir `--help`) crée un exécutable unique, `build/linux/blaspheme.x86_64` ; `--run` le lance ensuite, `--archive` crée aussi un `.tar.gz`.

## Site web

`./build_website.sh` (voir `--help`) exporte les versions Web et Linux et met à jour le site, dans `../blaspheme_website` (ou le dossier donné par `BLASPHEME_WEBSITE`) : jeu, archive, empreinte, tailles et date. Les textes et les images du site se modifient à la main. `--serve` l'essaie en local, `--commit` le commite sans pousser, `--no-export` reprend les exports déjà faits.

## Export Web

`./export_web.sh` (voir `--help`), comme pour *Commando*. Le Web utilise le rendu Compatibilité : pas de brouillard volumétrique ni de SSAO.
