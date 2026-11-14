class_name Hierophant
extends Enemy
## Hiérophante : prêtre de l'Ordre qui garde ses distances et invoque des
## chaînes qui jaillissent du sol sous le héros (imparable : un signe rouge
## s'allume là où se tenait le héros au début de l'annonce, il faut en
## sortir). De près, il repousse d'un revers de la main (parable).

var _eruption: ChainEruption


func _default_stats_path() -> String:
	return "res://data/enemies/hierophant.tres"


func _alert_sound() -> StringName:
	return &"chant"


func _on_telegraph() -> void:
	if attack == null or not attack.at_target:
		return
	_clear_eruption()
	_eruption = ChainEruption.new()
	get_parent().add_child(_eruption)
	_eruption.global_position = target_point


func _on_strike_start() -> void:
	if _eruption != null and is_instance_valid(_eruption):
		_eruption.erupt(attack.active)
		_eruption = null
	else:
		Sfx.play_at(&"swing", global_position + Vector3.UP, -6.0, 0.1)


func _on_attack_cancelled() -> void:
	_clear_eruption()


func _clear_eruption() -> void:
	if _eruption != null and is_instance_valid(_eruption):
		_eruption.cancel()
	_eruption = null


func _exit_tree() -> void:
	_clear_eruption()
