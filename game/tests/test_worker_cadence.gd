extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Snapshot=preload("res://scripts/workers/snapshot.gd")
class TestWorker extends "res://scripts/workers/battle_worker.gd":
	func create_simulation():
		return preload("res://scripts/simulation.gd").new()
var failures=0
func check(ok,label):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
	var original=Sim.new();original.reset(812,12);original.gym_mode=true
	original.cells.append(original.make_cell("wall",Vector2(160,0)))
	original.cells.append(original.make_cell("turret",Vector2(100,-60)))
	original.rebuild_links();original.begin_battle()
	var initial_seq=original.event_sequence
	var w=TestWorker.new();check(w.start(original)==OK,"Worker starts with isolated state")
	var expected_ticks=0;var events=[]
	# Check live speed changes in both directions, including return from x5 to x1.
	for speed in [1,2,5,1]:
		w.set_playback_speed(speed)
		var chunk=10 if speed==5 else speed
		var received=0
		for sample in range(8):
			w.add_time(chunk/60.0);expected_ticks+=chunk
			var deadline=Time.get_ticks_msec()+3000
			while Time.get_ticks_msec()<deadline:
				var state=w.read();events.append_array(state.events)
				if not state.view.is_empty() and absf(state.view.elapsed-expected_ticks/60.0)<0.00001:
					received+=1;break
				OS.delay_usec(500)
		check(received==8,"x%d publishes every %d ticks without waiting for a ten-tick batch"%[speed,chunk])
	w.stop();w.finish();var final=w.read();events.append_array(final.events)
	check(final.done and final.final.ticks==expected_ticks,"Stop preserves the exact simulation tick count")
	check(absf(final.final.credit)<0.00001,"No time debt or discarded simulation steps")
	var result=Sim.new();Snapshot.restore(result,final.final)
	for i in range(expected_ticks):original.update(1.0/60.0)
	var a=Snapshot.snapshot(original);var b=Snapshot.snapshot(result)
	# The worker journal is intentionally drained into the presentation thread.
	check(var_to_bytes(events)==var_to_bytes(original.events_since(initial_seq)),"All combat events arrive in order, without loss or duplicates")
	a.fields.events=[];b.fields.events=[]
	check(var_to_bytes(a)==var_to_bytes(b),"Publication cadence does not change complete simulation state")
	var game=load("res://main.tscn").instantiate()
	game.settings_path="user://worker_cadence_test.cfg";game.save_path="user://worker_cadence_test.json"
	root.add_child(game);await process_frame;game.set_process(false)
	game.battle_worker=TestWorker.new()
	game.set_playback_speed(5);check(game.battle_worker.publish_ticks==10,"UI speed forwards x5 cadence")
	game.set_playback_speed(1);check(game.battle_worker.publish_ticks==1,"UI speed immediately restores x1 cadence")
	game.battle_worker=null
	await process_frame;await process_frame
	game.queue_free();await process_frame
	quit(1 if failures else 0)
