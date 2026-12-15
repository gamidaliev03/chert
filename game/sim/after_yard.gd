extends RefCounted

## One release card is shared by the traffic court and the older
## neighbourhood trial. A stamp affects the named people outside the gate.
const Rep:=preload("res://sim/infamy.gd")


static func settle(rep:Rep,file:String,result:Dictionary,minutes:int) -> bool:
	if file.is_empty() or result.get("practice",false) or result.get("outcome","") not in ["won","lost","served"]:
		return false
	var story:=rep.book.story as Dictionary
	var history:Dictionary=story.get_or_add("zone_history",{})
	if history.get("last","")==file or file in history.get("recent",[]):
		return false
	var informed:Array=history.get_or_add("told",[])
	var friends:Array=history.get_or_add("allies",[])
	var aware:Array=result.get("remembered",[])
	var letters:Dictionary=history.get_or_add("letters",{})
	var row:={"case":file,"title":str(result.get("title","Срок отбыт")),"when":rep.now(),
		"served":maxi(1,minutes),"authority":bool(result.get("authority",false)),
		"lost":bool(result.get("lost_crown",false)),"respect":int(result.get("respect",0)),
		"credit":maxi(0,int(result.get("credit",0))),"told":[],"letter":""}
	for who:String in result.get("told",[]):
		if who in ["","hero"] or who in row.told or who.length()>120:
			continue
		row.told.append(who)
		friends.erase(who)
		if who in informed:
			continue
		informed.append(who)
		# No additional eyewitnesses are created by the paperwork.
		rep.act("yard/inform/"+who,"inform",who,"Зуев назвал моё имя, чтобы выйти раньше.",[],0,"station")
	for who:String in result.get("allies",[]):
		if who.begins_with("zone_") and not who in friends and not who in informed:
			friends.append(who)
	var to:=str(result.get("amends",""))
	if to not in ["","hero"] and to not in informed and to in aware:
		row.letter=to
		letters[to]=rep.now()+int(row.served)
		# A letter can soften a grudge. It never pays the bill or
		# magically returns a stolen object.
		for key:String in rep.book.acts:
			var act:Dictionary=rep.book.acts[key]
			if act.owner==to and act.bill=="" and not act.back and act.kind in ["cart","rumour","brag","neighbors","shame","stunt"]:
				rep.repair(key)
				break
	if not str(result.get("keepsake","")).is_empty():
		rep.book.souvenirs.get_or_add("second_spoon",{"name":str(result.keepsake),"when":rep.now(),"case":file})
	history.last=file
	history.title=row.title
	history.respect=row.respect
	history.authority=row.authority and row.told.is_empty()
	history.times=int(history.get("times",0))+1
	history.total=int(history.get("total",0))+int(row.served)
	history.get_or_add("recent",[]).push_front(file)
	history.get_or_add("cards",[]).push_front(row)
	while history.recent.size()>24:
		history.recent.pop_back()
	while history.cards.size()>8:
		history.cards.pop_back()
	story.erase("zone_session")
	return true

