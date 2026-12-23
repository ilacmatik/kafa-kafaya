## Carsi: altinla top, top izi ve gol efekti alinir. Hepsi yalniz gorunus; oyun dengesini etkilemez.
extends UIScreen

const TABS := [["ball", "TOPLAR"], ["trail", "TOP İZİ"], ["goal", "GOL EFEKTİ"]]
const INK := Color8(62, 36, 18)

var tab := "ball"
var sel := ""
var buy_t := 0.0


func _ready() -> void:
	super._ready()
	sel = Game.equip[tab]


func tick(dt: float) -> void:
	buy_t = maxf(0.0, buy_t - dt)


func on_tap(name: String) -> void:
	if name == "back":
		on_back()
	elif name.begins_with("t:"):
		tab = name.substr(2)
		sel = Game.equip[tab]
		play("click")
	elif name.begins_with("i:"):
		sel = name.substr(2)
		play("click")
	elif name == "act":
		_act()


func on_key(kc: int) -> void:
	var items: Array = Game.SHOP[tab]
	var i := 0
	for k in items.size():
		if items[k][0] == sel:
			i = k
	if kc in [KEY_RIGHT, KEY_D]:
		sel = items[(i + 1) % items.size()][0]
	elif kc in [KEY_LEFT, KEY_A]:
		sel = items[(i + items.size() - 1) % items.size()][0]
	elif kc == KEY_TAB:
		for k in 3:
			if TABS[k][0] == tab:
				on_tap("t:" + TABS[(k + 1) % 3][0])
				return
	elif kc in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
		_act()


func _act() -> void:
	if Game.equip[tab] == sel:
		return
	match Game.buy(tab, sel):
		"poor":
			play("ooh")
			say("%d ALTIN DAHA LAZIM" % (int(Game.item(tab, sel)[2]) - int(Game.profile["coins"])))
		"buy":
			play("cheer")
			buy_t = 0.8
			say("SENİN OLDU!")
		"equip":
			play("click")


func on_back() -> void:
	play("click")
	Game.go("res://scenes/menu.tscn")


func paint() -> void:
	cover(R.tex("bg_market.jpg"))
	draw_rect(Rect2(view_l, 0, view_r - view_l, LH), Color(0.05, 0.02, 0.02, 0.5))
	flat_button("back", Rect2(view_l + 20, 20, 130, 50), "GERİ", Color8(60, 70, 110), 22)
	R.text(self, "ÇARŞI", 56, Vector2(LW / 2.0, 52), GOLD, 6)
	var cr := Rect2(view_r - 210, 18, 190, 54)
	slice3(R.tex("m2_navy.png"), cr)
	draw_texture_rect(R.tex("m2_ic_coin.png"), Rect2(cr.position.x + 26, cr.position.y + 10, 34, 34), false)
	R.text(self, str(Game.profile["coins"]), 26, Vector2(cr.position.x + 72, cr.get_center().y), Color8(255, 220, 110), 3, HORIZONTAL_ALIGNMENT_LEFT)
	for i in 3:
		var r := Rect2(LW / 2.0 - 375 + i * 255, 96, 240, 54)
		flat_button("t:" + TABS[i][0], r, TABS[i][1], Color8(176, 92, 24) if TABS[i][0] == tab else Color8(70, 52, 48), 24)
	var items: Array = Game.SHOP[tab]
	for i in items.size():
		_card(items[i], Rect2(130 + (i % 3) * 215, 176 + (i / 3) * 252, 200, 238))
	_preview(Rect2(800, 176, 350, 490))


func _card(it: Array, r: Rect2) -> void:
	reg("i:" + it[0], r)
	var on: bool = sel == it[0]
	if on:
		R.glow(self, r.get_center(), 190, Color(1, 0.75, 0.25, 0.5))
	R.parchment(self, r.grow((5.0 if on else 0.0) - 4.0 * pressed_k("i:" + it[0])), 0.24)
	_icon(it, r.position + Vector2(r.size.x / 2.0, 92), 100.0)
	R.text_fit(self, it[1], 22, Vector2(r.get_center().x, r.end.y - 72), r.size.x - 50.0, INK, 0)
	var c := Vector2(r.get_center().x, r.end.y - 42)
	if Game.equip[tab] == it[0]:
		R.text(self, "TAKILI", 19, c, Color8(30, 120, 50), 0)
	elif it[0] in Game.owned[tab]:
		R.text(self, "SENİN", 19, c, Color8(110, 76, 44), 0)
	else:
		var txt := str(it[2])
		var w := R.text_width(txt, 22) + 32.0
		draw_texture_rect(R.tex("m2_ic_coin.png"), Rect2(c.x - w / 2.0, c.y - 14, 28, 28), false)
		R.text(self, txt, 22, Vector2(c.x - w / 2.0 + 32.0, c.y), INK if Game.profile["coins"] >= it[2] else Color8(170, 40, 30), 0, HORIZONTAL_ALIGNMENT_LEFT)


func _icon(it: Array, c: Vector2, sz: float) -> void:
	if tab == "trail":
		_trail(it[0], c + Vector2(sz * 0.32, -sz * 0.12), sz * 0.95, sz * 0.24)
		return
	var tx := R.tex(it[3])
	var k := sz / maxf(tx.get_width(), tx.get_height())
	var s2 := Vector2(tx.get_width(), tx.get_height()) * k
	draw_texture_rect(tx, Rect2(c - s2 / 2.0, s2), false)


## Top + arkasinda secili iz (dalgali)
func _trail(id: String, c: Vector2, len_: float, r: float) -> void:
	if id != "none":
		var prev := c
		for i in range(1, 25):
			var u := 1.0 - i / 25.0
			var p := c + Vector2(-len_ * (1.0 - u), sin(t * 5.0 - i * 0.28) * r * 0.5 * (1.0 - u) + (1.0 - u) * r * 1.4)
			var col: Color = Color.from_hsv(fposmod(i / 24.0 - t * 0.8, 1.0), 0.8, 0.95) if id == "rainbow" else Game.TRAILS[id]
			col = col.darkened(0.12)
			col.a = minf(1.0, 1.5 * u)
			draw_line(prev, p, col, r * 1.6 * u + 1.0)
			prev = p
	draw_set_transform(c, t * 3.0, Vector2.ONE)
	draw_texture_rect(R.tex(Game.item("ball", Game.equip["ball"])[3]), Rect2(-r, -r, r * 2, r * 2), false)
	draw_set_transform(Vector2.ZERO)


func _preview(r: Rect2) -> void:
	var it: Array = Game.item(tab, sel)
	R.parchment(self, r)
	var c := Vector2(r.get_center().x, r.position.y + 196)
	R.glow(self, c, 150, Color(1, 0.7, 0.2, 0.35))
	match tab:
		"ball":
			var hop := absf(sin(t * 3.0)) * 46.0
			draw_set_transform(c + Vector2(0, 86), 0.0, Vector2(1, 0.22))
			draw_circle(Vector2.ZERO, 62.0 - hop * 0.5, Color(0.2, 0.1, 0.04, 0.35))
			draw_set_transform(c + Vector2(0, 22 - hop), t * 1.6, Vector2.ONE)
			draw_texture_rect(R.tex(it[3]), Rect2(-64, -64, 128, 128), false)
			draw_set_transform(Vector2.ZERO)
		"trail":
			_trail(sel, c + Vector2(78, -20), 210.0, 36.0)
		"goal":
			var u := fmod(t, 1.4) / 1.4
			var k := 0.45 + 0.6 * (1.0 - pow(1.0 - minf(1.0, u * 1.8), 3.0))
			var tx := R.tex(it[3])
			var s2 := Vector2(tx.get_width(), tx.get_height()) * 210.0 / maxf(tx.get_width(), tx.get_height()) * k
			draw_texture_rect(tx, Rect2(c - s2 / 2.0, s2), false, Color(1, 1, 1, clampf((1.0 - u) * 3.0, 0.0, 1.0)))
	if buy_t > 0.0:
		var e := 1.0 - buy_t / 0.8
		var st := R.tex("x_star.png")
		draw_texture_rect(st, Rect2(c - Vector2.ONE * 170.0 * e, Vector2.ONE * 340.0 * e), false, Color(1, 1, 1, 1.0 - e))
	R.text(self, it[1], 34, Vector2(r.get_center().x, r.end.y - 142), INK, 0)
	var br := Rect2(r.get_center().x - 135, r.end.y - 104, 270, 62)
	if Game.equip[tab] == sel:
		R.text(self, "TAKILI", 26, br.get_center(), Color8(30, 120, 50), 0)
	elif sel in Game.owned[tab]:
		flat_button("act", br, "TAK", Color8(50, 90, 170), 28)
	else:
		flat_button("act", br, "SATIN AL  ·  %d" % it[2], Color8(40, 150, 70), 25, Game.profile["coins"] >= it[2])
