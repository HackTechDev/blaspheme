extends Node
## État de la partie gardé d'une salle à l'autre (les salles sont rechargées
## à chaque passage). La vie et l'Extase restent portées par le héros, que
## `World` ne recharge pas.

## Ennemis vaincus depuis le début de la partie.
var kills := 0
## Par salle, numéros des ennemis vaincus (rang dans `Room.enemies_layout`).
var _defeated: Dictionary[StringName, Array] = {}


func new_game() -> void:
	kills = 0
	forget_defeated()


func record_defeat(room_id: StringName, index: int) -> void:
	kills += 1
	if not is_defeated(room_id, index):
		_defeated.get_or_add(room_id, []).append(index)


func is_defeated(room_id: StringName, index: int) -> bool:
	return _defeated.get(room_id, []).has(index)


## Tous les ennemis reviendront (mort du héros ; plus tard, repos à un autel).
func forget_defeated() -> void:
	_defeated.clear()
