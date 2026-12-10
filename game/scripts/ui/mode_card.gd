extends Button
# Presentation RNG is private: opening this menu cannot consume simulation RNG.
var game
var mode_index=0
var caption=""
var rounds=6
var cores=14
var state={}
var elapsed=0.0
var emotions=["calm","relieved","surprised","laugh","smirk","worried"]
var emotion_index=0
func _ready():
 var rng=RandomNumberGenerator.new()
 rng.randomize()
 var pool=["core","bandage","orbiter","seeker","wall","tackle"]
 state=game.view.atlas.renderer.create(pool[rng.randi_range(0,pool.size()-1)])
 state.preparing=true
 elapsed=rng.randf_range(0,2.4)
 custom_minimum_size=Vector2(185,260)
 tooltip_text="%s · %d rounds · %d Core" % [caption,rounds,cores]
 for kind in ["normal","hover","pressed","focus"]:
  add_theme_stylebox_override(kind,game.style(Color("#21172d") if kind=="normal" else Color("#35283e"),12,Color("#897695")))
func _process(delta):
 if not is_visible_in_tree():return
 elapsed+=delta
 if elapsed>=3.2:
  elapsed=0
  emotion_index=(emotion_index+1)%emotions.size()
  game.view.atlas.renderer.emotion(state,emotions[emotion_index])
 game.view.atlas.renderer.advance(state,delta)
 queue_redraw()
func _draw():
 var font=game.symbol_font
 draw_string(font,Vector2(0,34),caption,HORIZONTAL_ALIGNMENT_CENTER,size.x,21,Color("#efe7d5"))
 if not state.is_empty():game.view.atlas.renderer.draw(self,state,Vector2(size.x/2,135),100)
 draw_string(font,Vector2(0,size.y-20),"%d rounds · %d Core" % [rounds,cores],HORIZONTAL_ALIGNMENT_CENTER,size.x,13,Color("#bdb1c7"))
