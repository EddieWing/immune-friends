extends Button
var modern=false
var game
var key=""
var index=0
var reward=false
var icon_texture: Texture2D
var category="B"
var elite_ready=false
var atlas_state={}
func draw_atlas(center,width):
	if atlas_state.is_empty():return
	game.view.atlas.renderer.draw(self,atlas_state,center,width,0,1.0 if modern or not disabled else 0.45)

func _ready():
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	add_theme_stylebox_override("hover",StyleBoxEmpty.new())
	add_theme_stylebox_override("pressed",StyleBoxEmpty.new())
	add_theme_stylebox_override("disabled",StyleBoxEmpty.new())
	add_theme_stylebox_override("focus",StyleBoxEmpty.new())

func _draw():
	if modern:
		draw_modern()
		return
	var center=size*0.5
	var radius=minf(size.x,size.y)*0.43
	var color=Color("#160f24")
	if is_hovered(): color=Color("#251b38")
	if elite_ready: color=Color("#f5e2a2")
	if reward: color=Color("#dce7bc")
	var puddle=PackedVector2Array()
	for i in range(49):
		var angle=i*TAU/48
		var ripple=1+0.045*sin(angle*3+index)+0.035*cos(angle*5)
		puddle.append(center+Vector2(cos(angle),sin(angle)*0.84)*radius*ripple)
	draw_colored_polygon(puddle,Color(color,0.65))
	draw_polyline(puddle,Color("#eaffffd9"),1.5,true)
	draw_arc(center+Vector2(-5,-2),radius*0.75,PI*1.1,PI*1.55,16,Color("#ffffff90"),2,true)
	draw_atlas(center,40)
	var badge=center+Vector2(-radius*0.72,-radius*0.70)
	draw_circle(badge,13,Color("#e8b745") if not reward else Color("#a4bd75"))
	var font=ThemeDB.fallback_font
	var cost="0" if reward else "2"
	draw_string(font,badge+Vector2(-4,5),cost,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("#fffdf4"))
	var pos=center+Vector2(radius*0.72,radius*0.70)
	if category=="B":
		draw_rect(Rect2(pos-Vector2(7,7),Vector2(14,14)),Color("#2867ae"))
	else:
		var points=PackedVector2Array()
		for i in range(5): points.append(pos+Vector2.from_angle(-PI/2+i*TAU/5)*10)
		draw_colored_polygon(points,Color("#7f34a4"))
	if has_focus(): draw_arc(center,radius+3,0,TAU,64,Color("#66573f"),2,true)

func _process(delta):
	if game and key!="" and is_visible_in_tree():
		if atlas_state.is_empty():
			atlas_state=game.view.atlas.renderer.create(key)
			atlas_state.preparing=true
			atlas_state.idle_phase=index*2.399963
			game.view.atlas.renderer.action(atlas_state,game.view.atlas.rest_mode(atlas_state,{},false,"shop"))
		game.view.atlas.renderer.advance(atlas_state,delta)
	queue_redraw()

func _get_drag_data(_at_position):
	if disabled or game.sim.phase!="shop": return null
	if game.reject_unaffordable_offer(index,reward): return null
	game.cancel_placement()
	var preview=preload("res://atlas_integration/preview.gd").new()
	preview.game=game
	preview.character_key=key
	preview.custom_minimum_size=Vector2(65,65)
	preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_drag_preview(preview)
	return {"kind":"cell_offer","key":key,"index":index,"reward":reward}


func draw_modern():
	var ink=Color("#f4ecd3")
	var box=StyleBoxFlat.new()
	box.bg_color=Color("#35434b") if not is_hovered() else Color("#52656a")
	box.border_color=Color("#a99a70") if has_focus() else Color("#7f9aa7")
	var rejected=game.hud_a and game.hud_a.purchase_rejected_reward==reward and game.hud_a.purchase_rejected_time>0 and game.hud_a.purchase_rejected_index==index
	if rejected: box.border_color=Color("#ff8e9f")
	box.set_border_width_all(2 if rejected else 1)
	draw_style_box(box,Rect2(Vector2.ZERO,size))
	draw_rect(Rect2(6,6,size.x-12,82),Color("#160f24"))
	draw_atlas(Vector2(size.x/2+5,47),53)
	var font=game.symbol_font
	draw_string(font,Vector2(10,21),category,HORIZONTAL_ALIGNMENT_LEFT,-1,12,ink)
	var tier=int(game.sim.catalog[key].tier)
	for i in range(tier):
		var star=PackedVector2Array()
		var center=Vector2(12,81-i*12)
		for n in range(10):star.append(center+Vector2.from_angle(-PI/2+n*PI/5)*(5.0 if n%2==0 else 2.2))
		draw_colored_polygon(star,Color("#e4b24b"))
	draw_string(font,Vector2(7,102),game.sim.catalog[key].name,HORIZONTAL_ALIGNMENT_LEFT,size.x-12,11,ink)
	draw_string(font,Vector2(size.x-28,116),"●"+("0" if reward else "2"),HORIZONTAL_ALIGNMENT_LEFT,-1,12,(Color("#ff8e9f") if game.sim.money<2 else Color("#e4b24b")) if not reward else Color("#92d3a6"))
