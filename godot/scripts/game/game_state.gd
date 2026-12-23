## Global durum: secimler, ayarlar, sahne gecisleri. Ayarlar user://settings.json'da saklanir.
extends Node

const SAVE_PATH := "user://settings.json"
const LEVELS := ["KOLAY", "NORMAL", "ZOR"]
const DURATIONS := [40.0, 60.0, 90.0]
const STADIUM_NAMES := ["ALACAKARANLIK KALESİ", "GÜNDÜZ KALESİ", "GECE KALESİ"]
const WEATHERS := [["clear", "AÇIK HAVA"], ["rain", "YAĞMUR"], ["snow", "KAR"], ["wind", "RÜZGAR"], ["random", "RASTGELE"]]

var chars := [0, 3]
var mode := "bot"
var level := 1
var duration := 40.0
var weather := "clear"      # secilen (random olabilir)
var weather_now := "clear"  # macta kullanilan
var stadium := 0
var opt := {"sfx": true, "crowd": true, "vib": true, "fps": 0}   # fps 0: ekranin en yuksegi
var cache: Array = []       # yukleme ekraninda onceden yuklenen kaynaklar bellekte kalsin

# --- profil (ilerleme, altin) - ileride kozmetik magazasi bunu kullanacak
const PROFILE_PATH := "user://profile.json"
var profile := {"xp": 0, "coins": 0, "matches": 0, "wins": 0, "draws": 0, "losses": 0, "goals": 0, "cups": 0}
# --- carsi (yalniz gorunus, guc vermez): tur -> [id, ad, fiyat, gorsel]
const SHOP := {
	"ball": [["classic", "KLASİK", 0, "ball.png"], ["red", "KIZIL", 150, "skin_red.png"], ["blue", "OKYANUS", 150, "skin_blue.png"],
		["green", "ORMAN", 250, "skin_green.png"], ["night", "KRİSTAL", 500, "skin_night.png"], ["gold", "ALTIN", 1200, "skin_gold.png"]],
	"trail": [["none", "İZ YOK", 0, ""], ["white", "RÜZGAR", 120, ""], ["fire", "ALEV", 300, ""],
		["ice", "BUZ", 300, ""], ["spirit", "RUH", 450, ""], ["rainbow", "GÖKKUŞAĞI", 1000, ""]],
	"goal": [["burst", "KONFETİ", 0, "x_ringburst.png"], ["blast", "PATLAMA", 200, "x_blast.png"], ["bolt", "ŞİMŞEK", 350, "x_bolt.png"],
		["tornado", "KASIRGA", 350, "x_tornado.png"], ["smoke", "GÖLGE", 500, "x_smoke.png"], ["fireworks", "HAVAİ FİŞEK", 900, "fx_fw_gold.png"]],
}
const TRAILS := {"white": Color(1, 1, 1), "fire": Color8(255, 130, 40), "ice": Color8(110, 215, 255), "spirit": Color8(110, 250, 150), "rainbow": Color.WHITE}
var owned := {"ball": ["classic"], "trail": ["none"], "goal": ["burst"]}
var equip := {"ball": "classic", "trail": "none", "goal": "burst"}

# --- gunluk gorevler: [id, metin, hedef, odul, sayac]
const QUESTS := [["m3", "3 maç oyna", 3, 40, "matches"], ["w2", "2 maç kazan", 2, 60, "wins"], ["g6", "6 gol at", 6, 50, "goals"],
	["g12", "12 gol at", 12, 90, "goals"], ["h15", "Topa 15 kez kafa vur", 15, 50, "heads"], ["s4", "4 süper güç kullan", 4, 50, "supers"],
	["k3", "3 kurtarış yap", 3, 50, "saves"], ["sh25", "25 şut çek", 25, 40, "shots"], ["hard", "ZOR rakibi yen", 1, 80, "hard_wins"],
	["diff", "En az 2 farkla kazan", 1, 60, "big_wins"]]
const GIFTS := [25, 35, 50, 65, 80, 100, 200]     # ust uste giris hediyesi (7 gunluk tur)
var daily := {"date": "", "ids": [], "n": {}, "done": [], "gift": false, "streak": 0}

var last_reward := {}       # son macin odulu (mac sonu ekrani gosterir)

# --- kupa yolu
const CUP_STAGES := [   # ad, bot seviyesi, hava, stadyum
	["ÇEYREK FİNAL 1", 0, "clear", 1],
	["ÇEYREK FİNAL 2", 1, "rain", 0],
	["YARI FİNAL", 1, "wind", 2],
	["FİNAL ÖNCESİ", 2, "snow", 1],
	["BÜYÜK FİNAL", 2, "clear", 2],
]
var cup := {}               # {"char", "opps", "stage", "lost"}
var cup_result = null       # null | true | false (son kupa macinin sonucu)

var _fade: ColorRect
var _layer: CanvasLayer
var _busy := false
var _opened := false
var _path := ""
var _next := ""


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.01, 0.02, 0.06, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_fade)
	load_settings()
	load_profile()
	refresh_daily()
	apply_opts()


## Karartarak sahne degistir.
func go(path: String) -> void:
	if _busy:
		# acilan sahne hemen baska sahneye yonlendiriyorsa (kupa finali -> sampiyonluk) istek kaybolmasin
		if _opened and path != _path:
			_next = path
		return
	_busy = true
	_opened = false
	_path = path
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.18)
	await tw.finished
	_opened = true
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	while _next != "":
		_path = _next
		_next = ""
		get_tree().change_scene_to_file(_path)
		await get_tree().process_frame
		await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(_fade, "color:a", 0.0, 0.25)
	await tw2.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
	if _next != "":
		var n := _next
		_next = ""
		go(n)


func start_match() -> void:
	weather_now = weather
	if weather == "random":
		var opts := ["clear", "clear", "rain", "snow", "wind"]
		weather_now = opts[randi() % opts.size()]
	save_settings()
	go("res://scenes/match.tscn")


func load_settings() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not d is Dictionary:
		return
	level = clampi(int(d.get("level", level)), 0, 2)
	duration = float(d.get("duration", duration))
	if not duration in DURATIONS or int(d.get("sv", 1)) < 2:
		duration = 40.0   # yeni varsayilan: kisa, tempolu maclar
	stadium = clampi(int(d.get("stadium", stadium)), 0, STADIUM_NAMES.size() - 1)
	weather = str(d.get("weather", weather))
	var ok := false
	for w in WEATHERS:
		ok = ok or w[0] == weather
	if not ok:
		weather = "clear"
	var o = d.get("opt", {})
	if o is Dictionary:
		for k in opt:
			if o.has(k):
				opt[k] = o[k] if not opt[k] is int else int(o[k])
	var c = d.get("chars", chars)
	if c is Array and c.size() == 2:
		chars = [clampi(int(c[0]), 0, K.CHARACTERS.size() - 1), clampi(int(c[1]), 0, K.CHARACTERS.size() - 1)]


func save_settings() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"level": level, "duration": duration, "stadium": stadium,
			"weather": weather, "chars": chars, "opt": opt, "sv": 2}))


func apply_opts() -> void:
	Engine.max_fps = int(opt["fps"])


func vibrate(ms: int) -> void:
	if opt["vib"] and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func weather_name(w: String) -> String:
	for x in WEATHERS:
		if x[0] == w:
			return x[1]
	return w


# ---------------------------------------------------------------- profil
func load_profile() -> void:
	if not FileAccess.file_exists(PROFILE_PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(PROFILE_PATH))
	if d is Dictionary:
		for k in profile:
			if d.has(k):
				profile[k] = int(d[k])
		if d.has("cup") and d["cup"] is Dictionary:
			cup = d["cup"]
		var ow = d.get("owned", {})
		if ow is Dictionary:
			for k in owned:
				if ow.get(k) is Array:
					for id in ow[k]:
						if not item(k, str(id)).is_empty() and not str(id) in owned[k]:
							owned[k].append(str(id))
		var eq = d.get("equip", {})
		if eq is Dictionary:
			for k in equip:
				if str(eq.get(k, "")) in owned[k]:
					equip[k] = str(eq[k])
		var dl = d.get("daily", {})
		if dl is Dictionary:
			for k in daily:
				if dl.has(k) and typeof(dl[k]) == typeof(daily[k]):
					daily[k] = dl[k]
			daily["streak"] = int(dl.get("streak", 0))


func save_profile() -> void:
	var f := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	if f:
		var d := profile.duplicate()
		d["cup"] = cup
		d["owned"] = owned
		d["equip"] = equip
		d["daily"] = daily
		f.store_string(JSON.stringify(d))


## Seviye n'den n+1'e gecis icin gereken XP (yavasca artar)
static func xp_need(lvl: int) -> int:
	return 100 + (lvl - 1) * 40


func level_info() -> Array:   # [seviye, bu seviyedeki xp, gereken]
	var lvl := 1
	var xp: int = profile["xp"]
	while xp >= xp_need(lvl):
		xp -= xp_need(lvl)
		lvl += 1
	return [lvl, xp, xp_need(lvl)]


## Mac sonucunu isle, odulu dondur. res: 1 galibiyet, 0 beraberlik, -1 maglubiyet
func add_result(res: int, goals: int, bonus_coins: int = 0) -> Dictionary:
	var before: int = level_info()[0]
	var xp: int = [15, 25, 50][res + 1] + goals * 10
	var coins: int = [10, 15, 30][res + 1] + goals * 5 + bonus_coins
	profile["xp"] += xp
	profile["coins"] += coins
	profile["matches"] += 1
	profile["goals"] += goals
	profile[["losses", "draws", "wins"][res + 1]] += 1
	var after: int = level_info()[0]
	last_reward = {"xp": xp, "coins": coins, "level_up": after > before, "level": after}
	save_profile()
	return last_reward


# ---------------------------------------------------------------- carsi
func item(kind: String, id: String) -> Array:
	for it: Array in SHOP[kind]:
		if it[0] == id:
			return it
	return []


## Satin al ya da kusan. Dondurur: "equip" | "buy" | "poor"
func buy(kind: String, id: String) -> String:
	if id in owned[kind]:
		equip[kind] = id
		save_profile()
		return "equip"
	var price: int = item(kind, id)[2]
	if profile["coins"] < price:
		return "poor"
	profile["coins"] -= price
	owned[kind].append(id)
	equip[kind] = id
	save_profile()
	return "buy"


# ---------------------------------------------------------------- gunluk gorevler
## Gun degistiyse yeni 3 gorev sec (ayni gun herkese ayni gorevler), hediye serisini guncelle.
func refresh_daily(today: String = "") -> void:
	if today == "":
		today = Time.get_date_string_from_system()
	if daily["date"] == today:
		return
	var old := str(daily["date"])
	var gap := 99
	if old != "":
		gap = roundi((Time.get_unix_time_from_datetime_string(today) - Time.get_unix_time_from_datetime_string(old)) / 86400.0)
		if gap < 0:
			return      # saat geri alinmis: gorevler yeniden dagitilmaz
	var streak: int = int(daily["streak"]) if gap == 1 and daily["gift"] else 0
	var r := RandomNumberGenerator.new()
	r.seed = hash(today)
	var ids := []
	var used := []
	while ids.size() < 3:
		var q: Array = QUESTS[r.randi_range(0, QUESTS.size() - 1)]
		if not q[4] in used:
			used.append(q[4])
			ids.append(q[0])
	daily = {"date": today, "ids": ids, "n": {}, "done": [], "gift": false, "streak": streak}
	save_profile()


func quest(id: String) -> Array:
	for q: Array in QUESTS:
		if q[0] == id:
			return q
	return []


func quest_n(id: String) -> int:
	return mini(int(daily["n"].get(quest(id)[4], 0)), int(quest(id)[2]))


func quest_ready(id: String) -> bool:
	return not id in daily["done"] and quest_n(id) >= int(quest(id)[2])


func claim_quest(id: String) -> int:
	if not quest_ready(id):
		return 0
	daily["done"].append(id)
	profile["coins"] += int(quest(id)[3])
	save_profile()
	return quest(id)[3]


func claim_gift() -> int:
	if daily["gift"]:
		return 0
	var c: int = GIFTS[int(daily["streak"]) % GIFTS.size()]
	daily["gift"] = true
	daily["streak"] = int(daily["streak"]) + 1
	profile["coins"] += c
	save_profile()
	return c


## Alinmayi bekleyen odul sayisi (menudeki kirmizi rozet)
func waiting() -> int:
	var n := 0 if daily["gift"] else 1
	for id: String in daily["ids"]:
		n += 1 if quest_ready(id) else 0
	return n


func count_match(st: Dictionary) -> void:
	refresh_daily()
	for k: String in st:
		daily["n"][k] = int(daily["n"].get(k, 0)) + int(st[k])
	save_profile()


# ---------------------------------------------------------------- kupa
func new_cup(char: int) -> void:
	var pool := []
	for i in K.CHARACTERS.size():
		if i != char:
			pool.append(i)
	pool.shuffle()
	# 5 tur: 5 farkli rakip
	cup = {"char": char, "opps": pool.slice(0, 5), "stage": 0, "lost": false}
	cup_result = null
	save_profile()


func start_cup_match() -> void:
	var st: Array = CUP_STAGES[int(cup["stage"])]
	mode = "cup"
	chars = [int(cup["char"]), int(cup["opps"][int(cup["stage"])])]
	weather_now = st[2]
	go("res://scenes/match.tscn")


## Macta kullanilacak degerler (kupada turun ayarlari, aksi halde kullanicinin secimi)
func m_level() -> int:
	return int(CUP_STAGES[int(cup["stage"])][1]) if mode == "cup" else level


func m_stadium() -> int:
	return int(CUP_STAGES[int(cup["stage"])][3]) if mode == "cup" else stadium


func m_duration() -> float:
	return 60.0 if mode == "cup" else duration
