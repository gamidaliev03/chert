extends RefCounted

## A title-screen competition has no wallet and never touches a campaign.
## Street competitions transfer only the as-yet unearned share of a prize.
const Course:=preload("res://sim/cart_course.gd")
const Physics:=preload("res://sim/cart_physics.gd")
const SHARES:=[.0,.35,.65,1.]

static func prize(id:int,medal:int) -> int:
	return roundi(Course.PURSE[id]*float(SHARES[medal])/5.)*5


static func valid(rows:Variant) -> bool:
	if not rows is Dictionary or rows.size()>3:
		return false
	for key:Variant in rows:
		if not key in ["0","1","2"]:
			return false
		var row:Variant=rows[key]
		if not row is Dictionary or not row.has_all(["best","medal","runs","paid","points","fruit","coins"]):
			return false
		for label:String in ["best","medal","runs","paid","points","fruit","coins"]:
			var number:Variant=row[label]
			if not (number is float or number is int) or not is_finite(number) or number<0 or number>1000000000:
				return false
			if label!="best" and number!=floorf(number):
				return false
		if row.medal>3 or row.fruit>12 or row.coins>57 or row.runs<1 or row.best<10.:
			return false
		var best:Variant=row.get("market",0)
		if not (best is float or best is int) or not is_finite(best) or best!=int(best) or best<0 or best>preload("res://sim/crosswalk.gd").CUTS[int(key)].size():
			return false
		if row.paid>prize(int(key),int(row.medal)):
			return false
	return true


static func cup(rows:Dictionary) -> int:
	var gold:=0
	for key:String in ["0","1","2"]:
		if int(rows.get(key,{}).get("medal",0))==3:
			gold+=1
	return gold


static func sign(rows:Dictionary,sim:Physics,ledger=null) -> Dictionary:
	if not sim.finished:
		return {}
	var id:=sim.road.id
	var key:=str(id)
	var previous:Dictionary=rows.get(key,{})
	var first:=cup(rows)<3
	var top:=maxi(int(previous.get("medal",0)),sim.medal)
	var paid:=int(previous.get("paid",0))
	var reward:=prize(id,top)-paid
	var payout:=0
	if ledger!=null and reward>0 and ledger.transfer("jobs","hero",reward,"market_hill",true):
		payout=reward
	var best:=minf(float(previous.get("best",INF)),sim.elapsed)
	var pb:=int(previous.get("points",0))<sim.points
	rows[key]={
		"market":maxi(int(previous.get("market",0)),sim.crossing.bumps),"best":best,"paid":paid+payout,"medal":top,
		"points":maxi(sim.points,int(previous.get("points",0))),
		"runs":int(previous.get("runs",0))+1,
		"fruit":maxi(int(previous.get("fruit",0)),sim.cargo.remaining),
		"coins":maxi(int(previous.get("coins",0)),sim.coins),
	}
	var extra:=0
	if payout>0 and ledger!=null:
		extra=ledger.tip(payout,"market_hill",true)
	return {"tip":extra,"pb":pb,"best":best,"medal":sim.medal,"payout":payout+extra,"cup":first and cup(rows)==3}

