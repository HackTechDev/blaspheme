class_name EnemyStats
extends Resource
## Réglages d'un ennemi (m, s, m/s) : vie, déplacement, perception,
## attaques, parade subie. Les valeurs par défaut sont celles du Pénitent
## enchaîné.

@export_group("Vie")
@export var max_health: float = 50.0
## Durée du recul après un coup (sans attaquer).
@export var hurt_time: float = 0.35
## Part du recul des coups qu'il subit (lourd : moins de 1).
@export var knockback_scale: float = 0.6
## Vrai : les coups légers ne l'interrompent pas pendant sa préparation et
## son coup (un coup lourd, si).
@export var hyper_armor: bool = true

@export_group("Déplacement")
@export var walk_speed: float = 0.7
@export var chase_speed: float = 1.4
@export var accel: float = 8.0
## Vitesse en profondeur (pour se mettre sur la ligne du héros), en part de
## l'allure du héros (de `chase_speed` sans héros en vue) : 1, aussi vite que
## lui.
@export var depth_speed_ratio: float = 1.0
## Patrouille de part et d'autre du point de départ, avec une pause à chaque
## demi-tour.
@export var patrol_range: float = 2.5
@export var patrol_pause: float = 0.9
## En poursuite, recule si le héros est plus près que cela (0 : jamais) ;
## les ennemis qui attaquent de loin gardent leurs distances.
@export var keep_distance: float = 0.0

@export_group("Perception")
## Repère le héros devant lui à cette distance (et un peu derrière lui).
@export var sight_range: float = 6.5
@export var sight_behind: float = 1.0
@export var sight_height: float = 2.5
## Temps de réaction une fois le héros repéré.
@export var alert_time: float = 0.6
## Abandonne la poursuite après ce temps sans voir le héros.
@export var lose_time: float = 2.0

@export_group("Attaques")
## Attaques possibles : il lance la première dont la distance convient (et
## qui n'attend pas son délai), dans l'ordre de la liste.
@export var attacks: Array[EnemyAttack] = [
	EnemyAttack.make(0.0, 1.7, 0.8, 0.35, 0.25, 0.9, 0.7, 20.0, 1.5).with_zone(0.0, 2.1, 0.0, 1.3),
]
## Écart vertical maximal avec le héros pour lancer une attaque de près
## (celles placées sur le héros, `at_target`, portent plus loin).
@export var attack_height: float = 1.2

@export_group("Parade subie")
## Paré : déséquilibré (ouvert au contre) pendant ce temps.
@export var stagger_time: float = 1.0
## Contré : étourdi (à genoux, peut être exécuté) pendant ce temps.
@export var stun_time: float = 3.0
