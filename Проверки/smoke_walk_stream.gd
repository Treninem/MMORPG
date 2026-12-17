extends SceneTree
var fails:=0
func _initialize():run.call_deferred()
func expect(found:bool,what:String):
 print("STREAM ","OK " if found else "FAIL ",what)
 if not found:fails+=1
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test-ui.cfg"))
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 var m=current_scene
 m.create()
 m.entry.text="Пешая проверка"
 m.prepare_starter()
 m.apply_recommendations()
 m.enter(true)
 set_meta("checkpoint",Vector3(70.,0.,-63.))
 await scene_changed
 var w=current_scene
 for i in 12:await physics_frame
 expect(w.terrain.active.has(Vector2i(0,-1)) and w.hero.is_on_floor(),"точка загрузки сразу имеет коллизию")
 for x in [80.,91.,102.,110.]:
  var event:=InputEventMouseButton.new()
  event.pressed=true
  event.button_index=MOUSE_BUTTON_RIGHT
  event.position=w.cam.unproject_position(Vector3(x,w.terrain.ground_y(x,-63.),-63.))
  root.push_input(event,true)
  for i in 240:
   await physics_frame
   if absf(w.hero.position.x-x)<.4:break
  expect(absf(w.hero.position.x-x)<.45,"ПКМ провёл героя до X="+str(x))
  if x==91.:expect(w.terrain.active.has(Vector2i(2,-1)),"внешний ряд готов до пересечения X=100")
 for i in 8:await physics_frame
 expect(w.hero.is_on_floor() and w.terrain.active.has(Vector2i(1,-1)),"после стыка земля не пропадает")
 var until:=Time.get_ticks_msec()+220
 while Time.get_ticks_msec()<until and not w.panel.seen.get("land",{}).has(w.cell(w.hero.position)):
  await process_frame
 expect(w.panel.seen.get("land",{}).has(w.cell(w.hero.position)),"клетка разведана независимо от фото")
 var before_3d:=root.disable_3d
 w.panel.command(w.panel.keys[0])
 expect(w.panel.mode=="Tab" and root.disable_3d,"скрытый 3D-мир не рисуется за деревом")
 w.panel.command(w.panel.keys[0])
 expect(w.panel.mode=="" and root.disable_3d==before_3d,"после дерева отрисовка мира восстановилась")
 w.panel.tree()
 expect(w.save_session(),"сохранение работает даже из дерева")
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 expect(root.disable_3d==before_3d,"выход из сцены также восстанавливает отрисовку")
 current_scene.enter(false)
 await scene_changed
 for i in 12:await physics_frame
 expect(current_scene.hero.position.x>108. and current_scene.hero.is_on_floor(),"Продолжить возвращает героя на землю")
 print("STREAM_FAIL ",fails)
 quit(fails)
