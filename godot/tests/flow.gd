extends SceneTree
# boot -> menu -> "bot" dugmesine dokun -> secim ekrani acildi mi? (gercek dokunma olayi)
var el := 0.0
var step := 0
func _initialize():
	root.add_child(load("res://scenes/boot.tscn").instantiate())
func _tap(p: Vector2):
	for pressed in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = root.get_final_transform() * p; e.pressed = pressed; e.index = 0
		Input.parse_input_event(e)
func _process(d):
	el += d
	var cur = current_scene if current_scene else root.get_child(root.get_child_count() - 1)
	if step == 0 and el > 7.0:
		print("sahne: ", root.get_child(root.get_child_count() - 1).scene_file_path, " busy=", root.get_node("Game")._busy)
		var vp := root.get_viewport().get_visible_rect().size
		var p := Vector2(float(OS.get_cmdline_user_args()[0]), float(OS.get_cmdline_user_args()[1])) * vp
		print("dokun ", p, " vp ", vp)
		_tap(p)
		step = 1
	elif step == 1 and el > 9.0:
		print("sonra: ", root.get_child(root.get_child_count() - 1).scene_file_path)
		root.get_viewport().get_texture().get_image().save_png("/tmp/flow.png")
		quit()
	return false
