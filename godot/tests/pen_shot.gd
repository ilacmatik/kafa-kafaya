## Penalti sahnesi: vurus ani, ucan kaleci, sonuc (kahraman ciftleri icin goruntu)
extends SceneTree
var el := 0.0
var c := 0
var st := 0
var G
const P := [[0, 1], [3, 0], [6, 2]]
func _initialize():
	await process_frame
	G = root.get_node("Game"); _next()
func _next():
	G.chars = P[c].duplicate(); G.mode = "bot"; change_scene_to_file("res://scenes/match.tscn"); el = 0; st = 0
func _process(d):
	el += d
	var m = current_scene
	if m == null or not "world" in m or m.world == null: return false
	if st == 0 and el > 0.5:
		m.t = 9.0; m.world._start_pens(); m.world.pen["c"] = [[1, 1], [[1, 1], [1, 0], [-1, 0]][c]]; m.world._pen_shoot(); st = 1; el = 0
	elif st == 1 and el > 0.17:
		root.get_texture().get_image().save_png("/tmp/pk_%d_0.png" % c); st = 2
	elif st == 2 and el > 0.5:
		root.get_texture().get_image().save_png("/tmp/pk_%d_1.png" % c); c += 1
		if c == 3: quit()
		else: _next()
	return false
