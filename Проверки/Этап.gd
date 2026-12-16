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
 if n>=850:
  await shot("Стоп")
  quit(1)
func run():
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 current_scene.box.get_child(1).pressed.emit()
 current_scene.box.get_child(3).pressed.emit()
 await scene_changed
 w=current_scene
 for i in 45:await physics_frame
 await shot("Поляна")
 Engine.time_scale=5
 for v in [[0,-26],[-10,-52],[-8,-82],[5,-112],[16,-131],[24,-149],[40,-166],[42,-174]]:
  await walk(v[0],v[1])
 await shot("Дубки")
 for v in [[43,-160],[51,-140],[74,-133],[96,-128],[110,-125],[84,-131],[60,-137],[43,-160],[24,-149],[-4,-151],[-26,-155],[-40,-157],[-65,-168],[-90,-181],[-105,-191],[-130,-220],[-150,-234],[-164,-243]]:
  await walk(v[0],v[1])
 await shot("Порог")
 w.action(3)
 await scene_changed
 w=current_scene
 await walk(0,-2)
 await shot("Поворот")
 await walk(-11,-2)
 w.action(0)
 await walk(-11,-11)
 await walk(-5,-11)
 await walk(0,-16)
 await shot("Зал")
 await walk(-5,-11)
 await walk(-11,-11)
 await walk(-11,-2)
 await walk(0,-2)
 await walk(0,8)
 w.action(3)
 await scene_changed
 print("RETURN ",current_scene.crypt)
 quit()
