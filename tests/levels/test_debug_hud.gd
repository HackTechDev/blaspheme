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
	assert_eq(level.light_level, 0, "lumière normale au lancement")
	assert_eq(hud.light_button.text, "Lumière : normale")
	var env := (level.get_node("WorldEnvironment") as WorldEnvironment).environment
	var base := env.ambient_light_energy
	hud.light_button.pressed.emit()
	assert_eq(level.light_level, 1)
	assert_eq(hud.light_button.text, "Lumière : forte")
	assert_gt(env.ambient_light_energy, base)
	hud.light_button.pressed.emit()
	assert_eq(hud.light_button.text, "Lumière : maximale")
	hud.light_button.pressed.emit()
	assert_eq(level.light_level, 0)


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


## L'aide des commandes tient à gauche des boutons, même quand leurs textes
## sont les plus longs, et au-dessus de la barre de vie (à la largeur de
## référence, la plus petite possible avec l'étirement `expand`).
func test_help_text_does_not_overlap_hud() -> void:
	var hud := _hud()
	var width: float = ProjectSettings.get_setting("display/window/size/viewport_width")
	level.set_light_level(2)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(hud.light_button.text, "Lumière : maximale")
	var help := hud.get_node(^"Help") as Label
	var help_end := help.position + help.get_combined_minimum_size()
	var bar := hud.get_node(^"Buttons") as HBoxContainer
	var buttons_left := width + bar.offset_right - bar.get_combined_minimum_size().x
	assert_lt(help_end.x, buttons_left, "l'aide ne passe pas sous les boutons")
	assert_lt(help_end.y, PlayerHud.BAR_POSITION.y, "l'aide ne couvre pas la barre de vie")


## Tous les caractères de l'aide viennent des polices du jeu, sans compter sur
## celles du système : la version Web n'en a pas.
func test_help_characters_are_in_game_fonts() -> void:
	var help := _hud().get_node(^"Help") as Label
	var font := help.get_theme_font(&"font")
	for c in help.text.replace("\n", "") + "←→↑↓·":
		assert_true(font.has_char(c.unicode_at(0)), "« %s » dans la police" % c)


## « Recommencer » ne recharge que la salle en cours (ici, la salle de test
## n'est pas la scène principale : rien ne se passe).
func test_restart_button_is_safe_outside_main_scene() -> void:
	var hud := _hud()
	assert_eq(hud.restart_button.text, "Recommencer")
	hud.restart_button.pressed.emit()
	await get_tree().process_frame
	assert_true(is_instance_valid(level))
