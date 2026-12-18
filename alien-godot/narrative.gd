extends RefCounted
## Event and town simulation for ALIEN 人类培育计划 v1.1.
## The complete state is stored in s. All random decisions use the save's RNG.
var s: Dictionary
var d: Dictionary
var rng: RandomNumberGenerator
var economy
var backup: Callable

const PEERS = ["RES_KUI", "RES_YAN", "RES_YE", "RES_LINJIAN"]
const STAGES = ["Prologue", "Child", "Teen", "Youth", "Adult"]
const SEGMENTS = ["Dawn", "Morning", "Afternoon", "Evening", "Night"]
const SEASONS = ["Spring", "Summer", "Autumn", "Winter"]
const REL_FIELDS = {"familiarity":"familiarity", "trust":"rel_trust", "affection":"relations", "grudge":"grudges", "debt":"rel_debt"}
const PRIORITY = ["Story", "Scheduled", "Consequence", "Chain", "Order"]
const NEW_NAMES = ["阿一", "小七", "新新", "雾生", "补补", "默默", "晴晴", "阿零"]
const KIN = [["RES_GUI","RES_NUOMI"], ["RES_YE","RES_CHENDA"], ["RES_BIAO","RES_LILIAN"], ["RES_KUI","RES_QIN","RES_WEN"], ["RES_DOUDOU","RES_JIAOJIAO"], ["RES_YAN","RES_LIU","RES_FANG"], ["RES_LAOHUI","RES_XIAOYA","RES_AJIU","RES_SU"]]

func init_state() -> void:
	for key in ["flags","places","bubbles","bubble_day","relations","rel_trust","familiarity","grudges","rel_debt","last_met","seen","answers","story_steps","story_counts","story_visits","absent_since","replacement","new_people","res_mood","gift_day","gossip_day","links","story_results","mail_log","story_rumors"]:
		if not s.has(key): s[key] = {}
	for key in ["story_locks","story_pending","met_today","seen_people","gone","cult","rebel","festivals","sold"]:
		if not s.has(key): s[key] = []
	for key in ["crush","lover","su_hint"]:
		if not s.has(key): s[key] = ""
	if not s.has("xiaoya_name"): s.xiaoya_name = "小哑"
	if not s.has("story_big_day"): s.story_big_day = -10
	if not s.has("story_big_turn"): s.story_big_turn = -100
	if not s.has("truth"): s.truth = 0
	if not s.has("story_peak"): s.story_peak = 0
	for person in d.residents: _init_resident(person.id)
	for id in s.new_people:
		d.by[id] = s.new_people[id]
		_init_resident(id)
	if s.day < 5 and "RES_LINJIAN" not in s.gone: s.gone.append("RES_LINJIAN")
	if s.places.is_empty(): _schedule(1)

func _init_resident(id: String) -> void:
	for key in REL_FIELDS.values():
		if not s[key].has(id): s[key][id] = 0

func _alive(id: String) -> bool:
	return id != "" and id not in s.gone and (id != "RES_LINJIAN" or s.day >= 5)

func _flag(key: String) -> bool:
	return bool(s.flags.get(key, false))

func _has(item_id: String) -> bool:
	for item in s.bag:
		if item.id == item_id: return true
	return false

func _add(item_id: String, quality := 0, subject := "", keep := false) -> void:
	s.bag.append({"id":item_id, "quality":quality, "subject":subject, "keep":keep})

func _action() -> String:
	return "" if s.done.is_empty() else str(s.done.back())

func _season() -> String:
	return "Autumn" if s.day == 0 else SEASONS[(int(s.day) - 1) % 4]

func _segment() -> String:
	return SEGMENTS[clampi(floori((int(s.turn) - 1) / 2.0), 0, 4)]

func _level(skill: String) -> int:
	return mini(10, 1 + floori(s.skills.get(skill, 0) / 15.0))

func _since(id: String) -> int:
	return int(s.day) - int(s.seen.get(id, 9999))

func _friend() -> String:
	var result := ""
	for id in PEERS:
		if _alive(id) and (result == "" or s.relations.get(id, 0) > s.relations.get(result, 0)): result = id
	return result

func _person(id: String) -> String:
	if id == "RES_XIAOYA": return s.xiaoya_name
	if id == "OC": return s.oc_name
	if id == "": return "婆婆" if _alive("RES_SU") else s.you
	return d.by.get(id, {}).get("name", id)

func _pick(a: Array):
	return a[rng.randi_range(0, a.size()-1)] if not a.is_empty() else ""

func _change_rel(id: String, field: String, amount: int) -> void:
	if id == "" or not field in REL_FIELDS: return
	var values: Dictionary = s[REL_FIELDS[field]]
	values[id] = clampi(int(values.get(id, 0)) + amount, -100 if field == "affection" else 0, 100)

func _lock(action: String, start: int, stop: int) -> void:
	for i in range(maxi(0,start-1), mini(stop,s.plan.size())):
		s.plan[i] = action
		if i not in s.story_locks: s.story_locks.append(i)

# Conditions use an intentionally small, non-executable expression grammar.
func _get_value(key: String):
	if key.is_valid_int(): return int(key)
	if key.is_valid_float(): return float(key)
	if key.begins_with("flag:"): return s.flags.get(key.substr(5), 0)
	if key.begins_with("has:"): return _has(key.substr(4))
	if key.begins_with("stat."): return int(s.stats.get(key.substr(5), 0))
	if key.begins_with("skill."): return _level(key.substr(6))
	if key.begins_with("rel."):
		var parts := key.split(".")
		if parts.size() == 3 and parts[2] in REL_FIELDS: return int(s[REL_FIELDS[parts[2]]].get(parts[1],0))
	if key.ends_with(".alive"): return _alive(key.trim_suffix(".alive"))
	if key in STAGES: return STAGES.find(key)
	if key.ends_with(" 已交付"): return key.get_slice(" ",0) in s.get("delivered", {})
	match key:
		"stage": return STAGES.find(s.stage)
		"action": return _action()
		"seg": return _segment()
		"season": return _season()
		"closeness": return s.close
		"weather": return {"晴":"Sunny","雨":"Rain","雷雨":"Rain","雪":"Snow","雾":"Fog"}.get(s.weather,s.weather)
		"lakeVisits": return s.story_counts.get("ACT_LAKE",0)
		"clinicVisits": return s.story_counts.get("ACT_CLINIC",0)
		"soldPeople": return s.sold.size()
		"rand": return rng.randf()
		"oc.crush": return s.crush
		"null": return ""
		"true": return true
		"false": return false
		"第 40 天": return s.day >= 40
		"成人礼选择收养": return _flag("adopted")
		"EVT_KUI_RUNAWAY 选“不管”": return s.answers.get("EVT_KUI_RUNAWAY",-1) == 2
		"第 40 天仍未触发 EVT_QIN_WEN": return s.day >= 40 and not s.seen.has("EVT_QIN_WEN")
		"ORD_Y06 已交付且纸条盒未藏起": return "ORD_Y06" in s.get("delivered",{}) and not _flag("box_hidden")
		"RES_QIN 在同地点": return s.places.get("RES_QIN","") == s.loc
		"ORD_T02 条件满足": return s.get("qin_wen",0) >= 2 or (s.day >= 26 and _flag("sl01_push") and _flag("sl01_rain_seen"))
		"RES_QIN-RES_WEN 为恋人": return _since("EVT_QIN_WEN") >= 1
		"ORD_T08 已接": return "ORD_T08" in s.held
		"RES_KUI 与 RES_YAN 同地点": return s.places.get("RES_KUI","") == s.places.get("RES_YAN","?")
		"ORD_T10 已接": return "ORD_T10" in s.held
		"ITEM_BISCUIT_BOX 已打开": return "EVT_OPEN_BOX" in s.seen
		"flag:tooth_sold": return _flag("tooth_sold")
		"ORD_T07 第 2 天": return "ORD_T07" in s.held and s.day == s.get("accepted",{}).get("ORD_T07",-2) + 1
		"ORD_Y03 结束": return s.day == s.get("tour_until",-1)
		"EVT_KUI_RUNAWAY 选 1 或 2 后第 2 天": return _since("EVT_KUI_RUNAWAY") >= 2 and s.answers.get("EVT_KUI_RUNAWAY",-1) in [0,1]
		"ORD_C05 交付后第 5 天起": return int(s.day) >= s.get("delivered",{}).get("ORD_C05",9999)+5
		"EVT_SL09_SKY_AD 后 2 天": return _since("EVT_SL09_SKY_AD") >= 2
		"EVT_SU_DEATH 后 1 天": return _since("EVT_SU_DEATH") >= 1 and not "ORD_Y06" in s.get("delivered",{})
		"TA 本回合在户外": return s.loc in ["LOC_LAKE","LOC_FOREST","LOC_FOG","LOC_MARKET","LOC_OBS"]
		"ORD_G07 或 ORD_T07 已接": return "ORD_G07" in s.held or "ORD_T07" in s.held
		"{friend} 存在且存活": return _friend() != ""
		"TA 与 RES_KUI 同回合在 LOC_MARKET 且 TA 持有 ITEM_BEAD":
			return s.loc == "LOC_MARKET" and s.places.get("RES_KUI","") == s.loc and _has("ITEM_BEAD")
	return s.get(key,key)

func condition(expr: String) -> bool:
	var q := expr.strip_edges().get_slice("（",0).strip_edges()
	if q in ["", "—", "总是可用"]: return true
	var depth := 0
	var and_pos := -1
	for n in q.length():
		if q[n] == "(": depth += 1
		elif q[n] == ")": depth -= 1
		elif depth == 0 and q.substr(n,2) == "||":
			return condition(q.left(n)) or condition(q.substr(n+2))
		elif depth == 0 and q.substr(n,2) == "&&": and_pos = n
	if and_pos >= 0: return condition(q.left(and_pos)) and condition(q.substr(and_pos + 2))
	if q.begins_with("(") and q.ends_with(")"): return condition(q.substr(1,q.length()-2))
	if q.begins_with("!"): return not condition(q.substr(1))
	for op in [">=", "<=", "==", "!=", ">", "<"]:
		var n := q.find(op)
		if n < 0: continue
		var a = _get_value(q.left(n).strip_edges())
		var b = _get_value(q.substr(n + op.length()).strip_edges())
		match op:
			"==": return a == b
			"!=": return a != b
			">=": return float(a) >= float(b)
			"<=": return float(a) <= float(b)
			">": return float(a) > float(b)
			"<": return float(a) < float(b)
	var v = _get_value(q)
	return not v.is_empty() and v != q if v is String else bool(v)

func _tip(amount: int) -> void:
	if amount <= 0: return
	if economy != null:
		economy.tip(amount)
	elif s.get("dark",0) <= 0:
		s.money += amount

func _emotion(emotion: String, duration: int) -> void:
	s.emotion = emotion
	s.emotion_turns = duration

func _spawn(order: String) -> void:
	if order not in s.board and order not in s.held and not order in s.get("delivered", {}): s.board.append(order)

func remove(id: String) -> void:
	if id not in s.gone: s.gone.append(id)
	s.places.erase(id)
	s.bubbles.erase(id)
	if not s.absent_since.has(id): s.absent_since[id] = s.day
	if s.lover == id: s.lover = ""
	if s.crush == id: s.crush = ""

func _effects(expr: String) -> void:
	for raw in expr.split(";"):
		var q := raw.strip_edges().replace("{friend}",_friend())
		if q in ["", "—", "ending"]: continue
		if q.begins_with("if soldPeople>0:"):
			_effects("trust-30; cog=4" if not s.sold.is_empty() else "trust+10")
		elif q.begins_with("flag:"):
			var name := q.substr(5)
			s.flags[name.get_slice("=",0)] = int(name.get_slice("=",1)) if "=" in name else 1
		elif q.begins_with("chain:"):
			var id := q.substr(6)
			s.flags["chain_" + id] = 1
			if id == "EVT_REUNION" and _alive("RES_SU") and _alive("RES_LAOHUI"): fire(id)
		elif q.begins_with("item+:"): _add(q.substr(6))
		elif q.begins_with("item-:"):
			for ix in s.bag.size():
				if s.bag[ix].id == q.substr(6):
					s.bag.remove_at(ix)
					break
		elif q.begins_with("remove:"):
			var id := q.substr(7)
			remove(id)
			if id not in s.sold: s.sold.append(id)
		elif q.begins_with("spawn:"): _spawn(q.substr(6))
		elif q.begins_with("lock:"):
			var act := q.substr(5).get_slice("@",0)
			var slots := q.get_slice("@",1)
			if slots == "next": _lock(act, int(s.turn)+1,int(s.turn)+1)
			else: _lock(act,int(slots.get_slice("-",0)),int(slots.get_slice("-",1)))
		elif q.begins_with("health="): s.health = q.substr(7)
		elif q.begins_with("emotion="): _emotion(q.substr(8).get_slice("(",0),int(q.get_slice("(",1).trim_suffix(")")))
		elif q.begins_with("cog="): s.cog = maxi(s.cog,int(q.substr(4)))
		else:
			var pos := maxi(q.find("+"),q.find("-"))
			if pos < 1: continue
			var key := q.left(pos)
			var amount := int(q.substr(pos))
			if key.begins_with("rel."):
				_change_rel(key.get_slice(".",1),key.get_slice(".",2),amount)
			elif key.begins_with("stat.") or key in s.stats:
				key = key.trim_prefix("stat.")
				s.stats[key] = clampi(int(s.stats.get(key,0))+amount,0,200)
			elif key.begins_with("skill.") or key in s.skills:
				key = key.trim_prefix("skill.")
				s.skills[key] = clampi(int(s.skills.get(key,0))+amount,0,150)
			elif key == "tip": _tip(amount)
			elif key == "soldPeople": s.flags.soldPeople = s.sold.size()
			else:
				if key == "closeness": key = "close"
				s[key] = int(s.get(key,0)) + amount
				if key in ["trust","close","fame","miracle"]: s[key] = clampi(s[key],0,100)
				if key == "mood": s[key] = clampi(s[key],0,10)

# Continue module

func _find_event(id: String) -> Dictionary:
	if d.has("by") and d.by is Dictionary and d.by.has(id):
		return d.by[id]
	var list = d.get("events", [])
	if list is Dictionary:
		list = list.get("events", [])
	for e in list:
		if str(e.get("id", "")) == id:
			return e
	return {}

func _fmt(text: String, allow_gossip: bool = true) -> String:
	var out := text
	out = out.replace("{name}", str(s.get("oc_name", "TA")))
	out = out.replace("{ta}", str(s.get("pronoun", "TA")))
	out = out.replace("{you}", str(s.get("you", "纸条")))
	out = out.replace("{friend}", _person(_friend()))
	out = out.replace("{crush}", _person(str(s.get("crush", ""))))
	out = out.replace("{lover}", _person(str(s.get("lover", ""))))
	# Gossip lines can contain normal placeholders, but suppress a nested
	# {gossip} token so malformed data cannot recurse indefinitely at startup.
	out = out.replace("{gossip}", _gossip() if allow_gossip else "")
	out = out.replace("{item}", str(s.get("last_item", "画")))
	return out

func _gossip() -> String:
	var scenes: Dictionary = d.get("scenes", {})
	var rows: Array = scenes.get("TOWN_GOSSIP", [])
	var available: Array = []
	for row in rows:
		if row is Array and row.size() >= 2 and condition(str(row[0])):
			available.append(str(row[1]))
	return _fmt(str(_pick(available)), false)

func _queue_line(line) -> void:
	if line is Array and line.size() >= 2:
		s.queue.append([str(line[0]), _fmt(str(line[1]))])
	elif line is Dictionary:
		s.queue.append([str(line.get("speaker", "NAR")), _fmt(str(line.get("text", "")))])

func _queue_event(e: Dictionary) -> void:
	var id := str(e.get("id", ""))
	s.seen[id] = int(s.day)
	if e.get("story", "") != "":
		s.story_steps[str(e.get("story"))] = int(e.get("step", 0))
	for line in e.get("lines", []):
		_queue_line(line)
	var choices: Array = e.get("choices", [])
	if not choices.is_empty():
		var opts: Array[String] = []
		for c in choices:
			opts.append(_fmt(str(c.get("text", ""))))
		s.queue.append({"event": id, "options": opts, "choices": choices})
	else:
		_apply_after(str(e.get("after", "")))

func _apply_after(after: String) -> void:
	if after.is_empty() or after == "—": return
	var t := after
	if t.begins_with("flag:"):
		s.flags[t.substr(5).get_slice("；", 0)] = 1
	elif t.find("RES_GUI.alive=false") >= 0:
		remove("RES_GUI")
		s.res_mood["RES_NUOMI"] = "Sad"
		s.res_mood["RES_NUOMI_turns"] = 30
	elif t.find("RES_SU.alive=false") >= 0:
		remove("RES_SU")
		_emotion("Sad", 4)
		_spawn("ORD_Y06")
	elif t.find("RES_LINJIAN.alive=true") >= 0:
		s.gone.erase("RES_LINJIAN")
		_schedule(int(s.day))
	elif t.find("生成暗单") >= 0:
		var matches := t.split("生成暗单")
		if matches.size() > 1:
			_spawn(matches[1].strip_edges().split(" ")[0])
	# The prose after field updates is intentionally retained in the log.
	s.history.append(_fmt(after))

func fire(id: String) -> void:
	var e := _find_event(id)
	if e.is_empty(): return
	_queue_event(e)

func _iter_events() -> Array:
	var list = d.get("events", [])
	if list is Dictionary: return list.get("events", [])
	return list if list is Array else []

func _trigger_matches(e: Dictionary, trigger: String) -> bool:
	var t := str(e.get("trigger", ""))
	if t == trigger: return true
	if t == "Random" and trigger == "Random": return true
	return false

func _check(trigger: String, force_once := false) -> void:
	var candidates: Array = []
	for e in _iter_events():
		var id := str(e.get("id", ""))
		if not _trigger_matches(e, trigger): continue
		if bool(e.get("once", false)) and s.seen.has(id) and not force_once: continue
		if not condition(str(e.get("cond", ""))): continue
		candidates.append(e)
	# A day only pauses for one large event. Non-big events can continue in the queue.
	for e in candidates:
		var big := bool(e.get("big", false))
		if big and int(s.get("story_big_day", -10)) == int(s.day): continue
		if big:
			s.story_big_day = int(s.day)
			s.story_big_turn = int(s.turn)
		_queue_event(e)

func _schedule(day: int) -> void:
	if not d.has("residents"): return
	var seg := clampi(floori((int(s.turn) - 1) / 2.0), 0, 3)
	for person in d.residents:
		var id := str(person.get("id", ""))
		if not _alive(id): continue
		var sched: Array = person.get("schedule", [])
		if sched.is_empty(): continue
		var loc := str(sched[seg])
		if loc == "HOME" or loc == "HOME_OWN": loc = "LOC_HOME"
		else: loc = "LOC_" + loc if not loc.begins_with("LOC_") else loc
		s.places[id] = loc
	# Night is private time. The state is still recorded so a map can show home.
	if int(s.turn) >= 9:
		for id in s.places.keys():
			if _alive(str(id)): s.places[id] = "LOC_HOME"

func _sync_residents() -> void:
	_schedule(int(s.day))
	var same: Array = []
	for id in s.places.keys():
		if _alive(str(id)) and str(s.places[id]) == str(s.loc):
			same.append(str(id))
			s.familiarity[id] = clampi(int(s.familiarity.get(id, 0)) + 2, 0, 100)
			s.last_met[id] = int(s.day)
			if id not in s.met_today: s.met_today.append(id)
	for id in same:
		_check("Meet:" + id)

func _ordinary_line(id: String) -> void:
	if not d.has("resident_lines") or not d.resident_lines.has(id): return
	var r: Dictionary = d.resident_lines[id]
	var tier := "stranger"
	var f := int(s.familiarity.get(id, 0))
	var a := int(s.relations.get(id, 0))
	if a < -20: tier = "dislike"
	elif f >= 60 or a >= 50: tier = "close"
	elif f >= 20: tier = "familiar"
	var texts: Array = r.get("tiers", {}).get(tier, [])
	if texts.is_empty(): return
	var idx := int(s.get("ordinary_line_index", 0))
	s.ordinary_line_index = idx + 1
	s.queue.append([id, _fmt(str(texts[idx % texts.size()]))])

func morning() -> void:
	init_state()
	s.turn = 0
	s.met_today.clear()
	s.story_big_day = -10
	s.story_big_turn = -100
	s.gossip_day.clear()
	s.gift_day.clear()
	if s.day == 0:
		s.age = 5
		s.stage = "Prologue"
	elif s.day == 41:
		s.age = 18
		s.stage = "Adult"
	else:
		s.age = 8 + floori((int(s.day) - 1) / 4.0)
		s.stage = "Child" if s.day <= 16 else ("Teen" if s.day <= 28 else "Youth")
	s.weather = str(s.get("weather", "晴"))
	_schedule(int(s.day))
	# A tiny resident simulation that remains deterministic and save-friendly.
	for id in s.places.keys():
		if _alive(str(id)) and int(s.familiarity.get(id, 0)) >= 20 and int(s.day) - int(s.last_met.get(id, -99)) >= 3:
			s.bubbles[id] = "Orange:OC"
			s.bubble_day[id] = int(s.day)
	# Annual / story events and the mail defined in lines.json.
	_check("DayStart")
	if s.day == 1: _mail("MAIL_DAY1")
	if s.day == 17: _mail("MAIL_PROMOTION")
	if s.day == 16: _mail("MAIL_AUDIT_CHILD")
	if s.day == 28: _mail("MAIL_AUDIT_TEEN")
	if s.day in [4, 8, 12, 16, 20, 24, 28, 32, 36, 40]: _mail("MAIL_YEAR")
	if s.day == 37: fire("EVT_AUCTION_NOTICE")
	if s.day == 41: fire("EVT_CEREMONY_AM")

func _mail(id: String) -> void:
	if not d.has("lines"): return
	var rows: Array = d.lines.get("mails", [])
	for mail in rows:
		if str(mail.get("id", "")) == id:
			if s.mail_log is Array:
				s.mail_log.append(id)
			else:
				s.mail_log[id] = int(s.day)
			s.queue.append(["TERM", _fmt(str(mail.get("title", id)) + "\n" + str(mail.get("body", "")))])
			return

func tick() -> void:
	s.turn = int(s.turn) + 1
	if s.turn > 10: s.turn = 10
	var act := _action()
	if not act.is_empty(): s.story_counts[act] = int(s.story_counts.get(act, 0)) + 1
	_sync_residents()
	if act.begins_with("ACT_VISIT:"):
		s.target = act.substr(10)
		if _alive(s.target):
			s.familiarity[s.target] = clampi(int(s.familiarity.get(s.target, 0)) + 5, 0, 100)
			_ordinary_line(s.target)
	elif s.target != "" and _alive(s.target) and s.loc == s.places.get(s.target, ""):
		_ordinary_line(s.target)
	_check("TurnStart:" + str(s.turn))
	_check("OnAction:" + act)
	# Targeted action hooks use the trigger suffix from the data tables.
	if str(s.target) != "": _check("OnAction:" + act + ":" + str(s.target))
	if bool(s.flags.get("attic", false)): _check("OnAction:" + act + ":attic")
	_check("TurnEnd:" + str(s.turn))
	if s.turn in [2, 6, 8]:
		_check("Random")
	if s.turn == 5 and s.day == 41: fire("EVT_CEREMONY_PM")
	if s.turn >= 10: night()

func night() -> void:
	if economy:
		economy.night()
	_check("DayEnd")
	# Scheduled departures, birthday and faction drift live at day-end in the source design.
	if s.day == 4 and _alive("RES_GUI"):
		remove("RES_GUI")
		s.res_mood["RES_NUOMI"] = "Sad"
	if s.day >= 34 and _alive("RES_SU") and (s.day == 39 or rng.randf() < 0.5):
		fire("EVT_SU_DEATH")
	if int(s.miracle) >= 40:
		s.cult = []
		for id in ["RES_LUO", "RES_LIU"]:
			if _alive(id): s.cult.append(id)
	if int(s.miracle) >= 70:
		s.rebel = []
		for id in ["RES_CHENDA", "RES_BAI", "RES_YE", "RES_LAOHUI"]:
			if _alive(id): s.rebel.append(id)
	s.history.append(_fmt("第 %d 天结束。" % int(s.day)))
	s.log.clear()

func choose(obj: Dictionary, i: int) -> void:
	var choices: Array = obj.get("choices", [])
	if i < 0 or i >= choices.size(): return
	var id := str(obj.get("event", ""))
	s.answers[id] = i
	var choice: Dictionary = choices[i]
	_effects(str(choice.get("effects", "—")))
	for line in choice.get("reply", []): _queue_line(line)
	var e := _find_event(id)
	_apply_after(str(e.get("after", "")))
	if id == "EVT_PROLOGUE_END": s.flags["prologue_done"] = 1
	if id == "EVT_CEREMONY_PM": s.ending = ""

func bubble(id: String) -> void:
	if not _alive(id) or str(s.places.get(id, "")) != str(s.loc): return
	var r: Dictionary = d.get("resident_lines", {}).get(id, {})
	var b: Dictionary = r.get("bubbles", {})
	var kind := str(s.bubbles.get(id, "Orange:OC")).get_slice(":", 0)
	if b.has(kind): s.queue.append([id, _fmt(str(b[kind]))])
	else: _ordinary_line(id)
	s.queue.append({"event":"BUBBLE:" + id, "options":["帮忙", "先不管"], "choices":[{"effects":"rel.%s.affection+5" % id},{"effects":"—"}]})

func gift(id: String, bag_index: int) -> bool:
	if not _alive(id) or str(s.places.get(id, "")) != str(s.loc): return false
	if str(s.gift_day.get(id, -1)) == str(s.day): return false
	if bag_index < 0 or bag_index >= s.bag.size(): return false
	var item: Dictionary = s.bag[bag_index]
	var r: Dictionary = d.get("resident_lines", {}).get(id, {})
	var g: Dictionary = r.get("gift", {})
	var item_id := str(item.get("id", ""))
	var liked := false
	for want in g.get("likes", []):
		var w := str(want)
		if w == item_id or (w.begins_with(item_id + ":") and str(item.get("subject", "")) == w.get_slice("=", 1)): liked = true
	for hate in g.get("dislikes", []):
		if str(hate) == item_id: liked = false
	_change_rel(id, "affection", 8 if liked else 3)
	if not liked:
		for hate in g.get("dislikes", []):
			if str(hate) == item_id: _change_rel(id, "affection", -6)
	s.bag.remove_at(bag_index)
	s.gift_day[id] = int(s.day)
	var line := str(g.get("like_line" if liked else "dislike_line", ""))
	if not line.is_empty(): s.queue.append([id, _fmt(line)])
	return true

func yearbook(id: String) -> String:
	var r: Dictionary = d.get("resident_lines", {}).get(id, {})
	var y: Dictionary = r.get("yearbook", {})
	return _fmt(str(y.get("gone" if not _alive(id) else "alive", "")))
