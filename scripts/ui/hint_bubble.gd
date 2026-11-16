class_name HintBubble
extends Control
## Bulle d'aide : une ou plusieurs touches (dessinées en touches de clavier)
## suivies de l'action, dans un cartouche sombre bordé de laiton, avec une
## pointe vers le bas. `point_at` place la pointe sur un point de l'écran.

const FONT_SIZE := 20
const TAIL := 10.0
const BACKGROUND := Color(0.07, 0.045, 0.05, 0.9)
const BORDER := Color(0.6, 0.44, 0.2)
const KEY_FILL := Color(0.84, 0.78, 0.66)
const KEY_EDGE := Color(0.5, 0.42, 0.32)
const KEY_TEXT := Color(0.12, 0.06, 0.06)
const ACTION_TEXT := Color(0.9, 0.84, 0.74)

## Texte de la bulle (« touche : action », séparés par « · »).
var text := ""

var _panel: PanelContainer
var _tail_x := 0.0


## `entries` : liste de [touche, action] ; touche vide = texte seul.
func _init(entries: Array) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.border_color = BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	_panel.add_child(row)
	var parts: PackedStringArray = []
	for entry: Array in entries:
		parts.append(("%s : %s" % [entry[0], entry[1]]) if not (entry[0] as String).is_empty() else entry[1])
	text = " · ".join(parts)
	for i in entries.size():
		var entry: Array = entries[i]
		if i > 0:
			row.add_child(_text("   "))
		var key: String = entry[0]
		if not key.is_empty():
			for part in key.split("+"):
				row.add_child(_key(part.strip_edges()))
		row.add_child(_text(entry[1]))


## Place la pointe de la bulle sur `at` (coordonnées de l'écran), en gardant
## la bulle entière à l'écran.
func point_at(at: Vector2) -> void:
	var box := _panel.get_combined_minimum_size()
	_panel.size = box
	var screen := get_viewport_rect().size
	var x := clampf(at.x - box.x * 0.5, 8.0, maxf(screen.x - box.x - 8.0, 8.0))
	var y := clampf(at.y - box.y - TAIL, 8.0, maxf(screen.y - box.y - TAIL - 8.0, 8.0))
	position = Vector2(x, y)
	size = box + Vector2(0.0, TAIL)
	_tail_x = clampf(at.x - x, 12.0, box.x - 12.0)
	queue_redraw()


func _draw() -> void:
	var box := _panel.size
	var tip := Vector2(_tail_x, box.y + TAIL)
	var left := Vector2(_tail_x - TAIL, box.y - 2.0)
	var right := Vector2(_tail_x + TAIL, box.y - 2.0)
	draw_colored_polygon(PackedVector2Array([left, right, tip]), BACKGROUND)
	draw_line(Vector2(left.x, box.y), tip, BORDER, 2.0)
	draw_line(Vector2(right.x, box.y), tip, BORDER, 2.0)


func _key(text: String) -> PanelContainer:
	var cap := PanelContainer.new()
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = KEY_FILL
	style.border_color = KEY_EDGE
	style.border_width_bottom = 3
	style.set_corner_radius_all(3)
	style.content_margin_left = 7.0
	style.content_margin_right = 7.0
	style.content_margin_top = 0.0
	style.content_margin_bottom = 1.0
	cap.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", KEY_TEXT)
	cap.add_child(label)
	return cap


func _text(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", ACTION_TEXT)
	return label
