extends SceneTree
var w
func _initialize():run.call_deferred()
func shot(s):
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Документы/"+s+".png"))
 print(s," ",w.hero.position," FPS ",Engine.get_frames_per_second())
func walk(x,z):
 var dest=Vector3(x,0,z)
 w.route(dest)
 var n=0
 while w.path.size() and n<850:
  await physics_frame
  n+=1
 print("GO ",x,",",z," ",w.hero.position," ",w.hero.is_on_floor()," ",w.terrain.last)
 if n>=850:quit(1)
func run():
 set_meta("crypt",true)
 change_scene_to_file("res://Сцены/Мир.tscn")
 await scene_changed
 w=current_scene
 Engine.time_scale=3
 await walk(0,-3)
 await shot("Развилка")
 await walk(-15,-3)
 await walk(-15,-18)
 await walk(-16,-18)
 w.action(3)
 await walk(-15,-3)
 await walk(15,-3)
 await walk(15,-18)
 await walk(16,-18)
 w.action(3)
 print("GATE ",w.terrain.gate_open)
 await walk(15,-3)
 await walk(0,-3)
 await walk(0,-30)
 await walk(0,-53)
 await shot("Арена")
 quit()
