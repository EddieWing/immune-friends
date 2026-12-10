extends Control
var game
var character_key="core"
var state={}
func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 custom_minimum_size=Vector2(36,36)
 state=game.view.atlas.renderer.create(character_key)
 if character_key.begins_with("virus_"):game.view.atlas.renderer.emotion(state,"angry")
func _process(delta):
 if not is_visible_in_tree():return
 game.view.atlas.renderer.advance(state,delta)
 queue_redraw()
func _draw():
 if not state.is_empty():game.view.atlas.renderer.draw(self,state,size/2,28)
