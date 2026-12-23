## Gunluk hediye (7 gunluk seri) ve 3 gunluk gorev.
extends UIScreen

const INK := Color8(62, 36, 18)

var coins: Array = []       # ucan altinlar [konum, hiz, omur]
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	super._ready()
	Game.refresh_daily()


func tick(dt: float) -> void:
	for c: Array in coins:
		c[1].y += 900.0 * dt
		c[0] += c[1] * dt
		c[2] -= dt
	coins = coins.filter(func(c): return c[2] > 0.0)


func _shower(at: Vector2, n: int) -> void:
	for i in n:
		coins.append([at, Vector2(rng.randf_range(-260, 260), rng.randf_range(-620, -260)), rng.randf_range(0.7, 1.2)])


func on_tap(name: String) -> void:
	if name == "back":
		on_back()
	elif name == "gift":
		var g := Game.claim_gift()
		if g > 0:
			play("cheer")
			say("+%d ALTIN" % g)
			_shower(Vector2(LW / 2.0, 260), 26)
	elif name.begins_with("q:"):
		var n := Game.claim_quest(name.substr(2))
		if n > 0:
			play("cheer")
			say("+%d ALTIN" % n)
			_shower((hit[name] as Rect2).get_center(), 18)


func on_key(kc: int) -> void:
	if kc in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
		if not Game.daily["gift"]:
			on_tap("gift")
			return
		for id: String in Game.daily["ids"]:
			if Game.quest_ready(id):
				on_tap("q:" + id)
				return


func on_back() -> void:
	play("click")
	Game.go("res://scenes/menu.tscn")


func paint() -> void:
	cover(R.tex("bg_village.jpg"))
	draw_rect(Rect2(view_l, 0, view_r - view_l, LH), Color(0.03, 0.02, 0.05, 0.55))
	flat_button("back", Rect2(view_l + 20, 20, 130, 50), "GERİ", Color8(60, 70, 110), 22)
	R.text(self, "GÖREVLER", 56, Vector2(LW / 2.0, 52), GOLD, 6)
	var cr := Rect2(view_r - 210, 18, 190, 54)
	slice3(R.tex("m2_navy.png"), cr)
	draw_texture_rect(R.tex("m2_ic_coin.png"), Rect2(cr.position.x + 26, cr.position.y + 10, 34, 34), false)
	R.text(self, str(Game.profile["coins"]), 26, Vector2(cr.position.x + 72, cr.get_center().y), Color8(255, 220, 110), 3, HORIZONTAL_ALIGNMENT_LEFT)
	_gift(Rect2(130, 96, 1020, 212))
	_quests(Rect2(130, 322, 1020, 372))
	for c: Array in coins:
		draw_texture_rect(R.tex("m2_ic_coin.png"), Rect2(c[0] - Vector2(15, 15), Vector2(30, 30)), false, Color(1, 1, 1, clampf(c[2] * 3.0, 0.0, 1.0)))


func _gift(r: Rect2) -> void:
	R.parchment(self, r)
	var got: bool = Game.daily["gift"]
	var streak: int = Game.daily["streak"]
	var today := (streak - 1 if got else streak) % Game.GIFTS.size()
	R.text(self, "GÜNLÜK HEDİYE", 24, Vector2(r.position.x + 52, r.position.y + 54), Color8(150, 44, 20), 0, HORIZONTAL_ALIGNMENT_LEFT)
	R.text(self, "Her gün gel, hediye büyüsün", 17, Vector2(r.position.x + 300, r.position.y + 55), INK, 0, HORIZONTAL_ALIGNMENT_LEFT, false)
	for i in Game.GIFTS.size():
		var b := Rect2(r.position.x + 48 + i * 100, r.position.y + 80, 90, 92)
		var past := i < today or (i == today and got)
		var cur := i == today and not got
		if cur:
			R.glow(self, b.get_center(), 78 + 5 * sin(t * 5.0), Color(1, 0.7, 0.1, 0.7))
		R.panel(self, b, Color8(255, 196, 70) if cur else (Color8(150, 176, 110) if past else Color8(205, 172, 116)), 12, Color8(96, 62, 34), 3 if cur else 2)
		R.text(self, "%d. GÜN" % (i + 1), 14, Vector2(b.get_center().x, b.position.y + 15), INK, 0, HORIZONTAL_ALIGNMENT_CENTER, false)
		draw_texture_rect(R.tex("st_check.png" if past else "m2_ic_coin.png"), Rect2(b.get_center().x - 17, b.position.y + 26, 34, 34), false)
		R.text(self, str(Game.GIFTS[i]), 20, Vector2(b.get_center().x, b.end.y - 16), INK, 0)
	var br := Rect2(r.end.x - 226, r.position.y + 96, 180, 62)
	if got:
		R.text(self, "YARIN YİNE GEL", 18, br.get_center(), Color8(30, 120, 50), 0)
	else:
		flat_button("gift", br, "HEDİYEYİ AL", Color8(40, 150, 70), 23)


func _quests(r: Rect2) -> void:
	R.parchment(self, r)
	R.text(self, "BUGÜNÜN GÖREVLERİ", 24, Vector2(r.position.x + 52, r.position.y + 54), Color8(150, 44, 20), 0, HORIZONTAL_ALIGNMENT_LEFT)
	var left := 86400 - int(Time.get_unix_time_from_system() + Time.get_time_zone_from_system()["bias"] * 60) % 86400
	R.text(self, "Yenilenmesine %d sa %d dk" % [left / 3600, left / 60 % 60], 17, Vector2(r.end.x - 50, r.position.y + 55), INK, 0, HORIZONTAL_ALIGNMENT_RIGHT, false)
	var ids: Array = Game.daily["ids"]
	for i in ids.size():
		var id: String = ids[i]
		var q: Array = Game.quest(id)
		var row := Rect2(r.position.x + 44, r.position.y + 82 + i * 84, r.size.x - 88, 74)
		R.panel(self, row, Color(0.45, 0.28, 0.12, 0.16), 14, Color(0.38, 0.24, 0.13, 0.5), 2)
		R.text(self, q[1], 24, Vector2(row.position.x + 24, row.position.y + 25), INK, 0, HORIZONTAL_ALIGNMENT_LEFT)
		var n := Game.quest_n(id)
		var bar := Rect2(row.position.x + 24, row.position.y + 46, 420, 14)
		R.panel(self, bar, Color8(120, 88, 56), 7)
		if n > 0:
			R.panel(self, Rect2(bar.position, Vector2(maxf(14.0, bar.size.x * n / float(q[2])), 14)), Color8(66, 150, 60), 7)
		R.text(self, "%d / %d" % [n, q[2]], 18, Vector2(bar.end.x + 16, bar.get_center().y), INK, 0, HORIZONTAL_ALIGNMENT_LEFT, false)
		var cx := row.end.x - 290
		draw_texture_rect(R.tex("m2_ic_coin.png"), Rect2(cx, row.get_center().y - 18, 36, 36), false)
		R.text(self, str(q[3]), 26, Vector2(cx + 46, row.get_center().y), INK, 0, HORIZONTAL_ALIGNMENT_LEFT)
		var br := Rect2(row.end.x - 180, row.position.y + 11, 160, 52)
		if id in Game.daily["done"]:
			R.text(self, "ALINDI", 22, br.get_center(), Color8(30, 120, 50), 0)
		elif Game.quest_ready(id):
			flat_button("q:" + id, br, "ÖDÜLÜ AL", Color8(40, 150, 70), 22)
		else:
			R.text(self, "DEVAM EDİYOR", 17, br.get_center(), Color8(120, 84, 50), 0, HORIZONTAL_ALIGNMENT_CENTER, false)
