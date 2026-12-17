extends SceneTree
func _initialize():run.call_deferred()

func run():
 var start=Time.get_ticks_usec()
 var lab=load("res://Main.tscn").instantiate()
 root.add_child(lab)
 var ready_ms=(Time.get_ticks_usec()-start)*.001
 await RenderingServer.frame_post_draw
 print("BOOT ready_ms=",ready_ms," first_draw_ms=",Time.get_ticks_msec())
 var groups=["initial","figure","armor","weapon","repeat","motion"]
 if "--immediate" in OS.get_cmdline_user_args():groups=["weapon","figure","armor","repeat","motion"]
 if "--rapid" in OS.get_cmdline_user_args():groups=["rapid","motion"]
 for group in groups:
  var frames=[]
  var costs=[]
  var keys=[]
  match group:
   "rapid":
    for cycle in 15:keys.append_array([KEY_RIGHT,KEY_A,KEY_TAB,KEY_A,KEY_RIGHT,KEY_TAB])
    keys.append(KEY_TAB)
   "figure":keys=[KEY_TAB,KEY_TAB]
   "armor":keys=[KEY_A,KEY_A,KEY_TAB,KEY_A,KEY_A]
   "weapon","repeat":keys=[KEY_RIGHT]
   "motion":keys=[KEY_SPACE,KEY_TAB,KEY_SPACE,KEY_TAB]
  var n=15 if keys.size()<=1 else keys.size()
  for i in n:
   for j in (20 if group=="motion" else (1 if group=="rapid" else 3)):
    start=Time.get_ticks_usec()
    if keys and j==0:
     var event=InputEventKey.new()
     event.pressed=true
     event.physical_keycode=keys[i%keys.size()]
     lab._unhandled_key_input(event)
     costs.append((Time.get_ticks_usec()-start)*.001)
    var handled=Time.get_ticks_usec()
    await RenderingServer.frame_pre_draw
    var rendering=Time.get_ticks_usec()
    await RenderingServer.frame_post_draw
    frames.append((Time.get_ticks_usec()-start)*.001)
    if frames[-1]>25:print("LONG ",group," ",i," ",lab.FILES[lab.mode_index]," input/wait/draw_ms ",(handled-start)*.001," ",(rendering-handled)*.001," ",(Time.get_ticks_usec()-rendering)*.001)
  var fps=frames.size()*1000./frames.reduce(func(a,b):return a+b)
  frames.sort()
  print("%s fps=%.1f p95=%.2f max=%.2f switch_max=%.2f"%[group,fps,frames[ceili(frames.size()*.95)-1],frames[-1],costs.max() if costs else 0.])
 if lab.model_index!=1 or lab.pose_index!=2 or lab.mode_index!=0 or lab.worn.size()!=11:
  push_error("Unexpected switch sequence")
  quit(1)
  return
 print("SWITCH_OK")
 quit()
