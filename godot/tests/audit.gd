## Denetim: kodda suphelenilen hatalarin kaniti. (sim) cati ustu, doksan, sersemlik zinciri, top gorunurlugu
extends SceneTree
func _init():
	# 1) top kale catisinda takiliyor mu
	var stuck := 0
	for i in 40:
		var w := SimWorld.new(0, 3, 60.0, "clear", true, i)
		w.phase = "play"; w.pu_timer = 999.0
		w.ball.x = 24.0 + i * 2.0; w.ball.y = 200.0; w.ball.vx = -20.0 + i; w.ball.vy = 0.0
		var on := 0.0
		for k in 120 * 8:
			w.step(1.0 / 120.0)
			if w.phase != "play": break
			if w.ball.y < K.GOAL_TOP: on += 1.0 / 120.0
		if on > 7.0: stuck += 1
	print("CATI: 8 sn boyunca catida kalan: %d / 40" % stuck)
	# 2) mac istatistigi: iki bot
	var tot := {"stun": 0.0, "high": 0.0, "t": 0.0, "goals": 0, "dout": 0, "post": 0, "trip": 0, "idle": 0.0, "maxstun": 0.0, "roof": 0.0, "sup": 0}
	for m in 48:
		var w := SimWorld.new(m % 8, (m * 3 + 1) % 8, 40.0, "clear", false, m)
		var b := [SimBot.new(0, 1), SimBot.new(1, 1)]
		w.phase_t = 0.01
		var run := 0.0
		for k in 120 * 90:
			for i in 2:
				var a: Array = b[i].think(w, 1.0 / 120.0)
				w.apply_input(i, a[0], a[1], a[2], a[3], a[4], null, b[i].shoulder, b[i].lob, 1.0 / 120.0)
			w.step(1.0 / 120.0)
			for e in w.take_events():
				var s := String(e)
				if s.begins_with("goal"): tot.goals += 1
				if s == "doksan_out": tot.dout += 1
				if s.begins_with("trip"): tot.trip += 1
				if s.begins_with("super") or s.begins_with("magnet") or s.begins_with("quake") or s.begins_with("bolt") or s.begins_with("glove"): tot.sup += 1
			if w.phase == "play":
				tot.t += 1.0 / 120.0
				if w.players[0].disabled():
					tot.stun += 1.0 / 120.0; run += 1.0 / 120.0; tot.maxstun = maxf(tot.maxstun, run)
				else: run = 0.0
				if w.ball.y < 200.0: tot.high += 1.0 / 120.0
				if w.ball.y < K.GOAL_TOP - 30.0 and (w.ball.x < 120.0 or w.ball.x > K.W - 120.0): tot.roof += 1.0 / 120.0
			if w.phase == "over" or (w.golden and w.clock > 80.0): break
	print("MAC ort: gol %.1f  super %.1f  kayma-dusurme %.1f  doksan_out %.2f" % [tot.goals / 48.0, tot.sup / 48.0, tot.trip / 48.0, tot.dout / 48.0])
	print("P0 devre disi: %%%.1f  en uzun zincir %.1f sn | top ekranin ustunde (telefon): %%%.1f | cati ustunde %%%.1f" % [100 * tot.stun / tot.t, tot.maxstun, 100 * tot.high / tot.t, 100 * tot.roof / tot.t])
	quit()
