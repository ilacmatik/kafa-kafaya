## Denetim: (1) kupa finali kazanilinca sampiyonluk ekrani Game.go ile aciliyor mu, (2) mac sonunda dokunma ROVANS'a ulasiyor mu
extends SceneTree
var el := 0.0
var st := 0
var G
var pf := ""
func _initialize():
	await process_frame
	G = root.get_node("Game")
	G.new_cup(0); G.cup["stage"] = 4; G.cup_result = true
	G.go("res://scenes/cup.tscn")
func _tap(p):
	for pr in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = root.get_final_transform() * p; e.pressed = pr; e.index = 0
		Input.parse_input_event(e)
func _process(d):
	el += d
	if st == 0 and el > 3.0:
		print("KUPA SONU sahne: ", current_scene.scene_file_path)
		G._busy = false; G.mode = "bot"; G.chars = [0, 6]; G.go("res://scenes/match.tscn"); st = 1; el = 0
	elif st == 1 and el > 4.5:
		var m = current_scene
		m.world.score = [2, 1]; m.world._end(); st = 2; el = 0
	elif st == 2 and el > 2.0:
		print("GOREV sayaclari: ", G.daily["n"])
		var m = current_scene
		var r: Rect2 = m._btn_rect(0, 2)
		m.set_meta("eski", 1)
		_tap(r.get_center() - Vector2(60, 0)); st = 3; el = 0
	elif st == 3 and el > 1.5:
		print("ROVANS dokunma: ", "CALISTI" if not current_scene.has_meta("eski") else "YUTULDU")
		current_scene.world.phase_t = 0.01; st = 4; el = 0
	elif st == 4 and el > 1.0:
		var m = current_scene
		m.t = 9.0; m.world._start_pens(); st = 5; el = 0
	elif st == 5 and el > 2.2:
		root.get_texture().get_image().save_png("/tmp/pen_a.png"); quit()
	return false
