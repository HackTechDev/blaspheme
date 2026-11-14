class_name Penitent
extends Enemy
## Pénitent enchaîné : fidèle lent qui traîne un fléau à chaîne et frappe en
## balayant au ras du sol (attaque parable, annonce orangée).
##
## Il encaisse les coups légers pendant sa préparation et son coup ; un coup
## lourd l'interrompt (`EnemyStats.hyper_armor`).

var _step_t := 0.0


func _default_stats_path() -> String:
	return "res://data/enemies/penitent.tres"


## Chaîne traînée à chaque pas.
func _on_walk(delta: float) -> void:
	_step_t += delta * absf(velocity.x)
	if _step_t >= 0.7:
		_step_t = 0.0
		Sfx.play_at(&"chain_drag", global_position, -14.0, 0.15)


func _on_strike_start() -> void:
	Sfx.play_at(&"chain_swing", global_position + Vector3.UP, -3.0)
