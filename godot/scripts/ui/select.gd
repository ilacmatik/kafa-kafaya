## Karakter secimi (bilgisayara karsi): 1. adim kendi karakterin, 2. adim rakibin.
## Secilen karakter one cikar; maç ayarlari (zorluk, sure, stadyum, hava) ortada.
extends UIScreen

const PODIUMS := [90.0, 246.0, 405.0, 561.0, 719.0, 876.0, 1033.0, 1190.0]
const STAT_LABELS := ["HIZ", "ZIPLAMA", "ŞUT"]
const STAT_ICONS := ["st_speed.png", "st_jump.png", "st_shot.png"]

var pick := [0, 3]
var step := 0
var focus_k := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var anim := [[-1, 0.0], [-1, 0.0]]
var roll := 0.0
var roll_tick := 0.0
var rng := RandomNumberGenerator.new()
var online := false
var me := 0
var rdy := [false, false]
var leaving := false
var cupm := false


func _ready() -> void:
	super._ready()
	rng.randomize()
	pick = Game.chars.duplicate()
	if pick[0] == pick[1]:
		pick[1] = (pick[0] + 3) % K.CHARACTERS.size()
	online = Game.mode in ["host", "client"]
	cupm = Game.mode == "cup"
	if online:
		me = 0 if Game.mode == "host" else 1
		step = me
		Net.message.connect(_on_msg)
		Net.left.connect(_on_left)
		_send_pick()
		if me == 0:
			_send_cfg()


func _exit_tree() -> void:
	if Net.message.is_connected(_on_msg):
		Net.message.disconnect(_on_msg)
	if Net.left.is_connected(_on_left):
		Net.left.disconnect(_on_left)


# ---------------------------------------------------------------- ag
func _send_pick() -> void:
	Net.send({"t": "pick", "c": pick[me], "r": rdy[me]})


func _send_cfg() -> void:
	Net.send({"t": "cfg", "dur": Game.duration, "stad": Game.stadium, "wx": Game.weather})


func _on_msg(d: Dictionary) -> void:
	match d.get("t", ""):
		"pick":
			pick[1 - me] = Net.safe_char(d.get("c"))
			rdy[1 - me] = d.get("r", false) == true
			if me == 0:
				_maybe_start()
		"cfg":
			Game.duration = Net.safe_dur(d.get("dur"))
			Game.stadium = Net.safe_idx(d.get("stad"), Game.STADIUM_NAMES.size())
			Game.weather = str(d.get("wx", "clear"))
		"start":
			Game.chars = [Net.safe_char(d.get("c0")), Net.safe_char(d.get("c1"))]
			Game.duration = Net.safe_dur(d.get("dur"))
			Game.stadium = Net.safe_idx(d.get("stad"), Game.STADIUM_NAMES.size())
			Game.weather_now = str(d.get("wx", "clear"))
			Game.go("res://scenes/match.tscn")


func _on_left(reason: String) -> void:
	say(reason.to_upper(), 2.0)
	leaving = true
	await get_tree().create_timer(1.6).timeout
	Game.go("res://scenes/online.tscn")


func _maybe_start() -> void:
	if rdy[0] and rdy[1]:
		Game.chars = pick.duplicate()
		Game.weather_now = Game.weather
		if Game.weather == "random":
			Game.weather_now = ["clear", "clear", "rain", "snow", "wind"][rng.randi_range(0, 4)]
		Net.send({"t": "start", "c0": pick[0], "c1": pick[1], "dur": Game.duration, "stad": Game.stadium, "wx": Game.weather_now})
		Game.save_settings()
		Game.go("res://scenes/match.tscn")


func tick(dt: float) -> void:
	for i in K.CHARACTERS.size():
		var tgt := 1.0 if (pick[0] == i or pick[1] == i) else 0.0
		focus_k[i] += (tgt - focus_k[i]) * minf(1.0, dt * 10.0)
	for w in 2:
		if anim[w][0] != pick[w]:
			anim[w] = [pick[w], 0.0]
		anim[w][1] += dt
	if roll > 0.0:
		roll -= dt
		roll_tick -= dt
		if roll_tick <= 0.0:
			roll_tick = 0.06 + (0.75 - roll) * 0.12
			pick[step] = (pick[step] + 1 + rng.randi_range(0, K.CHARACTERS.size() - 2)) % K.CHARACTERS.size()
			play("click")
			if online:
				_send_pick()


# ---------------------------------------------------------------- girdi
func on_tap(name: String) -> void:
	if leaving:
		return
	if cupm and name in ["lvl", "dur", "stad", "wx"]:
		return
	if online and name in ["lvl", "dur", "stad", "wx"] and me != 0:
		say("AYARLARI MAÇI KURAN SEÇER")
		return
	if online and rdy[me] and (name.begins_with("hero") or name == "rand"):
		return
	if name.begins_with("hero"):
		var i := int(name.substr(4))
		if roll > 0.0:
			return
		if pick[step] == i:
			_next()
		else:
			pick[step] = i
			play("click")
		return
	match name:
		"back":
			on_back()
		"next":
			_next()
		"rand":
			if roll <= 0.0:
				roll = 0.75
		"lvl":
			Game.level = (Game.level + 1) % 3
			play("click")
		"dur":
			var i := Game.DURATIONS.find(Game.duration)
			Game.duration = Game.DURATIONS[(i + 1) % Game.DURATIONS.size()]
			play("click")
		"stad":
			Game.stadium = (Game.stadium + 1) % Game.STADIUM_NAMES.size()
			play("click")
		"wx":
			var j := 0
			for k in Game.WEATHERS.size():
				if Game.WEATHERS[k][0] == Game.weather:
					j = k
			Game.weather = Game.WEATHERS[(j + 1) % Game.WEATHERS.size()][0]
			play("click")
	if online:
		if name in ["dur", "stad", "wx"]:
			_send_cfg()
		_send_pick()


func on_key(kc: int) -> void:
	match kc:
		KEY_LEFT, KEY_A:
			if not (online and rdy[me]):
				pick[step] = (pick[step] + K.CHARACTERS.size() - 1) % K.CHARACTERS.size()
				play("click")
				if online:
					_send_pick()
		KEY_RIGHT, KEY_D:
			if not (online and rdy[me]):
				pick[step] = (pick[step] + 1) % K.CHARACTERS.size()
				play("click")
				if online:
					_send_pick()
		KEY_ENTER, KEY_SPACE, KEY_KP_ENTER:
			_next()
		KEY_R:
			on_tap("rand")
		KEY_Z:
			on_tap("lvl")
		KEY_T:
			on_tap("dur")
		KEY_Y:
			on_tap("stad")
		KEY_H:
			on_tap("wx")


func on_back() -> void:
	play("click")
	if online:
		if rdy[me]:
			rdy[me] = false
			_send_pick()
		else:
			Net.stop()
			Game.go("res://scenes/online.tscn")
		return
	if step == 1:
		step = 0
	else:
		Game.go("res://scenes/menu.tscn")


func _next() -> void:
	if roll > 0.0:
		return
	play("kick")
	if cupm:
		Game.chars[0] = pick[0]
		Game.save_settings()
		Game.new_cup(pick[0])
		Game.go("res://scenes/cup.tscn")
		return
	if online:
		rdy[me] = not rdy[me]
		_send_pick()
		if me == 0:
			_maybe_start()
		return
	if step == 0:
		step = 1
		if pick[1] == pick[0]:
			pick[1] = (pick[0] + 3) % K.CHARACTERS.size()
	else:
		Game.chars = pick.duplicate()
		Game.start_match()


# ---------------------------------------------------------------- cizim
## Arka plan ekrani tam doldurur (yanda aynali parca kalmaz); ustune gelen her sey ayni oranla kayar.
func fx(x: float) -> float:
	return view_l + x * (view_r - view_l) / LW


func paint() -> void:
	draw_texture_rect(R.tex("sel_bg.jpg"), Rect2(view_l, 0, view_r - view_l, LH), false)
	for who in 2:
		if cupm and who == 1:
			_cup_panel()
		else:
			_panel(who)
	# orta amblem
	R.glow(self, Vector2(640, 118), 120, Color(0.9, 0.5, 0.15, 0.3))
	var em := R.tex("vs_emblem.png")
	var ew := 262.0 + 5.0 * sin(t * 3.0)
	var eh := em.get_height() * ew / em.get_width()
	draw_texture_rect(em, Rect2(640 - ew / 2.0, 108 - eh / 2.0, ew, eh), false)
	if not cupm:
		_chips()
	_heroes()
	_bottom()


func _panel(who: int) -> void:
	var c: int = pick[who]
	var left := who == 0
	# arka plandaki parsomenin ic alani (1280'lik gorselde olculdu)
	var bx := Rect2(fx(44.0), 60, fx(320.0) - fx(44.0), 104) if left else Rect2(fx(956.0), 60, fx(1236.0) - fx(956.0), 104)
	var pw_ := minf(bx.size.x, 300.0)          # genis ekranda icerik parsomende ortali kalir
	var x0 := bx.get_center().x - pw_ / 2.0
	var pc := Vector2(x0 + 46, 112) if left else Vector2(x0 + pw_ - 46, 112)
	var col: Color = P_COLORS[who]
	var active := step == who
	if active:
		R.glow(self, pc, 74, Color(col.r, col.g, col.b, 0.55))
	draw_circle(pc, 46, Color8(48, 30, 18))
	draw_circle(pc, 43, col)
	draw_circle(pc, 39, Color8(30, 26, 40))
	R.draw_tex(self, R.portrait_pop(c, 192), R.pop_rect(pc + Vector2(0, 2), 40.0), not left)
	var tx := x0 + 102.0 if left else x0 + 4.0
	var ink := Color8(62, 36, 18)
	R.text_fit(self, K.DISPLAY_NAMES[c], 22, Vector2(tx, 78), pw_ - 106.0, ink, 0, HORIZONTAL_ALIGNMENT_LEFT)
	var prog: float = anim[who][1]
	for j in 3:
		var y := 99.0 + j * 15.0
		R.text(self, STAT_LABELS[j], 12, Vector2(tx, y), Color8(96, 62, 34), 0, HORIZONTAL_ALIGNMENT_LEFT, false)
		var val: int = K.STAT_BARS[c][j]
		for k in 5:
			var on := k < val and prog * 10.0 > j * 2 + k
			var seg := Rect2(tx + 66 + k * 24, y - 5, 21, 10)
			draw_rect(seg.grow(1.0), Color8(74, 46, 26))
			draw_rect(seg, (Color8(74, 160, 60) if val >= 5 else Color8(214, 92, 24)) if on else Color8(222, 200, 160))
	var pw: String = K.CHARACTERS[c]["power"]
	draw_texture_rect(R.tex("pw_%s.png" % pw), Rect2(tx - 2, 137, 24, 24), false)
	R.text(self, K.POWERS[pw][0], 16, Vector2(tx + 28, 149), Color8(150, 44, 20), 0, HORIZONTAL_ALIGNMENT_LEFT)
	# durum hapi
	var lab := "SEN" if left else "BİLGİSAYAR"
	var st2 := ""
	var scol := col.darkened(0.15)
	if online:
		lab = "SEN" if who == me else "RAKİP"
		st2 = "HAZIR" if rdy[who] else "SEÇİYOR" + ".".repeat(int(t * 2.0) % 4)
		if rdy[who]:
			scol = Color8(40, 170, 70)
	elif who == 0:
		st2 = "HAZIR" if step == 1 else "SEÇİYOR" + ".".repeat(int(t * 2.0) % 4)
		if step == 1:
			scol = Color8(40, 170, 70)
	else:
		st2 = "SEÇİLİYOR" + ".".repeat(int(t * 2.0) % 4) if step == 1 else "ZORLUK: " + Game.LEVELS[Game.level]
		if step == 0:
			scol = Color8(120, 70, 200)
	var tag := Rect2(bx.get_center().x - 135, 190, 270, 34)
	R.panel(self, tag, scol, 15, Color(1, 1, 1, 0.7), 2)
	R.text(self, "%s  ·  %s" % [lab, st2], 16, tag.get_center() - Vector2(0, 1), WHITE, 2)


func _cup_panel() -> void:
	var tr := R.tex("cup_gold.png")
	var cx := (fx(956.0) + fx(1236.0)) / 2.0
	var ink := Color8(62, 36, 18)
	if tr:
		var th := 92.0
		var tw := tr.get_width() * th / tr.get_height()
		draw_texture_rect(tr, Rect2(Vector2(cx + 96, 112) - Vector2(tw, th) / 2.0 + Vector2(0, sin(t * 2.0) * 2.0), Vector2(tw, th)), false)
	R.text(self, "KUPA YOLU", 22, Vector2(cx - 138, 76), ink, 0, HORIZONTAL_ALIGNMENT_LEFT)
	R.text(self, "5 maç · 5 farklı rakip", 14, Vector2(cx - 138, 103), ink, 0, HORIZONTAL_ALIGNMENT_LEFT, false)
	R.text(self, "Hava ve saha değişir", 14, Vector2(cx - 138, 125), ink, 0, HORIZONTAL_ALIGNMENT_LEFT, false)
	R.text(self, "Şampiyona +200 ALTIN", 14, Vector2(cx - 138, 149), Color8(150, 44, 20), 0, HORIZONTAL_ALIGNMENT_LEFT)


func _chips() -> void:
	var items := [
		["lvl", "ZORLUK", Game.LEVELS[Game.level], [Color8(60, 160, 80), Color8(200, 140, 30), Color8(200, 60, 60)][Game.level]],
		["dur", "SÜRE", "%d SN" % int(Game.duration), Color8(40, 70, 150)],
		["stad", "STADYUM", Game.STADIUM_NAMES[Game.stadium], [Color8(150, 80, 40), Color8(30, 120, 60), Color8(40, 60, 130)][Game.stadium]],
		["wx", "HAVA", Game.weather_name(Game.weather),
			{"clear": Color8(200, 140, 30), "rain": Color8(50, 90, 160), "snow": Color8(120, 150, 190),
			"wind": Color8(60, 140, 150), "random": Color8(110, 70, 160)}.get(Game.weather, Color8(60, 60, 90))],
	]
	if online:
		items.remove_at(0)
	for n in items.size():
		var it: Array = items[n]
		var r := Rect2(463 + (n % 2) * 182, 222 + (n / 2) * 50, 172, 44)
		reg(it[0], r)
		var pk := pressed_k(it[0])
		var rr := r.grow(-3.0 * pk)
		R.panel(self, rr.grow(2), Color(0, 0, 0, 0.5), 18)
		R.panel(self, rr, it[3], 16, GOLD if focus == it[0] else Color(1, 1, 1, 0.75), 2)
		R.text(self, it[1], 12, Vector2(rr.get_center().x, rr.position.y + 11), Color(1, 1, 1, 0.9), 2, HORIZONTAL_ALIGNMENT_CENTER, false)
		R.text_fit(self, it[2], 17, Vector2(rr.get_center().x, rr.position.y + 29), rr.size.x - 20.0, WHITE, 2)


func _heroes() -> void:
	var order := range(K.CHARACTERS.size())
	order.sort_custom(func(a, b): return focus_k[a] < focus_k[b])
	for i: int in order:
		var cx: float = fx(PODIUMS[i])
		var sel0: bool = pick[0] == i
		var sel1: bool = pick[1] == i and (step == 1 or online)
		var f: float = focus_k[i]
		reg("hero%d" % i, Rect2(cx - 72, 340, 144, 330))
		var cur: bool = pick[step] == i
		if sel0 or sel1:
			var col: Color = P_COLORS[0] if (sel0 and (step == 0 or not sel1)) else P_COLORS[1]
			if cur:
				col = P_COLORS[step]
			R.glow(self, Vector2(cx, 600), 130 + 8 * sin(t * 5.0), Color(col.r, col.g, col.b, 0.45))
			draw_set_transform(Vector2(cx, 607), 0.0, Vector2(1.0, 0.15))
			draw_arc(Vector2.ZERO, 92, 0, TAU, 64, col, 5.0 / 0.15 * 0.2, true)
			draw_set_transform(Vector2.ZERO)
		var sc := 0.9 + 0.22 * f
		var hh: float = 236.0 * K.CHARACTERS[i]["scale"] * sc
		var bob := sin(t * 3.0 + i) * 2.0 if (sel0 or sel1) else 0.0
		if step == 1 and sel0 and not sel1:
			bob = absf(sin(t * 8.0 + i)) * 6.0   # hazir: hoplar
		var foot := 606.0 + 4.0 * f
		var al := 0.72 + 0.28 * f
		# rakip sagda: ona bakacak sekilde aynala
		Rig.draw_show(self, i, "idle", t + i * 0.7, Vector2(cx, foot - bob), hh, sel1 and not sel0, Color(al, al, al + 0.04, 1.0))
		R.text(self, K.DISPLAY_NAMES[i], int(15 + 4 * f), Vector2(cx, 632 + 4 * f), GOLD if (sel0 or sel1) else WHITE, 4)
		var tags := []
		if sel0:
			tags.append([0, "SEN" if me == 0 else "RAKİP"])
		if sel1:
			tags.append([1, "RAKİP" if me == 0 else "SEN"])
		for n in tags.size():
			var who: int = tags[n][0]
			var ty := 336.0 - n * 32.0 + sin(t * 5.0) * 3.0 - 12.0 * f
			var tg := Rect2(cx - 55, ty - 13, 110, 26)
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 9, tg.end.y - 2), Vector2(cx + 9, tg.end.y - 2), Vector2(cx, tg.end.y + 9)]), P_COLORS[who])
			R.panel(self, tg, P_COLORS[who], 11, WHITE, 2)
			R.text(self, tags[n][1], 14, tg.get_center() - Vector2(0, 1), WHITE, 2)


func _bottom() -> void:
	var y := 668.0
	flat_button("back", Rect2((view_l + 14) , y, 130, 44), "GERİ", Color8(60, 70, 110), 22)
	var nr := Rect2((view_r - 14) - 250, y - 6, 250, 54)
	reg("next", nr)
	var on := focus == "next"
	var pk := pressed_k("next")
	var rr := nr.grow(-4.0 * pk + 2.0 * sin(t * 4.0))
	R.glow(self, rr.get_center(), 150, Color(1, 0.8, 0.3, 0.35))
	slice3(R.tex("m2_gold.png"), rr)
	var nlab := "DEVAM ▶" if step == 0 else "MAÇA BAŞLA ▶"
	if cupm:
		nlab = "KUPAYA BAŞLA ▶"
	if online:
		nlab = "HAZIRIM ✓" if not rdy[me] else "VAZGEÇ"
	R.text(self, nlab, 24, rr.get_center(), Color8(40, 26, 6), 0)
	flat_button("rand", Rect2((view_l + 14) + 142, y, 150, 44), "RASTGELE", Color8(150, 60, 170), 20)
	var msg := "1. ADIM: KENDİ KARAKTERİNİ SEÇ" if step == 0 else "2. ADIM: RAKİBİNİ SEÇ"
	if cupm:
		msg = "KUPADA OYNAYACAĞIN KARAKTERİ SEÇ"
	if online:
		msg = "KARAKTERİNİ SEÇ, HAZIRIM'A BAS" if not rdy[me] else ("RAKİP BEKLENİYOR" + ".".repeat(int(t * 2.0) % 4) if not rdy[1 - me] else "BAŞLIYOR!")
	R.text(self, msg, 22, Vector2(LW / 2.0 + 40, y + 22), GOLD if step == 0 else Color8(255, 140, 120), 4)
