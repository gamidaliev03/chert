extends SceneTree
const Fate:=preload("res://sim/infamy.gd")

func _initialize() -> void:
	var f:=Fate.new({"minute":488})
	var votes:=[]
	for n:int in 44:
		votes.append("brod.%03d"%n)
		f.act("crowd/"+str(n),"cart",votes[n],"Тележка")
	var record={"outcome":"won","rounds":3}
	assert(not f.crown(votes,record) and f.tier()==6 and f.licensed()==6)
	assert(f.verdict().distinct==1 and f.tier()<Fate.LAST)
	f.act("sanya","ride","sanya","Вишня",[],0,"garage")
	f.act("train","pass","rita","Билет",[],14500,"station")
	f.act("clothes","grab","valentina","Серьги",[],7500,"home")
	for job:String in ["lobby","mayor","night","stall","inform","share","traffic","taxi","shame"]:
		f.act("event/"+job,job,"owner/"+job,job,[],0,job)
	assert(not f.verdict().eligible and f.verdict().places.size()==2)
	f.act("invoice","goods","timur","Фрукты",[],7900,"market")
	assert(f.verdict().eligible)
	assert(not f.crown(["sanya","valentina","sanya","timur"],record))
	assert(not f.crown(votes,{"outcome":"lost","rounds":3}))
	assert(not f.crown(votes,{"outcome":"won","rounds":2}))
	assert(f.crown(votes,record) and f.licensed()==Fate.LAST and not f.crown(votes,record))
	var loaded:=Fate.new(JSON.parse_string(JSON.stringify(f.state)))
	assert(Fate.valid(loaded.book) and loaded.report().title=="СУКА")
	print("Верхний ранг нельзя получить повторами, пустым списком, двумя счетами или без развязки. Данные пережили загрузку.")
	quit(0)

