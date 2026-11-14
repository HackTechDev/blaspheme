# Journal des modifications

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
