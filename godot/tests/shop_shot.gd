extends SceneTree
var el := 0.0
var st := 0
var s
func _initialize():
	await process_frame
	var G = root.get_node("Game"); G.profile["coins"] = 640
	G.owned["trail"].append("fire"); G.equip["trail"] = "rainbow"; G.equip["ball"] = "gold"; G.equip["goal"] = "fireworks"; G.daily["n"] = {"goals": 9, "matches": 2, "shots": 25, "heads": 15, "saves": 1}
	s = load("res://scenes/shop.tscn").instantiate(); root.add_child(s); s.tab = "trail"; s.sel = "rainbow"
func _process(d):
	el += d
	if st == 0 and el > 1.5:
		root.get_texture().get_image().save_png("/tmp/t1.png"); s.free(); s = load("res://scenes/quests.tscn").instantiate(); root.add_child(s); st = 1; el = 0
	elif st == 1 and el > 1.0:
		root.get_texture().get_image().save_png("/tmp/t2.png"); s.free()
		root.get_node("Game").mode = "bot"; s = load("res://scenes/match.tscn").instantiate(); root.add_child(s); st = 2; el = 0
	elif st == 2 and el > 0.5:
		s.t = 9.0; s.world.phase = "play"; s.world.ball.x = 700; s.world.ball.y = 480; s.world.ball.vx = 1300; s.world.ball.vy = -330; s.world.players[1].x = 500; s.world.last_touch = 0; st = 3; el = 0
	elif st == 3 and s.world.ball.x > 1050:
		root.get_texture().get_image().save_png("/tmp/t3.png"); st = 4; el = 0
	elif st == 4 and (s.world.phase == "goal" or el > 3) and el > 0.5:
		root.get_texture().get_image().save_png("/tmp/t4.png"); quit()
	return false
