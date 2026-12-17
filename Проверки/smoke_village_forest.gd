extends SceneTree
var fails:=0
func _initialize():run.call_deferred()
func expect(found:bool,n:String):
 print("WALK ", "OK " if found else "FAIL ",n)
 if not found:fails+=1
func shot(world:Node,point:Vector2,s:String,overview:bool=false):
 if DisplayServer.get_name()=="headless":return
 world.hero.position=Vector3(point.x,world.terrain.ground_y(point.x,point.y),point.y)
 world.follow()
 if overview:
  world.set_physics_process(false)
  world.cam.position=world.hero.position+Vector3(0,29,39)
  world.cam.look_at(world.hero.position)
  world.cam.size=61.
 for i in 3:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("WALK_OUT").path_join(s))
 if overview:world.set_physics_process(true)
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 if DisplayServer.get_name()!="headless" and OS.get_environment("WALK_OUT").is_empty():quit(2);return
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
 var start:=Vector2(40,-178)
 w.hero.position=Vector3(start.x,w.terrain.ground_y(start.x,start.y),start.y)
 w.terrain.update(w.hero.position)
 await physics_frame
 var roofs=w.find_children("YardRoof*","Node3D",true,false)
 expect(roofs.size()==4 and roofs.all(func(h):return h.scene_file_path in ["res://Сцены/H08.tscn","res://Сцены/H09.tscn","res://Сцены/H06.tscn"]),"четыре хозяйственные крыши из согласованного MegaKit")
 expect(w.find_children("GardenSoil*","MeshInstance3D",true,false).size()==3,"три грядки с фактурой земли")
 expect(w.villagers.actors.has("N01") and w.villagers.actors.has("N03"),"жители остались на точках")
 for id in ["N01","N03"]:
  var p:PackedVector2Array=w.villagers.actors[id].path
  for i in range(1,p.size()):expect(w.clear_segment(p[i-1],p[i]),"проход жителя %s %d"%[id,i])
 for route in [
  [Vector2(40,-178),Vector2(37.8,-175),Vector2(35.1,-169.4),Vector2(31,-162.5),Vector2(27.5,-155.5),Vector2(24,-149)],
  [Vector2(24,-149),Vector2(-4,-151),Vector2(-25,-154),Vector2(-40,-157)],
  [Vector2(27,-162.45),Vector2(24,-162.45),Vector2(22.7,-162.45)],
  [Vector2(36.8,-159.65),Vector2(40,-159.65),Vector2(41.8,-159.65)],
  [Vector2(43.6,-166),Vector2(43.45,-162.9),Vector2(43.2,-159.4),Vector2(44.5,-155.9),Vector2(45.0,-154)],
  [Vector2(34,-180),Vector2(30,-181),Vector2(28.3,-183.8)],
  [Vector2(53.8,-175.5),Vector2(56.2,-175.1)]]:
  for i in range(1,route.size()):expect(w.clear_segment(route[i-1],route[i]),"сегмент %s → %s"%[route[i-1],route[i]])
 var points=[Vector2(37.8,-175),Vector2(35.1,-169.4),Vector2(31,-162.5),Vector2(27.5,-155.5),Vector2(24,-149),Vector2(-4,-151),Vector2(-25,-154),Vector2(-40,-157)]
 if DisplayServer.get_name()=="headless":
  for p in points:
   var target:=Vector3(p.x,w.terrain.ground_y(p.x,p.y),p.y)
   w.command_route(target)
   var steps:=0
   while steps<620 and Vector2(w.hero.position.x,w.hero.position.z).distance_to(p)>1.0:
    await physics_frame
    steps+=1
   expect(steps<620,"герой дошёл по команде к "+str(p))
 else:
  await shot(w,Vector2(31,-157),"Глухоброд — обзор дворов и тракта.png",true)
  await shot(w,Vector2(30,-161),"Глухоброд — прогулка у дворов.png")
  await shot(w,Vector2(-28,-154),"Глухоброд — вход в лес.png")
  w.set_physics_process(false)
  w.cam.projection=Camera3D.PROJECTION_PERSPECTIVE
  w.cam.fov=58.
  w.cam.position=Vector3(-28, w.terrain.ground_y(-28,-154)+1.85,-151.8)
  w.cam.look_at(Vector3(-37,w.terrain.ground_y(-37,-156)+.65,-156.0))
  for i in 3:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OS.get_environment("WALK_OUT").path_join("Глухоброд — лес, тестовая камера у земли.png"))
 print("WALK_FAIL ",fails)
 quit(fails)
