extends Node
## Bus de signaux globaux, réservé aux événements transverses.

@warning_ignore_start("unused_signal")
## Le héros a touché le sol après une chute (`heavy` : réception lourde).
signal player_landed(player: Node3D, heavy: bool)
## Le héros est mort (début du fondu), puis réapparaît.
signal player_died(player: Node3D)
signal player_respawned(player: Node3D)
## Un coup a porté (`target` touché par `hit`) : effets, caméra.
signal hit_landed(target: Node3D, hit: Hit)
## Un ennemi est mort.
signal enemy_killed(enemy: Node3D)
@warning_ignore_restore("unused_signal")
