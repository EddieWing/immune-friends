extends SceneTree
func _initialize():call_deferred("run")
func run():
 var game=load("res://main.tscn").instantiate()
 game.save_path="user://round_two_ui.json"
 game.settings_path="user://round_two_ui.cfg"
 root.add_child(game)
 await process_frame
 game.set_process(false)
 game.main_menu.hide();game.modal.hide();game.menu_open=false;game.entering_game=false
 for mode in range(4):
  for seed_value in [42,127,971]:
   game.sim.training_mode=mode
   game.sim.reset(seed_value,12)
   game.sim.cells=[game.sim.make_cell("wall",Vector2(150,0)),game.sim.make_cell("seeker",Vector2(-150,0))]
   game.selected=game.sim.cells[0]
   game.inspected_cell=game.selected.id
   game.sim.begin_battle()
   for i in range(15000):
    game.sim.update(1.0/60)
    if game.sim.phase!="battle":break
   assert(game.sim.phase=="recap","Round one reaches recap")
   game.show_infection_results()
   game.hud_a._process(0.1)
   for i in range(5):await process_frame
   var next=game.hud_a.forecast_rows.get_child(game.hud_a.forecast_rows.get_child_count()-1)
   next.pressed.emit()
   for i in range(5):await process_frame
   game.hud_a._process(0.1)
   assert(game.sim.phase=="shop" and game.sim.round_no==2,"Round two preparation opens")
   assert(game.hud_a.shelf.visible and not game.hud_a.forecast.visible,"Shop replaces forecast")
   assert(game.hud_a.offers.get_child_count()==game.sim.offers.size()+game.sim.rewards.size(),"New shop is complete")
   var funds=game.sim.money
   game.advance_recap()
   assert(game.sim.money==funds and game.sim.round_no==2,"Repeated continue is harmless")
   print("PASS round two mode ",mode," seed ",seed_value)
 game.queue_free()
 await process_frame
 DirAccess.remove_absolute("user://round_two_ui.json")
 DirAccess.remove_absolute("user://round_two_ui.cfg")
 quit()
