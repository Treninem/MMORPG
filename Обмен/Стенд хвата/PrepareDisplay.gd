extends SceneTree
# Regenerate after changing armor geometry, proportions or cloth fitting.
func _initialize():run.call_deferred()

func run():
 var lab=load("res://Main.tscn").instantiate()
 lab.cpu_cut=true
 root.add_child(lab)
 lab.paused=true
 var data={}
 for body in 2:
  lab.model_index=body
  for armored in [true,false]:
   lab.armor_on=armored
   lab.rebuild()
   var key=body*2+int(armored)
   data["cloth%d"%key]=lab.cloth_cache[key].surface_get_arrays(0)
   if armored:data[body]=lab.layer_fit.shells.map(func(item):return item.slice(1))
   await process_frame
 var file=FileAccess.open(lab.DISPLAY_DATA,FileAccess.WRITE)
 file.store_var(data)
 file.close()
 print("PREPARED ",data.size())
 quit()
