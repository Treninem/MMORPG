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
func raw_pick(pos:Vector2)->Dictionary:
 var origin:Vector3=w.cam.project_ray_origin(pos)
 return w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin,origin+w.cam.project_ray_normal(pos)*80.,1,[w.hero.get_rid()]))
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

func capture(label:String,locked_camera:Variant=null):
 var directory:=OS.get_environment("CRYPT_CURSOR_SHOTS")
 if directory.is_empty() or DisplayServer.get_name()=="headless":return
 var original_camera:Transform3D=w.cam.global_transform
 if locked_camera is Transform3D:w.cam.global_transform=locked_camera
 RenderingServer.force_draw()
 var image:=root.get_texture().get_image()
 if locked_camera is Transform3D:w.cam.global_transform=original_camera
 if image.get_size()!=Vector2i(1280,720):
  expect(false,"same-size screenshot 1280×720")
  return
 expect(image.save_png(directory.path_join(label+".png"))==OK,"wrote "+label)

func run():
 var baseline:bool="--baseline" in OS.get_cmdline_user_args()
 if DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
 await boot_old()
 if not is_instance_valid(w):quit(5);return
 if w.hero.position.distance_to(w.portal)>=5.:
  if not await walk(Vector2(-164.7,-243.6)):quit(6);return
 if not expect(await enter_transition() and w.crypt and w.mine.floor_id==0,"real E opens only the scripted crypt"):quit(7);return
 if not await route([Vector2(0,5),Vector2(0,-4),Vector2(-4.866656,-3.321888)]):quit(8);return
 var desired:=Vector2(-9.733329,-3.535944)
 # The same nominal screen pixel as the reproduced failure, not the compensated manual route.
 var comparison_camera:Transform3D=w.cam.global_transform
 capture("01-entry-pose",comparison_camera)
 click_world(floor_pos(desired))
 await ticks(9)
 capture("02-nominal-click",comparison_camera)
 await ticks(186)
 var miss:=here().distance_to(desired)
 print("THROUGH UPPER_DELTA ",miss)
 capture("03-click-result",comparison_camera)
 expect((miss>1.3 if baseline else miss<.9) and not w.chase and w.target==null,"baseline is blocked; corrected action is movement only")
 if baseline:
  # Recover the absolute position for the shared side-wall and combat checks by the existing narrow edge.
  if not await leg(Vector2(-9.7,-2.05)):quit(13);return
 var outside:=Vector2(here().x,-6.8)
 click_world(floor_pos(outside))
 await ticks(150)
 expect(here().distance_to(outside)>2.0 and not w.chase and w.target==null,"no click through side wall or unintended targeting")
 if not await route([Vector2(-4.1,-2.05),Vector2(0,-2.05),Vector2(0,-10),Vector2(0,-18),Vector2(0,-27.1)]):quit(9);return
 var blocked:=Vector2(4.267077,-27.08979)
 click_world(floor_pos(blocked))
 await ticks(195)
 expect(here().distance_to(blocked)>1.3 and not w.chase,"lower real wall never uses the near-wall fallback")
 expect(w.seals.is_empty() and not w.story.has_fact(&"boss_defeated"),"clicks do not change gate or combat progression")
 if not await route([Vector2(0,-24),Vector2(0,-14),Vector2(0,-9),Vector2(0,-5),Vector2(0,-3),Vector2(6.5,-2.05),Vector2(11,-2.05),Vector2(14.6,-2.05),Vector2(15.7,-2.05)]):quit(10);return
 var guard:Node3D=w.terrain.get_node_or_null("Склеп/Страж2")
 if not expect(is_instance_valid(guard) and guard.visible,"real guard remains a visible target"):quit(11);return
 var old_hp:float=guard.get_meta("hp")
 var nominal:Vector2=w.cam.unproject_position(guard.position)
 var old_pick:Dictionary=raw_pick(nominal)
 var guarded_pixel:=Vector2.INF
 var best_dist:=INF
 # Use the same raw pre-fallback ray and the actual visible model's projected screen box.
 for h in [0.,.3,.6,.9,1.2,1.5]:
  var center:Vector2=w.cam.unproject_position(guard.position+Vector3.UP*h)
  for dy in [0,-5,5,-10,10]:
   for dx in [0,-5,5,-10,10]:
    var pixel:=center+Vector2(dx,dy)
    if not root.get_visible_rect().has_point(pixel):continue
    var ordinary_hit=raw_pick(pixel)
    if ordinary_hit.is_empty():continue
    var ordinary_target:Node3D=null
    for mob in w.enemies:
     if mob.visible and mob.position.distance_to(ordinary_hit.position)<1.8:ordinary_target=mob
    if ordinary_target!=guard:continue
    if pixel.distance_to(nominal)<best_dist:
     guarded_pixel=pixel
     best_dist=pixel.distance_to(nominal)
 print("THROUGH GUARD_RAY nominal ",nominal," original ",old_pick," visual candidate ",guarded_pixel, " guard ",guard.position," hero ",w.hero.position)
 if not expect(guarded_pixel!=Vector2.INF,"visible guard has an originally targetable screen pixel"):quit(12);return
 push_mouse(guarded_pixel,MOUSE_BUTTON_RIGHT)
 expect(w.chase and w.target==guard,"ordinary RMB still targets a real guard, not floor")
 for i in 250:
  await physics_frame
  if not is_instance_valid(guard) or guard.get_meta("hp")<old_hp:break
 expect(not is_instance_valid(guard) or guard.get_meta("hp")<old_hp,"ordinary RMB performs successful normal damage")
 capture("04-guard-attacked")
 print("CRYPT_CURSOR_FAIL ",failures)
 quit(failures)
