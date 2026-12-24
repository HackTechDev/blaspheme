class_name Passage
extends RefCounted
## Point d'entrée d'une salle, et porte vers une autre s'il en a une.
##
## Les portes vont par deux : celle d'une salle nomme la salle et le passage
## où elle mène, et inversement.

var id: StringName
## Où le héros apparaît (pieds) en arrivant par ici, et le sens de son regard.
## Hors de `zone`, sinon il repartirait aussitôt.
var arrival := Vector3.ZERO
var facing := 1.0
## Porte : zone du plan XY où les pieds du héros font changer de salle.
var zone := Rect2()
## Salle (`World.ROOMS`) et passage de cette salle où mène la porte.
var target_room: StringName = &""
var target_passage: StringName = &""


## Simple point d'entrée (départ de la partie), sans porte.
static func entry(p_id: StringName, p_arrival: Vector3, p_facing: float) -> Passage:
	var passage := Passage.new()
	passage.id = p_id
	passage.arrival = p_arrival
	passage.facing = p_facing
	return passage


static func door(p_id: StringName, p_arrival: Vector3, p_facing: float, p_zone: Rect2, p_room: StringName, p_passage: StringName) -> Passage:
	var passage := entry(p_id, p_arrival, p_facing)
	passage.zone = p_zone
	passage.target_room = p_room
	passage.target_passage = p_passage
	return passage


func is_door() -> bool:
	return target_room != &""
