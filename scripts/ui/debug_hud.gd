class_name DebugHud
extends CanvasLayer
## Interface de mise au point : aide des commandes, état du héros (allure,
## Croc), bouton « Lumière » (fait défiler les niveaux d'éclairage de la
## salle), bouton « Rendu » (normal ou pixel-art, voir `PixelRenderer`) et
## boutons « Recommencer » (nouvelle partie, pour les essais) et « Quitter » (avec confirmation, aussi sur Échap).
##
## Les boutons ne prennent pas le focus : Espace et les flèches restent au
## héros.

var light_button: Button
var render_button: Button
var restart_button: Button
var quit_button: Button
var quit_dialog: ConfirmDialog
var status_label: Label
var _world: World
var _player: Player
var _pixel: PixelRenderer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_world = get_parent() as World
	if _world != null:
		_player = _world.get_node_or_null(^"Player") as Player
		_pixel = _world.get_node_or_null(^"PixelRenderer") as PixelRenderer
	var bar := HBoxContainer.new()
	bar.name = "Buttons"
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bar.offset_left = -760.0
	bar.offset_right = -20.0
	bar.offset_top = 16.0
	bar.alignment = BoxContainer.ALIGNMENT_END
	bar.add_theme_constant_override("separation", 10)
	add_child(bar)
	light_button = _button("Lumière", _on_light_pressed)
	bar.add_child(light_button)
	render_button = _button("Rendu", _on_render_pressed)
	render_button.visible = _pixel != null
	bar.add_child(render_button)
	restart_button = _button("Recommencer", restart)
	bar.add_child(restart_button)
	quit_button = _button("Quitter", ask_quit)
	bar.add_child(quit_button)
	status_label = Label.new()
	status_label.name = "Status"
	status_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	status_label.offset_left = -360.0
	status_label.offset_right = -20.0
	status_label.offset_top = 56.0
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.add_theme_font_size_override("font_size", 16)
	status_label.add_theme_color_override("font_color", Color(0.85, 0.78, 0.62))
	add_child(status_label)
	quit_dialog = ConfirmDialog.for_quit(self)
	add_child(quit_dialog)
	_refresh_light()
	_refresh_render()


func _process(_delta: float) -> void:
	if _player != null:
		status_label.text = status_text(_player)
	if _pixel != null:
		_refresh_render()
	_refresh_light()


## « Marche · Croc en main », « Course · Croc sur le côté »…
static func status_text(player: Player) -> String:
	return "%s · Croc %s" % ["Course" if player.running else "Marche", "en main" if player.armed else "sur le côté"]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"quit"):
		get_viewport().set_input_as_handled()
		ask_quit()


## Recharge le monde : la partie repart de zéro dans la première salle (le rendu
## et l'éclairage reviennent aux réglages par défaut).
func restart() -> void:
	get_tree().paused = false
	if get_tree().current_scene == _world:
		get_tree().reload_current_scene()


func ask_quit() -> void:
	quit_dialog.ask()


func _on_light_pressed() -> void:
	if _world != null:
		_world.cycle_light_level()
	_refresh_light()


func _refresh_light() -> void:
	var level := _world.light_level if _world != null else 0
	light_button.text = "Lumière : %s" % Room.LIGHT_LEVEL_NAMES[level]


func _on_render_pressed() -> void:
	if _pixel != null:
		_pixel.cycle_mode()
	_refresh_render()


func _refresh_render() -> void:
	var mode := _pixel.mode if _pixel != null else 0
	render_button.text = "Rendu : %s" % PixelRenderer.MODE_NAMES[mode]


func _button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 16)
	button.pressed.connect(on_pressed)
	return button
