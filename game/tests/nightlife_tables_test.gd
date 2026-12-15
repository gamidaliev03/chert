extends SceneTree
## No render or save. Drive the actual house, card evaluator, ball integrator
## and opposing player. Verify early closure as well as normal settlement.
const House:=preload("res://core/nightlife/house.gd")
const Poker:=House.Poker
const Book:=House.Book
const Pool:=preload("res://core/nightlife/billiards.gd")
const Table:=Pool.Slate
var errors:=0
var checks:=0
var bets:=0
var wallet:=0
var transfers:=[]
var refuse:=0
var case:=""
var shots:=0
var deals:=0


func _initialize() -> void:
	_hands()
	_probabilities()
	_limits()
	_casino()
	_balls()
	_matches()
	print("Nightlife tables: %d transfers, %d games, %d shots, %d checks, %d errors"%[bets,deals,shots,checks,errors])
	quit(int(errors>0))


func _require(condition:bool,why:String) -> void:
	checks+=1
	if condition:
		return
	if errors<24:
		printerr(case," ",why)
	errors+=1


func _hands() -> void:
	case="Hold'em"
	# Integer card index = four times the rank from 2 (zero) plus suit.
	var hands:=[
		[0,5,18,27,36],    # high
		[0,1,18,27,36],    # pair
		[0,1,18,19,36],    # two pairs
		[0,1,2,27,36],     # three
		[48,1,6,11,12],    # wheel
		[0,4,12,24,40],    # flush
		[0,1,2,36,37],     # full house
		[0,1,2,3,36],      # four
		[0,4,8,12,16],     # straight flush
		[32,36,40,44,48]]  # royal
	var last:=-1
	for i in hands.size():
		var hand:Array=hands[i]
		var ranking:=Poker.best(hand)
		_require(ranking.score>last and ranking.rank==mini(8,i),"rank %d"%i)
		hand.reverse()
		_require(Poker.best(hand).score==ranking.score,"order changed score")
		last=ranking.score
	var six:=Poker.best([0,5,10,15,16,48,49])
	_require(six.rank==4 and six.score>Poker.five(hands[4]),"ace low sequence")
	var full:=Poker.best([48,49,50,40,41,42,0])
	_require(full.score==Poker.encode(6,[14,12]),"choose the higher triple")
	var quads:=Poker.best([16,17,18,19,3,48,2])
	_require(quads.score==Poker.encode(7,[6,14]),"kicker with four equal cards")
	var board_a:=Poker.best([1,2,32,36,40,44,48])
	var board_b:=Poker.best([5,6,32,36,40,44,48])
	_require(board_a.score==board_b.score and board_b.name=="Роял-флеш","common royal split")


func _probabilities() -> void:
	case="One-zero wheel"
	var wheel:=House.WHEEL.duplicate()
	wheel.sort()
	_require(wheel==range(37),"missing or repeated pocket")
	var counts:=[18,18,18,18,12,12,12,1]
	for field in 8:
		var wins:=0
		for number in 37:
			if House.wins(field,number,0):
				wins+=1
			if field==7:
				_require(House.wins(field,number,number),"direct number")
			elif number==0:
				_require(not House.wins(field,number,0),"zero incorrectly counted")
		_require(wins==counts[field] and wins*int(House.FACTORS[field])==36,"field %d"%field)


func _wallet(delta:int,activity:String) -> bool:
	_require(activity in Book.Listings.TABLES,"unrecognized payment")
	_require(delta!=0,"zero payment reached wallet")
	if signi(delta)==refuse or wallet+delta<0:
		return false
	wallet+=delta
	bets+=1
	transfers.append(delta)
	return true


func _house(id:String,opening:int,bank:=999999,seed_number:=8261) -> House:
	wallet=opening
	refuse=0
	transfers.clear()
	var b:=Book.new({"seed":seed_number,"balance":opening,"kind":id,"on_money":_wallet,"bank":bank})
	var r:=House.new(b,id)
	r.open()
	return r


func _limits() -> void:
	case="Cashier"
	var r:=_house("slots",500,0)
	r.command("accept")
	_require(r.phase=="ready" and transfers.is_empty(),"payout reserve")
	r=_house("roulette",20)
	_require(r.bet==0,"practice with low balance")
	r.command("accept")
	r.separate()
	_require(r.book.rounds==1 and transfers.is_empty() and r.paid==0,"free spin altered money")
	r=_house("poker",200)
	refuse=-1
	r.command("accept")
	_require(r.phase=="ready" and r.paid==0 and wallet==200 and transfers.is_empty(),"ignored declined bet")
	_require(not r.book.pay(-1,"dinner"),"non-casino payment accepted")
	for i in 12:
		r=_house("roulette",800,950,i)
		refuse=1
		r.command("accept")
		r.separate()
		if r.win:
			break
	_require(r.win and r.prize==0 and r._data.get("unpaid")==100,"ignored declined credit")
	_require(wallet==750 and r.book.balance==wallet and r.book.spent==50,"unconfirmed money recorded")
	# Test the explicit second callback path without a player wallet.
	var demo:=Book.new({"balance":500,"bank":120,"kind":"roulette"})
	_require(demo.pay(-10,"roulette") and demo.pay(25,"roulette"),"standalone settlement")
	_require(demo.balance==515 and demo.bank==105 and demo.receipt("roulette").money==15,"standalone totals")


func _casino() -> void:
	for id:String in Book.Listings.TABLES:
		var r:=_house(id,40000,60000,1587)
		for i in 48:
			case="%s #%d"%[id,i+1]
			var start:=wallet
			var before:=r.book.rounds
			if id=="roulette":
				if i%8==7:r.command("num_"+str(i%37))
				else:r.command("field_"+str(i%8))
			r.command("accept")
			_require(r.phase=="play" and r.paid==r.bet,"initial stake")
			if i%8==0:
				r.separate()
			for j in 240:
				if r.phase=="result":break
				r.advance(.047,Vector2.ZERO,{})
				if id=="poker" and r.waiting:
					var token:="accept"
					if i%5==1 and r.cards.street==2:
						token="third"
					elif i%3==1 and not r.cards.wager:
						token="secondary"
					r.command(token)
					if r.mode=="show" and i%2:
						r.separate()
			_require(r.phase=="result" and r.book.rounds==before+1,"unfinished")
			var after:=transfers.size()
			r.separate()
			_require(after==transfers.size() and r.book.rounds==before+1,"paid twice")
			var receipt:=r.book.receipt(id)
			_require(start+r.net==wallet and r.net==r.prize-r.paid,"per-hand amount")
			_require(receipt.balance==wallet and receipt.money==wallet-40000 and r.book.bank+wallet==100000,"visit totals")
			_require(receipt.events.size()==mini(i+1,12),"history bound")
			if id=="roulette":
				var slot:=posmod(roundi((r.marble-r.wheel)*37./TAU),37)
				_require(House.WHEEL[slot]==r._data.ball,"ball stopped over a different number")
				var won:=House.wins(r.field,r._data.ball,r.number)
				_require(r.prize==(int(House.FACTORS[r.field])*r.paid if won else 0),"roulette payout")
			elif id=="slots":
				for k in 3:
					var symbol:int=House.STRIP[roundi(r.reels[k])]
					_require(r.symbols[k]==symbol,"reel and printed symbol differ")
				var triple:bool=r.symbols[0]==r.symbols[1] and r.symbols[1]==r.symbols[2]
				_require(r.prize==(int(House.AWARDS[r.symbols[0]])*r.bet if triple else 0),"machine payout")
			else:
				var seen:={}
				for card:int in r.cards.hand+r.cards.other+r.cards.board:
					seen[card]=true
				_require(seen.size()==9,"duplicate card")
				_require(r._data.rival.is_empty()!=r.cards.revealed,"hidden opponent cards disclosed")
				if r.folded:_require(r.prize==0,"fold with prize")
				if r.cards.revealed:
					var mine:int=r.cards.evaluation.score
					var theirs:int=r.cards.rival_evaluation.score
					_require(r.prize==(r.cards.pot if mine>theirs else r.cards.pot/2 if mine==theirs else 0),"showdown")
			deals+=1


func _settle(table:Table,hz:int) -> void:
	for i in 12*hz:
		if not table.moving:break
		table.advance(1./hz)
	_require(not table.moving and table.clock<10.,"physics timeout")


func _balls() -> void:
	case="Billiards"
	var rng:=RandomNumberGenerator.new()
	rng.seed=246
	var table:=Table.new()
	table.layout(1,0,rng)
	_require(table.pos[8].distance_to(Vector2(.585+2.*Table.D*.87,.0))<.002,"eight out of center")
	for i in 16:
		for j in range(i+1,16):
			_require(table.pos[i].distance_to(table.pos[j])>Table.D-.0003,"overlapping rack")
	var reference:=PackedVector2Array()
	var reference_pots:=[]
	for hz in [20,30,60,120]:
		rng.seed=323
		table.layout(1,0,rng)
		table.strike(Vector2.RIGHT,5.93,.18)
		_settle(table,hz)
		_require(table.first==1 and table.sounds.has("clack"),"break")
		if reference.is_empty():
			reference=table.pos.duplicate()
			reference_pots=table.sunk.duplicate()
		_require(table.pos==reference and reference_pots==table.sunk,"render rate changed outcome")
	for i in 6:
		table=Table.new()
		var pocket:Vector2=Table.POCKETS[i]
		var entry:=pocket.normalized()
		table.place(0,pocket-entry*.467)
		table.strike(entry,1.628,.0)
		_settle(table,30)
		_require(table.hole[0]==i and table.sunk==[0] and not table.balls[0],"lost pocket %d"%i)
	table=Table.new()
	table.place(0,Vector2(-.67,.0))
	table.place(1,Vector2(.144,.0))
	var guide:=table.guide(table.pos[0],Vector2.RIGHT,0)
	_require(guide.ball==1 and is_equal_approx(guide.end.x,.144-Table.D),"first predicted contact")
	_require(not table.path(table.pos[0],Vector2.RIGHT,0,2),"path crosses object")
	var aim:=table.respot(table.pos[0],8)
	_require(aim.distance_to(table.pos[0])>=Table.D,"re-spotted eight overlaps cue")
	table.strike(Vector2.RIGHT,2.71,.0)
	_settle(table,30)
	_require(table.first==1 and table.rail and table.sounds.has("rubber"),"rail or first contact missing")
	_require(table.sunk.is_empty() and table.pos[0].x<.3,"cue jumped through target")
	var side:=[]
	for spin:float in [-1.,.0,1.]:
		table=Table.new()
		table.place(0,Vector2(-.196,.0))
		table.strike(Vector2.UP,2.218,spin)
		_settle(table,30)
		side.append(table.pos[0].x)
	_require(absf(float(side[0])-float(side[2]))>.157 and absf(float(side[1])+.196)<.003,"missing spin")


func _matches() -> void:
	for mode in 3:
		case="Pool game %d"%mode
		var book:=Book.new({"kind":"billiards","balance":142,"seed":3205+mode})
		var r:=Pool.new(book,"billiards")
		r.variant=mode
		r.open()
		r.command("accept")
		var opposition:=false
		for frame in 5800:
			if r.phase!="play":
				break
			if r.rival:opposition=true
			if not r.rival and not r.table.moving and r.striking<=.0:
				if r.placement:
					r.command("accept")
				else:
					r.assisted(false)
					r.command("accept")
			r.advance(.083,Vector2.ZERO,{})
		_require(r.phase=="result" and r.shots>0,"no end")
		_require(r.shots<=Pool.MATCH_LIMIT,"shot budget")
		if mode==1:
			_require(r.targets[0]!=r.targets[1] and r.targets[0]+r.targets[1]==3,"stripes and solids")
			_require(opposition or r.status=="won","no CPU turn")
		elif mode==0:
			_require(r.shots<=Pool.SHOT_LIMIT and r.scored<=3,"three ball budget")
		else:
			_require(r.remaining>=.0 and r.scored<=6,"minute budget")
		_require(book.rounds==1 and book.balance==142,"pool changed wallet")
		shots+=r.shots
		deals+=1

