## Mac sahnesi: simulasyonu 120 Hz calistirir, girdileri toplar, olaylardan efekt/ses uretir.
extends Node2D

const GOAL_LINES := {
	"super": ["SÜPER GÜÇ! DURDURULAMAZ!", "BU ŞUT DEĞİL, FÜZE!", "KALECİ ERİDİ GİTTİ!", "GÜÇ SENDE, GOL BİZDE!"],
	"head": ["KAFAYLA ÇAKTI!", "KAFA ÇALIŞIYOR MAŞALLAH!", "KAFA GOLÜ! NE YÜKSELDİ AMA!", "KAFANI KULLAN DEMİŞTİM!"],
	"lob": ["AŞIRTMA! BAKAKALDI!", "GÖKYÜZÜNDEN DÜŞTÜ!", "TOP KAFANIN ÜSTÜNDEN UÇTU!", "YAĞMUR GİBİ İNDİ!"],
	"flick": ["TOPUKLA! ŞOV YAPIYOR!", "TOPUK GOLÜ! AYIP OLDU!", "BAKMADAN ATTI!"],
	"own": ["KENDİ KALESİNE! TEŞEKKÜRLER!", "ÇOK AYIP, KENDİ KALENE!", "HEDİYE GOL! SAĞ OL!", "YANLIŞ KALE KARDEŞİM!"],
	"hard": ["ÇOK SERT! TUTABİLİRSEN TUT!", "FÜZE GİBİ GİRDİ!", "FİLEYİ YIRTTI!", "BU NE VURUŞ BE!", "ELİNİ YAKARDI!"],
	"volley": ["VOLE! HAVADA YAKALADI!", "NE VOLE AMA!", "DÜŞMEDEN VURDU!"],
	"curve": ["KAVİSLİ ŞUT! KIVRILDI GİRDİ!", "FALSO VERDİ, AĞLARA!", "MUZ GİBİ KIVRILDI!"],
	"bicycle": ["RÖVAŞATA! İNANILMAZ!", "TERS MAKAS! FİLELER!", "BU GOL YILIN GOLÜ!", "HAVADA TAKLA ATTI!"],
	"smash": ["SMAÇ KAFA! YERE GÖMDÜ!", "YUKARIDAN ÇAKTI!", "KAFAYI GÖMDÜ GİTTİ!", "VOLEYBOL MU OYNUYORUZ?"],
	"power": ["ŞARJLI FÜZE!", "BEKLEDİ, BEKLEDİ... BAM!", "TAM GÜÇ! FİLE DAYANMADI!", "BU ŞUTA KALE DAYANMAZ!"],
	"doksan": ["TAM DOKSANA!", "ÖRÜMCEK AĞINI ALDI!", "KALECİ UÇSA YETİŞEMEZ!", "DİREK DİBİ DEĞİL, DOKSAN!"],
	"any": ["NASIL ATTIM AMA!", "KALECİ NEREDEYDİ?", "UYUMA, MAÇ VAR!", "BİR DAHA DENE!",
		"ÇOK KOLAY OLDU!", "BU DA MI GOL?", "DERS GİBİ GOL!"],
}
const PU_TEXT := {"speed": "HIZ!", "jump": "SÜPER ZIPLAMA!", "shield": "BUZ KALKAN!", "freeze": "DONDURMA!", "gold": "SÜPER DOLDU!"}
const GOLD := Color8(255, 205, 60)
const P_COLORS := [Color8(70, 160, 255), Color8(255, 85, 85)]

var world: SimWorld
var bot: SimBot
var mode := "bot"
var me := 0
var stadium := 1
var t := 0.0
var intro := 2.8
var touch_on := false
var paused := false
var over_t := 0.0
var shake := 0.0
var ref_x := 640.0
var ref_pose := ["whistle", 1.2]
var ripple = null
var pstate := [{"sq": 0.0, "st": 0.0, "air": false}, {"sq": 0.0, "st": 0.0, "air": false}]
var parts: Array = []
var floaters: Array = []    # [metin, x, y, omur, renk]
var banner = null           # [metin, omur, renk, alt satir]
var goal_flash := 0.0
var press := {"k": false, "s": false, "o": false, "f": false}
var last_down := -9.0
var lob_until := -9.0
var rng := RandomNumberGenerator.new()
# --- ag
var online := false
var net_tick := 0
var net_ev: Array = []
var rin := [false, false, false, false, false, 0, 0, 0, 0]   # karsi tarafin son girdisi
var rcnt := [0, 0, 0, 0]                                     # islenmis basma sayaclari (k, s, o, f)
var mycnt := [0, 0, 0, 0]
var ip_prev: Array = []
var ip_next: Array = []
var ip_t := 0.0
var ip_dt := 1.0 / 60.0
var net_lost := false
var pen_view: Node2D
# --- akicilik: fizik 120 Hz, ekran 60/90/120/144 olabilir -> iki fizik adimi arasi cizimde ara degerlenir
var prev_pos: Array = []
var ball_trail: Array[Vector2] = []
var hit_stop := 0.0             # sert vuruslarda cok kisa donma (vurus hissi)
var fxs: Array = []             # guc gorselleri: {tex, p, life, max, size, kind, flip}


## Penalti nisani icin anlik yon girdisi
func aim_input() -> Dictionary:
	return _held()

@onready var field: Node2D = $Field
@onready var hud: Node2D = $HUDLayer/HUD
@onready var touchc: Control = $TouchLayer/Touch
@onready var overlay: Node2D = $OverLayer/Overlay
@onready var sfx: Node = $Sfx


func _ready() -> void:
	R.init()
	rng.randomize()
	get_tree().quit_on_go_back = false
	touch_on = OS.has_feature("mobile") or OS.get_environment("KAFA_DOKUNMATIK") == "1"
	mode = Game.mode
	online = mode in ["host", "client"] and Net.connected
	if mode == "client":
		me = 1
	stadium = Game.m_stadium()
	world = SimWorld.new(Game.chars[0], Game.chars[1], Game.m_duration(), Game.weather_now, true)
	world.phase_t += intro
	bot = SimBot.new(1, Game.m_level())
	if OS.get_environment("KAFA_DEMO") == "1":
		bot0 = SimBot.new(0, 2)   # test/video: iki taraf da bilgisayar
	field.m = self
	var pl := CanvasLayer.new()
	pl.layer = 1
	add_child(pl)
	pen_view = preload("res://scripts/game/pen_view.gd").new()
	pen_view.m = self
	pl.add_child(pen_view)
	field.setup_stadium(stadium, Game.chars[0], Game.chars[1])
	hud.m = self
	overlay.draw.connect(_draw_overlay)
	touchc.m = self
	touchc.enabled = touch_on
	touchc.visible = touch_on
	touchc.pressed.connect(_on_touch_pressed)
	touchc.edit_closed.connect(func(): touchc.visible = touch_on)
	sfx.start_crowd()
	if online:
		Net.snap.connect(_on_snap)
		Net.remote_input.connect(_on_remote_input)
		Net.message.connect(_on_net_msg)
		Net.left.connect(_on_net_left)


func _exit_tree() -> void:
	for pair in [[Net.snap, _on_snap], [Net.remote_input, _on_remote_input], [Net.message, _on_net_msg], [Net.left, _on_net_left]]:
		if (pair[0] as Signal).is_connected(pair[1]):
			(pair[0] as Signal).disconnect(pair[1])


# ---------------------------------------------------------------- ag
func _on_remote_input(a: Array) -> void:
	if a.size() >= 9:
		rin = a


func _on_snap(b: PackedByteArray) -> void:
	if mode != "client":
		return
	var ev := Net.unpack_world(world, b)
	# ara degerleme: o an gosterilen konumdan yeni konuma yumusak gecis
	var nxt := _positions()
	var cur := ip_next
	if ip_prev.size() > 0 and ip_next.size() > 0:
		var k := clampf(ip_t / ip_dt, 0.0, 1.0)
		cur = []
		for i in ip_prev.size():
			cur.append(lerpf(ip_prev[i], ip_next[i], k))
	if ip_t > 0.0:
		ip_dt = lerpf(ip_dt, clampf(ip_t, 1.0 / 120.0, 0.1), 0.2)
	ip_prev = cur if cur.size() > 0 else nxt
	ip_next = nxt
	ip_t = 0.0
	_apply_positions(ip_prev)
	var evs: Array = []
	for e in ev:
		var es := String(e)
		if es.begins_with("_shake:"):
			shake = maxf(shake, float(es.substr(7)))
		else:
			evs.append(es)
	_process_events(evs)


func _positions() -> Array:
	var w := world
	return [w.players[0].x, w.players[0].y, w.players[1].x, w.players[1].y, w.ball.x, w.ball.y]


func _apply_positions(a: Array) -> void:
	if a.size() < 6:
		return
	world.players[0].x = a[0]
	world.players[0].y = a[1]
	world.players[1].x = a[2]
	world.players[1].y = a[3]
	world.ball.x = a[4]
	world.ball.y = a[5]


func _on_net_msg(d: Dictionary) -> void:
	match d.get("t", ""):
		"again":
			if mode == "host":
				_online_rematch()
		"start":
			Game.chars = [Net.safe_char(d.get("c0")), Net.safe_char(d.get("c1"))]
			Game.duration = Net.safe_dur(d.get("dur"))
			Game.stadium = Net.safe_idx(d.get("stad"), Game.STADIUM_NAMES.size())
			Game.weather_now = str(d.get("wx", "clear"))
			Game.go("res://scenes/match.tscn")


func _on_net_left(reason: String) -> void:
	if net_lost:
		return
	net_lost = true
	banner = [reason.to_upper(), 2.5, Color8(255, 120, 110), "Ana menüye dönülüyor"]
	await get_tree().create_timer(2.2).timeout
	Net.stop()
	Game.go("res://scenes/menu.tscn")


func _online_rematch() -> void:
	Net.send({"t": "start", "c0": Game.chars[0], "c1": Game.chars[1], "dur": Game.duration, "stad": Game.stadium, "wx": Game.weather_now})
	Game.go("res://scenes/match.tscn")


# ---------------------------------------------------------------- yardimci (cizim icin)
func label_for(i: int) -> String:
	if mode == "local2":
		return "P%d" % (i + 1)
	return "SEN" if i == me else ""


func hud_tag(i: int) -> String:
	if mode == "local2":
		return "P%d" % (i + 1)
	if mode == "bot" or mode == "cup":
		return "SEN" if i == 0 else "CPU"
	return "SEN" if i == me else "RAKİP"


func is_local(i: int) -> bool:
	return mode == "local2" or i == me


func super_hint(_i: int) -> String:
	return "DOKUN" if touch_on else "R / ↓ ↓"


# ---------------------------------------------------------------- girdi
func _on_touch_pressed(a: String) -> void:
	match a:
		"k":
			press["k"] = true
		"d":
			press["f"] = true
		"s":
			press["s"] = true
		"o":
			press["o"] = true
		"p":
			_toggle_pause()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.physical_keycode
		if paused:
			if kc == KEY_ESCAPE or kc == KEY_SPACE or kc == KEY_ENTER:
				_toggle_pause()
			elif kc == KEY_Q:
				_restart()
			elif kc == KEY_M:
				_to_menu()
			return
		if world.phase == "over" and over_t > 1.2:
			if kc == KEY_ENTER or kc == KEY_SPACE:
				if mode == "cup":
					_cup_continue()
				else:
					_restart()
			return
		match kc:
			KEY_ESCAPE, KEY_P:
				_toggle_pause()
			KEY_SPACE, KEY_K:
				press["k"] = true
			KEY_R:
				press["s"] = true
			KEY_E, KEY_CTRL:
				press["o"] = true
			KEY_Q, KEY_F:
				press["f"] = true
			KEY_S, KEY_DOWN:
				if t - last_down < 0.35:
					press["s"] = true
					last_down = -9.0
				else:
					last_down = t
	elif (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		var pos: Vector2 = overlay.get_global_transform_with_canvas().affine_inverse() * event.position
		if paused:
			if touchc.editing:
				return
			var items := _pause_items()
			for i in items.size():
				if _vbtn_rect(i, items.size()).has_point(pos):
					_pause_action(items[i][0])
		elif world.phase == "over" and over_t > 1.2:
			if mode == "cup":
				if _btn_rect(0, 1).has_point(pos):
					_cup_continue()
			elif _btn_rect(0, 2).has_point(pos):
				_restart()
			elif _btn_rect(1, 2).has_point(pos):
				_to_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if touchc.editing:
			touchc._edit_action("save")
		else:
			_toggle_pause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and touch_on and world != null and world.phase == "play":
		if not paused:
			_toggle_pause()


func _pause_items() -> Array:
	var a := [["resume", "DEVAM", Color8(40, 160, 80)], ["restart", "YENİDEN BAŞLA", Color8(200, 120, 30)]]
	if online:
		a = [["resume", "DEVAM", Color8(40, 160, 80)]]
	if touch_on:
		a.append(["edit", "TUŞ DÜZENİ", Color8(50, 90, 190)])
	a.append(["menu", "MAÇTAN ÇIK" if online else "ANA MENÜ", Color8(200, 70, 60)])
	return a


func _pause_action(k: String) -> void:
	match k:
		"resume":
			_toggle_pause()
		"restart":
			_restart()
		"edit":
			touchc.start_edit()
		"menu":
			_to_menu()


func _cup_continue() -> void:
	sfx.play("click")
	Game.go("res://scenes/cup.tscn")


func _to_menu() -> void:
	sfx.play("click")
	if online:
		net_lost = true
		Net.stop()
	Game.go("res://scenes/menu.tscn")


## Duraklatma menusu: dikey dugmeler
func _vbtn_rect(i: int, n: int) -> Rect2:
	var vp := get_viewport_rect().size
	var w := 560.0
	var h := 92.0
	var gap := 22.0
	var top := vp.y * 0.56 - (n * h + (n - 1) * gap) / 2.0 + 60.0
	return Rect2(vp.x / 2.0 - w / 2.0, top + i * (h + gap), w, h)


func _toggle_pause() -> void:
	if touchc.editing:
		return
	paused = not paused
	touchc.release_all()
	sfx.play("click")


func _restart() -> void:
	if online:
		if mode == "host":
			_online_rematch()
		else:
			Net.send({"t": "again"})
			banner = ["RÖVANŞ İSTENDİ", 1.5, GOLD, "Rakip onaylayınca başlar"]
		return
	Game.start_match()


func _held() -> Dictionary:
	var h := {
		"l": Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT),
		"r": Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT),
		"j": Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP),
		"k": Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_K),
		"d": Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN),
	}
	if touch_on:
		var th: Dictionary = touchc.held()
		for k in th:
			h[k] = true
		if th.has("d"):
			h["d"] = true
	return h


# ---------------------------------------------------------------- dongu
var bot0: SimBot = null


## Cizimden hemen once konumlari iki fizik adimi arasina tasir; dondurdugu dizi _view_end ile geri yazilir.
func view_begin() -> Array:
	var cur := _positions()
	cur.append(world.ball.ang)
	if mode == "client" or paused or prev_pos.size() != cur.size():
		return []
	var f := Engine.get_physics_interpolation_fraction()
	var out := []
	for i in 3:
		var a := Vector2(prev_pos[i * 2], prev_pos[i * 2 + 1])
		var c := Vector2(cur[i * 2], cur[i * 2 + 1])
		var v := c if a.distance_to(c) > 60.0 else a.lerp(c, f)   # isinlanma/santra: ara deger yok
		out.append_array([v.x, v.y])
	_apply_positions(out)
	world.ball.ang = lerpf(prev_pos[6], cur[6], f)
	return cur


func view_end(saved: Array) -> void:
	if saved.is_empty():
		return
	_apply_positions(saved)
	world.ball.ang = saved[6]


func _physics_process(dt: float) -> void:
	prev_pos = _positions()
	prev_pos.append(world.ball.ang)
	if online:
		_net_physics(dt)
		return
	if paused:
		return
	t += dt
	if world.phase == "over":
		over_t += dt
	var h := _held()
	if press["f"]:
		press["k"] = true
		lob_until = t + 0.25
	if t < lob_until:
		h["d"] = true
	if bot0 != null:
		var a0 := bot0.think(world, dt)
		world.apply_input(0, a0[0], a0[1], a0[2], a0[3], a0[4], null, bot0.shoulder, bot0.lob, dt)
	else:
		world.apply_input(me, h["l"], h["r"], h["j"], press["k"], press["s"], null, press["o"], h["d"], dt)
	for k in press:
		press[k] = false
	var a := bot.think(world, dt)
	world.apply_input(1, a[0], a[1], a[2], a[3], a[4], null, bot.shoulder, bot.lob, dt)
	if hit_stop > 0.0:
		hit_stop -= dt          # girdi alinir, dunya bir an durur: vurus "oturur"
	else:
		world.step(dt)
	_process_events(world.take_events())
	shake = maxf(shake, world.take_shake())
	_update_fx(dt)


## Ag maci: host simulasyonu yurutur, istemci sadece girdi yollar ve durumu cizer.
func _net_physics(dt: float) -> void:
	t += dt
	if world.phase == "over":
		over_t += dt
	var h := _held() if not paused else {"l": false, "r": false, "j": false, "k": false, "d": false}
	if press["f"]:
		press["k"] = true
		lob_until = t + 0.25
	if t < lob_until:
		h["d"] = true
	if mode == "host":
		world.apply_input(0, h["l"], h["r"], h["j"], press["k"], press["s"], null, press["o"], h["d"], dt)
		# istemci girdisi: basmalar sayacla gelir (kayip pakette basma kaybolmasin)
		var kp: bool = int(rin[5]) > rcnt[0]
		var sp: bool = int(rin[6]) > rcnt[1]
		var op: bool = int(rin[7]) > rcnt[2]
		var fp: bool = int(rin[8]) > rcnt[3]
		rcnt = [int(rin[5]), int(rin[6]), int(rin[7]), int(rin[8])]
		world.apply_input(1, rin[0], rin[1], rin[2], kp or fp, sp, null, op, rin[4] or fp, dt)
		world.step(dt)
		var ev := world.take_events()
		_process_events(ev)
		var sh := world.take_shake()
		shake = maxf(shake, sh)
		net_ev.append_array(ev)
		if sh > 0.0:
			net_ev.append("_shake:%.3f" % sh)
		net_tick += 1
		if net_tick % 2 == 0:
			Net.send_snap(Net.pack_world(world, net_ev))
			net_ev = []
	else:
		if press["k"]:
			mycnt[0] += 1
		if press["s"]:
			mycnt[1] += 1
		if press["o"]:
			mycnt[2] += 1
		if press["f"]:
			mycnt[3] += 1
		Net.send_input([h["l"], h["r"], h["j"], h["k"], h["d"], mycnt[0], mycnt[1], mycnt[2], mycnt[3]])
		ip_t += dt
		if ip_prev.size() > 0 and ip_next.size() > 0:
			var k := clampf(ip_t / ip_dt, 0.0, 1.0)
			var cur := []
			for i in ip_prev.size():
				cur.append(lerpf(ip_prev[i], ip_next[i], k))
			_apply_positions(cur)
	for k2 in press:
		press[k2] = false
	_update_fx(dt)


func _process(_d: float) -> void:
	hud.visible = not touchc.editing
	_layout()
	overlay.queue_redraw()


func _layout() -> void:
	var vp := get_viewport_rect().size
	var strip := 190.0 if touch_on else 0.0
	var s := maxf(vp.x / K.W, vp.y / K.H)
	if not touch_on:
		s = minf(vp.x / K.W, vp.y / K.H)
	var ox := (vp.x - K.W * s) / 2.0
	var oy := (vp.y - K.H * s) / 2.0
	if touch_on:
		# zemin cizgisi kontrol seridinin hemen ustunde dursun
		oy = vp.y - strip - (K.GROUND + 4.0) * s
		oy = clampf(oy, vp.y - K.H * s - strip, 0.0)
	var sh := Vector2.ZERO
	if shake > 0.0:
		var mm := 10.0 * minf(1.0, shake * 2.5) * s
		sh = Vector2(rng.randf_range(-mm, mm), rng.randf_range(-mm, mm))
	field.position = Vector2(ox, oy) + sh
	field.scale = Vector2(s, s)


# ---------------------------------------------------------------- efektler
func _burst(pos: Vector2, n: int, colors: Array, speed: float = 300.0, life: float = 0.6, size: float = 5.0, g: float = 600.0, kind: String = "dot") -> void:
	for i in n:
		var a := rng.randf_range(0, TAU)
		var sp := rng.randf_range(0.3, 1.0) * speed
		parts.append({"p": pos, "v": Vector2(cos(a), sin(a) - 0.3) * sp, "life": life * rng.randf_range(0.6, 1.0),
			"max": life, "col": colors[rng.randi_range(0, colors.size() - 1)], "size": size * rng.randf_range(0.6, 1.2),
			"g": g, "kind": kind, "rot": rng.randf_range(0, TAU), "vr": rng.randf_range(-8, 8)})


func _ring(pos: Vector2, r: float, col: Color, life: float = 0.3) -> void:
	parts.append({"p": pos, "v": Vector2.ZERO, "life": life, "max": life, "col": col, "size": r, "g": 0.0, "kind": "ring", "rot": 0.0, "vr": 0.0})


func _say(txt: String, col: Color, x: float = K.W / 2.0, y: float = 240.0, dur: float = 1.6) -> void:
	floaters.append([txt, x, y, dur, col])


func _process_events(ev: Array) -> void:
	var b := world.ball
	for e in ev:
		var parts_e: PackedStringArray = String(e).split(":")
		var name := parts_e[0]
		if (name.begins_with("super_") or name in ["spirit", "bolt", "quake"]) and parts_e.size() > 1 and int(parts_e[1]) == me:
			my_supers += 1
		match name:
			"kick":
				sfx.play("kick")
				_burst(Vector2(b.x, b.y), 8, [Color.WHITE, Color8(255, 240, 200)], 260.0, 0.3, 4.0, 300.0)
				_ring(Vector2(b.x, b.y), 30.0, Color(1, 1, 1, 0.8), 0.22)
			"kick_hard":
				sfx.play("kick", 3.0, 0.85)
				shake = maxf(shake, 0.15)
				if b.x < 330.0 or b.x > K.W - 330.0:
					field.crowd.kick(0.45)
			"head":
				sfx.play("head")
				_ring(Vector2(b.x, b.y), 34.0, Color(1, 1, 1, 0.9), 0.25)
			"bounce":
				sfx.play("bounce", -6.0)
			"jump", "jump2":
				sfx.play("jump", -8.0)
			"land":
				sfx.play("land", -6.0)
				for p: SimPlayer in world.players:
					if p.on_ground:
						_burst(Vector2(p.x, K.GROUND), 6, [Color8(210, 200, 170)], 120.0, 0.4, 5.0, 80.0)
			"swing":
				sfx.play("swing", -10.0)
			"post":
				sfx.play("post")
				Game.vibrate(40)
				_say("DİREK!", Color.WHITE, b.x, b.y - 60.0, 1.0)
				field.crowd.kick(0.5)
			"whistle":
				sfx.play("whistle")
				ref_pose = ["whistle", 1.0]
				if world.phase == "play":
					banner = ["BAŞLA!", 0.9, GOLD, ""]
			"pu_spawn":
				sfx.play("pu_spawn")
			"pu":
				sfx.play("pu")
				_say(PU_TEXT.get(parts_e[1], ""), GOLD, b.x, b.y - 50.0, 1.4)
				field.crowd.kick(0.6)
			"freeze":
				sfx.play("freeze")
				field.crowd.kick(0.6)
			"shield":
				sfx.play("shield")
				if parts_e.size() > 1:
					var sx := K.GOAL_D + 26.0 if parts_e[1] == "0" else K.W - K.GOAL_D - 26.0
					add_fx("x_star.png", Vector2(sx, b.y), 170.0, 0.3, "pop")
			"armed":
				sfx.play("armed")
			"super_fire", "super_ice", "super_wind", "super_shadow", "super_arrow":
				sfx.play("super_fire" if name in ["super_fire", "super_arrow"] else "super_ice", 0.0, {"super_wind": 1.25, "super_shadow": 0.7, "super_arrow": 1.35}.get(name, 1.0))
				Game.vibrate(70)
				shake = maxf(shake, 0.25)
				hit_stop = 0.09
				field.crowd.kick(0.8)
				var si := int(parts_e[1])
				var sp0: SimPlayer = world.players[si]
				var pk := name.substr(6)
				_say(K.POWERS[pk][0] + "!", K.POWERS[pk][1], sp0.x, sp0.y - 220.0, 1.4)
				add_fx("x_star.png", Vector2(b.x, b.y), 135.0, 0.2, "pop")
				if pk == "fire" or pk == "ice":
					add_fx("x_slash_%s.png" % ("fire" if pk == "fire" else "wind"), Vector2(sp0.x + sp0.dir * 55.0, sp0.y - 70.0), 165.0, 0.28, "slash", sp0.dir < 0)
				elif pk == "wind":
					add_fx("x_tornado.png", Vector2(sp0.x - sp0.dir * 10.0, sp0.y - 90.0), 170.0, 0.55, "spin")
				elif pk == "shadow":
					add_fx("x_smoke.png", Vector2(sp0.x - sp0.dir * 30.0, sp0.y - 60.0), 150.0, 0.5, "rise")
			"wind_hit":
				sfx.play("fire_hit", 0.0, 1.3)
				field.crowd.kick(0.7)
				var wp: SimPlayer = world.players[int(parts_e[1])]
				add_fx("x_tornado.png", Vector2(wp.x, wp.y - 90.0), 230.0, 0.7, "spin")
			"arrow_hit":
				sfx.play("fire_hit", 0.0, 1.5)
				field.crowd.kick(0.7)
				_burst(Vector2(b.x, b.y), 18, [Color8(120, 245, 120), Color8(220, 255, 180)], 420.0, 0.5, 6.0)
				add_fx("x_star.png", Vector2(b.x, b.y), 180.0, 0.25, "pop")
			"fire_hit":
				sfx.play("fire_hit")
				field.crowd.kick(0.7)
				_burst(Vector2(b.x, b.y), 18, [Color8(255, 140, 40), Color8(255, 220, 90)], 380.0, 0.5, 6.0)
				add_fx("x_ringburst.png", Vector2(b.x, b.y), 210.0, 0.4, "pop")
				hit_stop = 0.07
			"block":
				sfx.play("block")
				_say("KURTARIŞ!", Color8(120, 230, 255), b.x, b.y - 60.0, 1.2)
				hit_stop = 0.08
				Game.vibrate(60)
				add_fx("x_star.png", Vector2(b.x, b.y), 200.0, 0.3, "pop")
				field.crowd.kick(0.75)
			"pop":
				sfx.play("pop")
			"bump", "trip":
				sfx.play("block", -4.0)
				if name == "trip":
					ref_pose = ["card", 1.8]
			"spirit", "bolt", "quake":
				sfx.play("armed")
				var idx := int(parts_e[1])
				var pw: String = world.players[idx].stats["power"]
				_say(K.POWERS[pw][0] + "!", K.POWERS[pw][1], world.players[idx].x, world.players[idx].y - 220.0, 1.4)
				var ap: SimPlayer = world.players[idx]
				if name == "quake":
					shake = 0.6
					Game.vibrate(120)
					add_fx("x_quake.png", Vector2(ap.x, K.GROUND - 34.0), 300.0, 0.6, "ground")
					var qo: SimPlayer = world.players[1 - idx]
					add_fx("x_quake.png", Vector2(qo.x, K.GROUND - 26.0), 200.0, 0.6, "ground")
				elif name == "bolt":
					shake = maxf(shake, 0.3)
					goal_flash = 0.16
					Game.vibrate(80)
					add_fx("x_smoke.png", Vector2(float(parts_e[2]), K.GROUND - 70.0), 130.0, 0.4, "rise")
					add_fx("x_bolt.png", Vector2(ap.x, K.GROUND - 190.0), 230.0, 0.42, "bolt")
			"wind":
				_say("RÜZGAR DÖNDÜ!", Color8(170, 220, 255), K.W / 2.0, 200.0, 1.4)
			"net":
				ripple = [int(parts_e[1]), float(parts_e[2]), 0.0]
			"goal":
				_on_goal(parts_e)
			"golden":
				sfx.play("golden")
				banner = ["ALTIN GOL!", 1.6, GOLD, "İLK GOLÜ ATAN KAZANIR"]
				field.crowd.kick(0.8)
			"pens":
				banner = ["PENALTILAR!", 1.6, GOLD, ""]
				sfx.play("golden")
				field.crowd.kick(0.8)
			"pen_lock":
				sfx.play("click")
			"pen_kick":
				sfx.play("kick")
				field.crowd.kick(0.7)
			"pen_goal":
				var who := int(parts_e[1])
				sfx.play("goal")
				sfx.play("cheer", -2.0)
				banner = ["GOL!", 1.2, P_COLORS[who], ""]
				field.crowd.kick(1.0, who)
				Game.vibrate(120 if who == me else 40)
			"pen_save":
				var who2 := int(parts_e[1])
				sfx.play("block")
				sfx.play("ooh", -4.0)
				banner = ["KURTARDI!", 1.2, Color8(120, 220, 255), ""]
				field.crowd.kick(1.0, 1 - who2)
			"pen_miss":
				var who3 := int(parts_e[1])
				sfx.play("ooh")
				banner = ["KAÇTI!", 1.2, Color8(255, 120, 110), ""]
				field.crowd.kick(1.0, 1 - who3)
			"end":
				sfx.play("end")
				over_t = 0.0
				_give_reward()
				field.crowd.kick(1.0, world.winner)


var rewarded := false
var my_supers := 0


func _give_reward() -> void:
	if rewarded or mode == "local2":
		return
	rewarded = true
	var res := 0 if world.winner == 2 else (1 if world.winner == me else -1)
	Game.add_result(res, int(world.score[me]))
	var won := 1 if res == 1 else 0
	var st: Dictionary = world.stats
	Game.count_match({"matches": 1, "wins": won, "goals": world.score[me], "heads": st["heads"][me], "saves": st["saves"][me],
		"shots": st["shots"][me], "supers": my_supers,
		"hard_wins": won if mode in ["bot", "cup"] and Game.m_level() == 2 else 0,
		"big_wins": won if world.score[me] - world.score[1 - me] >= 2 else 0})
	if mode == "cup":
		Game.cup_result = world.winner == me


## Golu ben attiysam carsida secili gol efekti, rakip attiysa klasik konfeti
func _goal_fx(who: int, gx: float) -> void:
	var p := Vector2(gx, world.ball.y)
	match Game.equip["goal"] if who == me else "burst":
		"blast":
			add_fx("x_blast.png", Vector2(gx, K.GROUND - 90.0), 330.0, 0.9, "ground")
		"bolt":
			for k in 3:
				add_fx("x_bolt.png", Vector2(gx + (k - 1) * 90.0, K.GROUND - 190.0), 230.0, 0.5 + 0.25 * k, "bolt")
		"tornado":
			add_fx("x_tornado.png", Vector2(gx, K.GROUND - 150.0), 300.0, 1.3, "spin")
		"smoke":
			for k in 3:
				add_fx("x_smoke.png", Vector2(gx + (k - 1) * 70.0, K.GROUND - 80.0 - 40.0 * k), 220.0, 0.9 + 0.2 * k, "rise")
		"fireworks":
			for k in 5:
				add_fx("fx_fw_%s.png" % ["gold", "red", "blue"][k % 3], Vector2(K.W * (0.2 + 0.15 * k), rng.randf_range(230.0, 380.0)), 230.0, 0.7 + 0.25 * k, "pop")
		_:
			add_fx("x_ringburst.png", p, 330.0, 0.6, "pop")


func _on_goal(pe: PackedStringArray) -> void:
	var who := int(pe[1])
	var kind := pe[2]
	var sp := int(pe[3])
	var own := int(pe[4]) == 1
	sfx.play("goal")
	sfx.play("cheer", -2.0)
	Game.vibrate(180 if who == me else 60)
	field.crowd.kick(1.0, who)
	ref_pose = ["point", 2.2]
	goal_flash = 0.35
	var key := "any"
	if own:
		key = "own"
	elif GOAL_LINES.has(kind):
		key = kind
	elif sp > 1000:
		key = "hard"
	var lines: Array = GOAL_LINES[key]
	var line: String = lines[rng.randi_range(0, lines.size() - 1)]
	banner = ["GOOOL!", 2.2, P_COLORS[who], line]
	var gx := K.GOAL_D if who == 1 else K.W - K.GOAL_D
	_goal_fx(who, gx)
	for k in 4:
		_burst(Vector2(gx, K.GOAL_TOP + 60.0 * k), 22, [GOLD, Color.WHITE, P_COLORS[who], Color8(255, 120, 90)], 520.0, 1.4, 7.0, 500.0, "conf")


## Resimli efekt ekle (field_view cizer). kind: pop, slash, spin, rise, ground, bolt
func add_fx(tex: String, p: Vector2, size: float, life: float, kind: String, flip: bool = false) -> void:
	fxs.append({"tex": tex, "p": p, "size": size, "life": life, "max": life, "kind": kind, "flip": flip})


func _update_fx(dt: float) -> void:
	for q in fxs:
		q["life"] -= dt
	fxs = fxs.filter(func(q): return q["life"] > 0.0)
	# taraftar sesi heyecanla yukselir
	sfx.set_excite(field.crowd.excite)
	shake = maxf(0.0, shake - dt)
	goal_flash = maxf(0.0, goal_flash - dt)
	if ripple != null:
		ripple[2] += dt
		if ripple[2] > 1.2:
			ripple = null
	for q in parts:
		q["v"].y += q["g"] * dt
		q["p"] += q["v"] * dt
		q["life"] -= dt
		q["rot"] += q["vr"] * dt
		if q["kind"] == "conf":
			q["v"] *= pow(0.2, dt)
	parts = parts.filter(func(q): return q["life"] > 0.0)
	for f in floaters:
		f[2] -= 40.0 * dt
		f[3] -= dt
	floaters = floaters.filter(func(f): return f[3] > 0.0)
	if banner != null:
		banner[1] -= dt
		if banner[1] <= 0.0:
			banner = null
	# top izi: son konumlar (carsida secilen renk)
	if Game.equip["trail"] != "none" and not paused:
		var bp := Vector2(world.ball.x, world.ball.y)
		if ball_trail.size() > 0 and ball_trail[0].distance_to(bp) > 120.0:
			ball_trail.clear()
		ball_trail.push_front(bp)
		if ball_trail.size() > 34:
			ball_trail.pop_back()
	# hakem topu uzaktan takip eder
	var tx := K.W / 2.0 + 60.0 if world.phase == "ready" else clampf(world.ball.x, 160.0, K.W - 160.0)
	ref_x += (tx - ref_x) * minf(1.0, dt * 1.2)
	ref_pose[1] -= dt
	# inis/sicrama ezilmesi
	for i in 2:
		var p: SimPlayer = world.players[i]
		var ps: Dictionary = pstate[i]
		ps["sq"] = maxf(0.0, ps["sq"] - dt)
		ps["st"] = maxf(0.0, ps["st"] - dt)
		if ps["air"] and p.on_ground:
			ps["sq"] = 0.16
		elif not ps["air"] and not p.on_ground and p.vy < -200.0:
			ps["st"] = 0.16
		ps["air"] = not p.on_ground


# ---------------------------------------------------------------- ust katman (ekran biriminde)
func _btn_rect(i: int, n: int) -> Rect2:
	var vp := get_viewport_rect().size
	var w := 420.0
	var h := 96.0
	var gap := 40.0
	var total := n * w + (n - 1) * gap
	var x := vp.x / 2.0 - total / 2.0 + i * (w + gap)
	return Rect2(x, vp.y * 0.74, w, h)


func _button(ci: CanvasItem, r: Rect2, label: String, col: Color) -> void:
	R.panel(ci, r.grow(4), Color(0, 0, 0, 0.5), 30)
	R.panel(ci, r, col, 26, Color(1, 1, 1, 0.9), 3)
	ci.draw_rect(Rect2(r.position + Vector2(16, 8), Vector2(r.size.x - 32, 14)), Color(1, 1, 1, 0.18))
	R.text(ci, label, 40, r.get_center(), Color.WHITE, 5)


## Top ekranin ustune ciktiginda nerede oldugunu gosteren ok (telefonda sahanin ustu kesiktir)
func _draw_ball_marker(ci: CanvasItem, fx: Transform2D, s: float) -> void:
	if not world.phase in ["play", "golden", "goal"]:
		return
	var p: Vector2 = fx * Vector2(world.ball.x, world.ball.y)
	var top := 100.0 * s
	if p.y > -K.BALL_R * 0.4 * field.scale.y:
		return
	var vp := get_viewport_rect().size
	# skor tabelasinin altinda kalmasin: ortadaysa tabelanin altina in
	var y := top + 40.0 * s if absf(p.x - vp.x / 2.0) < 380.0 * s else 100.0 * s
	var x := clampf(p.x, 40.0 * s, vp.x - 40.0 * s)
	var far := clampf(-p.y / (260.0 * s), 0.0, 1.0)
	var r := lerpf(24.0, 16.0, far) * s
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 11 * s, y - r - 3 * s), Vector2(x + 11 * s, y - r - 3 * s), Vector2(x, y - r - 17 * s)]), GOLD)
	ci.draw_circle(Vector2(x, y), r + 3.0 * s, Color(0.04, 0.05, 0.12, 0.85))
	ci.draw_arc(Vector2(x, y), r + 3.0 * s, 0, TAU, 40, GOLD, 2.5 * s, true)
	ci.draw_texture_rect(R.tex(Game.item("ball", Game.equip["ball"])[3]), Rect2(x - r, y - r, r * 2.0, r * 2.0), false)


func _draw_overlay() -> void:
	if touchc.editing:
		return
	var ci: CanvasItem = overlay
	var vp := get_viewport_rect().size
	var s := vp.y / 720.0
	var cx := vp.x / 2.0
	# saha -> ekran donusumu (yuzen yazilar icin)
	var fx: Transform2D = field.get_transform()
	_draw_ball_marker(ci, fx, s)
	if goal_flash > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, vp), Color(1, 1, 0.85, 0.35 * goal_flash / 0.35))
	for f in floaters:
		var p: Vector2 = fx * Vector2(f[1], f[2])
		var a := clampf(f[3] * 2.0, 0.0, 1.0)
		var c: Color = f[4]
		c.a = a
		R.text(ci, f[0], int(30 * s / 1.5 * 1.0), p, c, 4, HORIZONTAL_ALIGNMENT_CENTER, true, Color(0.04, 0.05, 0.12, a))
	# geri sayim
	if world.phase == "ready" and t > intro:
		var n := ceili(world.phase_t)
		if n >= 1 and n <= 3:
			var k: float = world.phase_t - floor(world.phase_t)
			R.text(ci, str(n), int(150 * s / 1.5 * (0.8 + 0.4 * k)), Vector2(cx, vp.y * 0.36), Color.WHITE, 10)
	if banner != null:
		var life: float = banner[1]
		var k2 := clampf(life * 3.0, 0.0, 1.0)
		var pop := 1.0 + 0.4 * maxf(0.0, (life - (banner[1])) )
		var big := 120 if banner[0] == "GOOOL!" else 80
		var c2: Color = banner[2]
		c2.a = k2
		R.text(ci, banner[0], int(big * s / 1.5), Vector2(cx, vp.y * 0.3), c2, 10, HORIZONTAL_ALIGNMENT_CENTER, true, Color(0.04, 0.05, 0.12, k2))
		if banner[3] != "":
			var lw := R.text_width(banner[3], int(32 * s / 1.5)) + 60.0
			R.panel(ci, Rect2(cx - lw / 2.0, vp.y * 0.39, lw, 56 * s / 1.5), Color(0.04, 0.05, 0.14, 0.8 * k2), 20, Color(c2.r, c2.g, c2.b, k2), 3)
			R.text(ci, banner[3], int(32 * s / 1.5), Vector2(cx, vp.y * 0.39 + 28 * s / 1.5), Color(1, 1, 1, k2), 4)
	if t < intro:
		_draw_intro(ci, vp)
	if world.phase == "over":
		_draw_over(ci, vp)
	if paused and not touchc.editing:
		ci.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.03, 0.08, 0.72))
		var items := _pause_items()
		R.text(ci, "DURAKLATILDI", 96, Vector2(cx, _vbtn_rect(0, items.size()).position.y - 90.0), GOLD, 8)
		for i in items.size():
			_button(ci, _vbtn_rect(i, items.size()), items[i][1], items[i][2])


func _draw_intro(ci: CanvasItem, vp: Vector2) -> void:
	var fade := clampf((intro - t) / 0.35, 0.0, 1.0)
	var bg := R.tex("vs_bg.jpg")
	var s := vp.y / 720.0
	var sc := maxf(vp.x / bg.get_width(), vp.y / bg.get_height())
	var bsz := Vector2(bg.get_width(), bg.get_height()) * sc
	ci.draw_texture_rect(bg, Rect2((vp - bsz) / 2.0, bsz), false, Color(1, 1, 1, fade))
	if fade < 1.0:
		return
	var k := minf(1.0, t / 0.45)
	var ease := 1.0 - pow(1.0 - k, 3.0)
	var tags := ["SEN", "BİLGİSAYAR"] if mode in ["bot", "cup"] else ["SEN", "RAKİP"]
	for side in 2:
		var c: int = world.players[side].char
		var hh := 300.0 * s
		var d := -1.0 if side == 0 else 1.0
		var x := vp.x / 2.0 + d * 330.0 * s + d * 520.0 * s * (1.0 - ease)
		var bob := sin(t * 3.0 + side) * 3.0 * s
		R.glow(ci, Vector2(x, 440 * s), 200 * s, Color(0.16, 0.27, 0.55, 0.6) if side == 0 else Color(0.55, 0.16, 0.16, 0.6))
		Rig.draw_show(ci, c, "idle", t + side, Vector2(x, 560 * s + bob), hh, side == 1)
		var plate := Rect2(x - 150 * s, 573 * s, 300 * s, 54 * s)
		R.panel(ci, plate, Color8(14, 18, 40), 20 * s, P_COLORS[side], 3 * s)
		R.text(ci, K.DISPLAY_NAMES[c], int(30 * s), plate.get_center(), Color.WHITE, int(3 * s))
		var cw := (150.0 if tags[side].length() > 4 else 90.0) * s
		var chip := Rect2(x - cw / 2.0, 632 * s, cw, 28 * s)
		R.panel(ci, chip, P_COLORS[side], 12 * s)
		R.text(ci, tags[side], int(16 * s), chip.get_center(), Color.WHITE, 2, HORIZONTAL_ALIGNMENT_CENTER, false)
		var pw: String = world.players[side].stats["power"]
		R.text(ci, K.POWERS[pw][0], int(18 * s), Vector2(x, 684 * s), K.POWERS[pw][1], 3)
	var kv := clampf((t - 0.35) / 0.3, 0.0, 1.0)
	if kv > 0.0:
		var em := R.tex("vs_emblem.png")
		var sc2 := (1.0 + 1.6 * pow(1.0 - kv, 2.0) + 0.04 * sin(t * 6.0)) * 250.0 * s
		var eh := em.get_height() * sc2 / em.get_width()
		R.glow(ci, Vector2(vp.x / 2.0, 330 * s), 160 * s, Color(0.35, 0.27, 0.08, 0.8))
		ci.draw_texture_rect(em, Rect2(vp.x / 2.0 - sc2 / 2.0, 330 * s - eh / 2.0, sc2, eh), false)
	R.text(ci, "RAKİP HAZIR", int(34 * s), Vector2(vp.x / 2.0, 70 * s), Color.WHITE, 5)


func _draw_over(ci: CanvasItem, vp: Vector2) -> void:
	var k := clampf(over_t / 0.5, 0.0, 1.0)
	ci.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.03, 0.08, 0.6 * k))
	if k < 1.0:
		return
	var cx := vp.x / 2.0
	var s := vp.y / 720.0
	var res := ""
	var col := GOLD
	if world.winner == 2:
		res = "BERABERE"
		col = Color.WHITE
	elif world.winner == me:
		res = "KAZANDIN!"
	else:
		res = "KAYBETTİN"
		col = Color8(255, 110, 100)
	R.text(ci, res, int(84 * s), Vector2(cx, 150 * s), col, 8)
	R.text(ci, "%d  -  %d" % [world.score[0], world.score[1]], int(64 * s), Vector2(cx, 240 * s), Color.WHITE, 6)
	var st := world.stats
	var rows := [["ŞUT", st["shots"]], ["KAFA", st["heads"]], ["KURTARIŞ", st["saves"]], ["EN HIZLI ŞUT", st["fast"]]]
	var panel := Rect2(cx - 330 * s, 290 * s, 660 * s, 150 * s)
	R.panel(ci, panel, Color(0.06, 0.08, 0.18, 0.92), 18 * s, GOLD, 2)
	for i in rows.size():
		var y := panel.position.y + (24 + i * 34) * s
		R.text(ci, str(rows[i][1][0]), int(24 * s), Vector2(cx - 220 * s, y), P_COLORS[0], 3)
		R.text(ci, rows[i][0], int(22 * s), Vector2(cx, y), Color(0.85, 0.9, 1.0), 3, HORIZONTAL_ALIGNMENT_CENTER, false)
		R.text(ci, str(rows[i][1][1]), int(24 * s), Vector2(cx + 220 * s, y), P_COLORS[1], 3)
	var rw: Dictionary = Game.last_reward if rewarded else {}
	if rw.size() > 0 and over_t > 0.7:
		var ry := 478.0 * s
		var pop := 1.0 + 0.25 * maxf(0.0, 1.0 - (over_t - 0.7) * 4.0)
		var line := "+%d ALTIN     +%d XP" % [rw["coins"], rw["xp"]]
		R.text(ci, line, int(30 * s * pop), Vector2(cx, ry), Color8(255, 220, 110), 4)
		if rw.get("level_up", false):
			R.text(ci, "SEVİYE ATLADIN!  SEVİYE %d" % rw["level"], int(24 * s), Vector2(cx, ry + 36 * s), Color8(120, 255, 160), 3)
	if over_t > 1.2:
		if mode == "cup":
			_button(ci, _btn_rect(0, 1), "DEVAM", Color8(40, 160, 80))
		else:
			_button(ci, _btn_rect(0, 2), "RÖVANŞ", Color8(40, 160, 80))
			_button(ci, _btn_rect(1, 2), "ANA MENÜ", Color8(60, 80, 150))
