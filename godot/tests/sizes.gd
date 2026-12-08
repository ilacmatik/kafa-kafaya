extends SceneTree
# Ayni kahramanin durus / kosu / havada / sut karelerini yan yana, oyun olceginde ciz (boy kontrolu)
func _initialize():
	R.init()
	var sc := GDScript.new()
	sc.source_code = """
extends Node2D
func _draw():
	draw_rect(Rect2(0, 0, 1920, 1080), Color8(60, 120, 70))
	var rows := ['flame_knight', 'frost_knight']
	for ri in rows.size():
		var rn: String = rows[ri]
		var gy := 480.0 + ri * 500.0
		draw_line(Vector2(0, gy), Vector2(1920, gy), Color.WHITE, 2)
		var hc := 128.0 * 2.6
		var x := 200.0
		Anim.draw(self, rn, 'idle', 0.0, Vector2(x, gy), hc, false); x += 320
		Anim.draw(self, rn, 'run', 0.2, Vector2(x, gy), hc, false); x += 320
		if Anim.air_frame(rn) >= 0:
			Anim.draw(self, rn, 'run', Anim.air_frame(rn) / Anim.fps(rn, 'run'), Vector2(x, gy), hc, false)
		x += 320
		if Anim.is_poses(rn, 'jump'):
			Anim.draw_pose(self, rn, 'jump', 2, 2, 0.0, Vector2(x, gy), hc, false, false); x += 320
			Anim.draw_pose(self, rn, 'kick', 2, 2, 0.0, Vector2(x, gy), hc, false, false)
		draw_line(Vector2(0, gy - hc), Vector2(1920, gy - hc), Color(1, 1, 0, 0.6), 2)
"""
	sc.reload()
	var n := Node2D.new(); n.set_script(sc); root.add_child(n)
var el := 0.0
func _process(d):
	el += d
	if el > 0.4:
		root.get_viewport().get_texture().get_image().save_png("/tmp/sizes.png"); quit()
	return false
