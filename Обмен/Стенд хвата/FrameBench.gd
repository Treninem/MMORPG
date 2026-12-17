extends SceneTree
func _initialize():run.call_deferred()

func run():
 var lab=load("res://Main.tscn").instantiate()
 root.add_child(lab)
 lab.paused=true
 for body in 2:
  lab.model_index=body
  lab.mode_index=10
  lab.pose_index=2
  lab.rebuild()
  for i in 12:await process_frame
  for cycle in 2:
   var cost=[]
   var frame=[]
   for i in 46:
    var start=Time.get_ticks_usec()
    lab.apply_clip(i/30.)
    cost.append((Time.get_ticks_usec()-start)*.001)
    await process_frame
    frame.append((Time.get_ticks_usec()-start)*.001)
   cost.sort()
   frame.sort()
   print("BENCH body=%d pass=%d pose_ms=%.2f/%.2f frame_ms=%.2f/%.2f max=%.2f fps=%.1f"%[body,cycle,cost[23],cost[43],frame[23],frame[43],frame[-1],46000./frame.reduce(func(a,b):return a+b)])
 var fit=load("res://LayerFit.gd")
 print("REPLAY ",fit.hits," LIVE ",fit.misses)
 quit()
