extends SceneTree
var failures=0
func check(ok,message):
 print(("PASS: " if ok else "FAIL: ")+message)
 if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
 var game=load("res://main.tscn").instantiate()
 game.save_path="user://unaffordable_test.json"
 game.settings_path="user://unaffordable_test.cfg"
 root.add_child(game)
 await process_frame
 game.set_process(false)
 game.main_menu.hide();game.modal.hide();game.menu_open=false;game.entering_game=false
 game.sim.reset(42,6)
 game.sim.offers=["wall"]
 game.sim.rewards=["wall"]
 for money in [0,1]:
  game.sim.money=money
  game.hud_a.refresh_data()
  await process_frame
  var card=game.hud_a.offers.get_child(0)
  check(not card.disabled,"Unaffordable card accepts feedback input")
  var cells=game.sim.cells.duplicate(true)
  var seq=game.sim.event_sequence
  game.arm_offer(0,false)
  check(game.pending_offer.is_empty() and game.hud_a.purchase_rejected_time>0,"Click is rejected visibly")
  check(card._get_drag_data(Vector2.ZERO)==null,"Drag is rejected")
  game.buy_offer_at(0,false,Vector2(400,0))
  check(game.sim.money==money and game.sim.cells==cells and game.sim.offers==["wall"] and game.sim.event_sequence==seq,"Rejected purchase leaves simulation untouched")
 game.hud_a._process(2)
 check(game.hud_a.purchase_rejected_time==0,"Cue expires")
 game.sim.money=0
 game.arm_offer(0,true)
 check(not game.pending_offer.is_empty(),"Free reward remains selectable")
 game.cancel_placement()
 game.sim.money=2
 game.arm_offer(0,false)
 check(not game.pending_offer.is_empty(),"Affordable card starts placement")
 game.cancel_placement()
 game.sim.shop_rules.refresh_price=2
 game.sim.shop_rules.xp_price=3
 for action in ["refresh","xp"]:
  var cost=int(game.sim.shop_rules.refresh_price if action=="refresh" else game.sim.shop_rules.xp_price)
  for money in [0,cost-1]:
   game.sim.money=money
   game.hud_a._process(0)
   var button=game.hud_a.refresh_button if action=="refresh" else game.hud_a.upgrade
   check(not button.disabled,action+" accepts unaffordable click")
   var before=[game.sim.money,game.sim.xp,game.sim.tier,game.sim.offers.duplicate(),game.sim.rng.state,game.sim.event_sequence]
   button.pressed.emit()
   var after=[game.sim.money,game.sim.xp,game.sim.tier,game.sim.offers.duplicate(),game.sim.rng.state,game.sim.event_sequence]
   check(before==after,action+" rejection preserves money XP offers and RNG")
   check(game.hud_a.purchase_rejected_source==action and game.hud_a.purchase_rejected_index==-1 and game.hud_a.purchase_rejected_cost==cost,action+" shows correct price and button only")
   game.hud_a._process(2)
   check(game.hud_a.feedback_strength(action)==0,action+" cue expires")
  game.sim.money=cost
  button_action(game,action)
  check(game.sim.money==0,action+" exact funds succeed")
 # Full capacity is a distinct, inert refusal (including free rewards and drag).
 game.sim.reset(42,6)
 game.sim.cells.clear()
 for i in range(game.sim.capacity()):game.sim.cells.append(game.sim.make_cell("tackle",Vector2(i*60,0)))
 game.sim.offers=["wall"]
 game.sim.rewards=["wall"]
 for money in [0,20]:
  game.sim.money=money
  for reward in [false,true]:
   game.hud_a.refresh_data()
   await process_frame
   var card=game.hud_a.offers.get_child(1 if reward else 0)
   check(not card.disabled,"Full capacity card accepts feedback")
   var before=[game.sim.cells.duplicate(true),game.sim.money,game.sim.next_id,game.sim.rng.state,game.sim.event_sequence,game.sim.offers.duplicate(),game.sim.rewards.duplicate()]
   card.pressed.emit()
   check(game.pending_offer.is_empty() and game.hud_a.purchase_rejected_reason=="capacity" and game.hud_a.purchase_rejected_reward==reward,"Capacity wins over currency and identifies paid/reward card")
   check(card._get_drag_data(Vector2.ZERO)==null,"Full capacity rejects drag")
   game.buy_offer_at(0,reward,Vector2(400,0))
   check(before==[game.sim.cells,game.sim.money,game.sim.next_id,game.sim.rng.state,game.sim.event_sequence,game.sim.offers,game.sim.rewards],"Full capacity rejection preserves simulation")
 game.hud_a._process(2)
 check(game.hud_a.purchase_rejected_time==0,"Capacity cue expires")
 game.sim.offers=["tackle"]
 game.sim.money=20
 game.arm_offer(0,false)
 check(not game.pending_offer.is_empty(),"Full capacity allows compatible merge")
 game.buy_offer_at(0,false,Vector2(400,0))
 check(game.sim.money==18 and game.sim.offers.is_empty() and game.sim.cells.size()==game.sim.capacity(),"Compatible purchase merges at capacity")
 game.sim.offers=["wall"]
 game.sim.cells.pop_back()
 game.sim.money=0
 game.arm_offer(0,false)
 check(game.hud_a.purchase_rejected_reason=="carbons","Free slot restores currency warning")
 game.sim.money=20
 game.arm_offer(0,false)
 check(not game.pending_offer.is_empty(),"Free slot restores placement")
 game.cancel_placement()
 game.sim.tier=5;game.sim.money=0
 game.hud_a._process(2)
 game.buy_xp_with_feedback()
 check(game.hud_a.upgrade.disabled and game.hud_a.purchase_rejected_time==0,"MAX XP stays disabled without misleading currency warning")
 game.sim.phase="battle"
 game.refresh_shop_with_feedback()
 check(game.hud_a.purchase_rejected_time==0,"Battle cannot trigger purchase cue")
 game.queue_free()
 await process_frame
 DirAccess.remove_absolute("user://unaffordable_test.json")
 DirAccess.remove_absolute("user://unaffordable_test.cfg")
 print("RESULT: %d failures"%failures)
 quit(1 if failures else 0)

func button_action(game,action):
 if action=="refresh":game.refresh_shop_with_feedback()
 else:game.buy_xp_with_feedback()
