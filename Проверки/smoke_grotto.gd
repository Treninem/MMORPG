extends SceneTree
var fails:=0
var graphical:=DisplayServer.get_name()!="headless"
var w:Node3D
func _initialize():run.call_deferred()
func expect(found:bool,n:String)->bool:
 print("GROTTO_BATTLE ","OK " if found else "FAIL ",n)
 if not found:fails+=1
 return found
func ticks(t:int):
 for i in t:await physics_frame
func snap(name:String):
 if not graphical:return
 await RenderingServer.frame_post_draw
 var shot:=root.get_texture().get_image()
 expect(shot.get_size()==Vector2i(1280,720),"1280×720 "+name)
 shot.save_png(OS.get_environment("FIGHT_OUT").path_join(name+".png"))
func mouse(p:Vector2,button:int):
 for state in [true,false]:
  var e:=InputEventMouseButton.new()
  e.position=p
  e.global_position=p
  e.button_index=button
  e.pressed=state
  root.push_input(e,true)
func key(code:int):
 var e:=InputEventKey.new()
 e.pressed=true
 e.keycode=code
 e.physical_keycode=code
 root.push_input(e,true)
func move(to:Vector2)->bool:
 var goal:Vector3=w.ANCHOR+Vector3(to.x,0.,to.y)*1.4
 mouse(w.cam.unproject_position(goal),MOUSE_BUTTON_RIGHT)
 for i in 200:
  await physics_frame
  if w.hero.position.distance_to(goal)<.65:return true
 print("GROTTO_BATTLE STUCK ",to," ",w.hero.position," route ",w.path)
 return false
func button(n:Node,title:String)->Button:
 var candidates:=n.find_children("*","Button",true,false).filter(func(e):return e.text==title)
 return candidates[0] if not candidates.is_empty() else null
func wait_area(interior:bool)->bool:
 for i in 150:
  await process_frame
  if current_scene==null:continue
  if current_scene.has_method("setup_ooze")==interior:
   if not interior and not current_scene.has_method("build_door"):continue
   w=current_scene
   await ticks(12)
   return true
 return false
func entry_click()->bool:
 print("GROTTO_BATTLE ENTRY_RANGE ",w.hero.position.distance_to(w.gateway.position)," cursor ",w.cam.unproject_position(w.gateway.position+Vector3.UP*1.25))
 mouse(w.cam.unproject_position(w.gateway.position+Vector3.UP*1.25),MOUSE_BUTTON_LEFT)
 return await wait_area(true)
func menu_resume()->bool:
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 await ticks(8)
 var play:=button(current_scene,"Играть")
 if play==null:return false
 play.pressed.emit()
 await ticks(4)
 var resume:=button(current_scene,"Продолжить")
 if resume==null:return false
 resume.pressed.emit()
 return await wait_area(true)
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 seed(17)
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 var m=current_scene
 m.create()
 m.entry.text="Следопыт грота"
 m.prepare_clothes()
 m.starter_page()
 m.apply_recommendations()
 m.enter(true)
 await scene_changed
 w=current_scene
 await ticks(12)
 var shore_point:Vector3=w.return_to()
 var start:=shore_point+Vector3(0.,0.,-4.1)
 start.y=w.terrain.ground_y(start.x,start.z)+.03
 w.hero.position=start
 await ticks(15)
 var landing:Vector3=w.gateway.position
 mouse(w.cam.unproject_position(landing+Vector3.UP*1.25),MOUSE_BUTTON_LEFT)
 await ticks(10)
 expect(current_scene==w,"far left click cannot enter")
 var near:Vector3=shore_point+Vector3.BACK*.65
 near.y=w.terrain.ground_y(near.x,near.z)+.02
 mouse(w.cam.unproject_position(near),MOUSE_BUTTON_RIGHT)
 for i in 150:
  await physics_frame
  if w.hero.position.distance_to(near)<.18:break
 if not expect(w.hero.position.distance_to(near)<.25,"actual shore approach by RMB"):quit(1);return
 await snap("00-shore-entrance")
 if not expect(await entry_click(),"actual LMB enters from the shore"):quit(1);return
 if not expect(w.has_method("setup_ooze") and w.enemies.size()==1,"isolated normal hero and one slime"):quit(1);return
 expect(w.clip.current_animation=="Idle" and w.tells==0,"Idle off the combat shore")
 await snap("01-dock")
 var hp:float=w.hp
 var xp:int=w.xp
 var bag:Dictionary=w.bag.duplicate()
 var mob_start:Vector3=w.ooze.position
 for p:Vector2 in [Vector2(-1.5,-1.5),Vector2(-1.5,.4),Vector2(-1.5,2.),Vector2(-1.5,3.55),Vector2(-3.3,3.55),Vector2(-4.9,3.55)]:
  if not expect(await move(p),"walk deck and bank with real RMB"):quit(1);return
 expect(w.fled==0,"normal route does not drop into water")
 mouse(w.cam.unproject_position(w.ANCHOR+Vector3(-5.3,0.,2.8)*1.4),MOUSE_BUTTON_RIGHT)
 for i in 130:
  await physics_frame
  if w.tell_state=="tell":break
 expect(w.ooze.position.distance_to(mob_start)>.20 and w.crawl_motion_tracks==1,"Crawl moves without baked root displacement")
 if not expect(w.tell_state=="tell" and w.windup_ring.visible and w.clip.current_animation=="Lash","visible warning before Lash"):quit(1);return
 expect(w.hp==hp,"windup does not damage")
 await snap("02-telegraph")
 var player:Vector3=w.hero.position
 var north:bool=player.z<w.ooze.position.z
 var away:Vector3=player+Vector3(0.,0.,-3.8 if north else 3.8)
 if not w.land_at(away):away=player+Vector3.RIGHT*3.0
 mouse(w.cam.unproject_position(away),MOUSE_BUTTON_RIGHT)
 for i in 55:
  await physics_frame
  if w.strikes>0:break
 print("GROTTO_BATTLE DODGE ",away," hero ",w.hero.position," ooze ",w.ooze.position)
 expect(w.strikes==1 and w.landed==0 and w.hp==hp,"real RMB retreat leaves Lash range and preserves HP")
 for i in 44:
  if w.deaths>0:break
  if w.hp<60. and w.bottles>0:key(KEY_Z)
  mouse(w.cam.unproject_position(w.ooze.position+Vector3.UP*.15),MOUSE_BUTTON_RIGHT)
  key(KEY_1)
  await ticks(24)
 expect(w.deaths==1 and w.enemies.is_empty(),"ordinary blows defeat the slime")
 expect(w.xp==xp and w.bag==bag,"no XP or loot at this stage")
 for pos:Vector2 in [Vector2(-5.5,1.8),Vector2(-5.5,-.4),Vector2(-6.3,-3.)]:
  if not expect(await move(pos),"walk into west pocket and arch"):quit(1);return
 await snap("03-exit")
 var pr:Vector3=w.hero.position
 expect(w.save_session(),"save inside the cleared grotto")
 if not expect(await menu_resume(),"Continue loads the actual grotto scene"):quit(1);return
 expect(w.hero.position.distance_to(pr)<.3,"saved checkpoint reloaded on dry stone")
 expect(w.enemies.is_empty() and w.deaths==1 and w.xp==xp and w.bag==bag,"restore is cleared with no duplicate XP or loot")
 mouse(w.cam.unproject_position(w.ANCHOR+Vector3(-7.,0.,-3.)*1.4+Vector3.UP),MOUSE_BUTTON_LEFT)
 if not expect(await wait_area(false),"real LMB exit returns to world, not the menu"):quit(1);return
 expect(w.hero.position.distance_to(shore_point)<.35,"returns dry outside the same shore entrance")
 expect(w.xp==xp and w.bag==bag,"world game state preserved after the return")
 await snap("04-shore-return")
 if not expect(await entry_click(),"second left click re-enters from the world"):quit(1);return
 expect(w.enemies.is_empty() and w.deaths==1 and w.xp==xp and w.bag==bag,"actual world re-entry does not respawn or duplicate rewards")
 print("GROTTO_BATTLE_FAIL ",fails)
 quit(fails)
