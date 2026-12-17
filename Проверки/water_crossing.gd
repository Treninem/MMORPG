extends SceneTree
var failures:=0
var graphical=false
func _initialize():run.call_deferred()
func expect(found:bool,n:String):
 print("WATER ", "OK " if found else "FAIL ",n)
 if not found:failures+=1
func physics_frames(n:int):
 for i in n:await physics_frame
func snap(name:String):
 if not graphical:return
 for i in 2:await process_frame
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 expect(image.get_size()==Vector2i(1280,720),"1280×720 "+name)
 var prefix="before" if has_meta("water_preview_off") else "after"
 assert(image.save_png(OS.get_environment("WATER_DIR").path_join(prefix).path_join(name+".png"))==OK)
func move_to(w,where:Vector3):
 w.hero.position=Vector3(where.x,w.terrain.ground_y(where.x,where.z)+.03,where.z)
 w.hero.velocity=Vector3.ZERO
 w.path.clear()
 w.chase=false
 w.target=null
 await physics_frames(5)
 w.follow()
func right_click(w,game_pos:Vector3):
 var pos:Vector2=w.cam.unproject_position(game_pos)
 var scale=Vector2(root.size)/Vector2(1920.,1080.)
 var mouse=InputEventMouseButton.new()
 mouse.position=pos*scale
 mouse.global_position=pos*scale
 mouse.button_index=MOUSE_BUTTON_RIGHT
 mouse.pressed=true
 root.push_input(mouse)
func zap(w,x:float,z:float)->Dictionary:
 var state=w.get_world_3d().direct_space_state
 return state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,9,z),Vector3(x,-10,z),1,[w.hero.get_rid()]))
func crossing(w):
 await move_to(w,Vector3(136,0,-124))
 var p=zap(w,156,-124)
 var bed=zap(w,157,-116)
 var dry=zap(w,136,-124)
 expect(not p.is_empty() and absf(p.position.y-1.02)<.10,"центр настила имеет коллизию на высоте 1,02")
 expect(not bed.is_empty() and bed.position.y< -1.0,"ниже по реке физическая поверхность дна под водой")
 expect(not dry.is_empty() and dry.position.y>-.6,"перед мостом твёрдый сухой берег")
 for x in [146.,156.,166.,174.,164.,154.,144.,136.]:
  w.follow()
  var h=zap(w,x,-124.)
  expect(not h.is_empty(),"ПКМ на цель по поверхности x="+str(x))
  if h.is_empty():return
  right_click(w,h.position)
  for f in 180:
   await physics_frame
   if absf(w.hero.position.x-x)<.9:break
  expect(absf(w.hero.position.x-x)<.95,"герой проходит к "+str(x)+"; "+str(w.hero.position))
  if x==174.:expect(w.hero.position.x>172. and w.hero.position.y>-.65,"переправа на сухой дальний берег")
 expect(w.hero.position.x<138. and w.hero.position.y>-.65,"возврат на исходный сухой берег")
func run():
 graphical=DisplayServer.get_name()!="headless"
 if "--water-before" in OS.get_cmdline_user_args():set_meta("water_preview_off",true)
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 var m=current_scene
 m.create()
 m.entry.text="Брод"
 m.prepare_clothes()
 m.starter_page()
 m.apply_recommendations()
 m.enter(true)
 await scene_changed
 var w=current_scene
 await physics_frames(12)
 if not has_meta("water_preview_off") and not "--water-visual" in OS.get_cmdline_user_args():await crossing(w)
 if graphical:
  w.cam.current=false
  var c=Camera3D.new()
  w.add_child(c)
  c.current=true
  c.projection=Camera3D.PROJECTION_ORTHOGONAL
  c.size=25.
  await move_to(w,Vector3(140,0,-124.))
  c.position=Vector3(140,15.02,-112.)
  c.look_at(Vector3(140,1.02,-124.))
  await snap("01_Мост_обычная")
  c.size=24.
  c.position=Vector3(132,12,-105)
  c.look_at(Vector3(157,0,-124))
  await snap("02_Мост_сбоку")
  c.position=Vector3(159,52,-113)
  c.look_at(Vector3(159,0,-124))
  c.size=34.
  await snap("03_Русло_сверху")
  await move_to(w,Vector3(134,0,-20))
  c.position=Vector3(126,19,10)
  c.look_at(Vector3(172,0,-5))
  c.size=39.
  await snap("04_Береговой_этюд")
 print("WATER_FAIL ",failures)
 quit(failures)
