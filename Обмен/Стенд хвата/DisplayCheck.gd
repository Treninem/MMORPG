extends SceneTree
# Compare real rendered frames with CPU triangle clipping at uncached timestamps.
func _initialize():run.call_deferred()

func run():
 var lab=load("res://Main.tscn").instantiate()
 root.add_child(lab)
 lab.paused=true
 lab.mode_index=10
 var failures=0
 for body in 2:
  lab.model_index=body
  for pose in 3:
   lab.pose_index=pose
   var reference=[]
   var worst=0
   for cpu in [true,false]:
    lab.cpu_cut=cpu
    lab.rebuild()
    if not cpu and "--control" in OS.get_cmdline_user_args():lab.cloth.material_override=null
    await process_frame
    var ticks=roundi(lab.duration*30)
    for n in 5:
     lab.apply_clip((floor((n+.5)*ticks/5.)+.5)/30.)
     await RenderingServer.frame_post_draw
     var frame=root.get_texture().get_image()
     if cpu:
      reference.append(frame)
     else:
      var a=frame.get_data()
      var b=reference[n].get_data()
      var changed=0
      var stride=int(a.size()/(frame.get_width()*frame.get_height()))
      for i in range(0,a.size(),stride):
       if absi(a[i]-b[i])>32 or absi(a[i+1]-b[i+1])>32 or absi(a[i+2]-b[i+2])>32:
        changed+=1
      if changed>worst and "--diff" in OS.get_cmdline_user_args():
       reference[n].save_png("res://.godot/ref%d_%d.png"%[body,pose])
       frame.save_png("res://.godot/test%d_%d.png"%[body,pose])
      worst=maxi(worst,changed)
      if n==2:frame.save_png("res://.godot/display%d_%d.png"%[body,pose])
     await process_frame
   print("DISPLAY body=",body," pose=",pose," worst_pixels=",worst)
   if worst>10:failures+=1
 print("DISPLAY_FAILURES=",failures)
 quit(failures)
