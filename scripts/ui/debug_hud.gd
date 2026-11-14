class_name DebugHud
extends CanvasLayer
## Interface de mise au point : aide des commandes, bouton « Lumière » (fait
## défiler les niveaux d'éclairage de la salle) et bouton « Quitter » (avec
## confirmation, aussi sur Échap).
##
## Les boutons ne prennent pas le focus : Espace et les flèches restent au
## héros.

var light_button: Button
var quit_button: Button
var quit_dialog: ConfirmDialog
var _room: Room


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_room = get_parent() as Room
	var bar := HBoxContainer.new()
	bar.name = "Buttons"
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bar.offset_left = -300.0
	bar.offset_right = -20.0
	bar.offset_top = 16.0
	bar.alignment = BoxContainer.ALIGNMENT_END
	bar.add_theme_constant_override("separation", 10)
	add_child(bar)
	light_button = _button("Lumière", _on_light_pressed)
	bar.add_child(light_button)
	quit_button = _button("Quitter", ask_quit)
	bar.add_child(quit_button)
	quit_dialog = ConfirmDialog.for_quit(self)
	add_child(quit_dialog)
	_refresh_light()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"quit"):
		get_viewport().set_input_as_handled()
		ask_quit()


func ask_quit() -> void:
	quit_dialog.ask()


func _on_light_pressed() -> void:
	if _room != null:
		_room.cycle_light_level()
	_refresh_light()


func _refresh_light() -> void:
	var level := _room.light_level if _room != null else 0
	light_button.text = "Lumière : %s" % Room.LIGHT_LEVEL_NAMES[level]


func _button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 16)
	button.pressed.connect(on_pressed)
	return button
