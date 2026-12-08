extends SceneTree
# Sut haritasi: top oyuncunun onunde/arkasinda farkli konum ve yukseklikte dururken sut/asirtma basilir.
func _try(dx: float, hy: float, lob: bool) -> String:
	var w := SimWorld.new(0, 2, 60.0, "clear", false, 1)
	w.phase = "play"
	var p: SimPlayer = w.players[0]
	p.x = 400.0; p.y = K.GROUND; p.on_ground = true
	w.players[1].x = 1100.0
	var b := w.ball
	b.x = p.x + dx; b.y = K.GROUND - K.BALL_R - hy; b.vx = 0.0; b.vy = 0.0
	var dt := 1.0 / 120.0
	for k in 40:
		w.apply_input(0, false, false, false, k == 0, false, null, false, lob and k < 30, dt)
		w.apply_input(1, false, false, false, false, false, null, false, false, dt)
		w.step(dt)
		w.take_events()
	if b.vx > 250.0:
		return "S" if b.vy > -350.0 else "^"
	if b.vx < -150.0:
		return "<"
	return "."
func _init():
	for lob in [false, true]:
		print("ASIRTMA" if lob else "SUT", "  (satir: top yuksekligi, sutun: topun oyuncuya uzakligi -60..+120)")
		for hy in [0.0, 20.0, 45.0, 70.0, 100.0]:
			var line := "h=%3d  " % int(hy)
			for dx in range(-60, 130, 15):
				line += _try(float(dx), hy, lob) + " "
			print(line)
	quit()
