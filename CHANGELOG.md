# Journal des modifications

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
