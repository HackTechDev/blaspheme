# Journal des modifications

## Mise à jour du site web (2026-12-24)

- `./build_website.sh` exporte le jeu et met à jour le site voisin, `../blaspheme_website` : version jouable, archive Linux, empreinte, tailles et date (options `--no-export`, `--commit`, `--serve`).

## M4 (début) – Salles reliées, le cloître (2026-12-24)

- Une porte, au bout du chœur, mène de la chapelle à une deuxième salle, le cloître (un Pénitent, un Desservant), et retour : fondu au noir, arrivée devant la porte correspondante.
- Vie, Extase, allure, Croc et lumière sont gardés d'une salle à l'autre. Les ennemis vaincus ne reviennent pas quand on repasse ; ils reviennent tous à la mort du héros, qui réapparaît à l'entrée de la salle où il est mort.
- Code : `World` (nouvelle scène principale) possède le héros, la caméra, les interfaces, le rendu et la vitesse du jeu ; `Passage` décrit les portes ; `GameState` retient les ennemis vaincus ; `GothicRoom` reprend le décor de la chapelle pour toutes les salles.
- Outil de captures : mode « rooms ».
- 9 tests (182 en tout).

## Murs qui arrêtent les coups, demi-tour en roulade adouci (2026-12-24)

- Correction : les coups du héros et des ennemis passaient à travers les murs. Un mur les arrête maintenant, exécution et chaînes du Hiérophante comprises ; seule l'onde du Psaume le traverse.
- Le demi-tour en roulade sous un passage bas pivote face à la caméra, en freinant puis repartant, au lieu de retourner le modèle d'un coup.
- Sous un plafond bas, le héros reste en boule d'un tour à l'autre : il se dépliait à chaque tour, la tête dans le plafond.
- Outil de captures : mode « roll ».
- 7 tests (173 en tout).

## Demi-tour en roulade sous un passage bas (2026-12-24)

- Correction : dans un passage bas sans issue, le héros roulait sans fin contre le mur. Quand la roulade se prolonge faute de place pour se relever, pousser dans l'autre sens fait maintenant demi-tour ; une roulade normale garde son sens.
- 2 tests (166 en tout).

## Flèches sur le Web, sang au bon endroit (2026-12-24)

- Correction : dans la version Web, les flèches de l'aide à l'écran et des bulles s'affichaient comme des carrés. Le jeu embarque maintenant ces quatre signes (`assets/fonts/noto_fleches.ttf`).
- Correction : à chaque coup de Croc, une seconde gerbe de sang jaillissait de l'origine de la salle.
- 2 tests (164 en tout).

## Export Linux (2026-12-24)

- `./export_linux.sh` exporte le jeu en un seul exécutable, `build/linux/blaspheme.x86_64` (options `--run`, `--archive`, `--debug`) ; préréglage « Linux » dans `export_presets.cfg`.

## Héros plus lisible dans le noir (2026-12-24)

- Le manteau, le cuir, les bandages et les ferrures du Captif sont éclaircis (toujours rouge sang) : en lumière normale, le rendu pixel les ramenait au noir et le héros se confondait avec le décor.
- Lumière du héros renforcée, et contre-jour froid au-dessus et derrière lui qui détache la tête et les épaules. Ces lumières n'éclairent que lui : l'ambiance de la chapelle ne change pas.
- 1 test (162 en tout).

## Aide à l'écran dégagée des boutons (2026-12-24)

- Correction : la première ligne de l'aide des commandes passait sous le bouton « Lumière ». Les quatre lignes sont réparties autrement et tiennent à gauche des boutons ; la note sur le passage bas est raccourcie (la bulle d'aide la complète).
- 1 test (161 en tout).

## Coup reçu en roulant sous un passage bas (2026-12-24)

- Correction : le héros gardait sa collision basse (0,9 m) après un coup reçu pendant une roulade sous un plafond bas, même une fois sorti et debout. À la fin du recul, il se relève s'il en a la place ; sinon la roulade reprend jusqu'à la sortie.
- 2 tests (160 en tout).

## Profondeur à pleine vitesse (2026-11-16)

- Le héros va vers le fond et vers l'avant (flèches haut / bas) aussi vite que vers la gauche ou la droite, en marche comme en course (au lieu de 60 % de cette vitesse).
- Les ennemis en poursuite suivent le héros en profondeur aussi vite que lui (à son allure, marche ou course, et avec son accélération) : on ne les sème plus en se décalant. Ils s'arrêtent net en profondeur quand ils préparent une attaque : se décaler pendant leur annonce esquive toujours.
- 1 test (158 en tout).

## Gerbes de sang (2026-11-16)

- Chaque coup de Croc qui porte fait jaillir une gerbe de sang de l'ennemi, dans le sens du coup : un jet de gouttes, une bruine de gouttelettes et quelques gros caillots qui retombent, du sang vif au sang sombre. Plus forte pour un coup lourd ou un contre, plus encore pour un coup fatal, et la plus forte pour une exécution (jaillie plus bas, l'ennemi est à genoux).
- L'onde du Psaume ne fait pas saigner (ce n'est pas une lame).
- 2 tests (157 en tout).

## Bulles d'aide du niveau d'initiation (2026-11-16)

- La chapelle affiche des bulles d'aide (cartouche sombre bordé de laiton, touches dessinées en touches de clavier) qui apparaissent en fondu devant chaque obstacle : marcher, courir et profondeur au départ ; ranger le Croc puis enjamber (marche, sarcophage, bord du chœur) ; escalader le grand mur ; en descendre ; roulade sous le passage bas ; se pendre au bord de la fosse ; sauter et se hisser sur les plateformes.
- En combat, une bulle au-dessus du héros donne la bonne touche selon la situation : contre, exécution, Psaume, roulade sous une annonce rouge, parade d'une annonce orangée, sortir le Croc, et attaquer / parer jusqu'au premier ennemi tué.
- Mode « hints » de l'outil de captures. 5 tests (155 en tout).
- Rendu pixel : ses caméras ne sont plus interpolées par la physique (elles recopient la caméra de la salle, déjà interpolée) ; plus d'avertissement « Interpolated Camera3D triggered from outside physics process ».

## Première direction artistique pixel-art (2026-11-16)

- La chapelle démarre en lumière normale (au lieu de maximale), toujours en rendu « pixel 540 ».
- Plus de tramage : aplats nets ramenés à la palette, comme un pixel-art dessiné.
- Pierre de taille dessinée en pixels (assises décalées de 0,4 m, joints, arête haute éclairée, arête basse ombrée, taches, rares fissures) au lieu d'un bruit cellulaire en taches.
- Lecture « éclairée par le haut » : les dessus praticables des blocs ressortent, leurs faces verticales s'assombrissent en descendant (`stone.gdshader`).
- Plateformes en planches (joints, fil du bois, clous) au lieu d'un brun uni.
- Brume de profondeur dans la chapelle : le plan de jeu reste net, le mur du fond et les colonnes s'estompent dans la nuit bleutée.

## Héros rouge sang (2026-11-15)

- Le Captif passe du gris et beige au rouge sang : manteau cramoisi sombre, cuir sang-de-bœuf, bandages imbibés, ferrures cuivrées, yeux rouges ; peau pâle et lame d'acier gardées pour le contraste.
- Palette du rendu pixel enrichie de 6 teintes (45 en tout) : rampe de rouges sang des ombres aux tons moyens, et deux tons de bandage imbibé. Sans elles, les rouges sombres retombaient sur les bruns et les oranges de flamme.

## Grimpe et descente plus rapides (2026-11-14)

- Montée et descente le long d'un mur deux fois plus rapides (2,2 et 2,8 m/s au lieu de 1,1 et 1,4, avant l'accélération de 30 % de la chapelle) : le grand mur se grimpe en environ 1,6 s au lieu de 3 s.
- Se hisser sur un rebord ou s'y laisser pendre : 0,45 s au lieu de 0,75 ; enjamber : 0,55 s au lieu de 0,9.
- Tests d'escalade ajustés à ce rythme (toujours progressif, sans téléportation).

## Jeu plus rapide (2026-11-14)

- Tout le jeu tourne 30 % plus vite dans la chapelle : déplacements, sauts, combat et animations du héros comme des ennemis (par exemple, course du héros à environ 7,2 m/s, poursuite du Desservant à 3,9 m/s). Les distances ne changent pas ; les annonces des ennemis et la fenêtre de parade raccourcissent d'autant.
- Réglage `TestChapel.game_speed` (1,3), remis à 1 quand la chapelle est déchargée.
- 1 test (150 en tout).

## Aide en jeu (2026-11-14)

- Quatrième ligne d'aide dans la chapelle : ranger le Croc (A) avant S quand on est bloqué devant une marche ou un mur ; passer le passage bas en roulade (Maj ou L), qui continue jusqu'à pouvoir se relever.
- Barres de vie et d'Extase descendues d'une ligne pour ne pas chevaucher l'aide.

## Correctif : erreur « instance_set_transform … !v.is_finite() » (2026-11-14)

- Le ressort qui anime la boule du fléau du Pénitent divergeait quand une image durait plus d'environ 0,1 s (saccade, fenêtre déplacée ou en arrière-plan) : la boule partait à l'infini, puis les maillons passaient en NaN, et le rendu inondait la console de cette erreur. Il est maintenant intégré par pas fixes de 1/120 s, la chaîne tendue arrête net la boule, et une valeur non finie remet la boule sur sa cible.
- 1 test (149 en tout).

## Corps en collision (2026-11-14)

- Le héros et les ennemis ne se traversent plus : leurs corps se bloquent. Les armes, elles, touchent toujours les corps.
- La roulade passe à travers les ennemis (pour esquiver derrière eux) ; si elle finit dans un ennemi, le héros en sort avant de redevenir solide.
- Retombé sur un ennemi, le héros glisse à côté au lieu de tenir sur sa tête. À une autre profondeur, on passe à côté de l'ennemi.
- 3 tests (148 en tout).

## Profondeur et nouvelles touches (2026-11-14)

- Déplacement en profondeur, comme dans *Golden Axe* : flèche haut vers le fond, flèche bas vers l'avant (stick gauche et croix haut / bas à la manette), à 60 % de la vitesse de l'allure, dans toute la profondeur du sol (de -2,5 m à +1,2 m). Le héros reste de profil.
- Monter (enjamber, escalader, se hisser) : S ; descendre (se laisser pendre, redescendre le long du mur, attaque vers le bas, traverser une plateforme avec Espace) : X. À la manette : stick droit haut / bas.
- Escalade, rebords et enjambements à n'importe quelle profondeur ; plateformes élargies à toute la profondeur.
- Combat sur la même ligne : les coups ne portent qu'à environ 0,5 m d'écart de profondeur. Les ennemis se mettent sur la ligne du héros avant d'attaquer ; un pas de côté en profondeur pendant leur annonce esquive (sauf les chaînes du Hiérophante, placées sur le héros). Le Psaume frappe à toute profondeur.
- Cierges, braseros et autel du chœur repoussés au fond de la chapelle.
- Caméra en plongée (environ 15° au lieu de 4°) : plus le héros va au fond, plus il monte à l'écran.
- 8 tests (145 en tout) ; mode « depth » de l'outil de captures.

## M3 – Parade et ennemis (2026-11-14)

- Parade (I, RB à la manette) : fenêtre de 0,2 s, de face, contre les attaques à l'annonce orangée ; le Croc sort tout seul ; elle annule aussi le retour d'une attaque. Parade manquée : le héros reste en garde jusqu'à 0,45 s.
- Parade réussie : pas de dégâts, l'ennemi est déséquilibré (1 s), et une attaque dans les 0,6 s lance le **contre** (estoc lourd de 30). Un ennemi contré qui survit est **étourdi** (à genoux, marque de losanges pâles) ; attaquer devant lui l'**exécute** (Croc levé puis planté, héros intouchable, ennemi tué).
- Attaques imparables, annoncées en rouge (tintement dissonant) : la parade ne sert à rien, il faut les esquiver.
- **Extase** : jauge (100) remplie en frappant (4), en parant (15), en exécutant (25), affichée sous la vie. **Psaume du Glas** (O, LB) : coûte 50, onde de lumière tout autour du héros (35 de dégâts, lourde, repousse), héros intouchable pendant la prière.
- Nouveaux ennemis : le **Desservant** (tablier de cuir, scalpel et crochet ; rapide, taillade parable, ruée imparable) et le **Hiérophante** (soutane, scarifications géométriques qui s'allument, éventail de clous ; garde ses distances, chaînes qui jaillissent du sol sous le héros, revers parable). Dans la chapelle : un Desservant et un second Pénitent dans la crypte, un Hiérophante sur le chœur.
- Les ennemis partagent une base commune (`Enemy`, `EnemyModel`) ; leurs attaques sont des ressources (`EnemyAttack`), écrites dans `data/enemies/*.tres` par `tools/make_enemy_data.gd`. Un ennemi qui se retrouve sur le héros (il le traverse) recule avant d'attaquer.
- 21 tests (137 en tout) ; mode « m3 » de l'outil de captures.

## M2 – Combat de base (2026-11-14)

- Attaque au Croc (J, X à la manette) : enchaînement de trois coups au sol (taille, revers, coup lourd par-dessus la tête), appui mémorisé pour enchaîner, roulade possible pendant le retour ; attaque en l'air (une par saut) ; attaque vers le bas (bas + attaque en l'air) qui fait rebondir sur l'ennemi. Le Croc sort tout seul en attaquant (sauf mur trop proche).
- Vie du héros (100) : recul et invulnérabilité d'une seconde (clignotement) après un coup ; la roulade évite les coups. Mort : effondrement, fondu au noir, réapparition au départ de la salle en pleine santé, ennemis remis en place.
- Premier ennemi, le Pénitent enchaîné (modèle original : sac de toile cousu sur la tête, collier de fer, fléau à chaîne et boule hérissée) : patrouille, repérage, poursuite, préparation annoncée (pose puis éclat de la boule), coup balayé au ras du sol, retour vulnérable ; encaisse les coups légers pendant son attaque, un coup lourd l'interrompt. Deux Pénitents dans la chapelle.
- La chapelle démarre en rendu pixel 540 et en lumière maximale (`PixelRenderer.start_mode`, `TestChapel.start_light_level`).
- Boulet du Pénitent lisible en pixel-art : fer mat à facettes (plus de reflet en dégradé), huit pointes dans le plan vu de profil, éclat d'annonce modéré (sous le seuil du halo) porté surtout par la lumière orangée.
- Croc en main, le héros s'arrête à 1,1 m d'un mur (en marchant, en courant, en sautant ou dans l'élan d'une attaque) : la lame ne traverse plus le mur. Il faut maintenant 1,1 m libre (au lieu de 1 m) pour sortir le Croc ; arrêté par sa lame, on peut le ranger puis le ressortir.
- Bouton de mise au point « Recommencer » : recharge la salle pour refaire un essai.
- Barre de vie avec trace des dégâts, tremblement de caméra quand un coup porte, sons provisoires de combat.
- Correction : un son coupé en pleine lecture à la fermeture du jeu (chaîne traînée par un Pénitent) faisait fuir son flux audio ; le mixeur a maintenant le temps de le libérer.
- 29 tests (116 en tout), dont un combat complet joué ; mode « combat » de l'outil de captures, qui ne fait plus qu'une image de physique par image rendue.

## Essai de rendu pixel-art (2026-11-14)

- Bouton « Rendu » : normal, puis pixel 540, 360, 270, 180, 135 ou 90 (hauteur de l'image en pixels : plus elle est petite, plus les pixels sont gros). La scène 3D est rendue en petit et agrandie sans lissage ; palette gothique de 39 couleurs avec léger tramage ; contour sombre d'un pixel autour du héros ; poses du héros à 12 images par seconde.
- Caméra en perspective calée sur la grille des pixels, avec décalage fin : le plan de jeu ne scintille pas.
- Correction : contre un mur, le contour des parties du héros cachées par le mur se dessinait en noir par-dessus ; le contour ne suit plus que les pixels où le héros est visible (tampon de pochoir).
- 8 tests (86 en tout) ; mode « pixel » de l'outil de captures (avec l'image du masque de contour).

## Croc plus petit (2026-11-14)

- Le Croc est réduit d'un quart (0,8 m au lieu de 1,08 m) ; il faut 1 m libre devant soi pour le sortir (au lieu de 1,2 m).

## Marche, Croc sur le côté, escalade jambes pliées (2026-11-14)

- Le héros marche par défaut (1,9 m/s) ; C bascule marche / course (5,5 m/s). Foulée de marche propre (pas plus courts, genou peu levé).
- A (Y à la manette) : le Croc passe de la main au côté (hanche droite, lame le long de la jambe) et inversement. Il faut l'avoir sur le côté pour enjamber, escalader, saisir un rebord ou s'y laisser pendre. Impossible de le sortir à moins de 1 m d'un mur devant soi (la lame le heurterait) ; impossible de changer pendant une escalade.
- Pose d'escalade du mur retravaillée : jambes bien pliées, genoux écartés, une jambe remonte pendant que l'autre pousse, bassin écarté de la paroi.
- Interface de mise au point : état « Marche/Course · Croc en main/sur le côté ».
- 13 tests (78 en tout) ; mode « walk » de l'outil de captures.

## Enjamber, escalader, saut lourd, mise au point (2026-11-14)

- Haut devant un obstacle à mi-hauteur (0,35 à 1,5 m) : le héros l'enjambe progressivement (mains sur le dessus, traction, un pied posé, l'autre ramené), d'après l'escalade de caisse de *Commando*.
- Haut devant un grand mur (jusqu'à 5,5 m) : escalade progressive, main sur main (1,1 m/s) ; relâcher = rester agrippé, bas = redescendre (1,4 m/s), saut = lâcher ; en haut, il se hisse.
- Suspendu à un rebord, bas redescend le long du mur au lieu de lâcher (sous une plateforme, il lâche toujours).
- Saut lourd et réaliste : petit bond de 0,95 m (au lieu de 2,3 m), moins de contrôle en l'air.
- Chapelle réaménagée : sarcophage à enjamber, grand mur de 4,5 m, remontée de la fosse par paliers de 2 m.
- Interface de mise au point : bouton « Lumière » (trois niveaux d'éclairage) et bouton « Quitter » avec fenêtre de confirmation (aussi sur Échap ; jeu en pause pendant la question).
- 15 tests (65 en tout) ; modes « climb » et « light » de l'outil de captures.

## Descendre d'un mur (2026-11-14)

- Debout au bord d'un mur, bas : le héros s'accroupit et se laisse descendre jusqu'à pendre au rebord ; bas à nouveau pour lâcher.
- 7 tests ; mode « descend » de l'outil de captures.

## Demi-tour face caméra (2026-11-14)

- Demi-tour en deux quarts de tour adoucis avec une courte pause face à la caméra : le visage du héros se voit nettement (0,35 s en tout).
- Tests : durée face caméra, demi-tour annulé en route.

## Fluidité des mouvements (2026-11-14)

- Demi-tour lissé par un ressort : rotation qui démarre et finit en douceur, tête et épaules en avance.
- Dérapage lors d'un demi-tour en pleine course ; buste penché selon l'élan ou le freinage ; manteau qui suit par inertie.
- Accélération et freinage moins secs.
- Correction : la plateforme au-dessus du départ arrêtait le héros (tête cognée sous son bord).
- Outil de captures : mode `turn` (suite d'images d'un demi-tour).

## M0 – Socle, M1 – Déplacements (2026-11-14)

- Cahier des charges : univers gothique original (Gémonie, le Captif, le Reliquaire), mécaniques, jalons M0 à M8.
- Projet Godot 4.7 : InputMap clavier (positions physiques) et manette, couches physiques, autoloads `EventBus` et `Sfx`, GUT 9.7.1, export Web.
- Le Captif (`CaptiveModel`), adapté du `SoldierModel` de *Commando* : cage de fer verrouillée sur la tête, yeux luisants, manteau en lambeaux articulé, chaînes et cadenas, bandes tachées de sang, spalière à pointes, le Croc (lame-crochet).
- Contrôleur de plateforme (`Player`) : course, demi-tour face caméra, saut à hauteur variable, tolérance après un bord, mémoire du saut, chute plafonnée, réception lourde, accroche et escalade de rebord, lâcher, roulade avec invulnérabilité et passage sous les obstacles bas, plateformes traversantes (dessous et bas + saut).
- Animations procédurales : repos, course, saut et chute, suspendu, se hisser, roulade, réception lourde.
- Caméra de profil (`SideCamera`) : anticipation dans le sens du regard, suivi rapide en chute, limites de salle.
- Salle d'essai « chapelle » : nef, marche, haut rebord, passage bas, fosse avec crypte, plateformes suspendues, chœur et autel du Reliquaire ; fenêtres en arc brisé, rosace rouge, rais de lune, cierges, braseros, chaînes et crochets.
- Sons provisoires générés : pas, saut, réceptions, roulade, prise de rebord, escalade.
- 38 tests (unitaires, déplacements, salle d'essai) ; outil de captures d'écran (`tools/screenshots.tscn`).
