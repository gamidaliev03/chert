extends Button
## A separate start button so a visitor can try the downhill run without ever
## selecting a save. Preserve the existing physical numbers on the main menu.
const ART:=preload("res://art/brod/trolley.png")
const FONT:=preload("res://ui/fonts/GolosText.ttf")
const INK:=Color("#0a2530")
const GOLD:=Color("#ffbf46")
const MINT:=Color("#82ead4")
const LIGHT:=Color("#fff5de")
var heavy:=FontVariation.new()


func _ready() -> void:
	heavy.base_font=FONT
	heavy.variation_opentype={0x77676874:825.}
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_right=-26
	offset_left=-372
	offset_bottom=-74
	offset_top=-173
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	tooltip_text="Отдельный заезд. Сюжетное сохранение останется на месте."
	for state in ["normal","hover","pressed","focus","hover_pressed","disabled"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	focus_mode=Control.FOCUS_ALL
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _draw() -> void:
	var active:=is_hovered() or has_focus()
	var w:=size.x
	var h:=size.y
	var paper:=Color("#164857") if active else INK
	var edge:=LIGHT if active else GOLD
	var corners:=PackedVector2Array([Vector2(17,0),Vector2(w,0),Vector2(w,h-15),Vector2(w-15,h),Vector2(0,h),Vector2(0,17),Vector2(17,0)])
	draw_colored_polygon(corners,paper)
	var frame:=Rect2(7,6,112,86)
	var img:=ART.get_size()
	draw_texture_rect_region(ART,frame,Rect2(img*Vector2(.47,.014),img*Vector2(.526,.712)))
	draw_polyline(corners,edge,3.,true)
	draw_string(heavy,Vector2(132,25),"ГОНКА В ТЕЛЕЖКЕ",HORIZONTAL_ALIGNMENT_LEFT,-1,14,MINT)
	draw_string(heavy,Vector2(132,55),"Тормоза потом",HORIZONTAL_ALIGNMENT_LEFT,-1,24,LIGHT)
	draw_string(FONT,Vector2(132,81),"3 спуска   ·   Играть",HORIZONTAL_ALIGNMENT_LEFT,-1,17,GOLD)
	var keys:=Rect2(w-34,h-39,23,23)
	draw_rect(keys,GOLD)
	draw_string(heavy,Vector2(w-27,h-21),"L",HORIZONTAL_ALIGNMENT_LEFT,-1,16,INK)
