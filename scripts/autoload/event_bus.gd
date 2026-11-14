extends Node
## Bus de signaux globaux, réservé aux événements transverses.

@warning_ignore_start("unused_signal")
## Le héros a touché le sol après une chute (`heavy` : réception lourde).
signal player_landed(player: Node3D, heavy: bool)
@warning_ignore_restore("unused_signal")
