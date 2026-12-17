extends SceneTree
func _initialize():run.call_deferred()

func run():
 var lab=load("res://Main.tscn").instantiate()
 root.add_child(lab)
 lab.paused=true
 lab.mode_index=10
 for body in 2:
  var key=InputEventKey.new()
  key.pressed=true
  key.physical_keycode=KEY_B if body==0 else KEY_TAB
  lab._unhandled_key_input(key)
  if body==0 and "--walk" in OS.get_cmdline_user_args():
   key.physical_keycode=KEY_W
   lab._unhandled_key_input(key)
  lab.walking='--walk' in OS.get_cmdline_user_args()
  lab.gait=float(lab.walking)
  lab.apply_clip(0.)
  var foot=lab.bone_p("foot_l")
  var stride=0.
  var worst=0.
  var step=0.
  var transfer=0.
  var prev=lab.bone_p("hand_r")
  var start=Time.get_ticks_msec()
  for i in 175:
   lab.apply_clip(i/60.)
   stride=maxf(stride,lab.bone_p("foot_l").distance_to(foot))
   var contact=lab.contacts[0]
   worst=maxf(worst,contact[0].to_global(contact[1]).distance_to(contact[2].to_global(contact[3])))
   step=maxf(step,prev.distance_to(lab.bone_p("hand_r")))
   prev=lab.bone_p("hand_r")
   if i==42 and lab.shot.bolt.global_position.distance_to(lab.shot.launch.origin)<1.:quit(1);return
   if i==126:transfer=lab.left.to_global(Vector3.UP*lab.PALM).distance_to(lab.shot.bow.to_global(lab.shot.SEAT-lab.shot.TAIL))
   if i==80 and lab.shot.bolt.visible:quit(1);return
   await RenderingServer.frame_post_draw
   if i in [30,39,112,126,174] and "--shots" in OS.get_cmdline_user_args():
    root.get_texture().get_image().save_png("res://.godot/%s%d_%d.png"%["walkxb" if lab.walking else "xb",body,i])
   await process_frame
  print("RANGE ",body," stride=",stride," grip_mm=",worst*1000," hand_step=",step," transfer=",transfer," fps=",175000./(Time.get_ticks_msec()-start))
  if "--walk" in OS.get_cmdline_user_args() and stride<.1:quit(1);return
  if transfer>.002 or worst>.002 or step>.1 or not lab.shot.bolt.visible or lab.model_index!=body:quit(1);return
  key.physical_keycode=KEY_W
  for initial in [false,true]:
   lab.walking=initial
   lab.gait=float(initial)
   lab.clock_time=0.
   lab.apply_clip(0.)
   var peak=0.
   var skeleton=lab.rig
   for tick in 174:
    var before=lab.bone_p("foot_l")
    var other=lab.bone_p("foot_r")
    if tick in [27,45,95,113,139,145]:
     var bolt=lab.shot.bolt.global_position
     lab._unhandled_key_input(key)
     if skeleton!=lab.rig or bolt!=lab.shot.bolt.global_position:quit(1);return
    lab.advance(1./60.)
    peak=maxf(peak,before.distance_to(lab.bone_p("foot_l")))
    peak=maxf(peak,other.distance_to(lab.bone_p("foot_r")))
    if tick in [35,53,103,121] and not (lab.gait>0. and lab.gait<1.):quit(1);return
    if tick==125 and lab.left.to_global(Vector3.UP*lab.PALM).distance_to(lab.shot.bow.to_global(lab.shot.SEAT-lab.shot.TAIL))>.002:quit(1);return
    await process_frame
   print("BLEND ",body," start_walk=",initial," peak_foot_m=",peak)
   if peak>.1 or lab.gait!=float(initial):quit(1);return
 lab.ranged=false
 lab.rebuild()
 if lab.contacts.size()!=2:quit(1);return
 print("RANGED_OK")
 quit()
