extends RefCounted
## Order ledger. All pending events, timers and prices live in s so that reloads
## cannot reroll a request, advance its timer or change a winning bid.
var s: Dictionary
var d: Dictionary
var rng: RandomNumberGenerator
var narrative

const ITEMS := {
	"ORD_G01":"ITEM_ART", "ORD_G02":"ITEM_CRAFT", "ORD_G03":"ITEM_SONG",
	"ORD_G04":"ITEM_DISH", "ORD_G05":"ITEM_STORY", "ORD_C01":"ITEM_TOOTH",
	"ORD_C03":"ITEM_SOUP_SU", "ORD_C10":"ITEM_BISCUIT_BOX", "ORD_T04":"ITEM_HAIR",
	"ORD_T05":"ITEM_BAI_NOTES", "ORD_T06":"ITEM_QIN_SHOE", "ORD_DEBT":"*"
}
const TARGETS := {
	"ORD_C05":["RES_DOUDOU", "RES_JIAOJIAO"], "ORD_Y01":["RES_BIAO", "RES_LILIAN"],
	"ORD_Y02":["RES_BAI"], "ORD_T09":[], "ORD_Y05":[]
}
const PERSONAL := ["ORD_C05","ORD_T09","ORD_Y01","ORD_Y02","ORD_Y04","ORD_Y05","ORD_Y08","ORD_Y09","ORD_Y10"]
const LETHAL := ["ORD_Y01","ORD_Y02","ORD_Y08"]
const FINAL := ["ORD_Y08","ORD_Y09","ORD_Y10"]

func init_state() -> void:
	s.merge({
		"board":[], "held":{}, "accepted":{}, "delivered":{}, "sold":[], "bus":[],
		"owned":{}, "outfit":"", "debt":0, "debt_total":0, "debt_day":-1, "debt_amount":0,
		"refresh_used":false, "shown":[], "hidden_shown":false, "hidden_once":[],
		"insert_due":{}, "order_status":{}, "order_mail":[], "order_echo":[],
		"order_reveal":{}, "order_subject":{}, "order_charge":{}, "order_start":{},
		"order_income":0, "best_sale":0, "lost_slot_until":-1, "order_art":"",
		"bids":[], "auction_buyer":"", "bid_max":0,
		"tour_until":-1, "tired_until":-1, "indoor_until":-1, "qin_wen":0,
		"meet_pair":[], "meet_days":[], "freeze":"", "dreams":[],
		"dark":0, "dark_count":0, "sky_weather":"", "sky_turns":0, "previous_weather":"",
		"tip_multiplier":1.0, "tip_total":0, "clinic_visits":0,
		"o_visited_kui":false, "o_met_crush":false, "o_stream":0, "o_awake":0,
		"o_record":false, "o_cry":false, "o_cry_done":false, "o_reveal_sold":-1,
		"o_last_value":value(), "o_waived":false, "o_zero_discount":false,
		"o_audit_late":false, "o_missed_art":false
	})

func _c(key: String) -> int:
	return int(d.constants["const"][key])

func _flag(key: String) -> bool:
	return bool(s.flags.get(key,false))

func _seen(id: String) -> int:
	return int(s.get("seen",{}).get(id,-100))

func _del(id: String) -> int:
	return int(s.delivered.get(id,-100))

func _name(id: String) -> String:
	return d.by.get(id,{}).get("name","七号" if id == "RES_SEVEN" else id)

func _alive(id: String) -> bool:
	if not id or id in s.gone:
		return false
	if id == "RES_SEVEN":
		return "ORD_T09" in s.delivered
	return (id != "RES_LINJIAN" or s.day >= 5) and id.begins_with("RES_") and id in d.by

func _take(a: Array):
	return a[rng.randi_range(0,a.size()-1)] if not a.is_empty() else null

func _observe(key: String) -> void:
	for row in d.lines.observations:
		if row.key == key and not row.text in s.observations:
			s.observations.append(row.text)

func _log(kind: String, args: Dictionary) -> String:
	for row in d.lines.worklog:
		if row.type == kind:
			var line = row.format.format(args).replace("+−","−").replace("+-","−")
			s.log.append(line)
			return line
	return ""

func _post(from: String, text: String) -> void:
	if text.is_empty() or text.begins_with("—"):
		return
	s.queue.append([from,text])
	s.order_mail.append({"day":s.day,"speaker":from,"text":text})
	_log("客户留言", {"buyer_msg":text})

func _mail(id: String) -> void:
	for row in d.lines.mails:
		if row.id == id:
			var delta = value() - int(s.o_last_value)
			var body = row.body.format({"valuation":value(),"delta":"%+d" % delta})
			_post("BOSS","【%s】\n%s" % [row.title, body])
			return

func _reply(id: String, kind: String, which: int = 0) -> void:
	var raw = d.order_followups.get(id,{}).get(kind,"")
	if kind == "later":
		var tag = id + str(which)
		if tag in s.order_echo or not raw is Array or raw.size() <= which:
			return
		s.order_echo.append(tag)
		raw = raw[which][1]
	elif raw is Array:
		raw = _take(raw)
	if not raw:
		return
	var buyer = d.by[id].buyer
	if buyer == "ALL":
		buyer = s.auction_buyer
	var tokens = {"name":s.oc_name,"ta":s.pronoun,"you":s.you,
		"target":_name(s.order_subject.get(id,s.target)), "buyer":_name(buyer),
		"price":s.order_charge.get(id,0)}
	_post(buyer,raw.format(tokens))

func value() -> int:
	var result = 500 + int(s.fame) * 10
	for n in s.stats.values():
		result += 3 * int(n)
	for skill in d.constants.skills:
		var lv = 1 + floori(float(s.skills.get(skill.id,0)) / _c("SKILL_EXP_PER_LV"))
		result += 40 * mini(_c("SKILL_MAX_LV"),lv)
	return result

func _item(id: String) -> int:
	var best = -1
	for i in range(s.bag.size()):
		var item = s.bag[i]
		if id == "*":
			if d.by.get(item.id,{}).get("type","") != "作品":
				continue
		elif item.id != id:
			continue
		if best < 0 or item.quality > s.bag[best].quality:
			best = i
	return best

func _give(id: String) -> void:
	s.bag.append({"id":id,"subject":"","quality":0,"keep":false})

func targets(id: String) -> Array:
	var valid = []
	if id not in TARGETS:
		return valid
	var pool = TARGETS[id].duplicate()
	if pool.is_empty():
		for res in d.residents:
			pool.append(res.id)
		if _alive("RES_SEVEN"):
			pool.append("RES_SEVEN")
	for rid in pool:
		if _alive(rid) and (id not in LETHAL or int(d.by[rid].age) >= 18):
			valid.append(rid)
	return valid

func price(id: String) -> int:
	var order = d.by[id]
	var amount = 0
	match id:
		"ORD_T07": amount = 50
		"ORD_T08": amount = 350
		"ORD_Y05": amount = -500
		"ORD_Y09": amount = value()
		"ORD_Y10": amount = int(s.bid_max)
		"ORD_DEBT": amount = int(s.debt_amount) + 30
		_:
			if str(order.price).begins_with("通用价"):
				var base = {"Child":15,"Teen":25,"Youth":38,"Adult":38}.get(s.stage,15)
				var idx = _item(ITEMS.get(id,""))
				var quality = float(s.bag[idx].quality) if idx >= 0 else 0.0
				var mult = {"ORD_G06":1.5,"ORD_G07":2.0,"ORD_G08":0.6}.get(id,1.0)
				amount = int(base * (0.8 + quality / 250.0) * mult)
			else:
				amount = int(str(order.price).get_slice(" ",0))
	if order.buyer == "BUY_ZERO" and s.o_zero_discount:
		amount = roundi(amount * 0.8)
	if id in ["ORD_G03","ORD_G06","ORD_Y03"] and "TAL_VOICE" in s.talents:
		amount = roundi(amount * 1.1)
	return amount

func _available(id: String) -> bool:
	if id in s.held or id in s.board or id in s.shown:
		return false
	if id in LETHAL and not s.lethal:
		return false
	if id in s.delivered and not d.by[id].get("repeat",false) and id != "ORD_DEBT":
		return false
	if id in TARGETS and targets(id).is_empty():
		return false
	var day = int(s.day)
	match id:
		"ORD_G08": return s.turn < 4
		"ORD_C01": return _seen("EVT_TOOTH") == day or _item("ITEM_TOOTH") >= 0
		"ORD_C02": return s.get("emotion","") == "Sad"
		"ORD_C03": return day >= 2 and day <= 12
		"ORD_C04": return day >= 5 and _alive("RES_KUI") and s.get("familiarity",s.relations).get("RES_KUI",0) >= 40
		"ORD_C05": return day >= 9 and day <= 12
		"ORD_C06": return day >= 5
		"ORD_C07": return day in [3,7,11,15] and s.turn <= 5 and ("ACT_MARKET" in s.plan or "ACT_FESTIVAL" in s.plan)
		"ORD_C08": return false
		"ORD_C09": return day >= 5 and day <= 8 and _alive("RES_KUI")
		"ORD_C10": return day >= 9 and _item("ITEM_BISCUIT_BOX") >= 0 and (_seen("EVT_OPEN_BOX") >= 0 or _flag("box_hidden") or _flag("su_told"))
		"ORD_T01": return not str(s.get("crush","")).is_empty() and _alive(s.crush)
		"ORD_T02": return day >= 17 and day <= 28 and _alive("RES_QIN") and _alive("RES_WEN")
		"ORD_T03": return day >= 18 and day <= 22 and _alive("RES_CHENDA")
		"ORD_T04","ORD_T07": return day >= 17
		"ORD_T05": return s.clinic_visits >= 3 or _item("ITEM_BAI_NOTES") >= 0
		"ORD_T06": return _item("ITEM_QIN_SHOE") >= 0
		"ORD_T08": return _flag("kui_crush_yan") and _alive("RES_KUI") and _alive("RES_YAN")
		"ORD_T09": return day >= 20
		"ORD_T10": return day >= 22 and day <= 28 and _alive("RES_LILIAN")
		"ORD_Y01": return day >= 26
		"ORD_Y02": return day >= 33
		"ORD_Y03": return day >= 29 and s.fame >= 30
		"ORD_Y04": return day >= 37
		"ORD_Y05": return _flag("truth_flo")
		"ORD_Y06": return "RES_SU" in s.gone
		"ORD_Y07": return s.cog >= 2 and day >= 29
		"ORD_Y08","ORD_Y09": return day == 41
		"ORD_Y10": return day == 41 and s.turn >= 5
		"ORD_DEBT": return day == s.debt_day + 1
	return true

func _offer(id: String) -> void:
	if id not in s.board and id not in s.held:
		s.board.append(id)
		s.shown.append(id)
		s.order_status[id] = "Available"
		if d.by[id].vis == "Insert":
			s.insert_due[id] = _now() + _remaining(id)
		if d.by[id].vis in ["Insert","Hidden"]:
			_post(d.by[id].buyer,"【%s】%s" % [d.by[id].title,d.by[id].text.format({"ta":s.pronoun,"name":s.oc_name})])

func _public() -> int:
	var count = _c("ORDER_PUBLIC_SLOTS") - (1 if s.day <= s.lost_slot_until else 0)
	var pool = []
	for o in d.orders:
		if o.vis not in ["Public","Blind"] or o.id == "ORD_DEBT" or o.id in FINAL:
			continue
		if not _available(o.id) or (s.rep < 4 and price(o.id) >= 150):
			continue
		for _i in range(3 if o.get("repeat",false) else 5):
			pool.append(o.id)
	if pool.is_empty():
		return 0
	for id in s.board.duplicate():
		if d.by[id].vis in ["Public","Blind"] and id != "ORD_DEBT" and id not in FINAL:
			s.board.erase(id)
			s.order_status[id] = "Replaced"
	var n = 0
	while not pool.is_empty() and n < count:
		var pick = _take(pool)
		_offer(pick)
		while pick in pool:
			pool.erase(pick)
		n += 1
	return n

func _hidden() -> void:
	if s.hidden_shown or s.day < 1:
		return
	for o in d.orders:
		if o.vis != "Hidden" or o.id in s.hidden_once or o.id in FINAL or not _available(o.id):
			continue
		_offer(o.id)
		s.hidden_once.append(o.id)
		s.hidden_shown = true
		return

func refresh() -> String:
	if s.day < 1 or s.day >= 41:
		return "今天不能更换订单"
	var cost = _c("ORDER_REFRESH_COST") if s.refresh_used else 0
	if cost > 0 and s.money < cost:
		return "星币不足"
	if not _public():
		return "今日没有更多公开订单"
	s.money -= cost
	s.refresh_used = true
	return "已更换订单" + ("　−%d 星币" % cost if cost else "")

func _now() -> int:
	return int(s.day) * _c("TURNS_PER_DAY") + int(s.turn)

func _remaining(id: String) -> int:
	var deadline = str(d.by[id].deadline)
	if deadline.begins_with("当天第"):
		return int(deadline.get_slice(" ",1)) - int(s.turn)
	if deadline in ["成人礼","长期"]:
		return 42 * _c("TURNS_PER_DAY") - _now()
	if id == "ORD_T07":
		return 30 - int(s.turn)
	if id in s.insert_due:
		return int(s.insert_due[id]) - _now()
	return int(deadline.get_slice(" ",0))

func accept(id: String) -> String:
	if id not in s.board or id in s.held or id == "ORD_C08":
		return "订单不可用"
	if id in LETHAL and not s.lethal:
		return "已关闭致死订单"
	if id not in PERSONAL:
		var n = 0
		for held in s.held:
			if held not in PERSONAL:
				n += 1
		if n >= _c("ORDER_HOLD_LIMIT"):
			return d.ui.ui_order_hold_full
	var left = _remaining(id)
	if left <= 0:
		return "订单已过期"
	if id == "ORD_T08":
		if s.money < 50:
			return "押金不足 50 星币"
		s.money -= 50
		s.log.append("谁先告白　押金 −50")
	if id == "ORD_C06": s.o_awake = 0
	if id == "ORD_C02":
		s.o_cry = false
		s.o_cry_done = false
	if id == "ORD_G07": s.o_record = true
	if id == "ORD_T07": s.o_stream = 0
	s.held[id] = left
	s.board.erase(id)
	s.accepted[id] = s.day
	s.order_start[id] = _now()
	s.order_status[id] = "Accepted"
	return "已接单 · %s" % d.by[id].title

func _cancel(id: String, reason: String) -> void:
	var held = id in s.held
	s.board.erase(id)
	s.held.erase(id)
	s.accepted.erase(id)
	s.order_start.erase(id)
	s.insert_due.erase(id)
	s.order_status[id] = reason
	if reason == "Expired" and held:
		s.rep = maxf(1.0, s.rep-1.0)
		s.log.append("%s　过期，信誉 −1" % d.by[id].title)
	if reason == "Voided":
		s.log.append("%s　订单已失效" % d.by[id].title)
		return
	if id == "ORD_C01": s.o_zero_discount = true
	_reply(id,"reject" if reason == "Rejected" else "expire")

func reject(id: String) -> String:
	if id == "ORD_C08" or (id not in s.board and id not in s.held):
		return "订单不可用"
	var protects = id in ["ORD_C02","ORD_C06","ORD_T01","ORD_T04","ORD_T07","ORD_Y03","ORD_Y04","ORD_Y07"] or id in FINAL
	for rid in targets(id):
		if id in ["ORD_C05","ORD_Y01","ORD_Y02"] and s.relations.get(rid,0) >= 50:
			protects = true
	if s.cog >= 2 and protects:
		s.trust = mini(60 if s.cog == 4 else 100, s.trust+5)
	_cancel(id,"Rejected")
	return "已拒绝 · %s" % d.by[id].title

func can_deliver(id: String) -> String:
	if id not in s.held:
		return "请先接单"
	if id in LETHAL and not s.lethal:
		return "已关闭致死订单"
	if id in TARGETS and targets(id).is_empty():
		return "目标已离开"
	if s.day < s.tour_until and id in ["ORD_C02","ORD_T01","ORD_T04","ORD_T07","ORD_Y03","ORD_Y04","ORD_Y07","ORD_Y08","ORD_Y09","ORD_Y10"]:
		return "%s正在巡演" % s.oc_name
	if id in ITEMS and _item(ITEMS[id]) < 0:
		return "缺少" + ("作品" if id == "ORD_DEBT" else _name(ITEMS[id]))
	match id:
		"ORD_G06":
			if s.done.slice(4).count("ACT_THEATER") < 2: return "午后至夜晚需要上台两回合"
		"ORD_G07":
			if not s.o_record: return "直播已中断"
			if s.turn < 10: return "请在第 10 回合结束后交付"
		"ORD_G08":
			if "ACT_SU" not in s.done.slice(0,4) and "ACT_VISIT" not in s.done.slice(0,4): return "前四回合陪苏婆婆或找人玩"
		"ORD_C02":
			if not s.o_cry: return "尚未录制到哭声"
		"ORD_C04":
			if _seen("EVT_QUARREL") < int(s.accepted.get(id,s.day)): return "等待小葵和%s吵架" % s.oc_name
		"ORD_C06":
			if s.o_awake < 2: return "连续两晚保持清醒　%d/2" % s.o_awake
		"ORD_C07":
			if _seen("EVT_HARVEST") != s.day or not (_flag("harvest_cat") or _seen("EVT_HARVEST_CAT") == s.day or _flag("harvest_win")): return "尚未赢得押注"
		"ORD_C09":
			if not s.o_visited_kui: return "今天去找小葵玩"
		"ORD_T01":
			if not s.o_met_crush: return "今天尚未遇到心动的人"
		"ORD_T02":
			if s.qin_wen < 2 or _seen("EVT_QIN_WEN") < 0: return "为秦叔和温老师制造偶遇　%d/2" % s.qin_wen
		"ORD_T07":
			if s.o_stream < 3: return "连续三天直播　%d/3" % s.o_stream
		"ORD_T08":
			if _seen("EVT_KUI_CONFESS") < int(s.accepted.get(id,s.day)): return "等待小葵告白"
		"ORD_T10":
			if _seen("EVT_LILIAN_BREAKUP") < 0 or s.day - _seen("EVT_LILIAN_BREAKUP") < 3: return "等待莉莉安失恋三天"
		"ORD_Y04":
			if s.day < 41: return "等待成人礼"
			if s.trust >= 30: return "%s不同意" % s.oc_name
		"ORD_Y05":
			if s.money < 500: return "星币不足 500"
		"ORD_Y08","ORD_Y09","ORD_Y10":
			if s.day != 41 or s.turn < 5 or s.age < 18: return "等待成人礼下午"
	return ""

func _aware() -> void:
	s.trust = clampi(s.trust-20,0,60)
	s.cog = 4
	s.flags.sale_known = true

func _remove(who: String, sold: bool) -> void:
	if who in s.gone:
		return
	s.gone.append(who)
	if s.has("places"):
		s.places.erase(who)
	if sold:
		s.sold.append(who)
		if s.cog >= 3:
			_aware()
		elif s.cog == 2 and rng.randf() < 0.5:
			s.o_reveal_sold = s.day + 1

func _erase() -> void:
	s.cog = 0
	s.close = maxi(0,s.close-20)
	s.flags.diary_glitch = true
	s.flags.memory_erased = true
	s.log.append("日记　▓▓▒▒░░……")

func deliver(id: String, who: String = "") -> String:
	var reason = can_deliver(id)
	if reason:
		return reason
	var order = d.by[id]
	if id in TARGETS and id != "ORD_Y05":
		var options = targets(id)
		if who.is_empty():
			who = s.target if s.target in options else (options[0] if options.size() == 1 else "")
		if who not in options:
			return "请选择一位符合条件的居民"
		s.order_subject[id] = who
	if id == "ORD_Y05":
		var chosen = []
		for rid in s.bus:
			if rid in targets(id) and rid not in chosen:
				chosen.append(rid)
		if chosen.size() != 5:
			return "请选择五名居民"
	if id == "ORD_T03" and (_flag("warn_chen") and not _flag("sl07_filmed")):
		_cancel(id,"Voided")
		_mail("MAIL_ANGRY")
		return "陈大提前躲进了森林"
	var cost = price(id)
	var item_name = order.title
	if id in ITEMS:
		var idx = _item(ITEMS[id])
		var item = s.bag[idx]
		item_name = _name(item.id)
		if d.by.get(item.id,{}).get("type") == "作品":
			s.best_sale = maxi(s.best_sale,item.quality)
		if item.get("keep",false):
			s.trust = maxi(0,s.trust-3)
			s.flags.work_sold = true
		if id == "ORD_G01" and _alive(item.get("subject","")) and rng.randf() < 0.2:
			s.order_art = item.subject
		s.bag.remove_at(idx)
	if id == "ORD_T07":
		# Livestream proceeds were already credited at each day's last turn.
		cost = 0
	else:
		s.money += cost
		s.order_income += maxi(0,cost)
		_log("交付", {"item":item_name,"buyer":_name(order.buyer if order.buyer != "ALL" else s.auction_buyer),"price":cost})
	s.held.erase(id)
	s.accepted.erase(id)
	s.order_start.erase(id)
	s.insert_due.erase(id)
	s.delivered[id] = s.day
	s.order_status[id] = "Delivered"
	s.order_charge[id] = cost
	s.rep = minf(5.0, snappedf(s.rep+0.2,0.1))
	if order.buyer == "BUY_ZERO":
		s.o_zero_discount = false
	if id in ["ORD_C05","ORD_T09","ORD_Y01","ORD_Y02"]:
		_remove(who,true)
	match id:
		"ORD_G01","ORD_G02","ORD_C09":
			s.fame = mini(100,s.fame+1)
		"ORD_G03": s.fame = mini(100,s.fame+2)
		"ORD_G06":
			s.fame = mini(100,s.fame+3)
			s.tip_multiplier *= 1.5
		"ORD_G07":
			s.tip_multiplier *= 2
			if s.cog >= 2: s.trust = maxi(0,s.trust-2)
		"ORD_C01": s.flags.tooth_sold = true
		"ORD_C02": s.flags.cry_streamed = true
		"ORD_C03": s.flags.pupu_knows_su = true
		"ORD_C05": s.flags.two_hats = true
		"ORD_C06":
			s.tired_until = s.day + 2
			if rng.randf() < 0.3: s.health = "Sick"
		"ORD_C10":
			if _flag("su_told"): s.relations.RES_SU = maxi(-100,s.relations.get("RES_SU",0)-30)
			s.flags.box_sold = true
			if s.has("truth"): s.truth = maxi(0,s.truth-1)
		"ORD_T01":
			if s.cog >= 2:
				s.trust = maxi(0,s.trust-10)
				s.indoor_until = s.day+3
		"ORD_T03": s.order_reveal[id] = s.day + rng.randi_range(0,3)
		"ORD_T04": s.order_reveal[id] = s.day + 3
		"ORD_T05":
			if narrative: narrative.fire("EVT_BAI_SUSPECT")
		"ORD_T09":
			s.relations.RES_SEVEN = 0
			s.flags.seven = true
			if s.has("places"): s.places.RES_SEVEN = "LOC_THEATER"
		"ORD_T10": s.flags.pupu_invited = true
		"ORD_Y01": s.flags.theater_closed = true
		"ORD_Y02": s.flags.nuomi_notes = true
		"ORD_Y03":
			s.fame = mini(100,s.fame+20)
			s.cog = maxi(3,s.cog)
			s.tour_until = mini(41,s.day+3)
		"ORD_Y04":
			s.flags.engaged = true
			s.ending = "END_01"
		"ORD_Y05": s.flags.last_bus = true
		"ORD_Y06":
			var i = _item("ITEM_BISCUIT_BOX")
			if i >= 0 and not _flag("box_hidden"):
				s.bag.remove_at(i)
				s.flags.box_sold = true
		"ORD_Y07": _erase()
		"ORD_Y08": s.ending = "END_08"
		"ORD_Y09","ORD_Y10": s.ending = "END_01"
		"ORD_DEBT": s.o_missed_art = true
	_reply(id,"deliver")
	_reveals()
	return "已交付 · %s　%+d 星币" % [order.title,cost] if cost else "已交付 · %s" % order.title

func haircut() -> String:
	if "ORD_T04" not in s.held or _item("ITEM_HAIR") >= 0 or s.tour_until > s.day:
		return "现在不能剪头发"
	_give("ITEM_HAIR")
	s.flags.hair_cut = true
	return "已剪下一缕头发"

func _reveals() -> void:
	for id in s.order_reveal.keys():
		if s.day < s.order_reveal[id]:
			continue
		s.order_reveal.erase(id)
		s.order_status[id] = "Revealed"
		_post(d.by[id].buyer,d.by[id].reveal)
		if id == "ORD_T04":
			s.fame = mini(100,s.fame+10)
			s.flags.doll = true

func _echoes() -> void:
	if s.day >= 12 and "ORD_C01" in s.delivered: _reply("ORD_C01","later")
	if _flag("cry_streamed") and s.cog >= 2 and "ORD_C020" not in s.order_echo:
		_reply("ORD_C02","later")
		s.trust = maxi(0,s.trust-10)
	if _flag("pupu_knows_su") and s.day >= 20 and _alive("RES_SU"): _reply("ORD_C03","later")
	if "ORD_C04" in s.delivered and _seen("EVT_QUARREL_AFTER") >= 0 and s.relations.get("RES_KUI",0) >= 40:
		_reply("ORD_C04","later")
	if s.day == 13 and "ORD_C05" not in s.delivered and "ORD_C05" not in s.held and targets("ORD_C05"):
		_reply("ORD_C05","later")
		_offer("ORD_C05")
	if s.day == 20 and "ORD_C05" in s.delivered: _reply("ORD_C05","later",1)
	if _flag("kui_runaway_ignored"): _reply("ORD_T02","later")
	if _del("ORD_T04") + 7 == s.day: _reply("ORD_T04","later")
	if "ORD_T05" in s.delivered and s.day >= 33: _reply("ORD_T05","later")
	if _del("ORD_T06") + 1 == s.day:
		s.money -= 50
		s.log.append("罚款　−50")
		_mail("MAIL_ANGRY")
	if _del("ORD_T09")+5 == s.day: _reply("ORD_T09","later")
	if _del("ORD_Y01")+5 == s.day:
		_reply("ORD_Y01","later")
		_give("ITEM_LAST_LINE")

func tip(base: int) -> int:
	if s.dark > 0 or base <= 0:
		return 0
	var gross = float(base) * (1 + float(s.fame) / 50.0) * s.tip_multiplier
	if "TAL_UNLUCKY" in s.talents: gross *= 1.5
	if s.day >= 1 and s.day <= 40: gross *= 1.5
	var total = roundi(gross)
	s.money += total
	var prev = floori(float(s.tip_total) / 100.0)
	s.tip_total += total
	s.fame = mini(100,s.fame + floori(float(s.tip_total) / 100.0) - prev)
	_log("打赏",{"tip":total,"tip_msg":_take(d.lines.tipMessages)})
	_observe("打赏")
	return total

func _expire() -> void:
	for id in s.held.keys():
		if id in TARGETS and targets(id).is_empty():
			_cancel(id,"Voided")
		elif id in LETHAL and not s.lethal:
			_cancel(id,"Voided")
		elif int(s.held[id]) <= 0:
			_cancel(id,"Expired")

func morning() -> void:
	s.refresh_used = false
	s.shown.clear()
	s.board.clear()
	s.insert_due.clear()
	s.hidden_shown = false
	s.dark_count = 0
	s.o_met_crush = false
	s.o_visited_kui = false
	s.tip_multiplier = 1.0
	s.flags.harvest_cat = false
	s.flags.harvest_win = false
	s.flags.work_sold = false
	s.flags.diary_glitch = false
	if s.day < 1:
		return
	if s.debt_day == s.day-1:
		s.mood = maxi(0,s.mood-1)
		if s.get("savings",0) > 0 and rng.randf() < 0.3:
			s.money += s.savings
			s.savings = 0
			s.queue.append(["NOTE","给你。不用还。"])
	if s.day == s.o_reveal_sold: _aware()
	if s.o_missed_art:
		s.mood = maxi(0,s.mood-3)
		s.o_missed_art = false
	if _alive(s.order_art):
		s.queue.append([s.order_art,"我的画呢？"])
	s.order_art = ""
	for dream in s.dreams:
		var rid = dream[0]
		if _alive(rid):
			_sky_line("SKY_DREAM",rid)
			match dream[1]:
				"警告":
					if rid in ["RES_YE","RES_CHENDA"]: s.flags.warn_chen = true
					s.flags["warned_"+rid] = true
				"安慰": s.relations[rid] = mini(100,s.relations.get(rid,0)+5)
				"暗示": s.flags["hinted_"+rid] = true
	s.dreams.clear()
	_expire()
	_reveals()
	if s.day == 41:
		for id in ["ORD_Y08","ORD_Y09"]:
			if _available(id): _offer(id)
		if "ORD_Y04" in s.held and s.trust >= 30:
			s.trust = maxi(0,s.trust-10)
			_cancel("ORD_Y04","Rejected")
	else:
		if _available("ORD_DEBT"): _offer("ORD_DEBT")
		_public()
	_hidden()
	_echoes()

func tick() -> void:
	if s.day < 1: return
	# Last-turn deadlines reach zero during the player's final delivery window.
	# On the next tick (or at settlement) those obligations then expire.
	_expire()
	var act = s.done.back() if not s.done.is_empty() else ""
	if act == "ACT_CLINIC": s.clinic_visits += 1
	if act == "ACT_VISIT" and s.target == "RES_KUI": s.o_visited_kui = true
	var crush = s.get("crush","")
	if _alive(crush) and (s.get("places",{}).get(crush,"") == s.loc or (act == "ACT_VISIT" and crush == s.target)):
		s.o_met_crush = true
	if s.dark > 0:
		s.dark_count += 1
		s.o_record = false
		if "ORD_T07" in s.held: _cancel("ORD_T07","Expired")
	if "ORD_C02" in s.held and not s.o_cry_done:
		s.o_cry = s.dark == 0 and act not in ["ACT_SU","ACT_VISIT"]
		s.o_cry_done = true
	if s.turn >= _c("TURNS_PER_DAY") - 1:
		if "ORD_C06" in s.held:
			s.o_awake = int(s.o_awake)+1 if act != "ACT_REST" else 0
		if "ORD_T07" in s.held:
			s.o_stream += 1
			s.money += 50
			s.order_income += 50
			_log("交付", {"item":d.by.ORD_T07.title,"buyer":_name("BUY_DUDU"),"price":50})
	for id in s.held.keys():
		s.held[id] = maxi(0,int(s.held[id])-1)
	if "ORD_T07" in s.held and s.o_stream >= 3:
		deliver("ORD_T07")
	for id in s.board.duplicate():
		if id in s.insert_due and s.insert_due[id] <= _now():
			_cancel(id,"Expired")
		elif id == "ORD_G08" and s.turn >= 4:
			s.board.erase(id)
	if s.day < 41 and int(s.turn) in d.constants["const"].ORDER_INSERT_TURNS and rng.randf() < 0.6:
		var pool = []
		for row in d.orders:
			if row.vis == "Insert" and _available(row.id): pool.append(row.id)
		if not pool.is_empty(): _offer(_take(pool))
	if s.day == 41 and s.turn == 5 and _available("ORD_Y10"): _offer("ORD_Y10")
	_hidden()
	s.dark = maxi(0,s.dark-1)

func exempt() -> String:
	if s.day < 17 or s.day > 24 or s.stats.INT < 120:
		return "未获得公司后台权限"
	if s.o_waived: return "抽检已豁免"
	if s.money < 100: return "星币不足 100"
	s.money -= 100
	s.o_waived = true
	s.log.append("年度抽检豁免　−100")
	_reply("ORD_C08","later")
	return "第 24 天抽检已豁免"

func _recall() -> void:
	if s.day == 24 and s.o_waived: return
	var id = "RES_GUI"
	if s.day == 24:
		var candidates = []
		for res in d.residents:
			if not _alive(res.id) or s.relations.get(res.id,0) >= 20:
				continue
			if res.id in ["RES_SU","RES_LAOHUI","RES_KUI","RES_YAN","RES_NUOMI","RES_BAI","RES_LILIAN","RES_BIAO","RES_CHENDA","RES_YE","RES_XIAOYA"]:
				continue
			if _flag("sl04_hid") and res.id not in ["RES_FANG","RES_LIU","RES_AJIU"]:
				continue
			if _flag("warned_"+res.id):
				continue
			candidates.append(res.id)
		if candidates.is_empty():
			s.money -= 100
			_mail("MAIL_ANGRY")
			s.log.append("回收失败　−100")
			return
		id = _take(candidates)
	_remove(id,false)
	s.order_status.ORD_C08 = "Delivered"
	s.delivered.ORD_C08 = s.day
	_log("代签",{"order_title":"%s　%s" % [d.by.ORD_C08.title,_name(id)]})
	_observe("暗单")
	_reply("ORD_C08","deliver")

func _scene(id: String) -> void:
	for line in d.scenes[id]:
		var msg = line[1]
		if msg.begins_with("（认知≥2）") and s.cog < 2: continue
		if msg.begins_with("（认知<2）") and s.cog >= 2: continue
		if line[0] in s.gone: continue
		s.queue.append([line[0],msg.replace("（认知≥2）","").replace("（认知<2）","")])

func _audit() -> void:
	if s.day == 16:
		if s.order_income >= 500 or s.best_sale >= 160 or "ORD_C05" in s.delivered:
			_scene("AUDIT_CHILD_PASS")
		else:
			s.money -= 100
			s.lost_slot_until = s.day + _c("DAYS_PER_YEAR")
			s.log.append("童年期考核　−100")
			_scene("AUDIT_CHILD_FAIL")
	elif s.day == 28 or (s.day == 29 and s.o_audit_late):
		if s.dark_count >= 10 and not s.o_audit_late:
			s.o_audit_late = true
			_scene("AUDIT_TEEN_DARK")
		elif "ORD_T10" in s.delivered or "ORD_Y01" in s.delivered or "ORD_Y02" in s.delivered:
			_scene("AUDIT_TEEN_PASS")
		else:
			s.money -= 600
			s.log.append("少年期考核　−600")
			_scene("AUDIT_TEEN_FAIL")

func night() -> void:
	if s.day < 1 or s.day > 40: return
	_expire()
	for stage in d.constants.stages:
		if stage.id == s.stage:
			s.money -= int(stage.dailyCost)
			_log("维生费",{"cost":int(stage.dailyCost)})
			break
	for row in d.constants.rent:
		if row.day == s.day:
			s.money -= int(row.rent)
			_log("年租",{"rent":int(row.rent),"money":int(s.money)})
			if value() > s.o_last_value:
				_observe("估价")
			s.o_last_value = value()
			break
	if _del("ORD_T03") == s.day:
		_remove("RES_CHENDA",true)
	if s.day in [4,24]: _recall()
	_audit()
	if s.money < 0:
		s.debt += 1
		s.debt_total += 1
		s.debt_day = s.day
		var interest = ceili(-0.10 * float(s.money))
		s.money -= interest
		s.debt_amount = -s.money
		s.log.append("欠租利息　−%d" % interest)
		if s.debt_total >= 3 or s.day == 40:
			s.ending = "END_07"
		else:
			_mail("MAIL_DEBT")
			s.queue.append(["TERM",d.ui.ui_debt_warn])
	else:
		s.debt = 0
		s.debt_amount = 0
	if s.day == 40 and s.miracle >= _c("MIRACLE_GOD") and s.trust >= 60 and not s.ending:
		s.ending = "END_09"

func _shop_gate(id: String) -> String:
	if s.money < 0 and s.debt_total >= 2: return "请先还清欠租"
	if id not in d.by or not id.begins_with("SHOP_"): return "没有这件商品"
	if id == "SHOP_CLOTHES_3" and s.day < 17: return "少年期解锁"
	if id not in ["SHOP_MEDICINE","SHOP_CANDY","SHOP_GIFTBOX"] and int(s.owned.get(id,0)) > 0:
		return "已经购买"
	return ""

func _acquire(id: String) -> void:
	s.owned[id] = int(s.owned.get(id,0))+1
	match id:
		"SHOP_MEDICINE":
			if s.get("health","Healthy") in ["Cold","Sick"]:
				s.health = "Healthy"
				s.owned[id] -= 1
		"SHOP_BED":
			if narrative: narrative.fire("EVT_NEW_BED")
		"SHOP_CLOTHES_1","SHOP_CLOTHES_2":
			s.outfit = id
			s.mood = mini(10,s.mood+2)
		"SHOP_CLOTHES_3":
			if s.stage != "Youth" or rng.randf() >= 0.3: s.outfit = id
			else: s.queue.append(["OC","今天不想穿。"])
		"SHOP_TEXTBOOK":
			s.stats.INT = mini(_c("STAT_MAX"),s.stats.INT+8)
			s.queue.append(["OC","书里为什么有“可食用部分”一章？"])

func buy(id: String) -> String:
	if id.begins_with("SHOP_CLOTHES_") and int(s.owned.get(id,0)) > 0:
		s.outfit = id
		return "已换上" + _name(id)
	var why = _shop_gate(id)
	if why: return why
	var cost = int(d.by[id].price)
	if s.money < cost: return "星币不足"
	s.money -= cost
	_acquire(id)
	s.log.append("%s　−%d" % [_name(id),cost])
	return "已购买" + _name(id)

func gift(id: String, who: String = "") -> String:
	if int(s.owned.get(id,0)) <= 0:
		return "没有这件物品"
	if who.is_empty():
		if id == "SHOP_CANDY": s.mood = mini(10,s.mood+1)
		elif id == "SHOP_MEDICINE" and s.get("health","Healthy") in ["Sick","Cold"]:
			s.health = "Healthy"
		else: return "暂时用不上"
	else:
		if id not in ["SHOP_CANDY","SHOP_GIFTBOX"] or not _alive(who):
			return "无法赠送"
		var add = 5 if id == "SHOP_GIFTBOX" else 3
		s.relations[who] = mini(100,s.relations.get(who,0)+add)
	s.owned[id] -= 1
	return "已使用" + _name(id) if who.is_empty() else "已将%s送给%s" % [_name(id),_name(who)]

func _sky_line(id: String, speaker: String = "OC") -> void:
	for row in d.lines.sky:
		if row.sky.begins_with(id):
			var text = row.get(s.stage,row.Youth)
			if text == "（同左）": text = row.Child
			s.queue.append([speaker,text.format({"res":_name(s.target)})])
			break

func sky(id: String, other: String = "") -> String:
	if id not in d.by or not id.begins_with("SKY_"): return "未知天象"
	if s.money < 0 and s.debt_total >= 2: return "请先还清欠租"
	var row = d.by[id]
	var cost = int(row.price) if id != "SKY_DROP" else 0
	if id == "SKY_DROP":
		if other.is_empty(): other = "SHOP_CANDY"
		var gate = _shop_gate(other)
		if gate: return gate
		cost = int(d.by[other].price) + 5
	if id == "SKY_FREEZE" and s.day < 17: return "第 17 天解锁"
	if id == "SKY_ERASE":
		if s.day < 29: return "第 29 天解锁"
		if s.cog <= 0: return "没有需要删除的记忆"
	if id in ["SKY_FREEZE","SKY_MEET","SKY_DREAM"] and not _alive(s.target):
		return "请选择一位居民"
	if id == "SKY_MEET":
		if other.is_empty(): other = "RES_WEN" if s.target == "RES_QIN" else "RES_KUI"
		if other == s.target or (other not in ["CAT","OC","第二名"] and not _alive(other)):
			return "请指定另一位居民"
	if s.money < cost and not (s.money < 0 and s.debt_total == 1): return "星币不足"
	s.money -= cost
	var extra = 0
	match id:
		"SKY_RAIN","SKY_SUN":
			s.weather = "雨" if id == "SKY_RAIN" else "晴"
			for i in range(int(s.turn),mini(s.get("weathers",[]).size(),int(s.turn)+2)):
				s.weathers[i] = s.weather
			if id == "SKY_RAIN": _sky_line(id)
		"SKY_DROP":
			_acquire(other)
			_sky_line(id)
		"SKY_DREAM":
			s.dreams.append([s.target,other if not other.is_empty() else "安慰"])
		"SKY_DARK":
			s.dark = 2
			s.emotion = "Scared"
			s.emotion_turns = 2
			if "ORD_G07" in s.held and s.turn < 10: s.o_record = false
			_sky_line(id)
		"SKY_MEET":
			if other in ["CAT","第二名"]:
				s.flags.harvest_cat = true
			else:
				s.meet_pair = [s.target,other]
				if "RES_QIN" in s.meet_pair and "RES_WEN" in s.meet_pair:
					s.qin_wen += 1
			s.meet_days.append(s.day)
			while not s.meet_days.is_empty() and s.meet_days[0] <= s.day-10: s.meet_days.pop_front()
			if s.meet_days.size() == 3 and _alive("RES_LUO"): _sky_line(id,"RES_LUO")
		"SKY_FREEZE":
			s.freeze = s.target
			var loc = s.get("places",{}).get(s.target,"")
			if loc and (loc == s.loc or s.places.values().count(loc) > 1):
				extra = 5
				_sky_line(id)
		"SKY_ERASE":
			_erase()
			if "ORD_Y07" in s.held: _cancel("ORD_Y07","Voided")
			s.board.erase("ORD_Y07")
	if id in ["SKY_DROP","SKY_RAIN","SKY_DARK"] and s.cog >= 1:
		s.close = mini(100,s.close+1)
	s.miracle = mini(100,s.miracle + int(row.miracle) + extra)
	if s.miracle >= 20: _observe("神迹")
	if s.miracle >= _c("MIRACLE_CULT"): s.flags.cult = true
	if s.miracle >= _c("MIRACLE_REBEL"): s.flags.rebel = true
	_log("天象",{"sky":row.name,"cost":cost})
	return "%s　−%d 星币" % [row.name,cost]

func auction() -> void:
	var lines = d.scenes.AUCTION
	if s.bids.is_empty():
		var grade = 4 * _c("STAT_GRADE_STEP")
		var mults = [
			["BUY_PUPU",1.2,1.5,0.2 if s.stats.BOD >= grade else 0.0],
			["BUY_ZERO",1.2,1.6,0.2 if s.stats.INT >= grade else 0.0],
			["BUY_AGATE",1.3,1.6,0.2 if maxi(s.stats.TAL,s.stats.CHA) >= grade else 0.0],
			["BUY_GUJI",1.0,1.2,0.3 if s.fame >= 60 else 0.0]
		]
		if s.rep >= 4: mults.append(["BUY_ANON",1.5,1.8,0.0])
		for i in range(mults.size()):
			var candidate = mults[i]
			var offer = roundi(value() * (rng.randf_range(candidate[1],candidate[2])+candidate[3]))
			var phrase = lines[i+2][1].replace("{bid%d}" % (i+1),str(offer)) if i < 4 else str(offer)
			s.bids.append([candidate[0],offer,phrase])
		s.bids.sort_custom(func(a,b): return a[1] < b[1])
		s.bid_max = s.bids.back()[1]
		s.auction_buyer = s.bids.back()[0]
	var args = {"name":s.oc_name,"ta":s.pronoun,"you":s.you,"valuation":value(),"bid_max":int(s.bid_max)}
	for i in range(lines.size()):
		if i == 2:
			for bid in s.bids:
				s.queue.append([bid[0],bid[2].format(args)])
		if i >= 2 and i <= 5: continue
		var text = lines[i][1]
		if text.begins_with("（认知≥3）") and s.cog < 3: continue
		if text.begins_with("（认知<3）") and s.cog >= 3: continue
		s.queue.append([lines[i][0],text.replace("（认知≥3）","").replace("（认知<3）","").format(args)])

