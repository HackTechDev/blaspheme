class_name AttackData
extends Resource
## Une attaque du héros : durées des phases (préparation, coup, retour),
## dégâts, zone touchée et élan.

## Préparation (pas encore de dégâts), coup (zone active), retour.
@export var startup: float = 0.1
@export var active: float = 0.1
@export var recovery: float = 0.25
@export var damage: float = 10.0
## Recul donné à la cible (m/s) ; un coup lourd interrompt même une attaque.
@export var knockback: float = 2.5
@export var heavy: bool = false
## Zone touchée (repère du héros tourné vers +X, pieds à l'origine) : de
## `reach_min` à `reach_max` devant lui, de `low` à `high` en hauteur.
@export var reach_min: float = 0.0
@export var reach_max: float = 1.5
@export var low: float = 0.3
@export var high: float = 1.9
## Demi-profondeur de la zone (m) : la cible est touchée si l'écart de
## profondeur est sous `depth` + son rayon (environ 0,35 m).
@export var depth: float = 0.15
## Élan vers l'avant pendant la préparation et le coup (m/s).
@export var lunge: float = 1.5


static func make(p_startup: float, p_active: float, p_recovery: float, p_damage: float, p_reach: float, p_lunge: float, p_knockback: float, p_heavy: bool = false) -> AttackData:
	var data := AttackData.new()
	data.startup = p_startup
	data.active = p_active
	data.recovery = p_recovery
	data.damage = p_damage
	data.reach_max = p_reach
	data.lunge = p_lunge
	data.knockback = p_knockback
	data.heavy = p_heavy
	return data


## Change la zone touchée (pour chaîner après `make`).
func with_zone(p_reach_min: float, p_reach_max: float, p_low: float, p_high: float) -> AttackData:
	reach_min = p_reach_min
	reach_max = p_reach_max
	low = p_low
	high = p_high
	return self


## Change la demi-profondeur de la zone (pour chaîner).
func with_depth(p_depth: float) -> AttackData:
	depth = p_depth
	return self


func total() -> float:
	return startup + active + recovery


## Vrai si l'instant `t` (depuis le début) est dans la phase de coup.
func is_active(t: float) -> bool:
	return t >= startup and t < startup + active
