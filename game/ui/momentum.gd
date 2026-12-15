extends Control

# Tiny tapered strokes at the edge of the image. The central view and the
# interaction prompt stay clear, even with a narrow display.
var elapsed := 0.
var intensity := 0.
var trick := -1.
var touch := false
var glow := .0
var direction := 0.
var hit := 0.
var waiting := .0
var track := false
var finish_sheen := 0.
var checked := 0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)

func tick(game,delta:float) -> void:
	var dt:=minf(delta,.10)
	var force:=0.
	var target:=0.
	touch=game.hud.touch
	var rider=game.scooter
	elapsed+=dt
	direction=.0
	trick=-1.
	glow=.0
	hit=.0
	waiting=.0
	track=game.street_games.gates()
	if track:
		waiting=maxf(.0,game.street_games.tick)
		var count:int=game.street_games.run.hits
		if count>checked:
			finish_sheen=.36
		checked=count
	else:
		checked=0
	if rider.active:
		glow=rider.boost
		force=smoothstep(7.,13.,rider.speed)*.66+rider.boost*.35
		direction=rider.turn_impulse
		if rider.in_air>0 and not rider.get("basket"):
			trick=rider.spin if rider.deck else .0
	elif game.driving:
		glow=game.keys.dashing
		force=smoothstep(8.,17.,absf(game.car.speed))*.77+glow*.76
		direction=game.car._steering
	else:
		force=game.player.slide_weight*.57+game.player.flow_bonus*.48
		if game.player.jumping and game.player.previous_pace>4.25:
			force=maxf(.39,force)
	if not game.hud.reduced:
		hit=game.fx.shock
		target=clampf(force,0,1)
	if game.hud.reduced:
		finish_sheen=.0
		intensity=.0
	finish_sheen=move_toward(finish_sheen,.0,dt)
	intensity=lerpf(intensity,target,1.-exp(-dt*10.))
	var show_fx:=intensity>.046 or hit>.34 or trick>=0 or finish_sheen>0 or waiting>0
	visible=show_fx
	if visible:
		queue_redraw()

func _draw() -> void:
	var center:=size*Vector2(.5+direction*.092,.43)
	if intensity>.04:
		var tint:=Color("#bdfff1") if glow>0 else Color("#fff8dd")
		for i in 28:
			var side:=1. if i%2 else -1.
			var ramp:=fposmod(i*.6687+elapsed*(1.74+.07*(i%6)),1.)
			var tip:=Vector2(size.x if side>0 else .0, fposmod(i*.4311+floorf(elapsed*.28)*.03,1.)*size.y)
			var a:=center.lerp(tip,.67+.34*ramp+.06*cos(i*.34))
			var b:=center.lerp(tip,.79+.50*ramp)
			var w:=(b-a).orthogonal().normalized()*float(1+i%3)*.84*intensity
			tint.a=sin(ramp*PI)*(.27 if i%5 else .52)*intensity
			draw_colored_polygon(PackedVector2Array([a,b-w,b+w]),tint)
	if trick>=0:
		var at:=size*Vector2(.50,.377)
		var key:=Color("#61efc5") if trick>.99 else Color("#ffc45e")
		draw_arc(at,22.,0.,TAU,36,Color("#072a28ab"),5.,true)
		if trick>.0:
			draw_arc(at,22.,-PI*.5,TAU*trick-PI*.5,32,key,4.,true)
		var font: Font = preload("res://ui/fonts/GolosText.ttf")
		var hint:=("Трюк" if touch else "C") if trick<=.0 else ("OK" if trick>.998 else str(roundi(trick*360.)))
		draw_string_outline(font,at+Vector2(-27,6),hint,HORIZONTAL_ALIGNMENT_CENTER,54,17,5,Color("#072a28"))
		draw_string(font,at+Vector2(-27,6),hint,HORIZONTAL_ALIGNMENT_CENTER,54,17,key)
	if hit>.34 or finish_sheen>.015:
		var win:=finish_sheen>.015 and hit<.34
		var tone:=Color("#ffc742") if win else Color("#ff733e")
		var power:=finish_sheen/.36 if win else (hit-.34)/.66
		for i in 12:
			var ray:=Vector2.from_angle(i*TAU/12.+.12)
			var a:=size*.5+ray*(149.-power*87.)
			var b:=a+ray*(6.+power*38.)
			var w:=ray.orthogonal()*power*4.6
			tone.a=clampf(power,.0,1.)*.85
			draw_colored_polygon(PackedVector2Array([a,b+w,b-w]),tone)
	if waiting>.0:
		var at:=Vector2(size.x*.5,size.y*.354)
		for i in 3:
			var p:=at+Vector2((i-1)*44.,0)
			draw_circle(p,17,Color("#09292eec"))
			draw_circle(p,12.,Color("#ff884b") if int(ceili(waiting))>i else Color("#56fff0"))

