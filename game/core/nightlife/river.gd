extends RefCounted
## Two hole cards, five common cards. A seven-card ranking is the best
## five-card score. Multiplication by 15 leaves room for every kicker.
const NAMES:=["Старшая карта","Пара","Две пары","Тройка","Стрит","Флеш","Фулл-хаус","Каре","Стрит-флеш"]
const STREETS:=["Раздача","Флоп","Тёрн","Ривер"]
const SHOWN:=[0,3,4,5]
const RANKS:=["2","3","4","5","6","7","8","9","10","В","Д","К","Т"]
var hand:Array[int]=[]
var other:Array[int]=[]
var board:Array[int]=[]
var street:=0
var shown:=0
var revealed:=false
var folded:=false
var bluff:=false
var wager:=false
var stake:=0
var pot:=0
var tell:=""
var seen:=0
var evaluation:={}
var rival_evaluation:={}


static func rank(card:int) -> int:
	return card/4+2


static func label(card:int) -> String:
	return RANKS[card/4]


static func encode(category:int,values:Array) -> int:
	var result:=category
	for i in 5:
		result*=15
		if i<values.size():
			result+=int(values[i])
	return result


static func five(cards:Array) -> int:
	var freq:={}
	var sorted:=[]
	var suit:=int(cards[0])%4
	var flush:=true
	for card:int in cards:
		var r:=rank(card)
		if not freq.has(r):
			sorted.append(r)
		freq[r]=int(freq.get(r,0))+1
		flush=flush and card%4==suit
	sorted.sort()
	sorted.reverse()
	var sequence:=0
	if sorted.size()==5:
		if sorted[0]-sorted[4]==4:
			sequence=sorted[0]
		elif sorted==[14,5,4,3,2]:
			sequence=5
	if flush and sequence:
		return encode(8,[sequence])
	var singles:=[]
	var pairs:=[]
	var trips:=0
	var quads:=0
	for r:int in sorted:
		match freq[r]:
			1: singles.append(r)
			2: pairs.append(r)
			3: trips=r
			4: quads=r
	if quads:
		return encode(7,[quads,singles[0]])
	if trips and pairs:
		return encode(6,[trips,pairs[0]])
	if flush:
		return encode(5,sorted)
	if sequence:
		return encode(4,[sequence])
	if trips:
		return encode(3,[trips]+singles)
	return encode(pairs.size(),pairs+singles)


static func best(cards:Array) -> Dictionary:
	var n:=cards.size()
	if n<5:
		var pair:=n>=2 and rank(cards[0])==rank(cards[1])
		return {"score":0,"rank":int(pair),"name":"Карманная пара" if pair else "На руках","cards":cards}
	var high:=-1
	var kept:=[]
	for a in range(0,n-4):
		for b in range(a+1,n-3):
			for c in range(b+1,n-2):
				for d in range(c+1,n-1):
					for e in range(d+1,n):
						var sum:=[cards[a],cards[b],cards[c],cards[d],cards[e]]
						var score:=five(sum)
						if score>high:
							high=score
							kept=sum
	var category:=high/759375
	var name:String=NAMES[category]
	if category==8 and (high/50625)%15==14:
		name="Роял-флеш"
	return {"score":high,"rank":category,"name":name,"cards":kept}


func new_hand(rng:RandomNumberGenerator,ante:int,known:int) -> void:
	street=0
	shown=0
	revealed=false
	folded=false
	bluff=false
	wager=false
	seen=known
	pot=ante*2
	stake=ante
	var deck:=range(52)
	hand.clear()
	other.clear()
	board.clear()
	for i in 9:
		var card:=rng.randi_range(0,deck.size()-1)
		var value:int=deck[card]
		deck.remove_at(card)
		if i<4:
			if i%2:
				other.append(value)
			else:
				hand.append(value)
		else:
			board.append(value)
	assess(rng,false)


func assess(rng:RandomNumberGenerator,can_bet:bool) -> void:
	shown=SHOWN[street]
	var seen_board:=board.slice(0,shown)
	evaluation=best(hand+seen_board)
	rival_evaluation=best(other+seen_board)
	var strength:=confidence()
	var bluffing:=strength<.36 and rng.randf()<.21
	wager=can_bet and street>0 and (bluffing or rng.randf()<strength*.71)
	var has_tell:=rng.randf()<.83
	if ((strength>.48 and has_tell) or (strength<=.48 and not has_tell)):
		tell=["Гладит край фишки","Пододвинул стул","Перестал пить чай"][rng.randi_range(0,2)]
	else:
		tell=["Поправляет ворот","Косится на часы","Сбился со счёта"][rng.randi_range(0,2)]


func confidence() -> float:
	var higher:=maxi(rank(other[0]),rank(other[1]))
	if street==0:
		return .69 if int(rival_evaluation.rank) else .22+.022*higher
	return clampf(.084+int(rival_evaluation.rank)*.253+.011*higher,.0,1.)


func yields(rng:RandomNumberGenerator) -> bool:
	var chance:=clampf(.76-confidence()*.93-.061*seen,.014,.644)
	return rng.randf()<chance

