class_name EnemyAttack
extends Resource
## Une attaque d'ennemi : distance d'où il la lance, durées (préparation
## annoncée, coup, retour), dégâts, zone touchée, et si elle se pare.
##
## Les attaques parables s'annoncent en orangé, les imparables en rouge (il
## faut les esquiver).

## Distance au héros (selon X) d'où l'ennemi lance cette attaque.
@export var range_min: float = 0.0
@export var range_max: float = 1.7
## Préparation (annoncée : pose, puis éclat pendant les dernières
## `telegraph_time` secondes), coup, retour, délai avant l'attaque suivante.
@export var windup: float = 0.8
@export var telegraph_time: float = 0.35
@export var active: float = 0.25
@export var recovery: float = 0.9
@export var cooldown: float = 0.7
@export var damage: float = 20.0
## Recul donné au héros (m/s, 0 : recul ordinaire d'un coup reçu).
@export var knockback: float = 0.0
## Élan vers l'avant pendant le coup (m/s, ralenti jusqu'à la fin du coup).
@export var lunge: float = 1.5
## Zone touchée, repère de l'ennemi tourné vers +X, pieds à l'origine (ou,
## avec `at_target`, centrée sur le point visé, au sol).
@export var reach_min: float = 0.0
@export var reach_max: float = 2.1
@export var low: float = 0.0
@export var high: float = 1.3
## Demi-profondeur de la zone (m) : le coup touche le héros si l'écart de
## profondeur est sous `depth` + son rayon (0,3 m).
@export var depth: float = 0.15
## Faux : attaque imparable (annonce rouge), à esquiver.
@export var parryable: bool = true
## Vrai : la zone est placée là où se tenait le héros au début de l'annonce
## (chaînes qui jaillissent du sol), au lieu d'être devant l'ennemi.
@export var at_target: bool = false


static func make(p_range_min: float, p_range_max: float, p_windup: float, p_telegraph: float, p_active: float, p_recovery: float, p_cooldown: float, p_damage: float, p_lunge: float, p_parryable: bool = true) -> EnemyAttack:
	var a := EnemyAttack.new()
	a.range_min = p_range_min
	a.range_max = p_range_max
	a.windup = p_windup
	a.telegraph_time = p_telegraph
	a.active = p_active
	a.recovery = p_recovery
	a.cooldown = p_cooldown
	a.damage = p_damage
	a.lunge = p_lunge
	a.parryable = p_parryable
	return a


## Change la zone touchée (pour chaîner après `make`).
func with_zone(p_reach_min: float, p_reach_max: float, p_low: float, p_high: float) -> EnemyAttack:
	reach_min = p_reach_min
	reach_max = p_reach_max
	low = p_low
	high = p_high
	return self
