extends SceneTree
const Fit=preload("res://LayerFit.gd")
func _initialize():run.call_deferred()

func run():
 Fit.baking=true
 var lab=load("res://Main.tscn").instantiate()
 lab.cpu_cut=true
 root.add_child(lab)
 lab.paused=true
 for body in 2:
  lab.model_index=body
  for pose in 3:
   lab.pose_index=pose
   for mode in [0,1,10,11,12,13]:
    lab.mode_index=mode
    lab.rebuild()
    for f in roundi(lab.duration*30)+1:
     lab.apply_clip(f/30.)
    await process_frame
   print("BAKE ",body," ",pose," ",Fit.recipes.size())
 Fit.save_pack()
 quit()
