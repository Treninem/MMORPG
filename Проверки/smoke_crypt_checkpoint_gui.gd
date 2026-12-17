extends SceneTree
var failures:=0
var world:Node3D
func _initialize():
 run.call_deferred()
func expect(ok:bool,message:String)->bool:
 print("CHECKPOINT ","OK " if ok else "FAIL ",message)
 if not ok:failures+=1
 return ok
func wait_ticks(n:int):
 for i in n:await physics_frame
func push_click(pixel:Vector2):
 var motion=InputEventMouseMotion.new()
 motion.position=pixel
 motion.global_position=pixel
 root.push_input(motion,true)
 for down in [true,false]:
  var event=InputEventMouseButton.new()
  event.position=pixel
  event.global_position=pixel
  event.pressed=down
  event.button_index=MOUSE_BUTTON_LEFT
  event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
  root.push_input(event,true)
func button(m:Node,title:String)->Button:
 for item in m.find_children("*","Button",true,false):
  if item.text==title and item.is_visible_in_tree() and not item.disabled:return item
 return null
func click_button(m:Node,title:String)->bool:
 var b:=button(m,title)
 if not expect(b!=null,"real button available: "+title):return false
 var center:Vector2=b.get_global_transform_with_canvas()* (b.size*.5)
 push_click(center)
 await process_frame
 return true
func press_e():
 for down in [true,false]:
  var e=InputEventKey.new()
  e.keycode=KEY_E
  e.physical_keycode=KEY_E
  e.pressed=down
  root.push_input(e,true)
func new_menu():
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 await process_frame
func start_from_save()->bool:
 await new_menu()
 var m=current_scene
 if not await click_button(m,"Играть"):return false
 if not await click_button(m,"Продолжить"):return false
 for j in 120:
  await process_frame
  if current_scene!=null and current_scene!=m:
   world=current_scene
   await wait_ticks(12)
   return true
 return false
func capture():
 var filename=OS.get_environment("CHECKPOINT_SHOT")
 if filename.is_empty() or DisplayServer.get_name()=="headless":return
 # Compare from one fixed world-camera pose, not by moving the scene to follow the hero.
 var cam=world.cam
 var original:Transform3D=cam.global_transform
 var local_offset:Vector3=cam.position-world.hero.position
 var anchor:=Vector3(-163.,world.terrain.ground_y(-163.,-243.)+.02,-243.)
 world.set_physics_process(false)
 cam.position=anchor+local_offset
 cam.look_at(anchor)
 print("CHECKPOINT CAMERA ",cam.global_transform)
 for i in 3:await RenderingServer.frame_post_draw
 var image=root.get_texture().get_image()
 expect(image!=null and image.get_width()==1280 and image.get_height()==720 and image.save_png(filename)==OK,"captured fixed game camera 1280x720")
 cam.global_transform=original
 world.set_physics_process(true)
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 var baseline="--baseline" in OS.get_cmdline_user_args()
 var cfg=ConfigFile.new()
 cfg.set_value("hero","name","Склеп: регрессия")
 cfg.set_value("hero","model","Male")
 cfg.set_value("hero","class_id","knight")
 cfg.set_value("session","return",true)
 cfg.set_value("session","checkpoint",Vector3(-163,0,-243))
 if cfg.save("user://test-ui.cfg")!=OK:quit(3);return
 if not expect(await start_from_save(),"actual GUI click enters the world"):quit(4);return
 var distance:float=world.hero.position.distance_to(world.portal)
 print("CHECKPOINT DIST ",distance," HUD ",world.hud.text)
 var visible:bool=world.hud.text.contains("Перейти")
 expect(not world.crypt and world.hero.is_on_floor(),"standing on dry surface")
 expect((distance>=5. and not visible) if baseline else (distance>3.5 and distance<4.2 and visible),"legacy prompt expected before/after")
 await capture()
 if not baseline:
  var former=world
  press_e()
  for j in 120:
   await process_frame
   if current_scene!=null and current_scene!=former:break
  expect(current_scene!=former and current_scene!=null and current_scene.crypt and current_scene.mine.floor_id==0,"real E opens original crypt")
  cfg.load("user://test-ui.cfg")
  cfg.set_value("session","return",true)
  cfg.set_value("session","checkpoint",Vector3(-161.0,0,-241.0))
  cfg.set_value("session","crypt",false)
  cfg.save("user://test-ui.cfg")
  if not expect(await start_from_save(),"second actual Continue accepts a non-legacy surface save"):quit(5);return
  expect(Vector2(world.hero.position.x,world.hero.position.z).distance_to(Vector2(-161.,-241.))<0.03,"unrelated checkpoint unchanged even with return flag")
  cfg.load("user://test-ui.cfg")
  cfg.set_value("session","return",true)
  cfg.set_value("session","checkpoint",Vector3(-163.005,0,-243.))
  cfg.save("user://test-ui.cfg")
  if not expect(await start_from_save(),"third actual Continue accepts a near-but-distinct surface save"):quit(6);return
  expect(Vector2(world.hero.position.x,world.hero.position.z).distance_to(Vector2(-163.005,-243.))<0.002,"near-but-distinct checkpoint is not migrated")
 print("ACTUAL_CRYPT_CHECKPOINT_FAIL ",failures)
 quit(failures)
