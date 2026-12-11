extends Control
var modern=false
var game
var dragging=false
var auto_button: Button
func _ready():
 mouse_filter=Control.MOUSE_FILTER_STOP
 mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 focus_mode=Control.FOCUS_ALL
 tooltip_text="Click or drag to zoom"
 auto_button=Button.new()
 auto_button.text="Auto"
 auto_button.toggle_mode=true
 auto_button.add_theme_font_size_override("font_size",13)
 auto_button.add_theme_color_override("font_color",Color("#fff2cf"))
 auto_button.add_theme_color_override("font_pressed_color",Color("#292e30"))
 auto_button.add_theme_stylebox_override("normal",track_style(Color("#292e30")))
 auto_button.add_theme_stylebox_override("pressed",track_style(Color("#d3aa56")))
 auto_button.add_theme_stylebox_override("hover_pressed",track_style(Color("#e7be69")))
 auto_button.focus_mode=Control.FOCUS_NONE
 auto_button.position=Vector2(-8,298)
 auto_button.size=Vector2(58,28)
 auto_button.tooltip_text="Automatic camera tracking. Right drag, WASD or arrow keys return to manual control."
 auto_button.toggled.connect(func(enabled):
  game.auto_camera=enabled
  game.panning=false
 )
 add_child(auto_button)
func _process(_delta):
 auto_button.set_pressed_no_signal(game.auto_camera)
 auto_button.disabled=game.modal.visible or game.browsing_from_main_menu() or game.entering_game

func set_from_y(y):
 var ratio=clampf((230.0-y)/200.0,0,1)
 game.set_zoom(0.45+ratio*2.55)
func _gui_input(event):
 if game.modal.visible: return
 if event is InputEventMouseButton and event.pressed:
  if event.button_index==MOUSE_BUTTON_LEFT:
   dragging=true
   grab_focus()
   set_from_y(event.position.y)
   accept_event()
  elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   var factor=1.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.1
   game.set_zoom(game.zoom_target*factor)
   accept_event()
 if event is InputEventKey and event.pressed and event.keycode in [KEY_UP,KEY_DOWN,KEY_HOME,KEY_END]:
  var value=game.zoom_target
  if event.keycode==KEY_UP: value+=0.0525
  if event.keycode==KEY_DOWN: value-=0.0525
  if event.keycode==KEY_HOME: value=0.45
  if event.keycode==KEY_END: value=3.0
  game.set_zoom(value)
  accept_event()
func _input(event):
 if not dragging: return
 if game.modal.visible:
  dragging=false
  return
 if event is InputEventMouseMotion:
  set_from_y((get_global_transform().affine_inverse()*event.position).y)
  get_viewport().set_input_as_handled()
 elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
  dragging=false
  get_viewport().set_input_as_handled()
func _draw():
 if modern:
  draw_modern()
  return
 var ratio=clampf((game.view.scale.x-0.45)/2.55,0,1)
 var ink=Color("#fff5df")
 draw_style_box(track_style(Color(0.07,0.14,0.19,0.92)),Rect2(-8,-7,58,272))
 var font=ThemeDB.fallback_font
 draw_string(font,Vector2(1,14),"Zoom",HORIZONTAL_ALIGNMENT_LEFT,-1,13,ink)
 draw_style_box(track_style(Color(0.94,0.97,1,0.8)),Rect2(9,30,10,200))
 draw_style_box(track_style(Color("#678fab")),Rect2(9,230-200*ratio,10,200*ratio))
 for tick in range(11):
  var y=230-tick*20
  draw_line(Vector2(24,y),Vector2(31 if tick%5==0 else 28,y),ink,1,true)
 draw_circle(Vector2(14,230-200*ratio),6,Color("#fff5d8"))
 draw_string(font,Vector2(0,252),str(roundi(ratio*100))+"%",HORIZONTAL_ALIGNMENT_LEFT,-1,12,ink)
func track_style(color):
 var box=StyleBoxFlat.new()
 box.bg_color=color
 box.set_corner_radius_all(5)
 return box

func draw_modern():
 var ratio=clampf((game.view.scale.x-0.45)/2.55,0,1)
 # Draw ruler geometry and glyphs on the physical pixel grid at every viewport scale.
 var transform=get_viewport().get_final_transform()*get_global_transform_with_canvas()
 var pixels=transform.get_scale().abs()
 draw_set_transform_matrix(transform.affine_inverse())
 var track=Rect2((transform*Vector2(-4,-2)).round(),(Vector2(46,262)*pixels).round())
 draw_style_box(track_style(Color("#292e30")),track)
 var font=game.symbol_font
 draw_string(font,(transform*Vector2(-2,-13)).round(),"ZOOM",HORIZONTAL_ALIGNMENT_LEFT,-1,maxi(11,roundi(11*pixels.y)),Color("#b9ae8e"))
 for tick in range(21):
  var y=30+tick*10
  var a=(transform*Vector2(9 if tick%5==0 else 19,y)).round()
  var b=(transform*Vector2(32,y)).round()
  draw_rect(Rect2(a,Vector2(b.x-a.x,maxi(1,roundi(pixels.y)))),Color("#99927c"))
 var marker=StyleBoxFlat.new()
 marker.bg_color=Color("#d3aa56")
 marker.set_corner_radius_all(2)
 draw_style_box(marker,Rect2((transform*Vector2(1,220-ratio*200)).round(),(Vector2(36,20)*pixels).round()))
 draw_string(font,(transform*Vector2(4,282)).round(),"×%.1f" % game.view.scale.x,HORIZONTAL_ALIGNMENT_LEFT,-1,maxi(14,roundi(14*pixels.y)),Color("#fff2cf"))
 draw_set_transform(Vector2.ZERO)
