extends SceneTree
var fails:=0
func _initialize():run.call_deferred()
func expect(found:bool,n:String):
 print("FOREST ", "OK " if found else "FAIL ",n)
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
 var world=current_scene
 await physics_frame
 var deer=get_first_node_in_group("peaceful_wildlife")
 expect(deer!=null,"олень с реальной моделью в старом месте")
 world.hero.position=Vector3(8.7,world.terrain.ground_y(8.7,-23),-23)
 world.follow()
 if DisplayServer.get_name()!="headless":
  for i in 12:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OS.get_environment("FOREST_SHOT"))
 if "--forest-after" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
  var stand:=Vector3(10.3,world.terrain.ground_y(10.3,-22.1),-22.1)
  world.sun.light_energy=.78
  world.hero.position=stand
  world.follow()
  for i in 12:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OS.get_environment("FOREST_CLOSE"))
  world.cam.size=12.5
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OS.get_environment("FOREST_ZOOM"))

  world.hero.position=Vector3(8.7,world.terrain.ground_y(8.7,-23),-23)
  world.follow()
 var hero_shape=world.hero.get_node_or_null("CollisionShape3D")
 if hero_shape==null:
  for child in world.hero.get_children():
   if child is CollisionShape3D:hero_shape=child
 print("FOREST hero=",hero_shape.shape.height)
 print("FOREST widths=",world.terrain.roads[0][0],"/",world.terrain.roads[-1][0])
 var count:=0
 var heights:=Vector2(INF,0)
 for n in world.find_children("ForestTree*","Node3D",true,false):
  var bounds:=AABB()
  for mesh in n.find_children("*","MeshInstance3D",true,false):
   var box:AABB=mesh.global_transform*mesh.get_aabb()
   bounds=box if bounds==AABB() else bounds.merge(box)
  heights.x=minf(heights.x,bounds.size.y)
  heights.y=maxf(heights.y,bounds.size.y)
  count+=1
 print("FOREST trees=",count," range=",heights)
 if "--forest-after" in OS.get_cmdline_user_args():
  expect(count>=30 and heights.x>2. and heights.y<13.,"лес из разных масштабов, без игрушечных саженцев или гигантов")
  var routes=[
   [Vector2(0,-6),Vector2(0,-26),Vector2(-7,-44)],
   [Vector2(0,-28),Vector2(4,-28),Vector2(7,-27),Vector2(9,-24),Vector2(9,-21),Vector2(7,-18),Vector2(4,-17),Vector2(0,-17)],
   [Vector2(12,-21),Vector2(13.5,-23),Vector2(16,-23)]]
  for points in routes:
   for j in range(1,points.size()):
    expect(world.clear_segment(points[j-1],points[j]),"проходимый сегмент %s → %s"%[points[j-1],points[j]])
  world.command_route(Vector3(0,world.terrain.ground_y(0,-26),-26))
  expect(not world.path.is_empty(),"навигация героя строит маршрут к главной дороге")
 print("FOREST_FAIL ",fails)
 quit(fails)
