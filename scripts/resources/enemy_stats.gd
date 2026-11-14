class_name EnemyStats
extends Resource
## Réglages d'un ennemi (m, s, m/s) : vie, déplacement, perception, attaque.

@export_group("Vie")
@export var max_health: float = 50.0
## Durée du recul après un coup (sans attaquer).
@export var hurt_time: float = 0.35
## Part du recul des coups qu'il subit (lourd : moins de 1).
@export var knockback_scale: float = 0.6

@export_group("Déplacement")
@export var walk_speed: float = 0.7
@export var chase_speed: float = 1.4
@export var accel: float = 8.0
## Patrouille de part et d'autre du point de départ, avec une pause à chaque
## demi-tour.
@export var patrol_range: float = 2.5
@export var patrol_pause: float = 0.9

@export_group("Perception")
## Repère le héros devant lui à cette distance (et un peu derrière lui).
@export var sight_range: float = 6.5
@export var sight_behind: float = 1.0
@export var sight_height: float = 2.5
## Temps de réaction une fois le héros repéré.
@export var alert_time: float = 0.6
## Abandonne la poursuite après ce temps sans voir le héros.
@export var lose_time: float = 2.0

@export_group("Attaque")
## Distance (au héros) d'où il lance son attaque.
@export var attack_range: float = 1.7
## Préparation (annoncée : pose, puis éclat lumineux pendant les dernières
## `telegraph_time` secondes), coup, retour, délai avant la suivante.
@export var windup: float = 0.8
@export var telegraph_time: float = 0.35
@export var active: float = 0.25
@export var recovery: float = 0.9
@export var cooldown: float = 0.7
@export var damage: float = 20.0
## Élan vers l'avant pendant le coup (m/s).
@export var lunge: float = 1.5
## Zone balayée (repère tourné vers +X, pieds à l'origine).
@export var reach_min: float = 0.0
@export var reach_max: float = 2.1
@export var low: float = 0.0
@export var high: float = 1.3
