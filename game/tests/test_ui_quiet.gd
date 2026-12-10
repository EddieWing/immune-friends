extends SceneTree
var failures=0
func check(ok,message):
 print(("PASS: " if ok else "FAIL: ")+message)
 if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
 var scene=load("res://main.tscn").instantiate()
 scene.save_path="user://quiet_ui_test.json"
 scene.settings_path="user://quiet_ui_test.cfg"
 root.add_child(scene)
 await process_frame
 scene.set_process(false)
 var rng=scene.sim.rng.state
 scene.show_run_setup()
 await process_frame
 var names=["Newbie","Intermediate","Expert","Pro"]
 for i in range(4):
  var card=scene.modal_panel.find_child("ModeCard"+str(i),true,false)
  check(card!=null and card.caption==names[i] and card.rounds==[6,10,12,12][i] and card.cores==[14,30,30,30][i],"Mode card mapping "+names[i])
  var weights=card.state.weights.duplicate()
  card._process(3.3)
  check(card.state.weights!=weights,"Portrait emotion changes "+names[i])
 check(scene.sim.rng.state==rng,"Menu portraits do not consume simulation RNG")
 scene.main_menu.hide()
 scene.menu_open=false
 scene.modal.hide()
 scene.sim.reset(42,6)
 scene.sim.money=20
 var hud=scene.hud_a
 hud._process(0.1)
 check(hud.upgrade.price==int(scene.sim.shop_rules.xp_price),"Upgrade cost comes from game rules")
 var money=scene.sim.money
 var xp=scene.sim.xp
 hud.upgrade.pressed.emit()
 check(scene.sim.money==money-int(scene.sim.shop_rules.xp_price) and scene.sim.xp==xp+1,"Upgrade charges once and grants exactly one XP")
 scene.sim.tier=2
 scene.sim.xp=int(scene.sim.rules.xp_thresholds[0])+1
 hud._process(0.1)
 check(hud.upgrade.progress==1 and hud.upgrade.threshold==int(scene.sim.rules.xp_thresholds[1])-int(scene.sim.rules.xp_thresholds[0]),"Ring uses current-level XP delta")
 scene.sim.phase="recap"
 scene.sim.round_losses={"core":2,"cells":1,"viruses":2}
 money=scene.sim.money
 xp=scene.sim.xp
 scene.show_infection_results()
 hud._process(0.1)
 for i in range(6):await process_frame
 check(scene.results_stage=="forecast" and hud.forecast.visible and not scene.modal.visible,"One combined result and forecast window")
 check(hud.forecast.get_rect().get_center().distance_to(Vector2(720,450))<2,"Combined report is centered")
 check(scene.sim.money==money and scene.sim.xp==xp,"Opening combined report grants nothing early")
 var budget=scene.sim.next_budget()
 var next=hud.forecast_rows.get_child(hud.forecast_rows.get_child_count()-1)
 next.pressed.emit()
 check(scene.sim.phase=="shop" and scene.sim.money==budget and scene.sim.xp==xp+1,"One continue grants next budget and free XP once")
 money=scene.sim.money
 scene.advance_recap()
 check(scene.sim.money==money and scene.sim.xp==xp+1,"Duplicate continue cannot grant twice")
 scene.sim.phase="win"
 scene.show_infection_results()
 hud._process(0.1)
 check(scene.results_stage=="losses" and not hud.forecast.visible,"Final round has no nonexistent forecast")
 scene.queue_free()
 await process_frame
 DirAccess.remove_absolute("user://quiet_ui_test.json")
 DirAccess.remove_absolute("user://quiet_ui_test.cfg")
 quit(1 if failures else 0)
