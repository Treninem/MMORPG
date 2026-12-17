extends SceneTree
var fails:=0
func _initialize():run.call_deferred()
func expect(found:bool,n:String):
 print("FAUNA ", "OK " if found else "FAIL ",n)
 if not found:fails+=1
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test-ui.cfg"))
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 var m=current_scene
 m.create()
 m.entry.text="Следопыт"
 m.prepare_starter()
 m.apply_recommendations()
 m.enter(true)
 await scene_changed
 var w=current_scene
 await physics_frame
 var animals=get_nodes_in_group("peaceful_wildlife")
 expect(animals.size()==1,"один олень при запуске через создание героя")
 if animals.size()!=1:quit(1);return
 var deer=animals[0]
 var bounds:=AABB()
 for mesh in deer.find_children("*","MeshInstance3D",true,false):
  var box: AABB=mesh.global_transform*mesh.get_aabb()
  bounds=box if bounds==AABB() else bounds.merge(box)
 print("FAUNA модель в метрах ",bounds.size, " нижняя грань ",bounds.position.y, " почва ",deer.position.y)
 expect(bounds.size.y>0.65 and bounds.size.y<1.6,"высота сопоставима со взрослым животным")
 expect(not w.enemies.has(deer) and not w.loot.has(deer),"мирный профиль, без боевой цели или лута")
 expect(not deer.walk.is_empty() and not deer.idle.is_empty(),"настоящие анимации модели найдены")
 w.hero.position=deer.global_position+Vector3(-3,0,2)
 w.follow()
 if DisplayServer.get_name()!="headless":
  for i in 12:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OS.get_environment("FAUNA_OUT").path_join("Олень в игре.png"))
 var start:Vector3=deer.position
 deer.rest=0.
 for i in 120:deer._physics_process(.05)
 expect(deer.position.distance_to(start)>.6,"ожидает и передвигается по маршруту")
 expect(absf(deer.global_position.y-w.terrain.ground_y(deer.global_position.x,deer.global_position.z))<.03,"держится поверхности")
 w.hero.position=Vector3(250,0,-10)
 w.terrain.update(w.hero.position)
 await process_frame
 expect(get_nodes_in_group("peaceful_wildlife").is_empty(),"выгрузка чанка")
 w.hero.position=Vector3.ZERO
 w.terrain.update(w.hero.position)
 await process_frame
 expect(get_nodes_in_group("peaceful_wildlife").size()==1,"загрузка без дублирования")
 print("FAUNA_FAIL ",fails)
 quit(fails)
