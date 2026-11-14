extends GutTest
## Rendu pixel-art de la chapelle (bouton « Rendu ») : image réduite, retour
## au rendu normal, poses du héros image par image.

var level: TestChapel


func before_each() -> void:
	level = load("res://scenes/levels/test_chapel/test_chapel.tscn").instantiate() as TestChapel
	get_tree().root.add_child(level)
	level.player.controls.scripted = true
	await get_tree().process_frame


func after_each() -> void:
	if is_instance_valid(level):
		get_tree().root.remove_child(level)
		level.free()


func _pixel() -> PixelRenderer:
	return level.get_node("PixelRenderer") as PixelRenderer


func test_starts_with_pixel_540() -> void:
	await get_tree().process_frame
	assert_eq(_pixel().mode, 1)
	assert_eq(_pixel().pixel_size.y, 540)
	assert_true(get_tree().root.disable_3d)


func test_pixel_mode_renders_small_image() -> void:
	var pixel := _pixel()
	pixel.set_mode(PixelRenderer.MODE_HEIGHTS.find(270))
	assert_eq(pixel.pixel_size.y, 270)
	var view := pixel.get_node("PixelView") as SubViewport
	assert_eq(view.size.y, 270 + 2 * PixelRenderer.MARGIN, "marge d'un pixel pour le décalage fin")
	assert_true(get_tree().root.disable_3d, "la scène n'est plus rendue en pleine taille")
	assert_eq(view.world_3d, get_tree().root.world_3d, "même monde que la salle")
	assert_eq((level.player.get_node("Visual/Model") as CaptiveModel).animation_fps, PixelRenderer.ANIMATION_FPS)


func test_back_to_normal_rendering() -> void:
	var pixel := _pixel()
	var last := PixelRenderer.MODE_HEIGHTS.size() - 1
	pixel.set_mode(last)
	assert_eq(pixel.pixel_size.y, 90, "les plus gros pixels")
	pixel.cycle_mode()
	assert_eq(pixel.mode, 0)
	assert_false(get_tree().root.disable_3d)
	assert_eq((level.player.get_node("Visual/Model") as CaptiveModel).animation_fps, 0.0)


func test_freeing_room_restores_3d() -> void:
	_pixel().set_mode(1)
	get_tree().root.remove_child(level)
	level.free()
	assert_false(get_tree().root.disable_3d)


func test_camera_snapped_to_pixel_grid() -> void:
	var pixel := _pixel()
	pixel.set_mode(PixelRenderer.MODE_HEIGHTS.find(270))
	level.player.controls.move.x = 1.0
	for i in 20:
		await get_tree().physics_frame
	await get_tree().process_frame
	assert_lt(absf(pixel.subpixel.x), 0.5001)
	assert_lt(absf(pixel.subpixel.y), 0.5001)
	var cam := (pixel.get_node("PixelView") as SubViewport).get_camera_3d()
	var source := level.camera.camera
	var right := source.global_basis.x.normalized()
	var depth := absf(cam.global_position.z / source.global_basis.z.normalized().z)
	var texel := 2.0 * depth * tan(deg_to_rad(source.fov) * 0.5) / 270.0
	var steps := cam.global_position.dot(right) / texel
	assert_almost_eq(steps, roundf(steps), 0.01, "position entière en pixels")


func test_hud_button_cycles_render_modes() -> void:
	var hud := level.get_node("Hud") as DebugHud
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(hud.render_button.text, "Rendu : pixel 540")
	hud.render_button.pressed.emit()
	assert_eq(_pixel().mode, 2)
	assert_eq(hud.render_button.text, "Rendu : pixel 360")
	for i in PixelRenderer.MODE_HEIGHTS.size() - 2:
		hud.render_button.pressed.emit()
	assert_eq(_pixel().mode, 0)
	assert_eq(hud.render_button.focus_mode, Control.FOCUS_NONE)


## Contour : seuls les pixels où le héros est visible comptent (pochoir),
## pour que ses parties cachées par un mur n'aient pas de contour.
func test_outline_mask_uses_visible_hero_pixels() -> void:
	var pixel := _pixel()
	pixel.set_mode(1)
	var mask_camera := (pixel.get_node("OutlineMask") as SubViewport).get_camera_3d()
	assert_true(mask_camera.cull_mask & 1 != 0, "le masque voit le décor (qui cache le héros)")
	assert_true(mask_camera.cull_mask & PixelRenderer.MASK_LAYER != 0)
	var view_camera := (pixel.get_node("PixelView") as SubViewport).get_camera_3d()
	assert_eq(view_camera.cull_mask & PixelRenderer.MASK_LAYER, 0, "l'image ne voit pas les passes du masque")
	var hero_material: StandardMaterial3D = null
	for node in level.player.find_children("*", "MeshInstance3D", true, false):
		hero_material = (node as MeshInstance3D).material_override as StandardMaterial3D
		if hero_material != null:
			break
	assert_eq(hero_material.stencil_mode, BaseMaterial3D.STENCIL_MODE_CUSTOM)
	assert_eq(hero_material.stencil_reference, CaptiveModel.STENCIL_REF)
	pixel.set_mode(0)
	for quad in mask_camera.get_children():
		assert_false((quad as MeshInstance3D).visible, "passes du masque cachées en rendu normal")
