extends SceneTree
# Itisme testi: iki oyuncu birbirine dogru kosar; hiz isaret degisimi (titreme) sayilir
func _init():
	for pair in [[0, 2], [6, 2], [1, 1]]:
		var w := SimWorld.new(pair[0], pair[1], 60.0, "clear", false, 3)
		w.phase = "play"
		w.ball.x = 100.0; w.ball.y = 300.0
		w.players[0].x = 560.0; w.players[1].x = 720.0
		var dt := 1.0 / 120.0
		var flips := [0, 0]
		var last := [0.0, 0.0]
		var xs := []
		for k in 360:
			w.apply_input(0, false, true, false, false, false, null, false, false, dt)
			w.apply_input(1, true, false, false, false, false, null, false, false, dt)
			w.step(dt)
			w.take_events()
			if k > 60:
				for i in 2:
					var v: float = w.players[i].vx
					if absf(v) > 5.0 and signf(v) != signf(last[i]) and absf(last[i]) > 5.0:
						flips[i] += 1
					last[i] = v
				xs.append(w.players[0].x)
		var jit := 0.0
		for k in range(2, xs.size()):
			jit = maxf(jit, absf(xs[k] - 2.0 * xs[k - 1] + xs[k - 2]))
		print("%s vs %s: hiz isaret degisimi %s, x titreme %.2f, son x %.0f / %.0f" % [K.CHARACTERS[pair[0]]["name"], K.CHARACTERS[pair[1]]["name"], flips, jit, w.players[0].x, w.players[1].x])
	quit()
