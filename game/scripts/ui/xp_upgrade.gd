extends Button
var progress=0
var threshold=1
var price=1
var rejection=0.0
func configure(sim):
 price=int(sim.shop_rules.xp_price)
 var previous=0 if sim.tier<=1 else int(sim.rules.xp_thresholds[sim.tier-2])
 threshold=maxi(1,int(sim.rules.xp_thresholds[mini(sim.tier-1,sim.rules.xp_thresholds.size()-1)])-previous)
 progress=clampi(sim.xp-previous,0,threshold)
 disabled=sim.tier>=5 or sim.phase!="shop"
 queue_redraw()
func _ready():
 for kind in ["normal","hover","pressed","disabled"]:add_theme_stylebox_override(kind,StyleBoxEmpty.new())
func _draw():
 var center=size/2
 var radius=minf(size.x,size.y)*0.41
 var alpha=0.4 if disabled else 1.0
 draw_circle(center,radius-6,Color("#302439") if not is_hovered() else Color("#45334d"))
 draw_arc(center,radius,0,TAU,96,Color("#55465f"),4,true)
 if rejection>0:draw_arc(center,radius+4,0,TAU,96,Color("#ff8e9f",rejection),2,true)
 if progress>0:draw_arc(center,radius,-PI/2,-PI/2+TAU*progress/threshold,96,Color(0.65,0.84,0.59,alpha),4,true)
 for i in range(threshold):draw_circle(center+Vector2.from_angle(-PI/2+TAU*i/threshold)*radius,2.7,Color(0.94,0.9,0.8,alpha))
 var spacing=minf(12,40.0/maxi(1,price))
 for i in range(price):
  var y=center.y+(i-(price-1)*0.5)*spacing
  draw_polyline(PackedVector2Array([Vector2(center.x-6,y+3),Vector2(center.x,y-3),Vector2(center.x+6,y+3)]),Color(0.94,0.9,0.8,alpha),2.6,true)
