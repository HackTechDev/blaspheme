class_name Desservant
extends Enemy
## Desservant : serviteur de l'Ordre, rapide et fragile. Taillade au scalpel
## de près (parable, annonce orangée) ; de plus loin, ruée crochet en avant
## (imparable, annonce rouge : il faut rouler à travers lui ou s'écarter).
## Il ne résiste pas aux coups pendant ses attaques.

var _step_t := 0.0


func _default_stats_path() -> String:
	return "res://data/enemies/desservant.tres"


func _alert_sound() -> StringName:
	return &"screech"


## Pas rapides et légers.
func _on_walk(delta: float) -> void:
	_step_t += delta * absf(velocity.x)
	if _step_t >= 0.55:
		_step_t = 0.0
		Sfx.play_at(&"step", global_position, -16.0, 0.2)


func _on_strike_start() -> void:
	Sfx.play_at(&"swing", global_position + Vector3.UP, -4.0, 0.15)
