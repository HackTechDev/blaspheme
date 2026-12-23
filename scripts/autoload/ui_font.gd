extends Node
## Complète la police par défaut de l'interface avec les flèches (← ↑ → ↓),
## qu'elle n'a pas : sur ordinateur, une police du système les fournit, mais
## pas dans la version Web, qui affichait des carrés.

const ARROWS_PATH := "res://assets/fonts/noto_fleches.ttf"


func _init() -> void:
	# `load` et non `preload` : au tout premier import du projet, la police
	# n'est pas encore importée et le script ne compilerait pas.
	var arrows := load(ARROWS_PATH) as Font
	var font := ThemeDB.fallback_font
	if arrows != null and not font.fallbacks.has(arrows):
		font.fallbacks = font.fallbacks + [arrows]
