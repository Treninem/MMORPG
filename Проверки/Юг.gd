extends SceneTree
func _initialize():
 run.call_deferred()
func shot(s):
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Документы/"+s+".png"))
func run():
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 await shot("Меню")
 current_scene.box.get_child(1).pressed.emit()
 current_scene.box.get_child(2).select(1)
 current_scene.box.get_child(3).pressed.emit()
 await scene_changed
 var w=current_scene
 for i in 45:await physics_frame
 await shot("Путник")
 print("START ",w.hero.position," floor ",w.hero.is_on_floor())
 for z in [55,74,96,116,124]:
  w.route(Vector3(0,0,z))
  for i in 310:await physics_frame
  print(z," ",w.hero.position," ",w.hero.is_on_floor()," FPS ",Engine.get_frames_per_second())
  await shot("Юг"+str(z))
 quit()
