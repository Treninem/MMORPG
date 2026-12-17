extends SceneTree
func _initialize():run.call_deferred()

func run():
 var lab=load("res://Main.tscn").instantiate()
 root.add_child(lab)
 lab.paused=true
 for body in 2:
  lab.model_index=body
  lab.mode_index=10
  for pose in [1,2]:
   lab.pose_index=pose
   lab.rebuild()
   for i in 12:await process_frame
   var ticks=roundi(lab.duration*30)
   for cycle in 3:
    var cost=[]
    var frame=[]
    for i in ticks:
     var start=Time.get_ticks_usec()
     lab.apply_clip((i+(.5 if cycle==2 else 0.))/30.)
     cost.append((Time.get_ticks_usec()-start)*.001)
     await process_frame
     frame.append((Time.get_ticks_usec()-start)*.001)
    cost.sort()
    frame.sort()
    var median=ticks>>1
    var p95=ceili(ticks*.95)-1
    print("BENCH body=%d pose=%d pass=%d pose_ms=%.2f/%.2f frame_ms=%.2f/%.2f max=%.2f fps=%.1f"%[body,pose,cycle,cost[median],cost[p95],frame[median],frame[p95],frame[-1],ticks*1000./frame.reduce(func(a,b):return a+b)])
 var fit=load("res://LayerFit.gd")
 print("REPLAY ",fit.hits," LIVE ",fit.misses)
 quit()
