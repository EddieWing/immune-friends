extends SceneTree
var failures=0
func check(ok,message):
 print(("PASS: " if ok else "FAIL: ")+message)
 if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
 var game=load("res://main.tscn").instantiate()
 game.save_path="user://workbench_test.json"
 game.settings_path="user://workbench_test.cfg"
 root.add_child(game)
 await process_frame
 game.set_process(false)
 game.main_menu.hide();game.modal.hide();game.menu_open=false;game.entering_game=false
 game.sim.reset(42,6)
 var hud=game.hud_a
 var first=game.sim.make_cell("seeker",Vector2(100,0))
 var second=game.sim.make_cell("wall",Vector2(-100,0))
 game.sim.cells=[first,second]
 hud._process(0.5)
 check(hud.capacity_portraits.size()==2,"One capacity portrait per placed cell")
 check(hud.capacity_portraits[first.id].id=="seeker" and hud.capacity_portraits[second.id].id=="wall","Capacity preserves cell identity and order")
 var snapshot=JSON.stringify(hud.capacity_portraits)
 hud._process(0.5)
 check(JSON.stringify(hud.capacity_portraits)==snapshot,"Capacity portraits remain static")
 game.sim.cells.erase(first)
 hud._process(0.1)
 check(hud.capacity_portraits.size()==1 and not hud.capacity_portraits.has(first.id),"Selling removes the occupied slot")
 second.key="resonant_wall"
 hud._process(0.1)
 check(hud.capacity_portraits[second.id].id=="resonant_wall","Changed cell appearance replaces cached portrait")
 check(hud.shelf.position.x+hud.shelf.size.x<hud.refresh_button.position.x,"Shop does not overlap action row")
 check(is_equal_approx(hud.refresh_button.get_rect().get_center().y,hud.freeze.get_rect().get_center().y) and is_equal_approx(hud.freeze.get_rect().get_center().y,hud.upgrade.get_rect().get_center().y),"All three actions share one centerline")
 check(hud.upgrade.get_rect().end.x<hud.release.position.x,"Action row leaves release accessible")
 for count in [0,1,2,3,6,9]:
  game.sim.offers=[]
  game.sim.rewards=[]
  for i in range(count):game.sim.offers.append("wall")
  hud.refresh_data()
  hud.layout_workbench()
  var right=hud.actions_x+222
  check(absf((hud.shelf.position.x+right)*0.5-720)<1,"Whole workbench stays centered with "+str(count)+" cards")
  check(is_equal_approx(hud.actions_x-hud.shelf.get_rect().end.x,18),"No empty shelf gap with "+str(count)+" cards")
  check(right<hud.release.position.x,"Wide shop leaves release accessible")
 for tier in range(1,6):
  game.sim.tier=tier
  var last=game.sim.capacity()-1
  check(865+floori(float(last)/8)*23+10<=900,"Capacity slots fit at tier "+str(tier))
 game.zoom_gauge.set_from_y(30)
 check(is_equal_approx(game.zoom_target,3.0),"Top of ruler selects x3")
 game.zoom_gauge.set_from_y(230)
 check(is_equal_approx(game.zoom_target,0.45),"Bottom of ruler selects minimum zoom")
 game.queue_free()
 await process_frame
 DirAccess.remove_absolute("user://workbench_test.json")
 DirAccess.remove_absolute("user://workbench_test.cfg")
 quit(1 if failures else 0)
