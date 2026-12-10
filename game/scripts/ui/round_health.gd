extends Control
var survivors=0
var lost=0
func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 custom_minimum_size=Vector2(280,44)
func _draw():
 var total=survivors+lost
 for i in range(total):
  var p=Vector2(6+(i%20)*14,10+int(i/20)*16)
  if i<survivors:draw_circle(p,4.5,Color("#cf8e91"))
  else:draw_arc(p,4.5,0,TAU,16,Color("#77545f"),1,true)
