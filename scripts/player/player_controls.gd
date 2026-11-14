class_name PlayerControls
extends RefCounted
## Intentions du joueur pour l'image en cours : direction et boutons tenus.
##
## Le héros détecte lui-même les appuis (passage de relâché à enfoncé), ce qui
## permet aux tests de piloter le héros en écrivant ces champs (`scripted`)
## sans passer par `Input`.

## x : -1 (gauche) à 1 (droite) ; y : -1 (bas) à 1 (haut).
var move := Vector2.ZERO
var jump := false
var dodge := false
## Vrai quand les champs sont écrits par un script (tests) : `Input` est ignoré.
var scripted := false


func read_input() -> void:
	if scripted:
		return
	move = Vector2(Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"move_down", &"move_up"))
	jump = Input.is_action_pressed(&"jump")
	dodge = Input.is_action_pressed(&"dodge")


func release_all() -> void:
	move = Vector2.ZERO
	jump = false
	dodge = false
