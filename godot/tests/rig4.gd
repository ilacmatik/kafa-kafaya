extends SceneTree
# 4 kahraman yakin plan: durus + kosu + ziplama
var el := 0.0
func _initialize():
	R.init()
	var sc := GDScript.new()
	sc.source_code = """
extends Node2D
var w: SimWorld
func _draw():
	draw_rect(Rect2(0, 0, 1920, 1080), Color8(60, 120, 70))
	var heroes := OS.get_environment('RIG4').split(',')
	for r in heroes.size():
		for c in 3:
			var p := SimPlayer.new(0, 0)
			p.on_ground = true; p.face = 1
			w.phase = 'play'
			if c == 1: p.vx = 330.0; p.x = 60.0
			if c == 2: p.on_ground = false; p.vy = -200.0
			var q := Rig.target(p, w, 0, 0.5)
			var x := 200.0 + c * 330.0 + (r % 2) * 960.0
			var y := 500.0 + (r / 2) * 540.0
			Rig.draw(self, heroes[r], q, Vector2(x, y), 440.0, false)
"""
	sc.reload()
	var n := Node2D.new(); n.set_script(sc); n.w = SimWorld.new(0, 3); root.add_child(n)
func _process(d):
	el += d
	if el > 0.4:
		root.get_viewport().get_texture().get_image().save_png("/tmp/rig4.png"); quit()
	return false
