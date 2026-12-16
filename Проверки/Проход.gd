extends SceneTree
var w
func _initialize():run.call_deferred()
func shot(s):
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Документы/"+s+".png"))
 print(s," ",w.hero.position if w else Vector3.ZERO," FPS ",Engine.get_frames_per_second())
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
 var menu=current_scene
 menu.options(2)
 menu.listen(11)
 menu.swap(menu.defaults.duplicate(),-1,KEY_U)
 menu.commit()
 var cfg=ConfigFile.new()
 cfg.load(menu.settings_file)
 print("REBIND ",cfg.get_value("game","keys")[11]==KEY_U)
 menu.cfg.set_value("game","keys",menu.defaults)
 menu.commit()
 menu.create()
 menu.entry.text="Вера"
 menu.body.select(1)
 menu.show_body(1)
 menu.entry.text_changed.emit(menu.entry.text)
 await shot("Героиня")
 menu.enter(true)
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
 Engine.time_scale=1
 for i in 65:await physics_frame
 await shot("Арена")
 print("WIDTH ",2*w.cam.position.distance_to(w.hero.position)*tan(deg_to_rad(w.cam.fov/2))*1.77778)
 w.panel.big_map()
 await shot("КартаСклепа")
 w.panel.close()
 w.action(1)
 for i in 10:await physics_frame
 print("CAST ",w.mp,w.anim.current_animation)
 Engine.time_scale=3
 await walk(0,-30)
 await walk(0,-4)
 await walk(0,11)
 w.action(3)
 await scene_changed
 print("RETURN ",current_scene.crypt)
 quit()
