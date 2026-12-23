## 8 kahramanin super gucunu sirayla tetikler ve goruntu alir (-- cikis_oneki)
extends SceneTree
var el := 0.0
var c := 0
var st := 0
var G
func _initialize():
	await process_frame
	G = root.get_node("Game")
	_next()
func _next():
	G.chars = [c, (c + 1) % 8]; G.mode = "bot"; G.stadium = c % 3
	change_scene_to_file("res://scenes/match.tscn"); el = 0; st = 0
func _process(d):
	el += d
	var m = current_scene
	if m == null or not "world" in m or m.world == null: return false
	if st == 0 and el > 0.5:
		m.t = 9.0; m.world.phase = "play"; m.field.crowd.fill = 1.0; m.world.phase_t = 0.0
		m.world.pu_timer = 99.0; m.bot.react = 99.0
		var p = m.world.players[0]; var o = m.world.players[1]
		p.x = 420; o.x = 760; p.meter = 100.0
		m.world.ball.x = 470; m.world.ball.y = 560; m.world.ball.vx = 0; m.world.ball.vy = 0
		if K.CHARACTERS[c]["power"] == "bolt": m.world.ball.x = 700
		m.press["s"] = true; st = 1; el = 0
	elif st >= 1 and el > [0.0, 0.17, 0.36][st]:
		root.get_texture().get_image().save_png("/tmp/pw_%d_%d.png" % [c, st]); st += 1
		if st == 3:
			c += 1
			if c == 8: quit()
			else: _next()
	return false
