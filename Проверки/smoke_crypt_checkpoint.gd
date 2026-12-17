extends SceneTree
var w:Node3D
var failures:=0
func _initialize():run.call_deferred()
func expect(found:bool,n:String)->bool:
 print("THROUGH ","OK " if found else "FAIL ",n)
 if not found:failures+=1
 return found
func ticks(n:int):
 for i in n:await physics_frame
func push_mouse(pos:Vector2,button:int):
 for down in [true,false]:
  var e:=InputEventMouseButton.new()
  e.button_index=button
  e.pressed=down
  e.position=pos
  e.global_position=pos
  e.button_mask=1<<(button-1) if down else 0
  root.push_input(e,true)
func click_world(pos:Vector3,button:=MOUSE_BUTTON_RIGHT):
 push_mouse(w.cam.unproject_position(pos),button)
func key(code:int):
 for down in [true,false]:
  var e:=InputEventKey.new()
  e.keycode=code
  e.physical_keycode=code
  e.pressed=down
  root.push_input(e,true)
func click_floor(pos:Vector3):
 var nominal:Vector2=w.cam.unproject_position(pos)
 if not w.crypt:
  push_mouse(nominal,MOUSE_BUTTON_RIGHT)
  return
 # Choose an actual on-screen floor pixel, rather than a pixel whose ray hits a wall first.
 var space=w.get_world_3d().direct_space_state
 var best_dist:=INF
 var best:=nominal
 var hit_at:=Vector3.INF
 var view:=root.get_visible_rect()
 for y in [0,-9,9,-18,18,-32,32,-50,50]:
  for x in [0,-9,9,-18,18]:
   var pixel:=nominal+Vector2(x,y)
   if not view.has_point(pixel):continue
   var origin:Vector3=w.cam.project_ray_origin(pixel)
   var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(origin,origin+w.cam.project_ray_normal(pixel)*80.,1,[w.hero.get_rid()]))
   if hit.is_empty():continue
   var ground_err:float=absf(hit.position.y-w.terrain.ground_y(hit.position.x,hit.position.z))
   if ground_err>.28:continue
   var error:float=hit.position.distance_to(pos)
   if error<best_dist:best_dist=error;best=pixel;hit_at=hit.position
 if best_dist>.75:print("THROUGH CLICK OCCLUDED desired ",pos," nearest visible floor ",hit_at," angular pixel ",best)
 if best_dist<2.1:push_mouse(best,MOUSE_BUTTON_RIGHT)
 else:push_mouse(nominal,MOUSE_BUTTON_RIGHT)
func floor_pos(point:Vector2)->Vector3:
 return Vector3(point.x,w.terrain.ground_y(point.x,point.y),point.y)
func here()->Vector2:
 return Vector2(w.hero.position.x,w.hero.position.z)
func walk(dest:Vector2,tol:=.78)->bool:
 if here().distance_to(dest)<tol:return true
 click_floor(floor_pos(dest))
 for t in 265:
  await physics_frame
  if current_scene!=w or not is_instance_valid(w):return false
  if here().distance_to(dest)<tol:
   print("THROUGH WALK ",dest," -> ",here())
   return true
  if t>110 and t%65==0:click_floor(floor_pos(dest))
 print("THROUGH BLOCK ",dest," at ",here()," command ",w.command_goal," path ",w.path," hud ",w.hud.text)
 return false
func leg(dest:Vector2)->bool:
 var start:=here()
 for i in range(1,1+maxi(1,ceili(start.distance_to(dest)/7.0))):
  var hi:=maxi(1,ceili(start.distance_to(dest)/7.0))
  var target:=start.lerp(dest,float(i)/float(hi))
  if not await walk(target,.9 if w.crypt else .78):return false
 return true
func route(points:Array)->bool:
 for p:Vector2 in points:
  if not await leg(p):return false
 return true
func enter_transition():
 var previous=w
 key(KEY_E)
 for j in 120:
  await process_frame
  if current_scene!=null and current_scene!=previous:
   w=current_scene
   await ticks(12)
   return true
 return false

func boot_old():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 var m=current_scene
 m.create()
 m.entry.text="Склеп: регрессия"
 m.prepare_clothes()
 m.starter_page()
 m.apply_recommendations()
 m.enter(true)
 await scene_changed
 w=current_scene
 await ticks(12)
 w.action(4)
 await scene_changed
 var cfg:=ConfigFile.new()
 if cfg.load("user://test-ui.cfg")!=OK:quit(3);return
 # Explicit legacy fixture; the normal menu then opens this isolated test character.
 cfg.set_value("session","return",true)
 cfg.set_value("session","checkpoint",Vector3(-163,0,-243))
 if cfg.save("user://test-ui.cfg")!=OK:quit(4);return
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 await resume()
func resume():
 var m=current_scene
 m.start()
 m.enter(false)
 await scene_changed
 w=current_scene
 await ticks(12)

func run():
 await boot_old()
 if not is_instance_valid(w):quit(5);return
 expect(not w.crypt and w.hero.is_on_floor(),"legacy checkpoint stayed on dry outside ground")
 var dist:float=w.hero.position.distance_to(w.portal)
 expect(dist>3.5 and dist<4.2 and w.hud.text.contains("Перейти"),"legacy Continue is safely inside the E radius")
 if not expect(await enter_transition() and w.crypt and w.mine.floor_id==0,"actual E opens only the real crypt"):quit(6);return
 w.action(4)
 await scene_changed
 var cfg:=ConfigFile.new()
 cfg.load("user://test-ui.cfg")
 var latest:Vector3=cfg.get_value("session","checkpoint")
 expect(Vector2(latest.x,latest.z).distance_to(Vector2(-163.97,-243.34))<.03,"new checkpoint persists as the same dry point")
 await resume()
 expect(not w.crypt and w.hero.is_on_floor() and w.hero.position.distance_to(w.portal)<4.2,"new Continue also restores the prompt in range")
 print("CRYPT_CHECKPOINT_FAIL ",failures)
 quit(failures)
