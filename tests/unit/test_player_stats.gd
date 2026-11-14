extends GutTest


func test_jump_velocity_reaches_jump_height() -> void:
	var stats := PlayerStats.new()
	var v := stats.jump_velocity()
	# Hauteur atteinte par un tir vertical : v² / 2g.
	assert_almost_eq(v * v / (2.0 * stats.gravity), stats.jump_height, 0.001)


func test_default_resource_loads() -> void:
	var stats := load("res://data/player/captive.tres") as PlayerStats
	assert_not_null(stats)
	assert_gt(stats.run_speed, 0.0)


func test_roll_iframes_inside_roll() -> void:
	var stats := PlayerStats.new()
	assert_true(stats.roll_iframes_start < stats.roll_iframes_end)
	assert_true(stats.roll_iframes_end <= stats.roll_time)
