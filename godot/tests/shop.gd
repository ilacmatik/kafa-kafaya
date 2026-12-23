## Carsi + gorev mantigi: satin alma, yetersiz altin, kaydet/yukle, gun degisimi, seri, saat geri alma
extends SceneTree
func _initialize():
	await process_frame
	var G = root.get_node("Game")
	var keep := FileAccess.get_file_as_string(G.PROFILE_PATH) if FileAccess.file_exists(G.PROFILE_PATH) else ""
	var ok := []
	G.owned = {"ball": ["classic"], "trail": ["none"], "goal": ["burst"]}
	G.equip = {"ball": "classic", "trail": "none", "goal": "burst"}
	G.profile["coins"] = 200
	ok.append(["yetersiz", G.buy("ball", "gold") == "poor" and G.profile["coins"] == 200])
	ok.append(["al", G.buy("ball", "red") == "buy" and G.profile["coins"] == 50 and G.equip["ball"] == "red"])
	ok.append(["tekrar para almaz", G.buy("ball", "red") == "equip" and G.profile["coins"] == 50])
	G.equip["ball"] = "classic"; G.owned["ball"] = ["classic"]; G.load_profile()
	ok.append(["kayit", G.equip["ball"] == "red" and "red" in G.owned["ball"]])
	G.daily = {"date": "", "ids": [], "n": {}, "done": [], "gift": false, "streak": 0}
	G.refresh_daily("2026-12-30")
	ok.append(["3 gorev", G.daily["ids"].size() == 3 and G.waiting() == 1])
	ok.append(["hediye 1", G.claim_gift() == 25 and G.claim_gift() == 0])
	var id: String = G.daily["ids"][0]
	ok.append(["bitmeden odul yok", G.claim_quest(id) == 0])
	G.daily["n"][G.quest(id)[4]] = 99
	ok.append(["odul bir kez", G.claim_quest(id) == G.quest(id)[3] and G.claim_quest(id) == 0])
	G.save_profile(); G.load_profile()
	ok.append(["yukleyince odul acilmaz", G.claim_quest(id) == 0 and G.quest_n(id) == G.quest(id)[2]])
	G.refresh_daily("2026-12-31")
	ok.append(["ertesi gun seri", G.daily["streak"] == 1 and G.claim_gift() == 35])
	G.refresh_daily("2026-12-30")
	ok.append(["saat geri", G.daily["date"] == "2026-12-31" and G.daily["gift"]])
	G.refresh_daily("2027-01-01"); G.claim_gift(); G.refresh_daily("2027-01-04")
	ok.append(["gun atlayinca seri sifir", G.daily["streak"] == 0])
	for i in 300:
		G.daily["date"] = ""; G.refresh_daily("2027-%02d-%02d" % [1 + i % 12, 1 + i % 28])
	for o in ok: print("OK   " if o[1] else "HATA ", o[0])
	if keep != "":
		FileAccess.open(G.PROFILE_PATH, FileAccess.WRITE).store_string(keep)
	else:
		DirAccess.remove_absolute(G.PROFILE_PATH)
	quit()
