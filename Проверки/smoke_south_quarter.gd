extends SceneTree
var fails:=0
func _initialize():run.call_deferred()
func expect(b:bool,label:String):
 print("QUARTER ","OK " if b else "FAIL ",label)
 if not b:fails+=1
func shot(w:Node,index:int):
 if DisplayServer.get_name()=="headless":return
 var p:=Vector3(32,0,-212)
 w.hero.position=Vector3(p.x,w.terrain.ground_y(p.x,p.z),p.z)
 w.follow()
 w.set_physics_process(false)
 if index>0:
  var center:=Vector3(35,0,-213)
  var offset=[Vector3.ZERO,Vector3(0,51,45),Vector3(-37,14,30),Vector3(37,14,30)][index]
  w.cam.position=center+offset
  w.cam.look_at(center)
  w.cam.size=55. if index==1 else 45.
  w.cam.far=145.
 for n in 3:await process_frame
 await RenderingServer.frame_post_draw
 var name=OS.get_environment("QUARTER_PHASE")+" — "+["штатная камера","обзор","слева","справа"][index]+".png"
 root.get_texture().get_image().save_png(OS.get_environment("QUARTER_OUT").path_join(name))
 w.set_physics_process(true)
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
 w.hero.position=Vector3(39,0,-199.8)
 w.terrain.update(w.hero.position)
 await physics_frame
 for key in ["H03","H04","H05","NPC4","NPC5"]:
  expect(not w.find_children(key,"Node3D",true,false).is_empty(),"сохранён "+key)
 if "--quarter-after" in OS.get_cmdline_user_args():
  for a in [["SouthShed*",6],["SouthGate*",3],["SouthBeds*",4]]:
   expect(w.find_children(a[0],"Node3D",true,false).size()==a[1],"собраны "+a[0])
  for route in [
   [Vector2(39,-200),Vector2(39.6,-212),Vector2(41,-225)],
   [Vector2(39,-200),Vector2(27,-200),Vector2(19,-200),Vector2(17.8,-201)],
   [Vector2(27,-200),Vector2(26.5,-206),Vector2(26.1,-211),Vector2(24.8,-215),Vector2(22.8,-215)],
   [Vector2(41,-225),Vector2(49.5,-222.5),Vector2(58,-220),Vector2(62,-208),Vector2(59.6,-208)],
   [Vector2(42,-211),Vector2(44.8,-211),Vector2(47.1,-211)]]:
   for i in range(1,route.size()):expect(w.clear_segment(route[i-1],route[i]),"проход %s → %s"%[route[i-1],route[i]])
  if DisplayServer.get_name()=="headless":
   for goal in [Vector2(39.6,-212),Vector2(41,-225),Vector2(49.5,-222.5),Vector2(58,-220),Vector2(62,-208),Vector2(59.6,-208),Vector2(62,-208),Vector2(58,-220),Vector2(49.5,-222.5),Vector2(41,-225),Vector2(39.6,-212),Vector2(39,-200),Vector2(27,-200),Vector2(26.5,-206),Vector2(26.1,-211),Vector2(24.8,-215),Vector2(22.8,-215)]:
    w.command_route(Vector3(goal.x,w.terrain.ground_y(goal.x,goal.y),goal.y))
    var count:=0
    while count<520 and Vector2(w.hero.position.x,w.hero.position.z).distance_to(goal)>1.05:
     await physics_frame
     count+=1
    expect(count<520,"герой дошёл в "+str(goal))
 for i in 4:await shot(w,i)
 print("QUARTER_FAIL ",fails)
 quit(fails)
