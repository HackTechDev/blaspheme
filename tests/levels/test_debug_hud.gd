extends GutTest
## Interface de mise au point de la chapelle : boutons « Lumière » et
## « Quitter » (avec confirmation).

var level: TestChapel


func before_each() -> void:
	level = load("res://scenes/levels/test_chapel/test_chapel.tscn").instantiate() as TestChapel
	get_tree().root.add_child(level)
	level.player.controls.scripted = true
	await get_tree().process_frame


func after_each() -> void:
	get_tree().paused = false
	if is_instance_valid(level):
		get_tree().root.remove_child(level)
		level.free()


func _hud() -> DebugHud:
	return level.get_node("Hud") as DebugHud


func test_light_button_cycles_levels() -> void:
	var hud := _hud()
	await get_tree().process_frame
	assert_eq(level.light_level, 2, "lumière maximale au lancement")
	assert_eq(hud.light_button.text, "Lumière : maximale")
	hud.light_button.pressed.emit()
	assert_eq(level.light_level, 0)
	assert_eq(hud.light_button.text, "Lumière : normale")
	var env := (level.get_node("WorldEnvironment") as WorldEnvironment).environment
	var base := env.ambient_light_energy
	hud.light_button.pressed.emit()
	assert_eq(hud.light_button.text, "Lumière : forte")
	assert_gt(env.ambient_light_energy, base)
	hud.light_button.pressed.emit()
	assert_eq(level.light_level, 2)


func test_buttons_do_not_take_focus() -> void:
	var hud := _hud()
	assert_eq(hud.light_button.focus_mode, Control.FOCUS_NONE)
	assert_eq(hud.quit_button.focus_mode, Control.FOCUS_NONE)
	assert_eq(hud.restart_button.focus_mode, Control.FOCUS_NONE)


func test_quit_button_asks_confirmation_and_pauses() -> void:
	var hud := _hud()
	hud.quit_button.pressed.emit()
	assert_true(hud.quit_dialog.visible)
	assert_true(get_tree().paused)
	hud.quit_dialog.get_cancel_button().pressed.emit()
	await get_tree().process_frame
	assert_false(hud.quit_dialog.visible)
	assert_false(get_tree().paused, "Annuler reprend la partie")


func test_status_shows_gait_and_weapon() -> void:
	var hud := _hud()
	await get_tree().process_frame
	assert_eq(hud.status_label.text, "Marche · Croc en main")
	level.player.running = true
	level.player.armed = false
	await get_tree().process_frame
	assert_eq(hud.status_label.text, "Course · Croc sur le côté")


## « Recommencer » ne recharge que la salle en cours (ici, la salle de test
## n'est pas la scène principale : rien ne se passe).
func test_restart_button_is_safe_outside_main_scene() -> void:
	var hud := _hud()
	assert_eq(hud.restart_button.text, "Recommencer")
	hud.restart_button.pressed.emit()
	await get_tree().process_frame
	assert_true(is_instance_valid(level))
