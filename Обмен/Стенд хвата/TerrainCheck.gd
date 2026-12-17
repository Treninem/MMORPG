extends SceneTree
func _initialize():run.call_deferred()

func run():
 var lab=load("res://Main.tscn").instantiate()
 root.add_child(lab)
 lab.paused=true
 lab.ranged=true
 lab.walking=true
 var key=InputEventKey.new()
 key.physical_keycode=KEY_G
 key.pressed=true
 for b in 2:
  lab.model_index=b
  lab.rebuild()
  for i in [1,2,3,4,0]:
   lab._unhandled_key_input(key)
   if lab.terrain!=i:quit(1);return
   var worst=0.
   for tick in 175:
    lab.apply_clip(tick/60.)
    var c=lab.contacts[0]
    worst=maxf(worst,c[0].to_global(c[1]).distance_to(c[2].to_global(c[3])))
    if tick==126:
     var tail=lab.shot.bow.to_global(lab.shot.SEAT-lab.shot.TAIL)
     worst=maxf(worst,lab.left.to_global(Vector3.UP*lab.PALM).distance_to(tail))
    if tick in [39,126]:
     await RenderingServer.frame_post_draw
     root.get_texture().get_image().save_png("res://.godot/terrain%d_%d_%d.png"%[b,i,tick])
   print("GRIP ",b," ",i," max_mm=",worst*1000)
   if worst>.002:quit(1);return
 print("TERRAIN_OK")
 quit()
