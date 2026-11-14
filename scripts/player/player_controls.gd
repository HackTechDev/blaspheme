class_name PlayerControls
extends RefCounted
## Intentions du joueur pour l'image en cours : direction et boutons tenus.
##
## Le héros détecte lui-même les appuis (passage de relâché à enfoncé), ce qui
## permet aux tests de piloter le héros en écrivant ces champs (`scripted`)
## sans passer par `Input`.

## x : -1 (gauche) à 1 (droite) ; y : -1 (descendre, X) à 1 (monter, S).
var move := Vector2.ZERO
## Profondeur : -1 vers le fond (flèche haut), 1 vers l'avant (flèche bas).
var depth := 0.0
var jump := false
var dodge := false
## Bascule marche / course (C).
var run_toggle := false
## Bascule le Croc en main / porté sur le côté (A en AZERTY).
var weapon_toggle := false
## Attaque au Croc (J, X à la manette) ; avec bas en l'air : attaque vers le bas.
var attack := false
## Parade (I, RB à la manette) ; réussie, une attaque lance le contre.
var parry := false
## Psaume (O, LB à la manette) : dépense de l'Extase.
var psalm := false
## Vrai quand les champs sont écrits par un script (tests) : `Input` est ignoré.
var scripted := false


func read_input() -> void:
	if scripted:
		return
	move = Vector2(Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"move_down", &"move_up"))
	depth = Input.get_axis(&"depth_back", &"depth_front")
	jump = Input.is_action_pressed(&"jump")
	dodge = Input.is_action_pressed(&"dodge")
	run_toggle = Input.is_action_pressed(&"toggle_run")
	weapon_toggle = Input.is_action_pressed(&"toggle_weapon")
	attack = Input.is_action_pressed(&"attack")
	parry = Input.is_action_pressed(&"parry")
	psalm = Input.is_action_pressed(&"psalm")


func release_all() -> void:
	move = Vector2.ZERO
	depth = 0.0
	jump = false
	dodge = false
	run_toggle = false
	weapon_toggle = false
	attack = false
	parry = false
	psalm = false
