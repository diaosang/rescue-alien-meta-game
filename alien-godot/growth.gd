extends RefCounted
## 养成与纸条。所有跨回合的状态都在 s 内，预览合法性时不消耗随机数。

var s: Dictionary
var d: Dictionary
var rng: RandomNumberGenerator

const STAGES := ["Prologue","Child","Teen","Youth","Adult"]
const PEERS := ["RES_KUI","RES_YAN","RES_YE","RES_NUOMI","RES_DOUDOU","RES_JIAOJIAO","RES_LINJIAN","RES_XIAOYA"]
const TALENT := {
	"ACT_DRAW":"TAL_PAINTER","ACT_MUSIC":"TAL_VOICE","ACT_READ":"TAL_MEMORY",
	"ACT_SCHOOL":"TAL_MEMORY","ACT_THEATER":"TAL_ACTOR","ACT_CRAFT":"TAL_HANDY","ACT_CHORE":"TAL_HANDY"
}
const SPECIALTY := {"PAINT":"ACT_DRAW","MUSIC":"ACT_MUSIC","ACTING":"ACT_THEATER","CRAFT":"ACT_CRAFT","WRITING":"ACT_WRITE","COOKING":"ACT_COOK"}
const NAMES := {"BOD":"体能","INT":"智力","TAL":"才华","CHA":"魅力","WIL":"心性","PAINT":"绘画","MUSIC":"音乐","ACTING":"表演","CRAFT":"手工","WRITING":"写作","COOKING":"烹饪"}
const PRIORITY := {"GLITCH":120,"FIRST":100,"LOSS":100,"PROMISE_BROKEN":100,"PROMISE_KEPT":80,"FESTIVAL":80,"CRUSH":80,"FEAR":60,"SICK":60,"SKY":60,"WORK_SOLD":50,"FIGHT":40,"FRIEND":40,"QUIET":10}

func init_state() -> void:
	s.merge({"health":"Healthy","emotion":"Calm","emotion_turns":0,"savings":0,"lover":"","crush":"",
		"memories":[],"used_lines":{},"promises":[],"claimed":[],"familiarity":{},"act_counts":{},
		"p_kept":0,"p_broken":0,"p_sorry":0,"willing_days":0,"busy_days":0,"empty_days":0,
		"seen_loss":0,"truth":0,"diary_tag":"","locked":false,"bed_bonus":0,"last_pride":-100,
		"will_bonus":0,"declines":0,"eagers":0,"long_diary":false,"explore_step":0,"used_ps":"",
		"daily_mem":[],"daily_diary":"","daily_reply":"","su_hint":"","ps_reply":"","covered":false})

func _log(t:String) -> void:
	if t != "":
		s.log.append(t)

func _observe(key:String) -> void:
	for row in d.lines.observations:
		if row.key == key and row.text not in s.observations:
			s.observations.append(row.text)
			break

func _remember(tag:String, act:String = "", res:String = "", item:String = "") -> void:
	var m = {"day":s.day,"turn":s.turn,"tag":tag,"act":act,"res":res,"item":item}
	s.daily_mem.append(m)
	s.memories.append(m)
	if s.memories.size() > 20:
		s.memories.pop_front()

func _alive(id:String) -> bool:
	return id.begins_with("RES_") and id in d.by and id not in s.gone and (id != "RES_LINJIAN" or s.day >= 5)

func _friend() -> String:
	var best := ""
	for id in PEERS:
		if _alive(id) and (best == "" or s.relations.get(id,0) > s.relations.get(best,0)):
			best = id
	return best

func _target() -> String:
	var wanted:String = str(s.get("target",""))
	if _alive(wanted):
		return wanted
	var friend := _friend()
	return friend if friend != "" else ("RES_SU" if _alive("RES_SU") else "")

func _name(id:String) -> String:
	return d.by.get(id,{}).get("name", "婆婆" if _alive("RES_SU") else s.you)

func _stage() -> String:
	return "Child" if s.stage == "Prologue" else ("Youth" if s.stage == "Adult" else s.stage)

func _fill(t:String,act:String="",res:String="",other:Dictionary={}) -> String:
	var rival := "RES_YAN" if _alive("RES_YAN") else _friend()
	var f := _friend()
	for id in PEERS:
		if _alive(id) and s.relations.get(id,0) < 0 and (s.relations.get(rival,0) >= 0 or s.familiarity.get(id,0) > s.familiarity.get(rival,0)):
			rival = id
	var vars = {"name":s.oc_name,"ta":s.pronoun,"you":s.you,"friend":_name(f),"rival":_name(rival),
		"crush":_name(s.crush if _alive(s.crush) else f),"lover":_name(s.lover if _alive(s.lover) else f),
		"res":_name(res if res else _target()),"act":_name(act),"item":_name("ITEM_ART")}
	vars.merge(other,true)
	return t.format(vars)

func _first(flag:String,act:String="",res:String="") -> String:
	if s.flags.get(flag,false):
		return ""
	for row in d.lines.firstTimes:
		if row.flag == flag:
			s.flags[flag] = true
			var t = _fill(row.line,act,res)
			_log(t)
			if act:
				_remember("FIRST",act,res)
			return t
	return ""

func _slot(item:String) -> int:
	for i in s.bag.size():
		if s.bag[i].id == item:
			return i
	return -1

func _has(item:String) -> bool:
	return _slot(item) >= 0 or bool(s.flags.get(item,false)) or s.get("owned",{}).get(item,0)>0

func _take(item:String) -> bool:
	if s.get("owned",{}).get(item,0)>0:
		s.owned[item] -= 1
		return true
	var i := _slot(item)
	if i < 0:
		return false
	s.bag.remove_at(i)
	return true

func _give(item:String,q:int=0,subject:String="",keep:bool=false) -> void:
	s.bag.append({"id":item,"quality":q,"subject":subject,"keep":keep})
	_log("获得 · " + _name(item) + ("　质量 %d" % q if q > 0 else ""))

func _mood_emotion() -> String:
	if s.mood >= 8: return "Happy"
	if s.mood >= 5: return "Calm"
	if s.mood >= 3: return "Hurt"
	return "Sad"

func _limit() -> void:
	s.mood = clampi(s.mood,0,10)
	s.stamina = clampi(s.stamina,0,s.max_stamina)
	s.close = clampi(s.close,0,100)
	s.trust = clampi(s.trust,0,60 if s.cog >= 4 else 100)
	s.fame = clampi(s.fame,0,100)
	if s.emotion_turns <= 0:
		s.emotion = _mood_emotion()

func morning() -> void:
	init_state()
	s.merge({"declines":0,"eagers":0,"will_bonus":0,"daily_mem":[],"long_diary":false,"claimed":[],
		"covered":false,"explore_step":0,"daily_diary":"","diary_tag":"","daily_reply":"","ps_reply":"",
		"su_hint":"","used_ps":"","locked":false},true)
	s.ps = ""
	s.loc = "LOC_HOME"
	var base = d.constants.stages[STAGES.find(s.stage)]
	s.max_stamina = int(base.staminaMax) + mini(2,int(s.stats.BOD/50.0)) + int(s.bed_bonus)
	s.bed_bonus = 0
	if s.get("tired_until",-1) >= s.day: s.max_stamina -= 2
	if s.health in ["Sick","Injured"]:
		s.max_stamina -= 3
		_remember("SICK")
		_first("first_sick")
	s.stamina = s.max_stamina
	var aim := 7 if s.personality.get("OPT",0)>0 else 6
	s.mood += clampi(aim-s.mood,-2,2)
	if s.day == 17: _first("first_stage_teen")
	if s.day == 29: _first("first_stage_youth")
	if s.money < 0: _first("first_debt")
	if s.stage == "Youth":
		var available := [0,1,2,3,4,5,6,7,8,9]
		var count := 1 + int(s.close < 40) + int(s.personality.get("OBE",0) < 0)
		for n in count:
			s.claimed.append(available.pop_at(rng.randi_range(0,available.size()-1)))
		s.claimed.sort()
		_observe("圈格")
		_first("first_claim")
	elif s.stage == "Adult":
		s.claimed = [5,6,7,8,9]
	if _alive("RES_SU") and rng.randf() < 0.1:
		var possible = [s.health=="Cold", int(s.day)%4==0 and "ACT_LAKE" in s.plan, s.busy_days>=3,
			s.fear=="打雷" and s.weather in ["雨","雷雨"], s.day>=20 and s.flags.get("bai_oracle",false),
			_has("ITEM_BISCUIT_BOX") and not s.flags.get("box_open",false)]
		var idx := possible.find(true)
		if idx >= 0: s.su_hint = _fill(d.lines.suHints[idx].text)
	_limit()

func _rain(i:int) -> bool:
	if i == int(s.turn):
		return s.weather in ["雨","雷雨","Rain","Storm"]
	var forecast = s.get("forecast",[])
	return forecast is Array and forecast.size() == 5 and forecast[int(i/2.0)] in ["雨","雷雨","Rain","Storm"]

func valid(id:String,i:int,own:bool=false) -> String:
	if i < int(s.turn) or i >= 10: return "这一格已结束"
	if not own and i in s.claimed: return d.ui.ui_slot_claimed
	if id == "ACT_FREE": return ""
	if not id in d.by: return "行动未开放"
	var a = d.by[id]
	if "out" in a.tags and s.get("indoor_until",-1)>=s.day: return "今天不能出门"
	var stage_index := STAGES.find(a.minStage)
	if STAGES.find(s.stage) < stage_index:
		return d.constants.stages[stage_index].name + "开放"
	var n = int(a.turns) if id != "ACT_ORDER" else 1
	if i+n>10: return "需要连续 %d 回合" % n
	for k in range(i,i+n):
		if not own and k in s.claimed: return d.ui.ui_slot_claimed
		if "out" in a.tags and _rain(k): return "雨天不能安排户外行动"
	match id:
		"ACT_SCHOOL":
			if i not in [0,2]: return a.segment
		"ACT_MARKET","ACT_CLINIC","ACT_HELP","ACT_JOB":
			if i<2 or i+n>8: return a.segment
		"ACT_THEATER","ACT_DATE":
			if id=="ACT_DATE" and not _alive(s.lover): return "需要恋人"
			if i<4: return a.segment
		"ACT_LAKE":
			if i>=8 and int(s.day)%4!=2: return a.segment
		"ACT_EXPLORE":
			if i>=4: return a.segment
		"ACT_NIGHTWALK":
			if i<8: return a.segment
		"ACT_VISIT":
			if _target()=="": return "没有可以拜访的人"
		"ACT_ORDER":
			if s.get("held",{}).is_empty(): return "请先接单"
	return ""

func _anchor(id:String) -> String:
	var a = d.by[id]
	for raw in s.anchors:
		var anchor = str(raw).strip_edges().trim_prefix("TA 绝不会").trim_prefix("绝不").trim_prefix("不")
		if anchor.length() < 2: continue
		if anchor in a.name or a.name in anchor or a.get("anchorTag","") == anchor:
			return str(raw)
		if anchor in ["出门","外出"] and "out" in a.tags: return str(raw)
		if id=="ACT_NIGHTWALK" and anchor in ["夜间出门","晚上出门","夜里出门"]: return str(raw)
		if id=="ACT_EXPLORE" and anchor in ["去森林","进森林","靠近雾墙"]: return str(raw)
		if id=="ACT_LAKE" and anchor in ["钓鱼","伤害小动物","去湖边"]: return str(raw)
	return ""

func _talent(id:String) -> bool:
	return id in TALENT and TALENT[id] in s.talents

func _likes(id:String) -> bool:
	for tag in d.by[id].tags:
		if tag in s.likes: return true
	return id in s.likes

func _threshold() -> int:
	return 3 + signi(s.personality.get("DIS",0))

func _streak(id:String) -> int:
	var count := 0
	for i in range(s.done.size()-1,-1,-1):
		if s.done[i]!=id: break
		count += 1
	return count

func _will(id:String) -> int:
	var w := 50 + 15*int(_likes(id)) + 5*int(_talent(id))
	if (s.fear=="打雷" and "out" in d.by[id].tags and _rain(s.turn)) or (s.fear=="黑" and (id=="ACT_NIGHTWALK" or id=="ACT_EXPLORE")) or (s.fear=="被人盯着" and id in ["ACT_THEATER","ACT_ORDER"]) or (s.fear=="狗" and id=="ACT_VISIT" and s.target=="RES_KUI"):
		w -= 15
	w += int((s.mood-5)*4) + int((s.trust-50)/5.0) - 10*int(s.stamina<=2)
	w -= 15*int(_streak(id)>=_threshold()-1)
	var ext:int = s.personality.get("EXT",0)
	var obe:int = s.personality.get("OBE",0)
	if id in ["ACT_VISIT","ACT_MARKET","ACT_THEATER"]: w += ext*5
	elif ext < 0 and id in ["ACT_READ","ACT_IDLE"]: w -= ext*5
	if obe>0: w += 3*obe
	elif id in ["ACT_SCHOOL","ACT_CHORE","ACT_STUDY"]: w += 5*obe
	w += int({"Calm":5,"Hurt":-5,"Sad":-10}.get(s.emotion,0)) - int(s.stats.WIL/40.0)*2
	return clampi(w+int(s.will_bonus),0,100)

func _wish(exclude:String="") -> String:
	var best := "ACT_REST"
	var high := -1000
	for a in d.actions:
		var id:String = a.id
		if id == exclude or id in ["ACT_ORDER","ACT_FREE"] or a.turns!=1: continue
		if STAGES.find(s.stage)<STAGES.find(a.minStage) or _anchor(id)!="": continue
		if "out" in a.tags and (_rain(s.turn) or s.emotion=="Scared" or s.health in ["Sick","Injured"]): continue
		if valid(id,s.turn,true)!="": continue
		var score := 20*int(_likes(id))+7*int(_talent(id))+8*int(s.loc in a.location)
		score -= 15*int(s.done.count(id))+20*int(_streak(id)>0)
		if s.emotion=="Curious" and "out" in a.tags: score+=8
		if s.stamina<=2 and id=="ACT_REST": score+=80
		if s.mood<4 and "-1" in a.cost: score+=20
		if id=="ACT_SU" and not _alive("RES_SU"): score-=10
		score += rng.randi_range(0,4)
		if score>high:
			best=id
			high=score
	return best

func _order_action() -> String:
	var by_order := {"ORD_G01":"ACT_DRAW","ORD_G02":"ACT_CRAFT","ORD_G03":"ACT_MUSIC","ORD_G04":"ACT_COOK","ORD_G05":"ACT_WRITE","ORD_G06":"ACT_THEATER","ORD_G08":"ACT_SU","ORD_C03":"ACT_SU","ORD_C04":"ACT_MARKET","ORD_C09":"ACT_VISIT","ORD_C10":"ACT_CHORE","ORD_T01":"ACT_VISIT","ORD_T05":"ACT_CLINIC"}
	for order in s.get("held",{}):
		if order not in by_order: continue
		var id = by_order[order]
		if valid(id,s.turn,true)=="": return id
	return "ACT_DRAW"

func _adult_action() -> String:
	var highest := "PAINT"
	for key in SPECIALTY:
		if s.skills.get(key,0) > s.skills.get(highest,0): highest=key
	var choices := ["ACT_VISIT","ACT_SU",SPECIALTY[highest],"ACT_LAKE","ACT_IDLE"]
	var idx := clampi(int(s.turn)-5,0,choices.size()-1)
	return choices[idx]

func _micro(id:String,step:int) -> Array[String]:
	var list:Array[String]=[]
	if id=="ACT_SU" and not _alive("RES_SU"): return list
	if id=="ACT_EXPLORE":
		match step:
			0:
				if _alive("RES_YE"): list.append("跟他走")
				list.append("走大路")
			1: list.assign(["循声去找","躲起来","原路返回"])
			_:
				list.assign(["摸一下雾","捡起地上的鞋","喊“有人吗”"])
				if s.flags.get("explorations",0)>1: list.append("往左边走")
		return list
	for row in d.lines.micro:
		if row.action != id: continue
		if row.option in ["带零食","杂货铺"] and not _has("SHOP_CANDY"): continue
		if row.option=="带一幅画" and not _has("ITEM_ART"): continue
		if row.option=="给 TA 盖被子" and s.covered: continue
		if row.option=="婆婆教的老歌" and not _alive("RES_SU"): continue
		if row.option=="画想起的人" and not s.gone.size(): continue
		if row.option=="举手" and "当众发言" in s.anchors: continue
		if row.option=="上台试试" and "上台" in s.anchors: continue
		list.append(row.option)
	return list

func prepare(id:String) -> Dictionary:
	var ceremony:bool = s.stage=="Adult" and s.turn>=5
	var free:bool = (id=="ACT_FREE" or s.turn in s.claimed) and not ceremony
	var custom := ""
	var anchor := ""
	var original := id
	var rain := false
	if ceremony: id = _adult_action()
	elif id=="ACT_FESTIVAL": id = ["ACT_SU","ACT_LAKE","ACT_LAKE","ACT_MARKET"][int(s.day)%4]
	elif id=="ACT_ORDER": id = _order_action()
	if not id in d.by: free=true
	var wish := _wish(id)
	if free:
		id = wish
	elif not ceremony:
		anchor = _anchor(id)
		if anchor:
			id = wish
			custom = "Anchor"
		elif "out" in d.by[id].tags:
			if s.health in ["Sick","Injured"] or s.get("indoor_until",-1)>=s.day:
				custom = "Tired"
				id = "ACT_REST"
			elif s.emotion=="Scared" or (s.fear=="打雷" and s.weather=="雷雨"):
				custom = "Scared"
				id = "ACT_SU" if _alive("RES_SU") else "ACT_IDLE"
			elif _rain(s.turn):
				id = "ACT_IDLE"
				rain = true
	if s.stamina<=0 and not ceremony:
		id = "ACT_REST"
		if not custom: custom = "Tired"
	if _anchor(id) and not ceremony:
		anchor = _anchor(id)
		id = _wish(id)
		custom = "Anchor"
	var w := _will(id)
	if free or custom or ceremony or rain: w=maxi(w,45)
	if w<20 and s.declines >= int({"Child":1,"Teen":2,"Youth":999}[_stage()]):
		w=20
	if w<20:
		custom="Refuse"
		if _stage()!="Child": id=wish
	var step := int(s.explore_step) if not s.done.is_empty() and s.done.back()=="ACT_EXPLORE" else 0
	var options:Array[String]=[]
	if not free and not ceremony and not custom and not rain:
		options = _micro(id,step)
	var prompt:String = d.by[id].micro
	if id=="ACT_EXPLORE":
		prompt = _fill(d.locations.back().explore[step].desc)
	var proposal := _fill(d.lines.will[1][_stage()],id,_target(),{"wish":_name(wish)})
	return {"id":id,"will":w,"wish":wish,"bargain":w>=20 and w<45,"micro":options,
		"custom":custom,"anchor":anchor,"original":original,"rain":rain,"free":free,"step":step,
		"prompt":prompt,"proposal":proposal,"ceremony":ceremony}

func _change(id:String,n:int,familiar:bool=false) -> void:
	if not _alive(id): return
	var table = s.familiarity if familiar else s.relations
	table[id] = clampi(table.get(id,0)+n,0 if familiar else -100,100)
	if familiar and table[id]>=30 and id in PEERS: _first("first_friend","ACT_VISIT",id)

func _level(key:String) -> int:
	return mini(10,1+int(s.skills.get(key,0)/15.0))

func _multiplier(a:Dictionary,m:float) -> float:
	if s.mood<4:
		_observe("心情低")
		m*=0.5
	if s.stamina<=2 and not ("TAL_NIGHTOWL" in s.talents and s.turn>=8):
		_observe("疲劳")
		m*=0.5
	if _talent(a.id) and a.id not in s.done:
		_observe("天赋")
		m*=1.5
	if _streak(a.id)+1>=_threshold():
		_observe("重复")
		m*=0.5
	if s.emotion=="Sad": m*=0.5
	if s.emotion=="Nervous" and a.id=="ACT_THEATER" and not _talent(a.id):
		m*=1.5 if s.stats.WIL>=80 else 0.5
	return m

func _add_stat(key:String,n:int) -> void:
	var table = s.stats if key in s.stats else s.skills
	table[key]=clampi(table.get(key,0)+n,0,200 if key in s.stats else 135)

func _apply_gain(a:Dictionary,factor:float) -> void:
	var add := 0
	var tags:Array = a.tags
	if s.emotion=="Happy" or (s.emotion=="Nervous" and a.id=="ACT_THEATER" and _talent(a.id)):
		add=int("art" in tags or "social" in tags)
	if s.emotion=="Curious": add=int("study" in tags or "adventure" in tags)
	var gain:String = a.gain
	var cost = a.cost.split(" ")[0].split(",")
	if a.id=="ACT_HELP": gain = "BOD+1" if s.loc=="LOC_MARKET" else "CHA+1"
	if a.id=="ACT_SU" and not _alive("RES_SU"):
		gain="WIL+2"
		cost=["0","1"]
	for pair in (gain+" "+a.skill).split(" "):
		var parts = pair.split("+")
		if parts.size()!=2 or parts[0] not in NAMES: continue
		var bonus := add + int(s.emotion=="Angry" and parts[0]=="BOD")
		_add_stat(parts[0],maxi(1,roundi(int(parts[1])*factor))+bonus)
	s.stamina -= int(cost[0])
	s.mood -= int(cost[1])
	if "out" in tags and s.weather=="雪":
		s.stamina-=1
		_first("first_snow",a.id)
		if not _has("SHOP_CLOTHES_1") and rng.randf()<0.3: s.health="Cold"
	match a.id:
		"ACT_READ":
			if _has("SHOP_SHELF"): _add_stat("INT",1)
		"ACT_DRAW":
			if _has("SHOP_PAINTSET"): _add_stat("PAINT",1)
		"ACT_MUSIC":
			if _has("SHOP_HARMONICA"): _add_stat("MUSIC",1)
		"ACT_COOK":
			if "TAL_APPETITE" in s.talents: s.mood+=1
		"ACT_REST":
			if "TAL_APPETITE" in s.talents: s.stamina+=1
			if _has("SHOP_BED"): s.stamina+=1
			if s.health=="Cold": s.health="Healthy"
		"ACT_SCHOOL":
			if s.day==1: _first("first_school",a.id)
		"ACT_VISIT":
			_change(_target(),2)
			_remember("FRIEND",a.id,_target())
		"ACT_HELP","ACT_JOB":
			if _streak(a.id)%2==1:
				s.savings+=5 if a.id=="ACT_HELP" else 15
				_first("first_paid",a.id)
		"ACT_DATE":
			_remember("CRUSH",a.id,s.lover)
		"ACT_NIGHTWALK":
			if rng.randf()<0.15:
				s.health="Injured"
				s.mood-=1
	if s.emotion=="Angry" and "social" in tags and rng.randf()<0.3:
		_change(_target(),-3)
		_remember("FIGHT",a.id,_target())

func _produce(id:String,opt:String,res:String) -> String:
	var q := 0
	var subject := ""
	var item:String = d.by[id].output
	match id:
		"ACT_DRAW":
			q=int(s.stats.TAL/2.0)+_level("PAINT")*8+10*int(_talent(id))+5*int(_has("SHOP_PAINTSET"))+rng.randi_range(0,10)
			if opt=="画猫": q+=5
			subject="猫" if opt=="画猫" else res
		"ACT_MUSIC": q=int(s.stats.TAL/2.0)+_level("MUSIC")*8+rng.randi_range(0,10)
		"ACT_CRAFT":
			q=int(s.stats.TAL/3.0+s.stats.BOD/6.0)+_level("CRAFT")*8-5*int(opt=="用纸")
			subject={"用瓶盖":"瓶盖小乐队","用纸":"纸鸟","用捡来的零件":"小风车"}.get(opt,"")
		"ACT_WRITE":
			q=int(s.stats.INT/4.0+s.stats.TAL/4.0)+_level("WRITING")*8+5*int(opt=="写故事")
		"ACT_COOK":
			q=int(s.stats.BOD/4.0)+_level("COOKING")*10+5*int(opt=="放糖")+10*int(_take("ITEM_FISH"))
			if opt.begins_with("做给别人"): return _name(res)+" · "+_name(item)
		"ACT_SU":
			if opt!="帮她煮汤": return ""
			item="ITEM_SOUP_SU"
			q=120
		"ACT_LAKE":
			var odds:float = {"现在收线":0.4,"再等等":0.6}.get(opt,0.3)
			var roll := rng.randf()
			if roll<odds: item="ITEM_FISH"
			elif roll<odds+0.1: item="ITEM_BOTTLE"
			else: return ""
		_: return ""
	_give(item,q,subject,s.stage=="Child" and q>0 and rng.randf()<0.2)
	return _name(item)+(" %d" % q if q else "")

func _explore(step:int,opt:String) -> String:
	var text := ""
	s.explore_step=(step+1)%3
	if step==0: s.flags.explorations=int(s.flags.get("explorations",0))+1
	if step==2:
		s.loc="LOC_FOG"
		text=_first("first_fog","ACT_EXPLORE")
		if rng.randf() < maxf(0.0,0.2-s.stats.BOD/1000.0): s.health="Injured"
	match opt:
		"跟他走":
			_add_stat("BOD",3)
			_change("RES_YE",10,true)
			s.explore_step=2
		"走大路": _add_stat("WIL",1)
		"循声去找":
			_change("RES_AJIU",5,true)
			if _alive("RES_AJIU"): text=d.by.RES_AJIU.greetLine
		"躲起来": s.flags.saw_collar=1
		"原路返回": s.explore_step=0
		"摸一下雾":
			_add_stat("WIL",2)
			s.emotion="Scared"
			s.emotion_turns=3
			_remember("FEAR","ACT_EXPLORE")
		"捡起地上的鞋":
			if not _has("ITEM_QIN_SHOE") and not s.flags.get("picked_shoe",false):
				s.flags.picked_shoe=true
				_give("ITEM_QIN_SHOE")
		"喊“有人吗”":
			s.flags.heard_laohui=1
			text="“回去。”"
		"往左边走":
			s.loc="LOC_OBS"
			s.flags.obs_open=true
			if not _has("ITEM_FLO_LOG"):
				_give("ITEM_FLO_LOG")
				s.truth+=1
	if opt in ["跟他走","原路返回"] or (step==2 and s.turn>0 and s.done.size()>=1 and s.done.back()=="ACT_EXPLORE"):
		var idx := int(s.turn) + (2 if opt=="跟他走" else 1)
		if idx<s.plan.size() and s.plan[idx]=="ACT_EXPLORE": s.plan[idx]="ACT_FREE"
	return text

func _interact(id:String,opt:String,res:String) -> String:
	if opt=="": return ""
	var text := ""
	for row in d.lines.micro:
		if row.action==id and row.option==opt:
			text=row.line
			break
	match opt:
		"故事书": _add_stat("WIL",1)
		"图鉴","不举手","递药": _add_stat("INT",1)
		"字典":
			_add_stat("INT",1)
			s.flags.dictionary=true
		"画在场的人": _change(res,2)
		"画想起的人": _remember("LOSS",id,res)
		"婆婆教的老歌": _change("RES_SU",1)
		"自己编": _add_stat("MUSIC",1)
		"学鸟叫":
			if s.familiarity.get("RES_AJIU",0)>0: _change("RES_AJIU",2)
		"用捡来的零件": _add_stat("BOD",1)
		"写日记":
			s.long_diary=true
			s.close+=1
		"写信（选收信人）","做给别人（选人）": _change(res,3)
		"放糖","一起晒太阳","爬上屋顶": s.mood+=1
		"收拾阁楼":
			s.flags.attic=s.day
			if rng.randf()<0.2: s.flags.old_parts=int(s.flags.get("old_parts",0))+1
		"收拾床底":
			if s.flags.get("lost_bead",false) and not _has("ITEM_BEAD"):
				_give("ITEM_BEAD")
				s.flags.lost_bead=false
		"擦门框": s.flags["height_%d"%s.day]=true
		"听婆婆讲故事":
			_add_stat("WIL",1)
			if rng.randf()<0.05: s.truth+=1
		"帮婆婆穿针": _add_stat("CRAFT",1)
		"举手":
			_add_stat("CHA",1)
			if rng.randf()<0.3: s.mood+=1
		"坐谁旁边（选同学）": _change(res,5,true)
		"面包店":
			_change("RES_QIN",1)
			if rng.randf()<0.3: s.stamina+=1
		"杂货铺":
			if _take("SHOP_CANDY"): text+="\n"+d.scenes.TOWN_GOSSIP[rng.randi_range(0,2)][1]
		"看排练": _add_stat("ACTING",1)
		"上台试试":
			_add_stat("CHA",1)
			s.emotion="Nervous"
			s.emotion_turns=2
		"帮忙拉幕": _change("RES_BIAO",2)
		"再等等": s.mood-=1
		"抬头看天":
			if s.cog>=1 and s.weather=="晴": s.close+=1
			s.flags.lake_look=s.day
		"抄病历":
			s.flags.copies=int(s.flags.get("copies",0))+1
			if int(s.flags.copies)%3==0: _give("ITEM_BAI_NOTES")
		"看白医生写字": _change("RES_BAI",3,true)
		"带零食":
			if _take("SHOP_CANDY"): _change(res,3)
		"带一幅画":
			var i := _slot("ITEM_ART")
			for j in s.bag.size():
				if s.bag[j].id=="ITEM_ART" and s.bag[j].get("subject","")==res:
					i=j
					break
			if i>=0:
				_change(res,10 if s.bag[i].get("subject","")==res else 3)
				s.bag.remove_at(i)
		"空手去": _change(res,3,true)
		"给 TA 盖被子":
			s.covered=true
			s.mood+=1
		"去湖边":
			s.loc="LOC_LAKE"
			_change(res,3)
		"去剧场":
			s.loc="LOC_THEATER"
			_change(res,2)
			_add_stat("CHA",1)
		"去屋顶":
			s.loc="LOC_HOME"
			_change(res,3)
			if s.cog>=2: s.close-=1
		"往森林走":
			s.loc="LOC_FOREST"
			if rng.randf()<0.2: _change("RES_AJIU" if rng.randf()<0.5 else "RES_LAOHUI",5,true)
		"往镇长家走":
			s.loc="LOC_MAYOR"
			if s.day>=20: s.flags.heard_oracle_box=1
		"爬上屋顶": s.loc="LOC_HOME"
	return _fill(text,id,res)

func _pick(pool:Array) -> String:
	if pool.is_empty(): return ""
	var fresh := []
	for line in pool:
		if line=="—" or ("{lover}" in line and not _alive(s.lover)): continue
		if s.day-s.used_lines.get(line,-100)>=3: fresh.append(line)
	if fresh.is_empty(): fresh=pool
	var text:String=fresh[rng.randi_range(0,fresh.size()-1)]
	s.used_lines[text]=s.day
	return text

func _tail(id:String) -> String:
	if rng.randf()>=0.3: return ""
	var keys := []
	for j in range(s.memories.size()-1,-1,-1):
		var m=s.memories[j]
		if m.tag=="FRIEND": keys.append(0)
		if m.act=="ACT_SU" and _alive("RES_SU"): keys.append(1)
		if m.act==id and s.day-m.day<=3: keys.append(2)
		if m.tag=="LOSS": keys.append(3)
		if m.act==id and s.day-m.day==4: keys.append(5)
	if not s.promises.is_empty(): keys.append(4)
	if s.cog>=1: keys.append(6)
	if not keys.size(): return ""
	var k=keys.min()
	return _fill(d.lines.memoryTails[k].text,id,s.gone.back() if k==3 and s.gone.size() else "")

func _reaction(id:String,low:bool,p:Dictionary,res:String,special:String) -> String:
	if p.ceremony:
		var text:String=d.lines.ceremonySlots[int(s.turn)-5].line
		if "／" in text: text=text.split("／")[int(not _alive("RES_SU"))]
		return _fill(text,id,res)
	if p.custom or _streak(id)+1>=_threshold():
		var key:String = p.custom if p.custom else "Repeat"
		for row in d.lines.will:
			if key in row.type:
				return _fill(row[_stage()],p.original if p.original in d.by else id,res,{"wish":_name(p.wish),"alt":_name(id),"anchor":p.anchor})
	if s.stage=="Prologue":
		for row in d.lines.prologue:
			if row.action==("ACT_FREE" if p.free else id): return _fill(row.text,id,res)
	if id=="ACT_SU" and not _alive("RES_SU"):
		return d.lines.ceremonySlots[1].line.split("／")[1]
	if special: return special
	if s.cog>=3 and s.trust<50 and rng.randf()<0.3:
		for row in d.lines.cog3:
			if row.action==id: return _fill(row.text,id,res)
	var pool := []
	for table in [d.lines.reactions,d.lines.reactions2]:
		for row in table:
			if id in row.action.split(" / "):
				var line = row[_stage()]["LOW" if low else "GOOD"]
				if line!="—": pool.append(line)
	if pool.is_empty():
		for row in d.lines.emotionIdle:
			if row.emotion==s.emotion: pool.append(row[_stage()])
	return _fill(_pick(pool),id,res)+_tail(id)

func _check_promises(id:String) -> void:
	for p in s.promises.duplicate():
		if p.wishAction==id:
			s.trust+=5
			s.p_kept+=1
			_remember("PROMISE_KEPT",id)
			_log(_fill(d.lines.will[8][_stage()],id))
		elif id=="" and p.dueDay<=s.day:
			s.trust-=8
			s.p_broken+=1
			_remember("PROMISE_BROKEN",p.wishAction)
			_log(_fill(d.lines.will[9][_stage()],p.wishAction))
		else: continue
		s.promises.erase(p)
		_observe("承诺")

func _results(old:Dictionary,product:String) -> String:
	var changes := []
	for k in NAMES:
		var now:int=s.stats.get(k,s.skills.get(k,0))
		var diff:int=now-int(old[k])
		if not diff: continue
		changes.append("%s%+d" % [NAMES[k],diff])
		if k in s.stats:
			var grade := int(now/40.0)
			if grade>int(old[k]/40.0):
				for row in d.lines.gradeUp:
					if row.stat==k: _log(_fill(row["EDCBAS"[grade]]))
		elif _level(k)>1+int(old[k]/15.0) and _level(k) in [5,8,10]:
			for row in d.lines.skillMilestones:
				if row.skill==k: _log(_fill(row["lv%d"%_level(k)]))
	if old.stamina!=s.stamina: changes.append("体力%+d" % (s.stamina-old.stamina))
	if old.mood!=s.mood: changes.append("心情%+d" % (s.mood-old.mood))
	if old.savings!=s.savings: changes.append("存款%+d" % (s.savings-old.savings))
	if product: changes.append(product)
	return "  ".join(changes)

func execute(prep:Dictionary,choice:int,bargain:String) -> Dictionary:
	var id:String=prep.id
	var opt:String=prep.micro[choice] if choice>=0 and choice<prep.micro.size() else ""
	var factor := 1.0
	var old:Dictionary=s.stats.duplicate()
	old.merge(s.skills)
	old.merge({"mood":s.mood,"stamina":s.stamina,"savings":s.savings})
	if prep.bargain:
		_observe("讨价还价")
		match bargain:
			"switch":
				id=prep.wish
				opt=""
			"insist":
				factor=0.5
				s.trust-=2
			"yes":
				s.promises.append({"wishAction":prep.wish,"dueDay":s.day+2})
				_log("承诺 · 第 %d 天前%s" % [s.day+2,_name(prep.wish)])
	elif prep.will>=75:
		s.eagers+=1
		factor=1.5
		_observe("意愿")
	elif prep.will<20:
		s.declines+=1
		if _stage()=="Child": factor=0.5
		if _stage()=="Teen": _first("first_lie",id)
	if prep.anchor: _observe("锚点")
	var a=d.by[id]
	var res := _target()
	if id=="ACT_DATE": res=s.lover
	elif opt=="画想起的人" and s.gone.size(): res=s.gone.back()
	elif opt.begins_with("坐谁旁边") and res not in PEERS: res=_friend()
	if id in ["ACT_VISIT","ACT_DATE"]:
		s.loc=s.get("places",{}).get(res,"LOC_HOME")
		if s.loc=="LOC_HOME_OWN": s.loc="LOC_HOME"
	elif id=="ACT_NIGHTWALK": s.loc="LOC_LAKE"
	elif s.loc not in a.location: s.loc=a.location.split(" / ")[0]
	if prep.rain:
		s.loc="LOC_MARKET"
		_observe("天气")
		_first("first_rain_out",id)
		if not _has("SHOP_UMBRELLA") and rng.randf()<0.5: s.health="Cold"
	if s.emotion=="Scared" or prep.custom=="Scared": _remember("FEAR",id)
	if not prep.free and prep.original==id: _check_promises(id)
	if prep.original=="ACT_ORDER": s.flags.order_actions=int(s.flags.get("order_actions",0))+1
	if s.stats.INT>=120 and s.flags.get("order_actions",0)>=3: s.cog=maxi(3,s.cog)
	if s.cog>=3: _first("first_seen_board",id)
	var special := _explore(prep.step,opt) if id=="ACT_EXPLORE" else _interact(id,opt,res)
	var low:bool = old.mood<4 or old.stamina<=2 or factor==0.5
	var interaction_mood:int=s.mood-old.mood
	var interaction_stamina:int=s.stamina-old.stamina
	s.mood=old.mood
	s.stamina=old.stamina
	var mul := _multiplier(a,factor)
	_apply_gain(a,mul)
	s.mood+=interaction_mood
	s.stamina+=interaction_stamina
	var product := _produce(id,opt,res)
	var line := _reaction(id,low,prep,res,special)
	if id not in s.act_counts: _remember("FIRST",id,res)
	else: _remember("QUIET",id,res)
	s.act_counts[id]=int(s.act_counts.get(id,0))+1
	if s.emotion_turns>0: s.emotion_turns-=1
	_limit()
	return {"id":id,"line":line,"gain":_results(old,product)}

func postscript(id:String) -> String:
	if not s.get("used_ps","").is_empty():
		return s.ps_reply
	var row = null
	for x in d.lines.postscripts:
		if x.id==id: row=x; break
	if row==null: return ""
	s.used_ps=id
	s.ps=id
	match id:
		"PS_01": s.mood += 2 if s.stage=="Winter" or s.weather=="雪" else 1
		"PS_02": s.close+=1
		"PS_03":
			s.will_bonus+=10
			s.trust+=1
		"PS_04":
			if s.day-int(s.last_pride)>=3:
				s.mood+=2
				s.last_pride=s.day
		"PS_05": s.bed_bonus+=1
		"PS_06":
			if s.p_broken>0 and s.p_sorry<=s.p_broken:
				s.trust+=3
				s.p_sorry+=1
		"PS_07": s.flags.fog_safe=s.day
		"PS_08": s.close+=2
	s.ps_reply=_fill(row["reply"+_stage()])
	_limit()
	return s.ps_reply

func _top_tag() -> String:
	var best := "QUIET"
	var score := -1
	for m in s.daily_mem:
		var p: int = int(PRIORITY.get(m.tag,10))
		if p>=score:
			score=p
			best=m.tag
	return best

func diary() -> String:
	var tag: String = _top_tag()
	var row = null
	for x in d.lines.diary:
		if x.tag.split(" ")[0] == tag:
			row=x; break
	if row==null:
		for x in d.lines.diary2:
			if x.tag.split(" ")[0] == tag:
				row=x; break
	var text := "今天没什么事。"
	if row!=null:
		text=row[_stage()]
		if s.locked and s.stage in ["Teen","Youth"]: text="（这一页锁住了）"
	text=_fill(text)
	s.diary_tag=tag
	s.daily_diary=text
	s.history.append({"day":s.day,"age":s.age,"tag":tag,"text":text,"mood":s.emotion,"locked":s.locked})
	return text

func reply() -> String:
	if not s.daily_reply.is_empty(): return s.daily_reply
	var tag: String = str(s.diary_tag if s.diary_tag else _top_tag())
	var source := "GENERAL"
	if tag in ["PROMISE_KEPT","PROMISE_BROKEN","LOSS","WORK_SOLD","FIGHT","FESTIVAL","SICK","SKY","CRUSH"]:
		source=tag
	if s.trust<30: source="LOW_TRUST（信任<30）"
	elif s.trust>=80: source="HIGH_TRUST（信任≥80）"
	var row = null
	for x in d.lines.noteReplies:
		if x.tag==source: row=x; break
	if row==null:
		for x in d.lines.noteReplies:
			if x.tag=="GENERAL": row=x; break
	if row!=null: s.daily_reply=_fill(row[_stage()])
	if s.daily_reply.is_empty(): s.daily_reply="（背面没有字。）"
	_observe("回信")
	return s.daily_reply

func tick_day_end() -> Dictionary:
	_check_promises("")
	var diary_text:=diary()
	var reply_text:=reply()
	var daily:=int(s.get("daily_cost",0))
	var rent:=0
	for row in d.constants.rent:
		if int(row.day)==s.day: rent=int(row.rent)
	s.money-=daily+rent
	if s.money<0:
		s.debt=int(s.get("debt",0))+1
		s.debt_total=int(s.get("debt_total",0))+1
	s.history.append({"day":s.day,"cost":daily,"rent":rent})
	return {"diary":diary_text,"reply":reply_text,"daily_cost":daily,"rent":rent,"money":s.money}

func valuation() -> int:
	var total:=0
	for key in s.stats: total+=int(s.stats[key])
	for key in s.skills: total+=40*_level(key)
	return 500+3*total+10*int(s.fame)

func buyout() -> int:
	return roundi(valuation()*0.6)
